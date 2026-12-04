# Development plan: inline whole-domain netCDF output for GEM/CanAM and coupled CLASSIC

*Status: draft plan, December 2026; Phase 0 complete; Phase 2 proof of concept validated on HPC (7-day run); Phase 3 steps 3a-3c done (design, library additions, local gfortran build and idealised Yin-Yang test run). Branch: `feature/inline-netcdf-output`.
Design revised 2026-12-03: the model writes native Yin-Yang netCDF, and lat-lon files are made
by a post-processing job (see D3 and section 7).*

## 1. Goal

Make the CanAM executable (GEM dynamics + CanAM physics, including coupled
CLASSIC) write **whole-domain netCDF files directly on its native Yin-Yang
grid**, with user-configurable output frequency and time operations
(instantaneous, mean, min, max). A lightweight post-processing job then makes
regular lat-lon files from them with precomputed weights. Together these
retire the FST-tile → rebuild → ESMF-regrid post-processing chain.

Concretely, a 3-D atmospheric field such as air temperature must come out of
the model as a single file with dimensions `(x, y, panel, lev, time)`,
covering the whole globe (both panels) and every output time of the file's
period. Post-processing turns it into one `(lon, lat, lev, time)` file.
Both are archived.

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
   and files are closed every `Out3_close_interval_S` (3 h in the CanAM6
   YY100 configurations). The levels of one variable are therefore spread
   across up to 49 files every 3 hours. Data are written at `Out3_nbitg`
   bits: 32 (lossless float32) in the CanAM6 YY100 configurations.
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
  containing: output-stream registry, time-operation engine, rotation of
  winds to geographic components, and the netCDF writer (the `canam_ncout`
  library from Phase 2). The model does no horizontal regridding (D3).
- A small hook in `out_fstecr.F90` (plus `out_open_file.F90`,
  `out_cfile.F90`, `out_href.F90`, `out_vref_mod.F90`) routes planes to the
  new backend as well as, or instead of, FST (Phase 3 design).
- Switch in a CanAM namelist group, `&canam_ncout`, written in the
  `canam_settings` template like CanAM's other groups:
  `ncout_format = 'FST' | 'NC' | 'BOTH'` (`BOTH` for validation; default
  `FST` until the switch-over phase). GEM's `&out` namelist is unchanged.
- Changes to vendored ECCC/RPN code under `CanAM/gem/RPN_GEM` are kept to
  minimal, clearly marked hooks to ease future GEM upgrades.
- The other direct `fstecr` writers must be covered: `out_href.F90` (grid
  descriptors) and `out_vref*` (vertical coordinate) become coordinate
  variables. `phy_output_xgrid` (scalar CO2 records) is called only by the
  physics restart writer, so it stays FST with the restarts (Phase 3
  findings).

### D2. One owner rank per output file (whole-domain, unified files)

- Each output file (one variable × level type × output stream) has exactly
  one owner among the Yin I/O ranks, a fixed function of the file's key
  that every rank computes alone (Phase 3 design).
- Planes are collected as today and then forwarded to the owner. All
  levels of `TT` reach the rank that owns `TT`, which
  writes each Yin-Yang plane (both panels, as the I/O ranks already
  assemble them today) straight into its slot (`start=[1,1,1,k,t]`); no 3-D
  buffering is required.
- Result: one file per variable, e.g. `TT` with dimensions
  `(x, y, panel, alevel, time)`; 2-D fields `(x, y, panel, time)`; soil
  fields with `sdepth`; vegetation-tiled fields with `vegtype`.
- No parallel HDF5 is needed; parallelism comes from different ranks owning
  different files. Load balance by weighting ownership with field size
  (number of levels × output frequency) if needed.
- Chunking: one horizontal plane (both panels) per chunk,
  `(nx, ny, 2, 1, 1)`.
- Model-level and pressure-level versions of a variable are distinct files
  with their own vertical coordinate (`alevel`/`alevhalf` with `ap`, `b`,
  bounds; or `plev`). The near-surface diagnostic level (`write_diag_lev`,
  level `G_nk+1`) is written as a separate 2-D screen-level variable rather
  than appended to the hybrid axis.
- File period: **one file per variable per calendar month** (decided).
  Output streams with a frequency of a month or longer still use monthly
  files; yearly means go in yearly files.

### D3. Native Yin-Yang output from the model; lat-lon in post-processing

*Revised 2026-12-03. The first draft regridded to lat-lon inside the model,
with native output optional and off by default. Native output is now the
model's only output, and lat-lon files are made after the run.*

Why:

- **Nothing is lost.** The regridding is a fixed linear operator
  (`out = S f`, Phase 2), and so is the wind rotation. Time means and sums
  therefore give the same result whether they are taken before or after
  regridding, up to round-off.
- **The model stays simple.** It reads no weights, needs no output
  resolution, and a regridding problem never requires rerunning a
  simulation: only the post-processing job is rerun.
- **Flexibility.** Other resolutions, grids or methods can be produced later
  from the archived native files.
- **Consistency with NEMO**, which also writes its native grid through XIOS
  and leaves regridding to post-processing (CMIP's `gn` and `gr` grids).
- **Size.** A 1° Yin-Yang plane (about 2 × 270 × 90 points, including the
  overlap) is smaller than a 1° lat-lon plane (360 × 180).

Native files (written by the model):

- Dimensions `(x, y, panel)` with `panel = 2` (Yin, Yang), 2-D `lon(x, y,
  panel)` and `lat(x, y, panel)`, and cell corners
  (`lon_vertices`/`lat_vertices` with 4 vertices) so that standard tools
  (CDO, xESMF, `ncremap`) can also regrid them.
- **Cell area** (`cell_measures = "area: cell_area"`) and the **overlap
  weight** (Goddard weight, today's `GMSK`), referenced from each data
  variable. A correct global mean is `sum(a g f) / sum(a g)`; the files
  document this in an attribute.
- **Winds as geographic east/north components** on the native grid. The
  model rotates them from panel-relative to geographic with a fixed 2x2
  matrix per point, computed once at start-up (as the Phase 2 weight
  generator does with `gdlluvfuv`). Users of native files then need no
  rotation, and the regridder treats wind components like any other field.
  This is the order the converter uses today (rotate, then regrid).
- **Nonlinear quantities are computed in the model**, on the native grid:
  `tmax`/`tmin` and derived fields such as wind speed. A regridded daily
  maximum is then "the daily maximum, regridded", the usual meaning for
  gridded products.

Lat-lon files (written by post-processing, Phase 5):

- A Fortran program, `canam_yy2ll`, built on the `canam_ncout` library
  (netCDF only: no ESMF, librmn or MPI), applies the Phase 2 weight matrix to
  each horizontal plane of a native file and writes the lat-lon file with the
  same metadata, vertical axis, time axis and bounds.
- **Missing values.** Where source values are missing (e.g. land-only
  CLASSIC fields over ocean), the weights are renormalised over the valid
  source points: `out_i = sum_j S_ij f_j / sum_j S_ij` over valid `j`, and
  `out_i` is missing when the valid fraction is below a threshold. Fields
  without missing values give exactly the plain product. This is a
  library addition (`regrid_apply` with a mask).
- **Weights** are made once per pair of Yin-Yang grid and lat-lon resolution
  with the Phase 2 tools, reviewed, and stored in the input-file database
  under a name that states both (e.g.
  `canam_regrid_weights_YY100_1.0deg_v1.nc`). The regridder checks that a
  weight file matches the native file (grid shape, coordinates, overlap
  weights) before use, as `check_smm_weights` does in the converter.
- GEM gains a netCDF dependency only, never ESMF.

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
  count) and passed into the D2 path (gather → owner → write on the native
  grid). Because the later regridding is linear (D3), averaging on the
  native grid is equivalent to averaging after regridding.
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
  (`nf90_def_var_quantize`) and deflate. The CanAM6 YY100 configurations
  already write lossless 32-bit FST, so without quantization the native
  netCDF values equal the FST values (Phase 3 validation).

### D6. File naming and layout (decided: consistent with NEMO)

NEMO/XIOS names files
`@expname@_@freq@_@startdate@_@enddate@<name_suffix>.nc`
(`CanNEMO/nemo/cfgs/CCC_CanCPL_eORCA1_ICE/EXPREF/file_def_nemo-oce.xml:11`),
e.g. `<runid>_1m_20000101_20000131_grid_T.nc`. Atmosphere and land files use
the same pattern, with one variable per file:

```
<expname>_<freq>_<startdate>_<enddate>_<VAR>[_plev][_<op>][_yy].nc
```

The model writes the native files, which carry `_yy`. The post-processing
regridder writes lat-lon files with the same name without `_yy`, so the
lat-lon names that downstream tools read do not depend on the grid
handling. Both sets are archived.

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
- `_yy`: native Yin-Yang grid (every file the model writes).

Examples:

```
<runid>_1m_20000101_20000131_TT_plev_yy.nc  # monthly-mean air temperature, pressure levels, native (model)
<runid>_1m_20000101_20000131_TT_plev.nc     # the same, regridded to lat-lon (post-processing)
<runid>_6h_20000101_20000131_TT_inst_yy.nc  # 6-hourly instantaneous, model levels, native
<runid>_3h_20000101_20000131_PR_yy.nc       # 3-hourly mean precipitation, native
<runid>_1d_20000101_20000131_TJ_max.nc      # daily maximum screen temperature, lat-lon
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

### Phase 2 — Reusable regridding and output library (proof of concept)

**Goal.** Show that a precomputed weight matrix, applied without ESMF,
reproduces the converter's ESMF regridding of Yin-Yang output to the
regular lat-lon grid. Also provide the netCDF writer that the model will use
from Phase 3 onwards. The converter's default behaviour does not change.
Under the revised design (D3), these weights and `regrid_apply` are the core
of the post-processing regridder of Phase 5, so this validation remains
needed.

#### Findings from the converter code that shape the design

All references are to `CanAM/gem/utils/regrid_canamg_mod.F90`.

1. **The whole regrid is one linear operator.** The converter multiplies each
   field by the Goddard overlap weight `g` (the `GMSK` field, line 942). It
   regrids the Yin and Yang panels separately with conservative,
   `FRACAREA`-normalised ESMF weights `w`, sums them, and divides by the
   regridded Goddard weights `c` (lines 1446–1468 and 1562):

   ```
   out_i = ( sum_j w_ij g_j f_j ) / c_i ,   c_i = sum_j w_ij g_j
   ```

   This equals `out_i = sum_j S_ij f_j` with `S_ij = w_ij g_j / c_i`, a
   single sparse matrix from the full Yin-Yang array (`nip x njp`, Yin rows
   first) to the lat-lon grid. It can be computed once and applied with a
   plain sparse matrix-vector product: no ESMF and no communication.
2. **The land mask has no effect today.** `yyg_esmf_add_land_mask` attaches
   a mask to the ESMF grids after the route handles are computed, and the
   `srcMaskValues`/`dstMaskValues` arguments are commented out. There is
   therefore a single weight set to reproduce.
3. **Wind rotation is linear at each point.** `gdlluvfuv` (librmn
   `gdlluvfuv.c` → `c_ezllwfgff`) converts grid-relative `(u, v)` to
   Cartesian, applies a fixed rotation and converts back. It is reproduced
   exactly by a 2x2 matrix per source point, obtained by rotating the unit
   vectors `(1, 0)` and `(0, 1)` once.
4. **Pre-existing issues, recorded but not changed in Phase 2** so that
   outputs stay comparable:
   - `define_esmf_grid` writes latitudes into the cell-centre *longitude*
     array (line 1316) and never sets centre latitudes. Conservative
     regridding uses cell corners, so the weights are probably unaffected.
     To be confirmed and fixed separately.
   - Temperature is converted from °C with 273.16 instead of 273.15
     (line 1080).
   - Lat-lon cells not covered by either panel would give `0/0` (NaN). On
     the global Yin-Yang grid there should be none; the weight generator
     reports how many there are.
   - Files carry no `_FillValue`, and levels are classified by heuristics
     (e.g. 20 levels means soil, 9 means plant functional types).
   - `nc_helpher.F90` writes `lon_bnds` and `lat_bnds` with the bounds
     dimension first (CDL `lon_bnds(bnds, lon)`); CF puts it last. The new
     writer follows CF.
   - In `write_field`, the branch for non-Yin-Yang (LAM) grids indexes the
     output with `jk`, which is not set there.

#### Components

**A. New library `CanAM/gem/ncout/` (static library `canam_ncout`).** It
depends only on netCDF-Fortran: no librmn, ESMF or MPI, so it can be built
and unit-tested anywhere. It sits outside `gem/interface/` on purpose:
`cccmaphy` compiles everything under `gem/interface/` and does not link
netCDF yet (Phase 3 adds that).

- `canam_ncout_util_mod.F90`: netCDF error handling, the `noleap`
  calendar helpers, and the NEMO-style file-name builder (D6).
- `canam_regrid_weights_mod.F90`: the weight-matrix type, reading and
  writing the weight file, `apply` (sparse matrix-vector product, one 2-D
  plane at a time, real64 accumulation, fill value for uncovered cells),
  and `rotate_winds` (per-point 2x2 matrix).
- `canam_ncout_writer_mod.F90`: per-variable output files with a regular
  lat-lon grid or the native Yin-Yang grid (`x, y, panel`), an optional
  vertical axis (with `ap`/`b` formula terms and CF bounds), an unlimited
  `time` axis with optional `time_bnds`, `cell_methods`, `_FillValue`,
  chunking (one horizontal plane per chunk) and optional deflate.
  Quantization is compiled in only with `-DNCOUT_HAVE_QUANTIZE`, because it
  needs netCDF-Fortran 4.6 or later.
- `tests/`: unit tests on a synthetic Yin-Yang-like grid, built with
  `nf-config`.

**B. Converter changes (`CanAM/gem/utils/`)**, all off by default:

- *Weights mode.* With `write_weights = .true.` and `weights_file = '...'`,
  `canam_fst2nc` builds its usual ESMF route handles, then also asks ESMF
  for the same weights as factor lists
  (`ESMF_FieldRegridStore(..., factorList, factorIndexList)` with identical
  arguments, before the land masks are added to the grids). It folds in `g`
  and `c`, computes the wind rotation coefficients with `gdlluvfuv`, runs
  the self-checks below and writes the weight file. With
  `weights_only = .true.` it reads the grid from `weights_src_file` (a model
  output file with `GMSK`), does not need `output_settings`, and stops after
  writing the file. Because this reuses the converter's own grid set-up, the
  weights describe exactly the regridding the converter performs.
- *Precomputed-weights backend.* With `regrid_method = 'SMM'` and
  `weights_file = '...'`, the converter reads the weight file and regrids
  every field with the library's `apply` instead of ESMF. ESMF is then not
  initialised. Fields are no longer multiplied by `GMSK` when read, because
  `S` already contains it. Before use, the converter checks that the
  file's grid shapes, Goddard weights and source coordinates match the
  model output; it stops if they do not. Lat-lon cells that no source point
  covers are set to NaN, as in ESMF mode. Wind rotation keeps using
  `gdlluvfuv` in both modes.
- Without the new namelist entries (as `regrid_fst2nc.sh` writes it today)
  the converter behaves exactly as before.

**C. Script `CanAM/scripts/make_yy_regrid_weights.sh`.** It runs the
converter in weights-only mode on a model's time-invariant output file
(`<runstart>_00000000`) to produce the weight file for that grid pair.

#### Weight file format

The file follows the ESMF/SCRIP offline weight-file conventions so that
standard tools can read it, with CanAM-specific additions.

- Dimensions: `n_a` (source points, `nip*njp`), `n_b` (destination points,
  `nlon*nlat`), `n_s` (non-zero weights), `nv_b` (4 corners),
  `src_grid_rank` = `dst_grid_rank` = 2.
- Source and destination indices are 1-based and column-major:
  `col = i + (j-1)*nip`, with the Yin panel in rows `1..njp/2` and the Yang
  panel in rows `njp/2+1..njp` (the layout of a GEM `U`-grid record);
  `row = i + (j-1)*nlon`.
- Variables: `col(n_s)`, `row(n_s)`, `S(n_s)` (double, Goddard correction
  folded in); `src_grid_dims`, `dst_grid_dims`; `xc_a`, `yc_a`, `xc_b`,
  `yc_b` (centres, degrees); `xv_b`, `yv_b` (destination corners);
  `area_b`; `frac_b` (1 where a destination cell is covered, else 0).
- CanAM additions: `goddard_weight_a(n_a)` (`g`),
  `goddard_correction_b(n_b)` (`c`), and `wind_rot_11_a`, `wind_rot_12_a`,
  `wind_rot_21_a`, `wind_rot_22_a` (`n_a`), so that
  `u_geo = r11 u + r12 v` and `v_geo = r21 u + r22 v`.
- Global attributes describe the method (`map_method`, `normalization =
  "fracarea"`, how `S` was formed), the source file and the creating
  program.

#### Validation

1. **Unit tests (no ESMF, librmn or HPC needed):** weight-file round trip;
   `apply` preserves a constant field exactly and is linear; rotation by the
   identity and by known angles; the writer's files pass `ncdump` inspection
   and CF checks; file names match the D6 convention.
2. **Self-checks when generating weights,** which stop with an error if they
   fail:
   - `S` applied to an analytic field matches the ESMF route-handle result
     on the same field (relative tolerance 1e-5, i.e. float32 round-off).
     This also confirms the source and destination index conventions.
   - `S` applied to a constant field returns that constant in every covered
     cell.
   - The stored rotation matrices reproduce `gdlluvfuv` on test winds at
     every point.
   - It reports the number of uncovered destination cells (expected 0).
3. **On ECCC HPC:** run `canam_fst2nc` on the same month twice, once with
   ESMF and once with `regrid_method='SMM'`, and compare every output file
   with `CanAM/gem/utils/compare_regrid_outputs.py`. Expected: differences
   at float32 round-off only. Also check that ESMF-mode output from the
   modified converter is bit-identical to output from the unmodified one.

#### Implementation status (proof of concept)

Implemented on `feature/inline-netcdf-output` (CanAM):

- Library (utilities, weights, writer):
  `CanAM/gem/ncout/canam_ncout_util_mod.F90`,
  `canam_regrid_weights_mod.F90` and `canam_ncout_writer_mod.F90`.
- Library build (static `canam_ncout`, also buildable on its own):
  `CanAM/gem/ncout/CMakeLists.txt`, added from `CanAM/gem/CMakeLists.txt`.
- Unit tests (synthetic two-panel grid with analytic weights):
  `CanAM/gem/ncout/tests/`, built with `-DNCOUT_BUILD_TESTS=ON`.
- Converter weights mode, SMM backend and self-checks:
  `CanAM/gem/utils/regrid_canamg_mod.F90` and `canamg_fst2nc.F90`.
- Weight-file script: `CanAM/scripts/make_yy_regrid_weights.sh`.
- Output comparison script: `CanAM/gem/utils/compare_regrid_outputs.py`.
- HPC validation driver (makes the weight file, runs the unmodified and
  modified converters, compares): `CanAM/scripts/validate_regrid_smm.sh`.

New `&regrid_opt` entries (all optional; defaults keep today's behaviour):

- `regrid_method` (default `'ESMF'`): `'SMM'` regrids with the weights in
  `weights_file`.
- `weights_file` (default `''`): weight file to read (`'SMM'`) or to write
  (`write_weights`).
- `write_weights` (default `.false.`): also save the ESMF regridding to
  `weights_file`.
- `weights_only` (default `.false.`): only write `weights_file`, then stop.
- `weights_src_file` (default `''`): with `weights_only`, the model output
  file that defines the grid.

Checked so far:

- The `canam_ncout` library and its unit tests build with gfortran 13.3 and
  netCDF-Fortran 4.5.4 (quantization therefore off), with no compiler
  warnings, in three configurations:
  - Debug with `-std=f2008 -Wall -Wextra -fcheck=all
    -ffpe-trap=invalid,zero,overflow`.
  - Release with OpenMP, tests run on 4 threads.
  - AddressSanitizer and UndefinedBehaviorSanitizer: no errors or leaks.
- All 86 unit-test checks pass in each configuration. The expected values
  were checked with an independent NumPy model of the synthetic case.
- All new and changed Fortran sources parse as Fortran 2008 (`fparser`), and
  the new library and tests pass the CCCma linter rules. The converter's only
  linter error is an existing false positive: the string `'3H22'` is read as a
  Hollerith constant.
- The comparison script was tested on synthetic files.
- The library's netCDF detection was tested in six configurations (see
  "Building and validating on ECCC HPC with IMSI" below).
- The validation driver was tested with a stand-in converter that follows
  `canam_fst2nc`'s interface: it passes matching outputs and reports
  a 3e-6 relative difference in the bit-identity check, a 1e-3 difference
  in the SMM check, and failed conversions.

**HPC validation (2026-12-03): passed.** On ECCC U3 (PPP7), with the IMSI
build (Intel oneAPI 2025.1.0):

- The converter changes compile with ifx and the ECCC flags, inside the
  normal `imsi build`.
- The input was 7 days of `CanAM6-0-MR_p1` output (`YY100`) from a run of
  the 7-day CI AMIP experiment (runid `jf-ncout-01`, from 2003-01-01). Its
  rebuilt output was converted to 1.0° lat-lon, in "00" mode, for model and
  pressure levels.
- Unmodified converter (`develop_canesm`, `f4ce89b2b`) vs modified
  converter, both ESMF: 416 files, all bit-identical (tolerance 0).
- Modified converter, SMM with the weight file made by
  `make_yy_regrid_weights.sh` vs ESMF: 416 files, all within 1e-5
  relative, with no missing-value mismatches.

The validation did not exercise the post-processing `regrid_fst2nc` job,
which is off by default (step 3), or the converter's monthly mode (step 5).
Lessons for the steps below:

- Uncompressed output from the three cases does not fit in a run
  directory's quota (one converter failed with `NetCDF: HDF error`). With
  `-z` the output was 11 GB per case. Use `-z` and an `-o` on a large file
  system.
- The comparisons read every variable whole and take tens of minutes.

To build and run the unit tests where gfortran (or ifx) and
netCDF-Fortran are available:

```bash
cmake -S CanAM/gem/ncout -B build-ncout -DNCOUT_BUILD_TESTS=ON
cmake --build build-ncout
ctest --test-dir build-ncout --output-on-failure
```

#### Building and validating on ECCC HPC with IMSI

**How IMSI builds CanAM.** The IMSI stages are:

- `imsi setup` clones the super-repository and its submodules. The
  submodule URLs are relative, so a setup from the GitHub fork also takes
  the forked submodules, including `CanAM/external/PAM`.
- `imsi config` writes the run's `config/` files (`compilation_template`,
  `computational_environment`, `shell_parameters`).
- `imsi build` runs `imsi-config/imsi-tmp-compile.sh`.
- `imsi save-restarts` and `imsi submit` start the run.

For a CanAM model, `compile_CanAM` in `imsi-tmp-compile.sh` does the
following:

- Sources `config/computational_environment` (Intel oneAPI 2025.1.0, the
  `hdf5-netcdf4/parallel/.../alllib` package and `CANESM_ESMF_INSTALL_DIR`
  on U3), then the GEM setup script named by `GEM_setup`
  (`.eccc_setup_intel_2025.1.0`).
- Runs `make cmake-all`, which builds the RPN-SI libraries from source
  (`WITH_SYSTEM_RPN=FALSE`). With `opt_lvl=debug` or `debug-lite` it runs
  `cmake-all-debug` or `cmake-all-debug-lite` instead.
- Runs `make` and `make work`.
- Copies `maingemdm`, `canam_fst2nc` and four FST tools into
  `EXEC_STORAGE_DIR` (`<run directory>/bin`).

`CanAM/gem` is part of GEM's CMake tree: `RPN_GEM/src/CMakeLists.txt`
adds `../../`. So `canam_ncout` is configured and built by the same `make`,
with the same compiler and flags, and linked statically into
`canam_fst2nc`. `maingemdm` does not link it in Phase 2; from Phase 3
(step 3d) it does, through the adapter `out_ncout`, so the model then
needs the netCDF libraries at run time (step 3e).

**Conclusion: the default setup and build flow needs no change.**

- `imsi-tmp-compile.sh`, the compiler and machine configurations and the
  GEM setup scripts stay as they are. There is no new executable to copy.
- `canam_fst2nc` links the same netCDF and ESMF libraries as before, so the
  runtime environment and the `regrid_fst2nc` job need no change.
- The model executable, and so the simulation, is unaffected.
- Debug and debug-lite builds go through the same path.

**What the investigation changed or constrains:**

1. **netCDF detection in `canam_ncout` (changed).** GEM's CMake passes no
   netCDF flags. The converter finds `netcdf.mod` and the libraries through
   the environment that `computational_environment` loads. The netCDF flags
   in `imsi-compiler-config-intel.yaml` (`netcdf-fortran_4.6.2`) are used
   only by the mkmf and fcm builds (CanCPL, CanDIAG, NEMO).

   The library used to take `nf-config` from `PATH` first. On U3, `PATH`
   also ends with the CCCma conda directory, whose `nf-config`, if it has
   one, would give a `netcdf.mod` from another compiler. The library now
   compiles a small `use netcdf` probe and takes the first source that
   works:
   - `NETCDF_FORTRAN_INCLUDE_DIR`, if set;
   - the compiler environment alone, as the converter does;
   - `nf-config`.

   Quantization is turned on when the chosen module has
   `nf90_def_var_quantize`. The choice is printed in the CanAM build log
   (`.compile-canam_<pid>.log`, in the run directory). On U3 expect
   `canam_ncout: netCDF-Fortran from compiler environment; link:
   netcdff;netcdf`.

   Tested here (gfortran 13.3) in six configurations, all with the
   expected result:
   - environment only;
   - `nf-config` only;
   - environment with a wrong-compiler `nf-config` first on `PATH` (the
     environment module is used);
   - neither (stops with a clear message);
   - an explicit directory;
   - quantization forced on without support (stops).

   The probe also detects quantization when it is present.
2. **Intel flags (checked).** The ECCC presets for Granite Rapids compile
   all GEM-tree Fortran with these flags:
   - `-convert big_endian -assume byterecl -fp-model source -fpe0`
     `-stand f08 -xgraniterapids`;
   - Debug adds `-O0 -g3 -ftrapuv`;
   - `EXTRA_CHECKS` adds `-check all`.

   `-fpe0` stops the program on an invalid floating-point operation, which
   includes an ordered comparison (`<`, `>`) with a NaN. The only NaNs the
   new code makes are SMM fill values for destination cells the source grid
   does not cover, and the Yin-Yang grid covers every cell. The self-checks
   mask NaNs with `ieee_is_nan` before comparing, and the library's unit
   tests pass with gfortran's equivalent traps. `-convert big_endian`
   affects only Fortran unformatted I/O, not netCDF. The new code has not
   yet been compiled with ifx; the first HPC build is that test.
3. **OpenMP at run time (constraint).** `regrid_apply` and
   `regrid_rotate_winds` are OpenMP loops. Each output value is summed in
   the same order whatever the thread count, so results do not depend on
   it. The existing converter has no OpenMP regions.

   `regrid_fst2nc.sh` runs one converter per month and level type side by
   side (up to 24 in a 12-month chunk) and does not set `OMP_NUM_THREADS`.
   In SMM mode each converter would start as many threads as the batch
   system allows, so the converters must then run with
   `OMP_NUM_THREADS=1`. ESMF mode never enters these loops, so today's job
   is unaffected.
4. **Weight files and the shared namelist (constraint).** All converters of
   a `regrid_fst2nc` job read the same `regridding_settings.nml`.
   `write_weights` must therefore never be set there, or every converter
   would write the same file at once. Weights are made once, with
   `weights_only` (`make_yy_regrid_weights.sh`), before any parallel
   conversion. The grid comes from the time-invariant output file
   `<chunk start>_00000000`, which every chunk's rebuilt output contains.

**Steps on ECCC HPC.**

1. Set up two runs of the same model and experiment, in a directory where
   the code may live (as for any IMSI run). The first uses the feature
   branch. The second uses the fork's `develop_canesm`, which is frozen at
   `f4ce89b2b`, the commit the branch starts from; it provides the
   unmodified converter for the bit-identity check.

   Use a run of **exactly one calendar month**. The AMIP post-processing
   scripts assume whole months (`rpnfstd_2_cccma.sh`, `regrid_fst2nc.sh`,
   the monthly CanDIAG decks). The 7-day CI experiment
   (`CanAM6-0-MR_ci-cmip7-amip`) does not fit them: a first attempt failed in
   post-processing with `File mc_<runid>_2003_m02_gs does not exist in the
   database`. CI never notices, because it checks only that the model job
   ends.

   ```bash
   imsi setup --repo=https://github.com/JeremyFyke/canesm.git --ver=feature/inline-netcdf-output --exp=CanAM6-0-MR_cmip7-amip --model=CanAM6-0-MR_p1 --runid=<initials>-ncout-02
   ```

   ```bash
   imsi setup --repo=https://github.com/JeremyFyke/canesm.git --ver=develop_canesm --exp=CanAM6-0-MR_cmip7-amip --model=CanAM6-0-MR_p1 --runid=<initials>-ncbase-02
   ```

   In the feature run, before `imsi config` (step 3), edit
   `imsi_configuration_<runid>.yaml` so that the run is January 1979 in one
   chunk:
   - `end_time`: `'1979-01-31'` (the experiment starts in 1979);
   - `model_chunk_size`, `model_internal_chunk_size` and
     `postproc_chunk_size`: `P1MS` (the defaults are `P12MS`). IMSI requires
     the internal chunk to divide the model chunk; leaving
     `model_internal_chunk_size` at `P12MS` stops `imsi config` with
     `Misaligned start dates in model_submission_job and model_inner_loop`.

   After `imsi config`, check that
   `config/postproc_submission_job_start-stop_dates` lists a single chunk
   covering the whole of January 1979.

2. Run `imsi build` in both run directories. In the feature run's
   `.compile-canam_<pid>.log`, check for the `canam_ncout: netCDF-Fortran
   from ...` line and for compiler errors in `canam_ncout` or the
   converter. Both runs should then have `bin/canam_fst2nc`.
3. In the feature run, first stop the post-processing from deleting the
   files step 4 needs. The AMIP post-processing profile sets
   `with_delhistFE: 1`, and its `clean_run_files` job then deletes each
   chunk's `gem` (rebuilt model output) and `canamg_outcfg` (output
   settings) after the diagnostics. In a one-chunk run they would be gone
   by the time the run finishes. Set `with_delhistFE: 0` in
   `imsi_configuration_<runid>.yaml` (with the step 1 edits), then run
   `imsi config`.

   Second, turn on the `regrid_fst2nc` job, which is off by default. The
   base sequencing configuration
   (`sequencing/imsi-sequencing-baseflows.yaml`) gives it maestro
   `catchup: '9'`, which makes it a discretionary node: maestro never
   submits it, and the jobs that depend on it go ahead without it. Only the
   `sequencing_config/canproc_postproc` option, and the HR model
   configurations, lower it (to `'4'`). In the first attempt the node log
   shows `rebuild_agcm_tiles`, `convert_agcm_data_format` and
   `clean_loop_files`, but no `regrid_fst2nc`. In
   `imsi_configuration_<runid>.yaml`, set `catchup: '4'` in the
   `regrid_fst2nc` job's `resources` (under `sequencing_flow`, `jobs`), with
   the other edits, before `imsi config`. Do not use the whole
   `canproc_postproc` option: it also adds `nc` to the files that
   `clean_run_files` deletes. After `imsi config`, check that the run's
   maestro resource file for `regrid_fst2nc` has `catchup="4"`.

   Then run `imsi save-restarts` and `imsi submit`. The baseline run does
   not need to be submitted. The feature run's
   `regrid_fst2nc` job uses the modified converter in ESMF mode (the
   default), so a successful job is the first check of the default path.
4. Once the first chunk's `rebuild_agcm_tiles` job has ended, run the
   comparison. The driver runs the converters itself, so it does not need
   the `regrid_fst2nc` job. The rest of the run need not have finished. Use an
   interactive or batch job on a PPP node, not a login node: the
   `regrid_fst2nc` job's resources (12 cores, 120 GB) are ample. In the
   feature run directory, load the run's environment:

   ```bash
   source config/computational_environment
   ```

   ```bash
   source config/shell_parameters
   ```

   Then fetch the chunk's rebuilt output and the output settings, as
   `regrid_fst2nc.sh` does. The exact name of the rebuilt output is in the
   `rebuild_agcm_tiles` listing, which saves it:
   `access gem_output ${model}gem` and
   `access output_settings ${model_rs_atm}canamg_outcfg`. With
   `with_delhistFE: 0` (step 3) they stay in the run's database.

   Finally run the driver. Set `PYTHON` to a Python with numpy and netCDF4
   if `python3` lacks them.

   ```bash
   ${CANESM_SRC_ROOT}/CanAM/scripts/validate_regrid_smm.sh -g gem_output -c output_settings -d 1979010100 -n 31 -r 1.0 -t ${EXEC_STORAGE_DIR}/canam_fst2nc -b <baseline run directory>/bin/canam_fst2nc -z -o <large file system>/regrid_validation/run_1m
   ```

   The driver makes the weight file from `gem_output/model/1979010100_00000000`.
   It then runs three conversions, one thread each:
   - the baseline converter in ESMF mode;
   - the modified converter in ESMF mode;
   - the modified converter in SMM mode.

   Finally it checks that baseline and modified ESMF outputs are
   bit-identical, and that SMM matches ESMF within 1e-5 relative. Results,
   logs and reports go to the `-o` directory (default
   `./regrid_smm_validation`). Give `-o` on a file system with room for
   three copies of the output, and use `-z`: in the 7-day validation each
   copy was 11 GB even compressed, and a run directory's quota was too
   small. Exit status 0 means every check passed.
5. Repeat with `-m` and a new output directory (`-o`) to exercise the
   converter's monthly mode (`canam_fst2nc 01 <YYYYMMDD> ...`), which
   `regrid_fst2nc.sh` uses for chunks longer than 31 days. Pass the first
   run's weight file with `-w` to skip making it again.

**Optional interim step: SMM in the `regrid_fst2nc` job.** This is not
needed for the validation. Under the revised design (D3) the
`regrid_fst2nc` job is retired in Phase 6, so this is worth doing only if
the converter's ESMF cost matters before then. It must keep ESMF as the
default:

- Add `env_params` to the CanAM model configurations:
  `AGCM_REGRID_METHOD` (default `ESMF`) and `AGCM_REGRID_WEIGHTS` (the
  database name of a weight file, default empty).
- When `AGCM_REGRID_METHOD` is `SMM`, `regrid_fst2nc.sh` does three things:
  - Gets the weight file with `access`, from the input-file database like
    the other `input_files`. If no name is given, it makes the file once
    from `${start_yyyymmddhh}_00000000` with `make_yy_regrid_weights.sh`
    before the parallel loop, and `save`s it for later chunks.
  - Adds `regrid_method` and `weights_file` to the namelist.
  - Runs the converters with `OMP_NUM_THREADS=1`.
- A weight file depends on the model grid (`grid_label_atm`, e.g. `YY100`)
  and the output resolution (`AGCM_HXY_RES`). Name it after both, e.g.
  `canam_regrid_weights_YY100_1.0deg_v1.nc`. `check_smm_weights` stops the
  converter if the file does not match the model output.
- For production, prefer reviewed weight files in the input-file database
  (made once, reproducible). Making them per run is for development.

**CI notes (pre-existing, outside this work):**

- `tests/ci/build-ci` checks only for `maingemdm`. `canam_fst2nc` is built
  by the same `make`, though, so a compile error in `canam_ncout` or the
  converter still fails the CanAM build. Adding `canam_fst2nc` to
  `AGCM_EXECS` would make the check explicit.
- `build-ci` collects `.compile-canesm*` logs, but `imsi-tmp-compile.sh`
  writes `.compile-canam_<pid>.log` and similar, so no logs are collected.
- These jobs run on ECCC's GitLab, not on the GitHub forks.

#### Exit criteria

- `canam_fst2nc` builds with the new library, and its default (ESMF)
  output is bit-identical to before.
- A weight file is generated for the CanAM6 1° configuration with all
  self-checks passing.
- SMM-mode output matches ESMF-mode output within float32 round-off for
  every variable.
- The writer's unit-test files follow the D6 naming and pass CF checks.

### Phase 3 — Native-grid whole-domain netCDF from the model

This is now the model's main output (D3). Phase 3 writes exactly the fields
that `outcfg.out` defines today (instantaneous fields, and the existing
`accum`/`average` physics fields), so its output can be compared one to one
with FST output from the same run. Generic time operations are Phase 4.

#### Findings from the GEM output code (2026-12-03)

File references are under `CanAM/gem/RPN_GEM/src/gemdyn/src/base/` unless
stated otherwise.

1. **Output path.** Every writer of regular output calls `out_fstecr` with
   the planes of one variable on the rank's own subdomain. `out_fstecr`
   applies the unit conversion (`mul`, `add`), puts the planes on a stack of
   `out_stk_size` (`2 × Out3_npes`) planes, and passes a full stack to
   `out_stkecr`. There, `RPN_COMM_shuf_ezcoll` gathers whole panel planes on
   the `Out3_npes` I/O ranks of each panel, plane `k` of the stack going to
   I/O rank `mod(k-1, npes) + 1` (`RPN_COMM_shuf_coll`). Each Yang I/O rank
   then sends its plane to its Yin peer, which writes the `(ni, 2nj)` record
   with `fstecr`. `Out3_ezcoll_L` is always true (`set_world_view.F90`), so
   the other collection path (`block_collect_fullp`) is not used.
2. **Callers of `out_fstecr`.**
   - Regular dynamics output: `out_dyn` (regular block) → `out_tracer`,
     `out_thm`, `out_uv`, `out_dq`, `out_gmm`.
   - Regular physics output: `itf_phy_output`.
   - Physics restarts: `itf_phy_outrst` (file prefix `rs`). It sets the same
     `out_type_S = 'REGPHY'` as regular physics output, so the output type
     cannot tell them apart. Restarts must stay FST.
   - Cascade output: `out_dyn_casc` (not used by CanAM).
   - Grid and vertical descriptors: `out_href` (`>>`, `^^`, `^>`) and
     `out_vref` (`!!`). In netCDF these become coordinate variables.
   - `phy_output_xgrid` (scalar CO2 records, `CanAM/gem/interface/api/
     phy_output_mod.F90`) is called only from `itf_phy_outrst`, so it is
     restart data, not regular output, and needs no netCDF counterpart.
3. **Winds.** `out_uv` writes `UU` and `VV` from `pw_uu_plus` and
   `pw_vv_plus`: both components at mass points, relative to the panel's
   rotated grid, both present on every rank. Wind speed `UV` is computed in
   the model. Physics vector fields (`SU`/`SV`, `UFS`/`VFS` and 16 other
   pairs, the converter's `phy_wind_flds`) are written one variable at a
   time.
4. **Grid geometry on each rank.** `geomh_latrx`/`geomh_lonrx` (geographic
   coordinates of local points), `geomh_lonF`/`geomh_latF` (rotated
   cell-face coordinates of the whole panel), the local `ezscint` grid
   `Grd_local_gid`, and the physics bus variables `DXDY` (cell area) and
   `GRDMASK` (overlap weight), which FST output writes as `DX` and `GMSK`.
   So corners, areas, overlap weights and wind-rotation coefficients can
   all be computed or read in the model.
5. **Precision.** The CanAM6 YY100 configurations set `Out3_nbitg = 32`;
   FST records are lossless float32 (`datyp` 133), not 12-bit packed. A
   `BOTH`-mode run can therefore compare netCDF with FST exactly.
6. **Run segments.** A model job is split into segments of
   `model_internal_chunk_size`, which is a whole number of months in every
   configuration (`P…MS`), and GEM is restarted for each one. GEM writes
   step-0 output only at a cold start (`gem_run.F90`). So a monthly file
   never spans a restart; only short test runs end mid-month.
7. **Multi-plane physics fields.** A 2-D physics field with `fmul > 1`
   (surface tiles, PFTs, soil layers) is written as `fmul` planes indexed by
   `ip1`. The converter decides the meaning from the count: 20 → soil
   depths, 9 → PFTs (`regrid_canamg_mod.F90`).
8. **Accumulated fields.** For `accum`/`average` output sets the interval is
   from `Outp_lasstep(kk, stepno)` to `lctl_step`; `average` fields are
   divided by its length before writing.
9. **End of run.** `stop_world_view` calls CanAM's `phy_terminate`
   (`CanAM/gem/interface/api/`), so files can be closed without a change to
   GEM code.
10. **CanAM namelists.** In the stand-alone CanAM, `comopen10.F90` reads
    the groups from the file `canam_settings`. Under GEM, the run scripts
    append the `canam_settings` template to GEM's namelist file
    (`gem_prep_agcm_settings.sh`), and CanAM reads its groups from that
    file (`model_settings.nml`, GEM's `Path_nml_S`) through `phy_nml`.
    Note: each GEM rank runs in its own tile directory (`YIN/000-000`, ...),
    so a file in the working directory is not found by a relative name.
11. **Physics output window.** `itf_phy_output` passes
    `[1 + Grd_bsc_ext1, G_ni - Grd_bsc_ext1]` (and the same in y) to
    `out_href`. The converter regrids dynamics and physics fields with one
    grid, so the two must have the same size on Yin-Yang grids
    (`Grd_bsc_ext1 = 0`). To be confirmed in the first run (open point 1
    below). **Result (step 3e): they differ.** `gem_grid_param` always sets
    `Grd_bsc_ext1 = 2` (points added to de-stagger u and v for the
    physics). With the production output grid (`grid=1,model`, the whole
    panel), dynamics output covers `1..G_ni` x `1..G_nj` (307 x 119 for
    CanAM6-0-MR) and physics output `3..G_ni-2` x `3..G_nj-2` (303 x 115).
    The inline output therefore uses the physics window for every file
    (step 3e).

#### Design

- **Hook at `out_fstecr`, not `out_stkecr`.** In `out_fstecr` the data are
  still on the rank's own subdomain, so:
  - winds can be rotated locally, with both components present and no
    communication;
  - Phase 4's time operations, which keep local buffers, feed the same
    entry point;
  - in `BOTH` mode the FST path is left exactly as it is.

  The netCDF branch keeps its own stack of planes and metadata and does its
  own collection.
- **Activation.** The regular-output callers (`out_dyn`'s regular block and
  `itf_phy_output`) set a flag, `ncout_capture_L`, on entry and clear it on
  exit. Restarts and cascade output never set it, so they always write FST.
- **Switch and options**, read from a new CanAM group `&canam_ncout`, not
  from GEM's `&out`, so GEM's namelists are unchanged (D1). It is written in
  the `canam_settings` template, which the run scripts append to GEM's
  namelist file, and is read from that file (`Path_nml_S`, finding 10), as
  CanAM's other groups are:
  - `ncout_format` = `'FST'` (default), `'NC'` or `'BOTH'`;
  - `ncout_expname` (the run identifier for file names; default: the
    output label `Out3_etik_S`);
  - `ncout_dir` (default `<output directory>/netcdf`; an absolute path, in
    which `$NAME` and `${NAME}` are replaced from the model's environment,
    a backslash before the `$` being dropped, so the IMSI-style
    `\${RUNID_ROOT}/ncout` works; an unset variable stops the run);
  - `ncout_deflate_level` (default 1) and `ncout_quantize_nsd` (default 0,
    off).
- **Collection and owners.** The netCDF stack is gathered with
  `RPN_COMM_shuf_ezcoll` on the same I/O set, and Yang planes go to their
  Yin peers as today. Each Yin I/O rank then sends each plane to the owner
  of its file (a point-to-point message among the Yin I/O ranks, like the
  existing Yang-to-Yin step) unless it is the owner.
  - The owner is a fixed function of the file's key (variable, level type,
    frequency, operation) modulo the number of Yin I/O ranks. Every rank
    computes it alone, so no registry has to be exchanged (D2).
  - Weighting by file size, if needed, is Phase 7.
  - Alternative, if forwarding proves costly: order the stack so that each
    plane lands on its owner directly (plane `k` goes to I/O rank
    `mod(k-1, npes) + 1`), padding with empty slots.
- **Plane metadata** sent with each plane: variable name, level type
  (`M`, `T`, `P`, screen level, tile, soil), level index and value, number
  of levels, model-level index (for `ap` and `b`), time step, start of the
  accumulation interval, and operation. An owner creates a file when its
  first plane arrives.
- **Wind rotation.** At start-up each rank computes 2x2 coefficients for
  its points with `gdlluvfuv` on `Grd_local_gid`, using unit vectors as the
  Phase 2 weight generator does.
  - In the netCDF branch the first component of a pair is held until its
    partner arrives; both are then rotated to east/north and stacked. The
    pairs are `UU`/`VV` and the converter's 18 physics pairs.
  - If one component of a pair is output without the other, the model
    stops with a clear message (netCDF modes only).
  - Wind speed `UV` needs no rotation.
- **Static grid fields.** At the first netCDF output, the ranks gather the
  following, and every Yin I/O rank receives the complete set. The fields
  are written into every file:
  - `lon` and `lat`, and `lon_vertices` and `lat_vertices` (4 corners at
    the midpoints of neighbouring rotated coordinates, as GEM's u and v
    points are). All are computed in double precision from GEM's own
    definition of the panel grid: the global rotated coordinates `G_xg_8`
    and `G_yg_8`, and the rotation `Grd_rot_8`. They therefore depend only
    on the global index, not on the MPI layout. (A first version used
    `geomh_latrx`/`geomh_lonrx` and `gdllfxy`, which are single precision:
    up to 2.7e-4 degrees off near the poles, and different in the last bit
    between MPI layouts.)
  - `cell_area`, with the formula the physics uses for `DXDY` (FST `DX`);
  - `yy_weight` (`geomh_mask_8`, the physics' `GRDMASK`, FST `GMSK`).

  Each quantity travels through the real32 collection as two planes, `hi`
  and `lo = x - hi`, which the writers add back up, so the files carry
  double precision values.
- **Vertical axes.**
  - Model levels: `alevel` (thermodynamic) or `alevhalf` (momentum), with
    `ap` and `b` from the vertical-grid descriptor, as the converter does.
  - Pressure levels: `plev`.
  - The screen-level diagnostic (level `G_nk+1`): a separate 2-D variable,
    file token `<VAR>_dlev`, with its height as an attribute.
  - Multi-plane physics fields: `sdepth` (20 planes, the converter's
    depths), `vegtype` with labels (9 planes, the converter's PFT names),
    otherwise an index axis `level`.
- **Time.**
  - `time` is in days since the run start, `noleap` calendar.
  - Instantaneous fields: no bounds, `cell_methods = "time: point"`.
  - `average` fields: bounds `[lasstep, step]`, `time: mean`.
  - `accum` fields: the same bounds, `time: sum` (the meaning of each
    accumulator to be confirmed with the physics developers).
  - Hand-coded accumulators (`1H*`, `3H*`, …) stay `time: point` until
    Phase 7.
- **Monthly files.**
  - An instantaneous record at time `t` belongs to the month containing
    `t - dt/2`, so the 00Z record on the 1st closes the previous month,
    as XIOS does. The exception is step 0 of a cold start, which belongs to
    its own month.
  - A record with an interval belongs to the month of its midpoint.
  - The owner closes a file when a record of a later month arrives, and at
    the end of the run (`phy_terminate`).
  - The file name uses the first and last day of data (D6), so a partial
    month is visible in the name.
- **Writing by level.** Owners receive one level at a time, possibly from
  several flushes, so the writer writes single planes into
  `(..., k, record)`. The record is chosen by time: the same time as the
  last record, or a new one. The owner counts planes per record and warns
  if a record is incomplete when the next one starts.
- **Output only in netCDF (`'NC'`).** The regular-output FST writes are
  skipped:
  - `out_fstecr` returns after the netCDF branch;
  - `out_open_file`, `out_href` and `out_vref_itf` skip their FST work
    while `out_ncout_skip_fst()` is true (regular output being captured in
    `'NC'` mode); `out_cfile` then has no file to close.

  Restarts are unaffected. Phase 3 is validated in `'BOTH'` mode.

**Requirement: GEM stays usable without CanAM.** GEM must build and run
unchanged outside CanAM, as standalone GEM with `rpnphy` or with no physics,
with no dependency on CanAM or netCDF. The design meets it this way:

- **Hooks call one gemdyn module only.** The hooks in vendored GEM files
  (`out_fstecr`, `out_dyn`, `itf_phy_output`, `out_open_file`, `out_href`,
  `out_vref_mod`, `stop_world_view`) call only the gemdyn module
  `out_ncout` (`gemdyn/src/base/out_ncout.F90`). They contain no `#ifdef`.
- **The guard is in `out_ncout.F90` only.** Its CanAM-dependent code is
  compiled only when the preprocessor flag `HAVE_CANAM_NCOUT` is defined.
  - With the flag, it is the real adapter: it uses `canam_ncout_model_mod`,
    and through it netCDF.
  - Without the flag, it is a stub with no `use` of any module and no
    reference to CanAM or netCDF. `out_ncout_active()` and
    `out_ncout_skip_fst()` return `.false.`, and every other entry point
    does nothing. Every hook is then inert: the `out_fstecr` branch is not
    taken, and the early returns in `'NC'` mode never fire.
- **The flag is set only in the CanAM case.** GEM's `src/CMakeLists.txt`
  defines `HAVE_CANAM_NCOUT` for `gemdyn` (PRIVATE) only in the branch that
  detects the CanAM build, where it sets `phy_LIBRARIES` to `cccmaphy`, and
  only if the `canam_ncout` target exists. A cache option `GEM_CANAM_NCOUT`
  (default `ON`) turns it off there too, which gives the stub build for
  testing. The flag is set on no other target.
- **Linking goes through `cccmaphy`.** `canam_ncout` and netCDF-Fortran
  reach gemdyn only through `cccmaphy`'s link line
  (`target_link_libraries(cccmaphy PUBLIC canam_ncout)` in
  `CanAM/CMakeLists.txt`). GEM's own targets name neither.

Verification (step 3d): see "Model hooks and adapter (step 3d)" below.

**Code changes.** Hooks in vendored GEM code, each marked `!CanAM-ncout`,
with no `#ifdef`:

- `out_fstecr`: the branch (`out_ncout_fstecr`, then return in `'NC'` mode);
- `out_dyn` (regular output only) and `itf_phy_output`:
  `out_ncout_begin`, `out_ncout_set` for each output set (interval and
  operation) and `out_ncout_end`;
- `out_open_file`, `out_href` and `out_vref_mod`: no FST file and no
  descriptors in `'NC'` mode. `out_cfile` needs no change: it does nothing
  when no file was opened;
- `stop_world_view`: `out_ncout_terminate` closes the files. It is called
  there rather than from `phy_terminate`, which runs only when there is
  physics;
- the CMake files, as described above.

New code:

- `gemdyn/src/base/out_ncout.F90` (module `out_ncout`): the GEM-side
  adapter. It is CanAM code placed in gemdyn because it needs gemdyn's
  modules: level classes, units, wind pairs and rotation, the plane stack,
  and collection on the output ranks;
- `CanAM/gem/interface/io/canam_ncout_model_mod.F90`: options
  (`&canam_ncout`), the field registry, owners, forwarding of planes to
  owners, static grid fields and the file table. It has no gemdyn
  dependency.

Library additions (`canam_ncout`, step 3b), **done 2026-12-03**:

- `ncout_grid_set_vertices`, `ncout_grid_set_cell_area` and
  `ncout_grid_set_overlap_weight` (inputs in GEM 'U'-grid layout). Files
  then carry:
  - `lon_vertices`/`lat_vertices(nv=4, x, y, panel)`, named by the
    `bounds` attribute of `lon` and `lat`;
  - `cell_area`, named by `cell_measures`;
  - `yy_weight`, named by `ancillary_variables`, with the global-mean
    formula in its `comment`.

  Lat-lon grids take `cell_area` too (for Phase 5).
- `ncout_write_plane(file, time, level, plane, time_bounds, new_record)`:
  - writes one level into the record chosen by time;
  - levels may come in any order;
  - an earlier time, a level written twice, or time bounds that differ
    within a record stop the program;
  - `ncout_record_is_complete` reports whether the last record has all its
    levels, and `file%nincomplete` counts records closed with levels
    missing.
- Variable options:
  - `height`, a scalar `height` coordinate for fields on the screen level;
  - extra text attributes (`att_names`, `att_values`).
- Utilities:
  - the `_dlev` file-name token;
  - `NCOUT_FREQ_FIXED` (`fx`);
  - `ncout_noleap_date`;
  - `ncout_file_month`, which implements the monthly-file rule above.
- Tests:
  - 134 unit-test checks, 48 of them new;
  - a second program, `test_ncout_abort`, with 10 cases that must stop with
    a given message (CTest `PASS_REGULAR_EXPRESSION`).

  All tests pass in the three Phase 2 configurations: debug with full run-time
  checks and no warnings; Release with OpenMP on 4 threads; AddressSanitizer
  and UndefinedBehaviorSanitizer with no errors or leaks.
- The sources parse as Fortran 2008 (`fparser`). The CCCma linter reports
  no errors, only the `single_var` style warning, as for the Phase 2 code.
- `cfchecks` (CF 1.8, standard-name table 95) reports no errors on the
  test files. The remaining warnings are for test variables without a
  `long_name` and for the `panel` flag variable, which has no units.

Local build and test run (step 3c), **done 2026-12-03**:

- GEM + CanAM (`maingemdm`) now builds with gfortran 13.3 and Open MPI 4.1
  outside ECCC, from the sources in `gem/RPN_GEM` (RPN-SI libraries
  included). Tools and instructions: `CanAM/gem/ncout/devtools/gfortran_dcmip/`
  (README there). They are development tools only and can be dropped before
  merging.
- `build_gem_gfortran.sh` copies the CanAM working tree to a work directory,
  applies two patches to the copy only, and builds incrementally. GEM's CMake
  modules need CMake 3.29 or newer.
- CanAM needed these changes to compile with gfortran (in
  `gfortran_portability.patch`; Intel builds are unaffected):
  - the Intel-only `-nostand` option for CLASSIC, given to every compiler;
  - `namelist` statements after executable statements in `agcm_types.F90`;
  - a `merge` with mixed real kinds in PAM's `gtpcnv.F90`;
  - `/*` and `*/` inside Fortran comments in `plumeheight.F90`, which
    gfortran's preprocessor removes as C comments with the code between;
  - the `##` and `#` macro operators in `array_operations.inc` and
    `phyvars_macros.inc`, which gfortran's traditional-mode preprocessor lacks.
    A CMake compiler launcher runs ISO cpp on the five files that use them,
    and `phyvars_macros.inc` gets an ISO-cpp branch for the physics-bus
    descriptors.

  The first four are small portability fixes that could go upstream.
- `run_dcmip_yy.sh` runs GEM's DCMIP-2016 case 163: Yin-Yang at 1 degree,
  40 levels, dynamics only, no input files. Six hours take one minute on 4
  ranks. CanAM normally reads its namelists unconditionally;
  `no_physics_without_physics_cfgs.patch` lets it run without physics when
  `&physics_cfgs` is absent.
- The run writes model-level and pressure-level files through
  `out_fstecr`, with winds (`UU`, `VV`) and a static field (`ME`), on
  283 x 190 Yin-Yang records as in production. So for dynamics output the
  Phase 3 hooks can be run and checked against FST here before an HPC run.
  Physics output still needs the HPC run (CanAM physics needs its input
  files); here its code is compile-checked only.

#### Model hooks and adapter (step 3d)

**Status: done 2026-12-03 for dynamics output, checked locally with GEM's
DCMIP-2016 case 163.** Physics output and a production run are still to be
checked at ECCC (see "Still to check" below).

What was built: the hooks and the CMake guard described under "Code changes"
and "Requirement: GEM stays usable without CanAM"; the adapter `out_ncout`;
and `canam_ncout_model_mod`. Points found while building it:

- **Flush calls.** GEM's `out_cfile` and `out_href` call `out_fstecr` with
  `F_empty_stk_L = .true.` to flush the stack, passing placeholders for the
  other arguments. So `out_ncout_fstecr` is a thin entry with assumed-size
  arguments: it flushes, or hands over to `capture_planes`, which sizes its
  arrays. An earlier version sized automatic arrays from the placeholder
  level count and crashed at random on some ranks.
- **Time step.** The time axis uses GEM's output time step `Out_deet` (the
  FST `deet`), not `Step_dt`. They differ in the DCMIP small-planet cases,
  where `Step_dt` is scaled down.
- **Options file.** `&canam_ncout` is read from GEM's namelist file
  (`Path_nml_S`), because each rank runs in its own tile directory
  (finding 10). All ranks must agree on `ncout_format`; this is checked
  across all ranks at start-up.
- **2-D fields in model-level output.** `out_gmm` writes 2-D fields
  (`IRT`, `ART`, ...) with one level of value 0 and kind `Level_kind_ip1`.
  A single plane at level 0 is therefore classed as 2-D.
- **Grid in double precision**, layout-independent (see "Static grid fields"
  above).

Differences from the design text above, all deliberate:

- File names get a level token where one variable exists on two kinds of
  level: `_mom` for `GZ` and `PX` on momentum levels (they also exist on
  thermodynamic levels), `_sfc` for surface fields.
- Output intervals that are not whole hours, days, months or years get a
  step token, e.g. `4ts` (XIOS style). Monthly sets are recognised from
  their list of steps.
- Values are in SI units where GEM's FST output is not: m s-1 (FST knots),
  Pa (FST hPa), K (FST °C), m (`ME`). The adapter inverts GEM's own FST
  conversion with GEM's constants (`knams_8` = 0.514791, `tcdk_8` = 273.15,
  `grav_8`), so the netCDF holds the model's values. The FST-to-netCDF
  converter (`regrid_canamg_mod.F90`) uses 0.514444, 273.16 and 9.8, so its
  files differ from the model's values by 0.067 % (winds), 0.01 K and
  0.06 % (geopotential). See open point 5.
- `plev` keeps GEM's exact pressure levels (e.g. 10851.1 Pa). FST labels
  them in whole hPa through `ip1` (109 hPa).
- `alevel` has no `standard_name`: GEM's hybrid log-pressure coordinate has
  none in CF. Its formula is in the `formula` attribute, with `ap` and `b`.
- The files are closed from `stop_world_view` (`out_ncout_terminate`), not
  from `phy_terminate`, which runs only with physics.

**netCDF output against FST (`BOTH` mode).** DCMIP 163, 6 hours, output
every 2 hours: 16 files (12 on model or pressure levels, 4 two-dimensional),
4 output times, 1933 records. Run in two MPI layouts: 1 x 2 tiles per panel
(one writer) and 2 x 2 tiles per panel (two writers, so planes are forwarded
to the owners of their files). The FST files were read with `fst_dump`
(`devtools/gfortran_dcmip`), and the comparison was done by script.

- Every netCDF record has exactly one matching FST record (name, time step,
  level).
- Fields other than winds and `P0`: bit-identical to FST, in both layouts.
  `P0`: equal to FST × 100 within 5e-8 relative (float rounding of the unit
  conversion).
- Winds: `UU` and `VV` (east, north) agree with librmn's rotation of the FST
  pair (`gdlluvfuv`) within 9e-7 of the largest wind speed, and with an exact
  double-precision rotation from the grid geometry within 8e-7, also near
  the poles. `UV` agrees within 7e-8.
- Grid:
  - the sum of `cell_area × yy_weight` is 4πR² for R = 53093.49 m, the DCMIP
    small planet (Earth / 120), so the overlap weights cover the sphere once;
  - every cell centre is inside its four vertices, and every cell is
    counter-clockwise;
  - the Yin panel is exactly regular;
  - Yang equals the Yin-Yang transform of Yin within 1.5e-6 degrees. That
    residual is GEM's own: its Yang rotation is built from single-precision
    angles, and the dynamics uses the same rotation.
  - The grid is identical in the two layouts. The model fields are not,
    because GEM's results depend on the layout (e.g. `P0` by 0.016 Pa).
- Time axis 0, 1/12, 1/6 and 1/4 days, `noleap`; `fx` file for `ME`.
- `cfchecks` (CF 1.8): no errors in any file, and one warning per file
  (the `panel` flag variable has no units, as in step 3b).
- `NC` mode, both layouts: the netCDF files are identical to those of the
  `BOTH` run, the regular `dm`/`dp` FST files are not written, and every
  other file is still written.

**Standalone-GEM compatibility (requirement above).**

1. *The stub builds and links.* With the flag undefined (`-DGEM_CANAM_NCOUT=OFF`
   in the CanAM build), GEM builds and links `maingemdm`.
   - `HAVE_CANAM_NCOUT` appears in no `flags.make`; in the normal CanAM build,
     only in gemdyn's.
   - The stub `out_ncout.o` has 7 symbols and no undefined ones.
   - No gemdyn object of the stub build references `canam_ncout` or `nf90_`.
   - The stub part of `out_ncout.F90` also compiles alone with plain
     gfortran (`-std=f2018`), with no include paths.
2. *FST output is unchanged by the hooks.* DCMIP 163 FST output of a binary
   built without the hooks, compared with:
   - the hooked binary with no `&canam_ncout`;
   - the hooked binary with `ncout_format = 'FST'`;
   - the stub binary with `ncout_format = 'BOTH'` (it writes no netCDF).

   Each was run in both layouts (4 files and 1941 records; 8 files and 1949
   records). With `fst_bitcmp`, every record's metadata and decoded values
   are identical in all six comparisons. `fstcomp` also reports no
   differences.

   A few files differ in some bytes outside the records. A second run of the
   unmodified binary differs from the first in the same way. The cause is
   librmn: `add_dir_page` (`xdf98.c`) zeroes only half of each new directory
   page, because it counts the page length in 32-bit words where the page is
   in 64-bit units. The other half keeps whatever was on the heap, which shows
   up in the unused directory slots and in the header checksum. So FST output
   has to be compared record by record, not with `cmp`. The bug could be
   reported to ECCC (RPN-SI).
3. *Upstream GEM with rpnphy.* GEM 5.2.9-u3 from github.com/ECCC-ASTD-MRD/gem
   (the version CanAM vendors, with rpnphy 6.2.5-u3) was built twice with
   gfortran: unchanged, and with the seven hooks and `out_ncout.F90` added.
   The upstream `src/CMakeLists.txt` has no CanAM branch, so the flag is not
   defined, and no `flags.make` of either build contains it.
   - Both build and link `maingemdm` with rpnphy. In the hooked build,
     `out_ncout.o` is the stub (7 symbols, none undefined), and no gemdyn
     object references `canam_ncout` or `nf90_`.
   - DCMIP 163 with both binaries (rpnphy linked, run without physics as
     the case is set up). The hooked binary was run with no `&canam_ncout`
     and with `ncout_format = 'BOTH'`, in the 1 x 2 layout, and with no
     `&canam_ncout` in the 2 x 2 layout. All three are identical to the
     unchanged binary with `fst_bitcmp` (1941 and 1949 records) and
     `fstcomp`, and write no netCDF. In 1 x 2 the files are byte-identical.
     In 2 x 2, two files differ in bytes outside the records only (the
     librmn directory page above).
   - A run with rpnphy physics cannot be done here: every upstream physics
     configuration needs GEM's input database (`gem_dbase`, from
     `collaboration.cmc.ec.gc.ca`), and this container's network does not
     reach that host. **ECCC check:** run a standard physics configuration
     (e.g. `GEM_cfgs_GY_FISL_H`) with and without the hooks and compare with
     `fstcomp` or `fst_bitcmp`. That run exercises the physics-output hooks
     (`itf_phy_output`), which the DCMIP case does not.

**Still to check at ECCC.**

- Physics output (`itf_phy_output`): multi-plane fields, `accum` and
  `average` sets (bounds and `cell_methods`), monthly files across a month
  boundary, and the physics output window (open point 1). Here these parts
  are compiled only.
- The rpnphy physics run above.
- The one-month AMIP validation (next section), with the Intel build.

#### Step 3e: first `NC`-only run on HPC

**Purpose.** A first run of the inline output as it will be used: the Intel
build, CanAM6-0-MR at production resolution and layout, CanAM physics, and
`ncout_format = 'NC'`, for one month. It checks what the container could
not:
- compiling the new code with ifx, and linking `maingemdm` with netCDF
  (since step 3d it does, through the adapter);
- the netCDF libraries at run time;
- every output set of the production configuration
  (`output_settings_level0`), including physics output (`itf_phy_output`),
  the `accum` sets (written as `_sum` files with time bounds) and
  multi-plane physics fields;
- whole-month files, the step-0 record and the month boundary;
- the cost, against the usual model time.

It does not compare with FST; that is the `BOTH`-mode validation below.

**Restarts in `NC` mode.** In CanAM the dynamics restart is not a GEM
restart file: `post_canam_imsi.sh` calls `gem_bundle_restart.sh`, which
builds `GEMDYN_RESTART.fst` from the regular-output `dm` files of the final
step (`laststep_<nsteps>`, `gemdyn_rstrt_inp_prefix_list=dm`). Without
them the script prints `Retiling 0 dm files` and stops (it runs under
`set -e`). So in `NC` mode the adapter still writes the FST files of the
dynamics output (`dm`, `dp`) of the run's last step (open point 6, option
(a)). The last step is the one at which `gem_muststop` ends the time loop
and which can be known in advance:
- `Step_total` (the end of the forecast);
- a step of `Fcst_rstrt_S`, which is how CanAM ends each chunk
  (`canesm6_run.sh` sets it to the chunk length and leaves `Fcst_end_S` at
  365 days).
A stop on wall-clock time cannot be foreseen; GEM then restarts from its
own restart files. The physics restart (`rs` files, `itf_phy_outrst`) is
written outside the capture and is not affected. Physics output stays
netCDF only.

The model job therefore ends normally. Post-processing still expects
FST output for every step (`rebuild_agcm_tiles`, conversion), so in
`NC` mode it fails or has nothing to do; it is switched over in Phase 6.
The netCDF files are complete by the time the model job ends: they are
closed in `stop_world_view`, before the executable exits.

Tested here (DCMIP, gfortran), against `BOTH` runs of the same binary:
- 12-step runs (1 x 2 and 2 x 2): the `NC` run writes FST only at step 12;
- a run ended by `Fcst_rstrt_S = 8p` (`Fcst_end_S` = 24 steps), which
  writes GEM's restart at step 8: FST only at step 8.
In all three, each FST file holds exactly the `BOTH` file's records of
that step plus its grid descriptor (`voir` keys), and `fstcomp` finds no
difference. The netCDF files are identical to the `BOTH` run's, and
`check_ncout_files.py` passes. `BOTH` output is unchanged: its FST is
bit-identical to the FST-only baseline (`fst_bitcmp`).

**First attempt: one netCDF grid for dynamics and physics.** The first
`NC` run stopped at its first dynamics output with `canam_ncout FATAL:
out_ncout: output window 1 307 1 119 differs from the netCDF grid 3 305 3
117`. The physics output (`itf_phy_output`) leaves out `Grd_bsc_ext1` = 2
points on each side of the panel; the dynamics output, on the production
`grid=1,model`, does not (finding 11, open point 1). The DCMIP case did not
show it: it has no physics and writes the `core` grid, which lies inside
the physics domain.

The adapter now takes, for every output, the part of its output grid inside
the physics domain, `[1 + Grd_bsc_ext1, G_ni - Grd_bsc_ext1]` x
`[1 + Grd_bsc_ext1, G_nj - Grd_bsc_ext1]` (`flush_stack`). Dynamics and
physics then give the same window (303 x 115 per panel for CanAM6-0-MR),
whichever comes first; output grids that really differ (e.g. a `core` grid
next to a `model` grid) still stop the run with a clear message. The points
left out are outside the panel's own part of the sphere (`yy_weight` 0; the
other panel covers them), so nothing is lost. FST output is unchanged.

Tested here (DCMIP with `grid=1,model`, `BOTH`, 1 x 2 and 2 x 2): the netCDF
grid is 305 x 117 per panel (`G_ni` x `G_nj` = 309 x 121); every record
equals the FST record without its 2 outer rows and columns (scalars
bit-identical, `P0` within 5e-8, winds within 9e-7); `NC` files are
identical to `BOTH`; `check_ncout_files.py` passes, with the same total
area as on the `core` grid. On the `core` grid the files are unchanged. A
`model` and a `core` grid in one run stop with `output window 14 296 14 108
gives a netCDF grid other than 3 307 3 119`.

**Steps.**

1. Set up the run from the experiment `CanAM6-0-MR_cccma-amip-ncout`
   (`CONFIG/imsi-config/experiments/cccma/`). It inherits
   `CanAM6-0-MR_cmip7-amip`, runs January 1979 and sets the `canam_ncout`
   group:

   ```yaml
   canam_ncout:
     ncout_format: "'NC'"
     ncout_expname: "'{{runid}}'"
     ncout_dir: '''\${RUNID_ROOT}/ncout'''
   ```

   The model expands `${RUNID_ROOT}` from the environment that
   `config/shell_parameters` exports (the backslash is IMSI's usual escape
   and is dropped), so the files go to
   `<storage_dir>/canesm_runs/<runid>/ncout`: on the large file system and
   outside the run's work directory (nothing saves `<output
   directory>/netcdf`, the default, yet). The model creates the directory;
   an existing one should hold no `*_yy.nc` files of an earlier attempt,
   which `check_ncout_files.py` would report as overlaps. Files are
   netCDF-4, deflate level 1; allow at least the size of a month of the
   run's FST output. One-month chunks come from the option
   `sequencing_config/CanAM6-1month` (`model_chunk_size`,
   `model_internal_chunk_size` and `postproc_chunk_size` all `P1MS`; see
   Phase 2), applied after setup. Use a new runid for each attempt (the
   first, `jf-ncout-03`, was set up by hand):

   ```bash
   imsi setup --repo=https://github.com/JeremyFyke/canesm.git --ver=feature/inline-netcdf-output --exp=CanAM6-0-MR_cccma-amip-ncout --model=CanAM6-0-MR_p1 --runid=jf-ncout-04
   ```

   ```bash
   cd jf-ncout-04
   ```

   ```bash
   imsi -f override -o sequencing_config/CanAM6-1month
   ```

   ```bash
   imsi -f config
   ```

   Then check the result:

   ```bash
   grep -rA4 '&canam_ncout' config/
   ```

   ```bash
   grep -E '_chunk_size|end_time' imsi_configuration_jf-ncout-04.yaml
   ```

   The group should read `ncout_format = 'NC'`, `ncout_expname =
   'jf-ncout-04'` and `ncout_dir = '\${RUNID_ROOT}/ncout'` (or the same
   without the backslash); the three chunk sizes `P1MS`, `end_time`
   1979-01-31. A `{{runid}}` left unrendered would only change the file
   names; an unset variable stops the model with `environment variable
   RUNID_ROOT ... is not set or empty`.
2. `imsi build`. In `.compile-canam_<pid>.log`, check for compiler errors
   or warnings in `out_ncout.F90`, `canam_ncout_model_mod.F90` and the
   `canam_ncout` library (`canam_ncout: netCDF-Fortran from ...` should be
   printed). Then check that the model finds its libraries in the run's
   environment. `maingemdm` links the shared netCDF-Fortran of the
   `hdf5-netcdf4` package that `config/computational_environment` loads,
   with no RPATH, so in a shell without it `ldd` reports
   `libnetcdff.so.7 => not found`. In a fresh shell:

   ```bash
   source config/computational_environment
   ```

   ```bash
   ldd bin/maingemdm | grep -iE 'netcdf|hdf5|not found'
   ```

   Every library should resolve to an `/fs/ssm/...` path. (Checked on U3:
   it does.) If the model job still stops at start-up with `error while
   loading shared libraries`, its environment lacks the package; the fix
   would be to link netCDF-Fortran by full path, so that the binary carries
   an RPATH.
3. `imsi save-restarts` and `imsi submit`.
4. In the model job's `rank.0.oe` (or its listing):

   ```bash
   grep -a 'canam_ncout' rank.0.oe | sort | uniq -c
   ```

   Expected:
   - `canam_ncout: ncout_format = NC`;
   - `netCDF output in <storage_dir>/canesm_runs/<runid>/ncout, run
     identifier <runid>` (the expanded directory, `<ncout_dir>` below);
   - `time axis in days since 1979-01-01 00:00:00, noleap calendar`;
   - `<n> writer(s) on the Yin panel`;
   - `regular FST output is off (restarts stay FST)`;
   - once, at the last step: `last step of the run: its dynamics output is
     also written to FST (CanAM dynamics restart)`;
   - `capturing REGDYN output of step ...` and `capturing REGPHY output of
     step ...` at the output steps;
   - at the end, `end of run, <n> netCDF output field(s) registered`.

   Any `canam_ncout FATAL:` line stops the run; its message names the
   cause. Also look for `canam_ncout: WARNING` (incomplete records) and
   `is written twice at one time` (the same field in two output sets).
   Compare the model's wall time with a recent FST run of the same
   configuration.
5. Check the files, on a PPP node, with a Python that has numpy and
   netCDF4:

   ```bash
   python3 ${CANESM_SRC_ROOT}/CanAM/gem/utils/check_ncout_files.py <ncout_dir> > check_ncout.txt; echo $?
   ```

   The script (no FST, no `rpnpy`) checks every `*_yy.nc` file:
   - names (D6) against the global attributes;
   - one data variable with the expected dimensions and `cell_methods`;
   - the noleap time axis: increasing, spaced at the frequency of the
     name, `time_bnds` exactly for non-`inst` fields, not reversed or
     overlapping;
   - every record in the file's month (the model's rule), and the name's
     dates equal to the first and last day of data;
   - no NaN, infinity or fill value;
   - consecutive files of a series continue without a gap;
   - one grid in all files, and `sum(cell_area * yy_weight)` equal to
     4 pi R^2 with R = 6371220 m.

   It prints one line per file (records x levels, first and last time,
   minimum, maximum, area-weighted mean, units) and exits with 1 if any
   check fails. Expected for January 1979, from `output_settings_level0`:
   - names `<runid>_<freq>_19790101_19790131_<VAR>[_plev]_<op>_yy.nc`;
   - `fx` files, one record at 1 January 00:00, for the step-0 sets (`ME`,
     `LA`, `LO`, `DX`, `GMSK`, ...);
   - `6h` and `1d` instantaneous files (step sets 7 and 3) from 1 January
     00:00 to 1 February 00:00 (125 and 32 records; the record at
     1 February 00:00 belongs to January);
   - `_sum` files for the `accum` sets, at the frequencies that
     `israd_hr` and `isbeg_hr` take in the run, and `1m` for `PWM` and
     `VMXX`; their bounds run from the previous output, the last one to
     1 February 00:00. A step-0 record has zero-length bounds.
   A warning `time bounds overlap` on a `_sum` file means a running total
   rather than a sum since the last output (open point 2). Check that the
   ranges are physical (e.g. `TT` in K, `P0` in Pa, `GZ` in m, physics
   fields in their FST units).

   Also look at `ncdump -h` of a few files (dynamics on model and pressure
   levels, a physics instantaneous field and a `_sum` field), and check that
   `output/cfg_0000/laststep_*` has the `rs` files and the `dm` and `dp`
   files of the last step only, and no `pm` or `pp` files. The model job
   should then bundle the restart normally (`Retiling <n> dm files`) and
   end without error; post-processing jobs that need FST output for every
   step are expected to fail.
6. Report back:
   - the `grep` of step 4;
   - the summary line of `check_ncout_files.py` and its `FAIL`/`WARN`
     lines;
   - the model's wall time;
   - the number and total size of the netCDF files (`du -sh`, `ls | wc -l`);
   - the end of the model job's listing.

Tested here (gfortran, DCMIP):
- the template group, unchanged (`'FST'`), gives FST files identical to a
  run without it (`fst_bitcmp`) and no netCDF directory;
- `'NC'` with a nested absolute `ncout_dir` that did not exist creates it
  and writes the same 16 files as the default directory, identical apart
  from `title` and `expname`;
- `ncout_dir` values `${NCOUT_ROOT}/\$NCOUT_SUB/nc` and
  `\${RUNID_ROOT}/ncout` write to the expanded directory; with the variable
  unset the model stops with `environment variable NCOUT_ROOT (in ...) is
  not set or empty`;
- `check_ncout_files.py` passes on that output (`--radius 53093.5`, the
  DCMIP small planet). On synthetic files on the same grid it passes:
  - two-month `inst`, mean and running-sum series;
  - `6h` and `1m` sums with a zero-length step-0 record;
  - a series continued by a second chunk with another time origin.
  It fails each of these broken cases with a clear message:
  - a missing record, or a gap between files;
  - NaN and fill values;
  - wrong end date, frequency or calendar;
  - a record of the next month, or a `1m` record not at the start of a
    month;
  - missing or unexpected `time_bnds`;
  - wrong `cell_methods`, or two data variables;
  - a grid that differs;
  - a truncated file, or a bad name.

#### Validation on HPC and open points

**Validation (`BOTH` mode, one month of AMIP).**

- Non-wind fields, and the static fields against FST `LA`, `LO`, `DX` and
  `GMSK`: bit-identical to FST, as FST is lossless float32 here.
- Winds: equal to the FST winds rotated offline with `gdlluvfuv`, within
  1e-6 relative.
- File names, counts, time axes, bounds and `cell_methods` checked by
  script; CF check with `cfchecks`.
- The comparison reads FST with `rpnpy`, which is available at ECCC.

**Open points to settle during implementation:**

1. Confirm that dynamics and physics planes have the same size on
   Yin-Yang grids (finding 11), e.g. with `r.fstinfo` on existing output.
   **Settled by the first `NC` run: they differ by `Grd_bsc_ext1` = 2
   points on each side; the netCDF grid is the physics window (step 3e).**
2. The meaning of each `accum` field (sum or running total) for
   `cell_methods`.
3. Whether owners should call `nf90_sync` after each output step (safer if
   the model crashes, slower).
4. The cost of forwarding planes to owners at HR025 (Phase 7 check).
5. The FST-to-netCDF converter's unit constants (`regrid_canamg_mod.F90`:
   273.16 K, 0.514444 m s-1 per knot, g = 9.8) differ from GEM's (273.15,
   0.514791, 9.80616), which the inline output uses (step 3d). Its files are
   therefore off by 0.01 K, 0.067 % and 0.06 % from the model's values.
   Decide whether to switch the converter to GEM's constants; until then,
   comparisons between converter and inline files must allow for it.
6. Restarts in `NC` mode (step 3e). **Settled: option (a) is implemented**
   (see step 3e). CanAM's dynamics restart is built from the
   regular-output `dm` files of the final step, which `NC` mode would
   otherwise not write, so a multi-chunk `NC` run could not continue.
   Options:
   - (a) in `NC` mode, still write the FST files of the final step of the
     run (`out_ncout_skip_fst` false at the last step). Small, in the
     adapter, no script change; costs one output step of FST per chunk.
   - (b) write the dynamics restart separately: an output set or a
     restart write of only the fields the bundle needs. This needs a
     change to `gem_bundle_restart.sh` and agreement on the fields.
   (a) is the simple fix for Phase 3; (b) belongs with Phase 6.

### Phase 4 — Generic time operations (`outcfg.out` extension)

- Parser: `tmean`/`tmin`/`tmax`/`tsum` and `sample,<set>` in `set_var.F90`.
- Engine: per-stream local buffers, per-step sampling hooks in
  `itf_phy_step.F90` and `gem_run.F90`, finalisation at output times,
  masked averaging, CF time bounds and `cell_methods`.
- Verify against existing hand-coded accumulators (e.g. `FSRC tmean 3h`
  vs `3H27`), paying attention to radiation-step weighting.

### Phase 5 — Lat-lon files in post-processing (`canam_yy2ll`)

*Replaces "in-model regridding" (decision of 2026-12-03, section 7).*

- New Fortran program `canam_yy2ll` (in `CanAM/gem/ncout/` or
  `CanAM/gem/utils/`), linking only `canam_ncout` and netCDF. It reads one
  native file, checks that the weight file matches it, regrids every
  horizontal plane (level × time), and writes the lat-lon file (D6 name
  without `_yy`) with the same variable metadata, vertical axis, time axis
  and bounds, plus lat-lon bounds and cell area.
- Library addition: `regrid_apply` with missing values, renormalising over
  valid source points with a minimum-coverage threshold (D3).
- Built by the CanAM CMake build and copied to the run's `bin/` by
  `imsi-tmp-compile.sh`, next to `canam_fst2nc` (one more name in its list).
- A post-processing job runs it on each month's native files. Files are
  independent, so the job runs several programs side by side, each with
  `OMP_NUM_THREADS=1`.
- Weight files for the supported grid pairs (e.g. YY100 → 1°) are made with
  the Phase 2 tools and stored in the input-file database.
- Validate in `BOTH` mode, for the same run:
  - native netCDF → `canam_yy2ll`;
  - FST → `canam_fst2nc` (ESMF), the Phase 1 reference.

  Differences should come only from the regridding method (precomputed
  weights against ESMF, at round-off level, as in Phase 2) and from the
  missing-value treatment. Check field-wise max/RMS differences, global
  means and conservation.

### Phase 6 — Switch-over and sequencing changes

- Set `ncout_format = 'NC'` in the imsi configurations (`imsi-config/`,
  `CanAM/configs/*`).
- In the sequencing, replace the `tiled_gem` save and the
  `gem_rebuild_output` and `regrid_fst2nc` jobs with a save of the native
  files and the `canam_yy2ll` job.
- **Archive both** native (`_yy`) and lat-lon files: update the
  archive/dump suffix lists in `imsi-config/post-processing/*.yaml`.
- Point CanPROC / CanDIAG / `ncconv` input at the lat-lon files; adjust only
  where names or layout differ.
- The weight generator reads the grid and `GMSK` from FST output (Phase 2).
  Once FST output is off, new weight files need either one run with FST
  output (`BOTH` mode) per new grid, or a generator that reads the native
  netCDF files. Decide in this phase.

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
- Comparisons: per-variable max absolute and RMS differences (exact where
  FST is lossless, as in the CanAM6 YY100 configurations); global and area-
  weighted means (on native files, weighted by cell area and overlap
  weight); conservation of fluxes through regridding; CF compliance
  (`cfchecks`); and CanPROC/`ncconv` end-to-end runs on the lat-lon output.
- Unit tests for the standalone pieces (weight application with and without
  missing values, wind rotation, time-operation engine, `canam_yy2ll` on
  synthetic files) runnable without the full GEM stack.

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
- **Native-grid users**: global means and other integrals on native files
  must use the overlap weights, or they double-count the overlap. Mitigated
  by writing the weights into every file with an explanatory attribute
  (D3).
- **Missing-value regridding**: the coverage threshold and renormalisation
  change values near coastlines for land-only fields compared with today.
  Agree the threshold with CLASSIC users before Phase 6.
- **Storage**: archiving both native and lat-lon files roughly doubles the
  archived atmospheric output (a 1° native plane is about 0.75 of a 1°
  lat-lon plane).

## 7. Decisions and open questions

Decided (2026-12-03):

- Files are monthly (D2).
- File naming follows NEMO (D6).
- The Phase 1 baseline is done after the Phase 2 proof of concept.

Revised (2026-12-03), superseding "native Yin-Yang output behind a switch,
default off":

- The model writes **native Yin-Yang netCDF only**; it does no horizontal
  regridding (D3).
- Lat-lon files are made in **post-processing by a Fortran program**
  (`canam_yy2ll`) built on `canam_ncout`, with the Phase 2 weights (Phase 5).
- **Both** native and lat-lon files are archived (Phase 6).

Open:

1. Agreement with CanPROC / `ncconv` maintainers on reading the new file
   names (Phase 6).
2. Minimum valid-coverage threshold for regridding fields with missing
   values (D3, Phase 5).
3. How weight files for new grids are made once FST output is off
   (Phase 6).
