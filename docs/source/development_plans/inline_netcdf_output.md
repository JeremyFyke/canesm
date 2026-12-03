# Development plan: inline whole-domain netCDF output for GEM/CanAM and coupled CLASSIC

*Status: draft plan, December 2026; Phase 0 complete. Branch: `feature/inline-netcdf-output`.*

## 1. Goal

Make the CanAM executable (GEM dynamics + CanAM physics, including coupled
CLASSIC) write **analysis-ready, whole-domain netCDF files directly**, with
user-configurable output frequency and time operations (instantaneous, mean,
min, max), and retire the FST-tile → rebuild → regrid post-processing chain.

Concretely, a 3-D atmospheric field such as air temperature must come out of
the model as a single file with dimensions `(lon, lat, lev, time)`, covering
the whole globe and every output time of the file's period.

### Scope

- In scope: GEM dynamics output, CanAM physics output, coupled CLASSIC land
  output (which flows through the physics output path), the `outcfg.out`
  output configuration language, the run/post-processing sequencing that
  consumes the output, and the preliminary repository logistics (forks).
- Out of scope (for now): NEMO/XIOS output (already netCDF and already
  configurable), CanCPL history output, offline CLASSIC, Zarr, CMORization
  changes beyond what is needed to keep `ncconv`/CanPROC working.
- Output frequency requirement: **at most 3-hourly**; typically daily or
  monthly. The design is not optimised for sub-3-hourly output.

## 2. How output works today

All references are relative to the CanESM super-repo.

1. **Configuration.** `outcfg.out` / `output_settings_level*`
   (e.g. `CanAM/configs/CanAM6_YY100_AMIP/output_settings_level1`) defines
   `levels=` sets, `steps=` sets (output times in steps/hours/days/months),
   and `sortie([...])` (dynamics) / `sortie_p([...])` (physics) variable
   lists, optionally with the `accum` or `average` keyword.
   Parsed by `RPN_GEM/src/gemdyn/src/base/set_step.F90`, `set_var.F90`,
   `set_level.F90`.
2. **Single write funnel.** Dynamics output (`out_dyn.F90` → `out_thm.F90`,
   `out_uv.F90`, `out_tracer.F90`, …) and physics output
   (`itf_phy_output.F90`, called from `itf_phy_step.F90:146`) both call
   `out_fstecr.F90`, which stacks horizontal planes and hands them to
   `out_stkecr.F90`.
3. **Already gathered.** In `out_stkecr.F90`, `RPN_COMM_shuf_ezcoll`
   distributes *complete global planes* round-robin over `Out3_npes` I/O
   ranks (49 in current configs); each Yang-panel I/O rank sends its plane
   to its Yin peer, which writes the stacked `(ni, 2*nj)` Yin-Yang record
   with `fstecr`.
4. **Where the tiling comes from.** Each I/O rank writes its own FST file in
   `laststep_NNNNNNNNNN/CCC-RRR/` (`out_outdir.F90`, `out_open_file.F90`),
   and files are closed every `Out3_close_interval_S` (1 h in current
   configs). The levels of one variable are therefore spread across up to
   49 files × every hour. Data are packed at `Out3_nbitg = 12` bits (lossy).
5. **Post-processing chain** (`CanAM/scripts/`):
   - `gem_save_output.sh`: saves the raw tiles as `${model}tiled_gem`.
   - `gem_rebuild_output.sh`: concatenates tiles with `editfst`.
   - `regrid_fst2nc.sh` → `canam_fst2nc`
     (`CanAM/gem/utils/canamg_fst2nc.F90`, `regrid_canamg_mod.F90`,
     `nc_helpher.F90`): ESMF conservative regrid of Yin-Yang to a regular
     lat-lon grid (with Goddard overlap weighting and land-mask correction),
     wind rotation, conversion of vertical coordinates, and writing **one
     netCDF file per variable per month** (`(lon, lat, lev, time)` for
     multi-level fields, `nc_helpher.F90:216`).
   - CanDIAG / CanPROC, then `ncconv` (CMORization).
6. **Time operations.** Dynamics fields are instantaneous only. Physics
   `average`/`accum` merely rescale and zero a bus variable that the physics
   code accumulates *by hand*; each frequency needs its own bus variable and
   its own accumulation code (e.g. `3H27` = `fsrc3hrow`, accumulated at
   `CanAM/physics/radiation.F90:1177`; `1H06` = `srh1hrow`,
   `CanAM/physics/surface.F90:582`; registered in
   `CanAM/glue/phys_arrays.inc`). There is no generic min/max.
7. **Build.** The GEM executable does not currently link netCDF or ESMF.
   ESMF is used by CanCPL and by `canam_fst2nc`.

## 3. Target design

### D1. A netCDF backend at the existing write funnel

- New CanAM-owned module(s), e.g. `CanAM/gem/interface/io/canam_ncout_*.F90`,
  containing: output-stream registry, time-operation engine, regridding
  (weight application + wind rotation), and the netCDF writer.
- A small hook in `out_stkecr.F90` (plus `out_open_file.F90`, `out_cfile.F90`,
  `out_outdir.F90`) routes planes to the new backend instead of `fstecr`.
- Namelist switch in `&out`: `Out3_format_S = 'FST' | 'NC' | 'BOTH'`
  (`BOTH` for validation; default `FST` until the switch-over phase).
- Changes to vendored ECCC/RPN code under `CanAM/gem/RPN_GEM` are kept to
  minimal, clearly marked hooks to ease future GEM upgrades.
- The other direct `fstecr` writers must be covered:
  `out_href.F90` (grid descriptors), `out_vref*` (vertical coordinate),
  `write_fst.F90`, and `phy_output_xgrid` in
  `CanAM/gem/interface/api/phy_output_mod.F90` (scalar CO2 records).

### D2. One owner rank per output file (whole-domain, unified files)

- Each output file (one variable × level type × output stream) is assigned
  to exactly one I/O rank at initialisation; the full list is known from
  `outcfg.out`.
- The plane distribution in `out_stkecr` is changed from round-robin to
  "send to owner". All levels of `TT` reach the rank that owns `TT`, which
  writes each regridded plane straight into its slot
  (`start=[1,1,k,t]`); no 3-D buffering is required.
- Result: one file per variable, e.g. `TT` with dimensions
  `(lon, lat, alevel, time)`; 2-D fields `(lon, lat, time)`; soil fields
  `(lon, lat, sdepth, time)`; vegetation-tiled fields with `vegtype`.
- No parallel HDF5 is needed; parallelism comes from different ranks owning
  different files. Load balance by weighting ownership with field size
  (number of levels × output frequency) if needed.
- Chunking: one horizontal plane per chunk, `(nlon, nlat, 1, 1)`.
- Model-level and pressure-level versions of a variable are distinct files
  with their own vertical coordinate (`alevel`/`alevhalf` with `ap`, `b`,
  bounds; or `plev`). The near-surface diagnostic level (`write_diag_lev`,
  level `G_nk+1`) is written as a separate 2-D screen-level variable rather
  than appended to the hybrid axis.
- File period: **one file per variable per calendar month** (decided).
  Output streams with a frequency of a month or longer still use monthly
  files; yearly means go in yearly files.

### D3. Regridding inside the model with precomputed weights

- Every owner rank holds full Yin and Yang planes, so regridding to lat-lon
  is a local sparse matrix-vector product.
- Weights (including the Goddard overlap correction and the land-mask
  variant) are generated **offline once per grid pair** with the same ESMF
  setup as `regrid_canamg_mod.F90:yyg_esmf_fields_definition`, saved to a
  netCDF weights file, and read at model start. GEM gains a netCDF
  dependency only, not ESMF.
- Wind components are rotated from panel-relative to geographic (as in
  `read_wind_fields`) before regridding.
- Optional native Yin-Yang output (`panel=2, nj, ni` with 2-D lat/lon
  coordinates) for verification and for users wanting native data,
  controlled by a switch in the `&out` namelist,
  `Out3_native_yy_L = .false.` (default **off**). When on, native files are
  written in addition to the lat-lon files and carry the `_yy` suffix (D6).

### D4. Time operations: extend `outcfg.out`

Keep the existing language and semantics, and add generic time operations
that work for **any** dynamics or physics variable at **any** `steps=` set,
analogous to XIOS `operation` / `output_freq` / `freq_op`.

Proposed syntax (final token spelling to be checked against the RPN directive
parser, `rpn_fortran_callback`):

```
 steps=6,hour,<0,laststep,3>;      # 3-hourly output times
 steps=3,hour,<0,laststep,24>;     # daily output times
 steps=9,month,<0,24,1>;           # monthly output times
 steps=10,hour,<0,laststep,1>;     # hourly sampling times

 # monthly mean of 3-D fields on pressure levels, sampled hourly
 sortie  ([TT,UU,VV,HU,GZ], grid,1, levels,2, steps,9, tmean, sample,10)

 # 3-hourly mean flux, sampled every timestep (default)
 sortie_p([FSRC],          grid,1, levels,1, steps,6, tmean)

 # daily max / min of screen temperature
 sortie_p([TJ],            grid,1, levels,1, steps,3, tmax)
 sortie_p([TJ],            grid,1, levels,1, steps,3, tmin)

 # instantaneous (default, unchanged behaviour)
 sortie  ([P0],            grid,1, levels,1, steps,6)
```

- New operation keywords: `tmean`, `tmin`, `tmax`, `tsum` (default:
  instantaneous). The legacy `accum` / `average` keywords keep their current
  meaning (operate on physics-accumulated bus variables), so existing
  configurations behave identically.
- `sample,<steps-set-id>` (optional): sample at the times of another
  `steps=` set instead of every timestep. Used mainly for pressure-level
  fields, where vertical interpolation at every step would be costly.
- The same variable may appear in several `sortie*` lines with different
  frequencies/operations; each gets its own accumulation buffer.

Engine:

- Buffers live on each rank's local subdomain on the native grid; sampling
  is communication-free (one multiply-add per point per sample).
- Sampling calls are added after physics (next to `itf_phy_output` in
  `itf_phy_step.F90`) and after dynamics (next to `out_dyn` in
  `gem_run.F90`), reading fields through the existing `phy_get` / dynamics
  accessors. Physics code does not need to change.
- At each output time the buffer is finalised (e.g. divided by the sample
  count) and passed into the D2/D3 path (gather → owner → regrid → write).
  Averaging before conservative (linear) regridding is equivalent to
  averaging after, and much cheaper.
- Masked averaging with per-point sample counts for pressure levels that
  are intermittently below ground, and for land-only (CLASSIC) fields.
- Memory: roughly 25–30 MB per averaged 3-D field in total at 100 km
  (distributed over all ranks); about 16× that at 25 km. Small per rank.
- CF metadata: `time` at interval midpoint, `time_bnds`, `cell_methods`
  (`time: mean`, `time: maximum`, `time: point`, …).

### D5. Metadata and precision

- Variable names stay the current 4-character GEM/CanAM names so CanPROC,
  CanDIAG and `ncconv` keep working; add `units`, `long_name` (from physics
  metadata, `phy_getmeta` / `phys_arrays.inc` descriptions), `cell_methods`,
  `coordinates`, and global attributes (runid, model version, git hashes).
- Data written as float32 with optional netCDF quantization
  (`nf90_def_var_quantize`) and deflate, replacing 12-bit FST packing.
  Precision increases, so validation against the current chain uses
  tolerances, not bit comparison.

### D6. File naming and layout (decided: consistent with NEMO)

NEMO/XIOS names files
`@expname@_@freq@_@startdate@_@enddate@<name_suffix>.nc`
(`CanNEMO/nemo/cfgs/CCC_CanCPL_eORCA1_ICE/EXPREF/file_def_nemo-oce.xml:11`),
e.g. `<runid>_1m_20000101_20000131_grid_T.nc`. Atmosphere and land files use
the same pattern, with one variable per file:

```
<expname>_<freq>_<startdate>_<enddate>_<VAR>[_plev][_<op>][_yy].nc
```

- `<expname>`: the run identifier, the same value NEMO uses for
  `@expname@` in a coupled run, so both components' files sort together.
- `<freq>`: the output frequency, using the XIOS tokens `3h`, `6h`, `1d`,
  `1m`, `1y` (NEMO's `1m`/`1d` as seen in `imsi-config` output lists).
- `<startdate>`, `<enddate>`: `YYYYMMDD` of the first and last day in the
  file (the file's month).
- `<VAR>`: the GEM/CanAM output name (e.g. `TT`, `PR`).
- `_plev`: present for variables on pressure levels; absent for model
  levels and single-level fields.
- `<op>`: the time operation. Means carry no tag (as NEMO output, which is
  averaged by default); other operations are tagged `_inst`, `_max`,
  `_min`, `_sum`.
- `_yy`: native Yin-Yang grid (only with `Out3_native_yy_L = .true.`).

Examples:

```
<runid>_1m_20000101_20000131_TT_plev.nc   # monthly-mean air temperature, pressure levels
<runid>_6h_20000101_20000131_TT_inst.nc   # 6-hourly instantaneous, model levels
<runid>_3h_20000101_20000131_PR.nc        # 3-hourly mean precipitation
<runid>_1d_20000101_20000131_TJ_max.nc    # daily maximum screen temperature
<runid>_1m_20000101_20000131_TT_yy.nc     # monthly mean, native Yin-Yang
```

Downstream (CanPROC, CanDIAG, `ncconv`) and the run database `save`/`access`
naming are adapted to these names in Phase 6, in the same way the
sequencing already handles NEMO files (e.g. `${model1}1m_grid_t.nc`).

### D7. Restarts

- Initially, windows are aligned with run segments (segments start and end
  on month boundaries, as `regrid_fst2nc.sh` already assumes), so no partial
  windows cross a restart.
- Later: checkpoint partial accumulation buffers in the restart and reopen
  and append to existing files on restart.

## 4. Phases

### Phase 0 — Logistics: personal GitHub forks of CanESM and all submodules

Development happens on forks, under the developer's personal GitHub account
(`<gh-user>` below), of the public GitLab repositories at
`https://gitlab.com/cccma`. GitHub cannot "fork" a GitLab project directly,
so each repository is copied by pushing to an empty GitHub repository. This
follows the existing project fork workflow
(`docs/source/contributing/forks-canesm.rst`), with GitHub instead of the
internal GitLab.

**Repositories (seven in total).** All must exist, whether or not they are
modified:

- `canesm` (super-repo): from `https://gitlab.com/cccma/canesm`
- `CanAM`: from `https://gitlab.com/cccma/CanAM`
- `PAM`: from `https://gitlab.com/cccma/PAM` (nested submodule of CanAM,
  path `CanAM/external/PAM`)
- `CanCPL`: from `https://gitlab.com/cccma/CanCPL`
- `CanDIAG`: from `https://gitlab.com/cccma/CanDIAG`
- `CanNEMO`: from `https://gitlab.com/cccma/CanNEMO`
- `CCCma_tools`: from `https://gitlab.com/cccma/CCCma_tools`

**Keep the repository names exactly.** `.gitmodules` uses *relative* URLs
(`../CanAM.git`, and `../PAM.git` inside CanAM). If all seven repositories
live under the same GitHub owner with these names, a recursive clone of
`github.com/<gh-user>/canesm` resolves every submodule to the fork
automatically, with no `.gitmodules` edits.

**Steps:**

**Step 1.** On GitHub, create the seven **empty** repositories under `<gh-user>`
(no README, licence or `.gitignore`), with the same visibility for all.
CanESM is distributed under the Open Government Licence – Canada, so
public is permitted; private is also fine.

**Step 2.** Copy branches and tags from GitLab to each fork:

```bash
for r in canesm CanAM PAM CanCPL CanDIAG CanNEMO CCCma_tools; do
  git clone --bare "https://gitlab.com/cccma/$r.git" "$r.git"
  git -C "$r.git" push --all  "git@github.com:<gh-user>/$r.git"
  git -C "$r.git" push --tags "git@github.com:<gh-user>/$r.git"
done
```

Use `--bare` with `--all`/`--tags`, not `--mirror`: a mirror would also try
to push GitLab-internal refs such as `refs/merge-requests/*`.

**Step 3.** Expected warnings: the CanNEMO history contains files of 50–99 MB (an
XIOS `libxios.a`, `boost.tar`, SVN artefacts) and the super-repo history
contains two 65 MB core dumps. GitHub warns above 50 MB but only rejects
files above 100 MiB, and the largest blob is 99.3 MB, so the pushes
succeed. Git LFS is not needed.

**Step 4.** Check that the submodule commits pinned by the super-repo exist on the
forks. On `develop_canesm` (super-repo `f4ce89b2b`) every pinned
submodule commit is on that submodule's `develop_canesm` branch, so
step 2 carries them:

```bash
git clone --recurse-submodules git@github.com:<gh-user>/canesm.git
cd canesm && git submodule status --recursive   # no leading '-' or '+'
```

**Step 5.** Add the upstream GitLab repositories as a second remote everywhere
(`origin` = GitHub fork, `upstream` = `gitlab.com/cccma`):

```bash
git remote add upstream https://gitlab.com/cccma/canesm.git
git submodule foreach --recursive \
  'git remote add upstream https://gitlab.com/cccma/$(basename $(git config --get remote.origin.url))'
```

(`git sremote` in `CCCma_tools/tools` does the same for a GitLab
namespace.)

**Step 6.** Create the feature branch in the super-repo and in each submodule that
will change. Expected: super-repo (docs, `imsi-config`, submodule
pointers) and `CanAM` (model code, `CanAM/scripts`, configs). Branch
name: `feature/inline-netcdf-output`. Use `git sbranch`/`git scheckout`
or plain git per repo.

**Step 7.** Keeping up to date with upstream: periodically
`git sfetch upstream develop_canesm` and
`git smerge upstream/develop_canesm feature/inline-netcdf-output`, then
`git spush origin ...` (or the plain-git equivalents per repo). A
super-repo commit records new submodule pointers after submodule
commits are pushed.

**Step 8.** CI: the upstream `.gitlab-ci.yml` pipelines do not run on GitHub. Add a
lightweight GitHub Actions job later (compile and unit tests of the
standalone pieces, e.g. weight application and the time-operation
engine) where dependencies allow.

**Step 9.** Running on ECCC HPC from the fork: the HPC can clone from
`github.com`, so runs can be set up directly from the forks
(`setup-canesm ... repo=https://github.com/JeremyFyke/canesm.git`, or the
imsi equivalent). No internal GitLab mirror is needed.

**Step 10.** Access from Claude Code cloud sessions: connect GitHub for the session
(https://claude.ai/connect-github) and install the Claude GitHub App on
the seven forks, so the session can push branches.

Deliverable: seven forks, a working recursive clone from GitHub, upstream
remotes configured, feature branches created, and this plan committed on
`feature/inline-netcdf-output`.


**Status (2026-12-03): complete.** All seven forks exist under
`github.com/JeremyFyke` with every branch from `gitlab.com/cccma` and
`develop_canesm` as the default branch. A recursive clone of
`JeremyFyke/canesm` resolves all six submodules to the forks at the pinned
commits. Working clones use `origin` = GitHub fork and `upstream` = GitLab.
Tags were deliberately not copied (not needed). `feature/inline-netcdf-output`
exists on `canesm` and `CanAM`.

### Phase 1 — Baseline and test case

*Deferred: carried out after the Phase 2 proof of concept is complete.*

- Choose a short coupled test (e.g. CanESM6 MR, 2–3 months) and an AMIP
  equivalent. Archive the current `regrid_fst2nc` netCDF output as the
  reference.
- Record output volume, file counts, wall time of the model's output steps,
  and of `gem_rebuild_output` / `regrid_fst2nc`.
- Confirm that GEM's CMake (`CanAM/gem/CMakeLists.txt` and below) can find
  and link `netcdff` on target platforms.

### Phase 2 — Refactor the converter into a reusable library

- Split `regrid_canamg_mod.F90` / `nc_helpher.F90` into: weight
  generation (offline, ESMF), weight application (no ESMF), wind rotation,
  vertical-coordinate metadata (`convert_hybrid_to_cccma`, `ap`/`b`,
  bounds), and the netCDF writer.
- Add an offline tool that writes the weights file.
- Keep `canam_fst2nc` working on top of the library; verify identical output.

### Phase 3 — Native-grid whole-domain netCDF from the model

- Output-stream registry built from `outcfg.out`; owner assignment (D2).
- Hook in `out_stkecr`; `Out3_format_S` switch; Yin-Yang native netCDF.
- Cover `out_href`, `out_vref`, `phy_output_xgrid` extras.
- Test in `BOTH` mode against FST from the same run.

### Phase 4 — Generic time operations (`outcfg.out` extension)

- Parser: `tmean`/`tmin`/`tmax`/`tsum` and `sample,<set>` in `set_var.F90`.
- Engine: per-stream local buffers, per-step sampling hooks in
  `itf_phy_step.F90` and `gem_run.F90`, finalisation at output times,
  masked averaging, CF time bounds and `cell_methods`.
- Verify against existing hand-coded accumulators (e.g. `FSRC tmean 3h`
  vs `3H27`), paying attention to radiation-step weighting.

### Phase 5 — In-model regridding to lat-lon

- Read weights at start; apply on owner ranks; wind rotation; write
  lat-lon files in the converter's layout (D6).
- Validate in `BOTH` mode against the Phase 1 reference (tolerance-based:
  field-wise max/RMS differences, global means, conservation checks).

### Phase 6 — Switch-over and sequencing changes

- Set `Out3_format_S='NC'` in the imsi configurations (`imsi-config/`,
  `CanAM/configs/*`).
- Remove the `tiled_gem` save, `gem_rebuild_output` and `regrid_fst2nc`
  jobs from the sequencing; update archive/dump suffix lists in
  `imsi-config/post-processing/*.yaml`.
- Point CanPROC / CanDIAG / `ncconv` input at the new files; adjust only
  where names or layout differ.

### Phase 7 — Retire hand-coded accumulators and polish

- Migrate `1H*`, `3H*`, `6H*` and similar bus accumulators and their
  physics accumulation code to generic `tmean` streams, a few at a time,
  with side-by-side comparison.
- Checkpointing of partial windows in restarts; appending to existing files
  on restart.
- Performance check at HR025 (I/O time, owner-rank imbalance, memory).

## 5. Validation strategy

- Every phase is testable in `BOTH` mode, so the old and new paths run in
  the same simulation with identical model state.
- Comparisons: per-variable max absolute and RMS differences against
  tolerance thresholds set by the 12-bit FST packing; global and area-
  weighted means; conservation of fluxes through regridding; CF compliance
  (`cfchecks`); and CanPROC/`ncconv` end-to-end runs on the new output.
- Unit tests for the standalone pieces (weight application, wind rotation,
  time-operation engine) runnable without the full GEM stack.

## 6. Risks

- **Vendored GEM code**: hooks in `RPN_GEM` must be small and well marked
  to survive GEM upgrades.
- **Owner-rank imbalance / memory** at high resolution for large 3-D
  variables; mitigated by weighted ownership.
- **Equivalence of generic means vs hand-coded accumulators**, especially
  where radiation runs every N steps.
- **Tiled land fields** (`vegtype` dimension): confirm their shape through
  the physics bus and plane distribution early (Phase 3).
- **Environment**: GEM needs ECCC's librmn / rpncomm / vgrid stack;
  integration testing happens on ECCC HPC, not in CI.

## 7. Decisions and open questions

Decided (2026-12-03):

- Files are monthly (D2).
- File naming follows NEMO (D6).
- Native Yin-Yang output is available behind `Out3_native_yy_L`, default
  off (D3).
- The Phase 1 baseline is done after the Phase 2 proof of concept.

Open:

1. Agreement with CanPROC / `ncconv` maintainers on reading the new file
   names (Phase 6).
