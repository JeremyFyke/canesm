## 2025 Work on CanESM5-3
- 2025-12-10
   - changed the nemo_chlorophyll file in develop_canesm (CanNEMO!236)
   - affects both ocean-only and coupled simulations
   - results in a bit-pattern change

- 2025-08-07
   - a host of changes to synchronize CanCPL code base with v6.0_release branch (!931)

- 2025-07-11
   - adjustment to the coupler to account for heat content of E-P-R, now applied over the ocean when sea ice is present.
   
- 2025-06-25:
   - patch bug in the agcm rtds that would cause classic rtds to fail to find nccrip
        (see CCCma_tools commit: https://gitlab.science.gc.ca/CanESM/CCCma_tools/-/commit/ef859271e949205c44fd6f79639bebd6d478543e)
   - integrate refactor of dust emissions scheme (!812) **BIT PATTERN CHANGING**

- 2025-06-17:
   - add CLASSIC rtds to CanESM5.3 (!860)
   - correct unrealistic PAR values in CanNOE (!876)
   - sync coupler changes from CanESM6 (!898)
   - make it so nemo xml files are routed through the config directory (!878)
   - alter the CLASSIC namelist to be easier manipulated by the ensemble tool (!887)

- 2025-06-16:
   - activate run-off spreading scheme for the southern latitudes to mimic icebergs (!857)
   - add support for imsi 0.6 (!890)

- 2025-06-12:
   - add custom fine and coarse dust vars to the cmorization for development runs (!884)
   - fix subyear chunking (!895)

- 2025-06-09:
   - re-activate runoff at depth (!863)
   - add debug lite compilation setting (!879)
   - fix runoff mass-conservation of the runoff in CanCPL (!864)

- 2025-05-25:
   - correct bug that was resulting in maestro listing files (!874)
   - add additional `MAESTRO_*_CLEANUP*` settings to make it so listing/temp dirs can be 
        cleaned according to different settings (!874)

- 2025-04-15:
   - correct SIC units in the coupler for AMIP runs (d21fd573)
   - fix problems in handling restarts with CTEM (2356e028)

- 2025-04-11: 
   - update settings to be more inline with v6.0 (!826)
   - improve stability in tracer transport (!828)
   - update pycmor to python3 (!803)

- 2025-04-10: change solar radiation remapping to conservative (116c4f2f)

- 2025-04-09: add model variant switch (069b31e8)

- 2025-04-08: 
    - manual cherry-picking of v6.0 release physics updates (181550b7)
    - Turn on AED convection scheme and new lltrans emissions sectors

- 2025-01-03: Ground temperature over the sea ice is now calculated within the sea ice module `SI3` during ESM and AMIP simulations.

- 2024-12-24: Ocean changes for v6.0-a3.4:
  - Internal Wave Mixing (IWM) and deactivate `ln_zdftmx` and `ln_zdflwm`
  - Quadratic bottom drag `ln_non_lin = true`
  - increase viscosity `rn_Uv` to 0.2
  - 3D viscosity scheme `nn_ahm_ijk_t = 30`, with `rn_ahm_ratio = 0.5`

- 2024-12-20: New river routing scheme (#390) that is implemented in the coupler and uses a higher resolution 0.5 degree grid.

- 2024-11-14: The ocean model got updated to NEMO4.2 which include the changes below:
              - New 1deg ocean grid, eORCA1, and new CPUs layouts that include the land processors elimination.
              - New sea ice model, SI3, which uses sea ice categories
              - Same CMOC & CanOE but adapted to the new code infrastructures. 
              - New parametrization. 

## RELEASE NOTES for CanESM5-2

### Overview and appropriate use
CanESM5-2 is an intermediate model version between CanESM5-1 and CanESM6-0. It largely comprises of new physical parameterizations in the atmosphere, CanAM, and an update to the land surface scheme, CLASSIC. CanESM5-2 has not participated in any major model intercomparisons, nor has it been thoroughly tuned or evaluated within CCCma. The CanESM development team view this model as a stepping stone to CanESM6-0 and as a basis for incremental physics development. For these reasons, we strongly recommend against using CanESM5-2 for any scientific applications.

### Changes by component:

   - CLASSIC land surface
   
      - The land component of CanESM has been updated from CLASS-CTEM to CLASSIC. 
      - CLASSIC is still based on CLASS and CTEM models but has evolved over a decade due mostly to its offline evaluation. 
      - Compared to CLASS-CTEM, which had only three soil layers of thicknesses 0.10, 0.25, and 3.75 m, CLASSIC includes 20 layers. 15 of these 20 layers are in the top 4 m permeable soil depth and the remaining 5 layers are in the bedrock from 4 to 62 m. This provides a high resolution in the top 4 m, and the thermal inertia from 58 m of bedrock, both of which are needed to model permafrost more realistically. 
      - CLASSIC also includes wildfires and simulates area burned and fire CO2 emissions.
   
   - CanAM 5.2
      - The radiative transfer has been updated to use 4-stream solvers for solar and thermal radiation.  The optics for gases use an improved correlated k-distribution model and optics for aerosols have been updated to improve mixing of multiple species and the refractive index for black carbon.
      - A new deep convection parameterization -  Adaptive Entrainment and Detrainment (AED) parameterization is included in the code base but is not used nor stable. The Zhang-McFarlane (ZM-scheme) parameterization is still the defefault in this version.
      - Vertical mixing in the atmospheric boundary layer has been updated from using a first-order closure to an approach based on equilibrated turbulence kinetic energy.
      - Bulk aerosols have been updated with improved non-transient dust emissions.
      - The Canadian Small Lakes Model improved its treatment of ice, snow fraction and fluxes over open water.
   
   - Ocean / CanNEMO:
      - The background vertical diffusivity in the NEMO ocean (namelist rn_avt0) was increased from 0.5E-5 m^2/s to 1.0E-5 m^2/s, to help improve the deep ocean cold bias, and to better reflect realistic values.
      - Turning off energy penetration below the mixed ocean layer (nn_etau=0) to reduce sea-ice bias over the Labrador Sea and increase Meridional Overturning Circulation (MOC).
   
   - Coupler:
   
      - New method in the coupler for remapping momentum flux (O_OTau*) at the North Pole and the non-solar sensitivity over ice (O_dQnsdT) for the entire globe. Both changes were mainly made to avoid numerical instability.
   
   - Technical infrastructure:
      - The netcdf conversion pipeline has been updated to support project specific conversions. Notably a user can specify ncconv_conv_project in canesm.cfg and that will cause the ncconv 
      configuration to extract the relevant "project specific conversion tables" from CanESM_source_link/CCCma_tools/data_conv/ncconv/projects and set them up for the conversion. This table structure 
      within the the ncconv subtree is a significant alteration from the previous version. Internal users are encouraged to consult the updated pycmor documentation - specifically : 
      https://goc-dx.science.gc.ca/~scrd104/documentation/pycmor/project_conversions.html


- 2024-07-04: NEMO rebuild and history save lists were collapsed into single lists formatted like
                "${freq}_${suffix}" to be consistent with other filelists.
                
- 2024-04-18: Runmodes were added to the OMIP configuration and the previous runmode OMIP was renamed
                to OMIP1 to clarify that this is the official OMIP1 experiement and to remove the confusion
                between the config=OMIP and the runmode=OMIP. 

- 2024-04-05: The netcdf conversion pipeline has been updated to support project specific conversions. 
                Notably a user can specify ncconv_conv_project in canesm.cfg and that will cause the
                ncconv configuration to extract the relevant "project specific conversion tables" from
                CanESM_source_link/CCCma_tools/data_conv/ncconv/projects and set them up for
                the conversion. This table structure within the the ncconv subtree is a
                significant alteration from the previous version. Internal users are
                encouraged to consult the updated pycmor documentation - specifically :
                https://goc-dx.science.gc.ca/~scrd104/documentation/pycmor/project_conversions.html

- 2024-03-31: In the coupler, the field 'O_dQnsdT' is now remapped with the bilinear method (was 2nd 
                conservative) and a 'dynamic mask' is set up to remove any open ocean cells from the 
                remapping precess ('O_dQnsdT' is a field that is only used over the sea-ice). 

- 2024-03-01: Default regridding for windstress now uses PoleMethod.NPNTAVG to remove artificial minimum at the 
	        North Pole. This appears to reduce the observed crashes in the CanESM5.1p2 ssp245 ensemble.

- 2023-05-02: CanESM runs now store run source directories (typically on homeords) under a canesm_runs
                subdirectory. Additionally, the data directories are now also stored under a canesm_runs
                directory.

- 2023-05-02: When the model fails, the scripting no longer creates a 'model_failures' directory, and instead
                just always saves the stdout/stderr files. This was done to allow developers to keep old
                failure outputs.

- 2023-01-31: Alter maestro temporary file cleanup so there is a task for each loop and reduced
                the default lage time to 0, so loops are cleaned up after they complete successfully,
                saving their necessary output files.

- 2022-09-08: Static allocation of the physics arrays in CanAM is no longer supported. This is necessary
                to move towards more runtime configuration of the model both within the spectral and future
                GEM versions

- 2022-08-30: To extend a run now, users just need to update 'start_time' and 'stop_time', and re-run
                config-canesm. Once done, they then can submit a whole new experiment. As opposed to the
                old maestro system behaviour, which required users to keep 'start_time' the same, and manually
                submit the next members of each loop.

- 2022-08-12: Model output is no longer streamed to stdout/stderr of the model run job. Instead
                it goes into rank specific, stdout/stderr files in the run directory. Upon completion
                of the model, these files are concatenated together by component and if the model fails,
                linked back to the setup directory, or if the model succeeeds, saved.

- 2022-08-10: User specific databases are no longer supported. If users wish to save and use
                development files, they should be saved to the non-production, global database.
                By using the latest reference environment/develop_canesm, this should be automatically
                handled for users.

- 2022-04-28: Default archiving behaviour updated such that only the restarts are
                archived, and sent to short term. For production runs, archiving of
                everything except the history files are archived on the long term archives

- 2022-04-01: CanESM now uses the maestro sequencer system (exact date of this change is not April 1st)

- 2021-09-01: *final.state files can now be found in their respective component restart bundles

- 2021-09-01: Various scripting/configuration updates:
                
                - ESM/OMIP/AMIP configs now use the same compile-canesm.sh, save_restart_files, 
                  and tapeload_rs scripts
                - the compilation tool chain now gets the make/mkmf templates, along with
                  compilation environment files from 'CONFIG/PLATFORM/' according to
                  the new PLATFORM/COMPILER variables
                - The AGCM now uses a bundled restart file
                - namelists now get routed through a run specific config directory, config/namelists,
                  and can be manually modified by users before launching their run
                    - this means various namelists are no longer saved on $RUNPATH, as the
                      running scripts now pull directly from config/namelists
                - when calling save_restart_files/tapeload_rs, users no longer need to 
                  specify that they would like to use their version of PHYS_PARM or
                  INLINE_DIAG_NL - this happens automatically. 
                    - if users wish to use namelists from the restarts, they can 
                      call these updated scripts with additional scripts (see -h output)
                - component executables now use generic names

- 2021-08-24: PAM has officially been added as a submodule underneath CanAM/external. To keep
              developing on personal forks, developers must fork the new submodule 
              (https://gitlab.science.gc.ca/CanESM/PAM) into their personal namespace. Once 
              this is done, users can update their fork's develop_canesm as normal. However,
              they will need to navigate into 'CanAM' and run git submodule update --init to 
              populate the new submodule and optionally check out the named branch. I.e.
              
                cd CanAM
                git submodule update --init 
                # optional
                cd external/PAM
                git checkout develop_canesm

- 2020-10-21: CanDIAG build system has been significantly overhauled and the Compile_CanDIAG* 
              scripts have all been deprecated and removed. As part of this, when running a 
              simulation, CCRNSRC/executables no longer contains many candiag libraries and now has 
              a bin_diag link that points to the CanDIAG/build directory.

              As part of this change, since the whole library structure of CanDIAG has been changed, 
              the one off compilation tool, 'nogo', has been deprecated and replaced with 'make-diag-pgm'

- 2020-10-02: AGCM compilation is changed slightly, executable get puts in `build/bin`. Initial
              alpha implementation for GNU compiler and containers is added.

- 2020-09-28: AGCM and Coupler executables are no longer stored on $RUNPATH
              and instead are stored in $CCRNSRC/executables.

- 2020-09-25: Ability has been added to checksum AGCM arrays, for reproducibility
              tests.
