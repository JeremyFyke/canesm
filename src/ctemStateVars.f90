!> \file
!> Contains the biogeochemistry-related variable type structures.
!! @author J. Melton
!! Variable types herein:
!!
!! 1. c_switch (ctem_switches) - Switches for running the model, read from the joboptions file
!! 2. vrot (veg_rot) - CTEM's 'rot' vars
!! 3. vgat (veg_gat) - CTEM's 'gat' vars
!! 4. ctem_tile (ctem_tile_level) - CTEM's variables per tile
!! 5. ctem_mo (ctem_monthly) - CTEM's variables monthly averaged (per pft)
!! 6. ctem_grd_mo (ctem_gridavg_monthly)  - CTEM's grid average monthly values
!! 7. ctem_tile_mo (ctem_tileavg_monthly) - CTEM's variables per tile monthly values
!! 8. ctem_yr (ctem_annual) - CTEM's average annual values (per PFT)
!! 9. ctem_grd_yr (ctem_gridavg_annual) - CTEM's grid average annual values
!! 10. ctem_tile_yr (ctem_tileavg_annual) - CTEM's variables per tile annual values

module ctemStateVars

  ! J. Melton Apr 2015

  use classicParams,  only : nlat, nmos, ilg, ican, ignd, icp1, icc, iccp2, iccp1, monthend, &
                             mmday, modelpft, l2max, deltat, monthdays, seed, crop, NBS

  implicit none

  public :: allocCtemVars ! Allocate the biogeochemistry (CTEM) variables in preparation for a simulation
  public :: initRowVarsBioGeoChem     ! Initializes 'row' variables
  public :: resetMonthEnd   ! Resets monthly variables at month end in preparation for next month
  public :: resetYearEnd    ! Resets annual variables in preparation for next year
  public :: resetMosaicAccum ! Resets physics accumulator variables (used as input to CTEM) after CTEM has been called


  !=================================================================================
  !> Switches for running the model, read from the joboptions file
  type ctem_switches

    logical :: projectedGrid    !< True if you have a projected lon lat grid, false if not. Projected grids can only have
    !! regions referenced by the indexes, not coordinates, when running a sub-region
    logical :: ctem_on          !< True if this run includes the biogeochemistry parameterizations (CTEM)
    logical :: Ncycle_on        !< True if this run includes Nitrogen Cycle processes
    integer :: metLoop          !< no. of times the meteorological data is to be looped over. this
    !< option is useful to equilibrate CTEM's C pools
    logical :: leap             !< set to true if the meteorological file includes leap years

    integer :: spinfast         !< set this to a number >1 (up to ~10) to spin up soil carbon pool faster, set to 1
    !< for final production simulations
    integer :: useTracer        !< Switch for use of a model tracer. If useTracer is 0 then the tracer code is not used.
    !! useTracer = 1 turns on a simple tracer that tracks pools and fluxes. The simple tracer then requires that the tracer values in
    !!               the init_file and the tracerCO2file are set to meaningful values for the experiment being run.
    !! useTracer = 2 means the tracer is 14C and will then call a 14C decay scheme.
    !! useTracer = 3 means the tracer is 13C and will then call a 13C fractionation scheme.
    character(350) :: tracerCO2file !< Tracer CO2 file, this file needs to be correctly chosen for the useTracer option. It uses the transientCO2
    !! and fixedYearCO2 switches to determine how it is read in.
    integer :: readMetStartYear !< First year of meteorological forcing to read in from the met file
    integer :: readMetEndYear   !< Last year of meteorological forcing to read in from the met file

    logical :: transientCO2     !< use \f$CO_2\f$ time series, if false, fixedYearCO2 is used
    character(350) :: CO2File   !< Location of the netcdf file containing atmospheric \f$CO_2\f$ values
    integer :: fixedYearCO2     !< set the year to use for atmospheric \f$CO_2\f$ if transientCO2 is false. (ppmv)

    logical :: doMethane        !< Setting to true will enable wetland CH4 and soil uptake of CH4 subroutines and also require the
                                !! [CH4] input file.
    logical :: transientCH4     !< use \f$CH_4\f$ time series, if false, fixedYearCH4 is used
    character(350) :: CH4File   !< Location of the netcdf file containing atmospheric \f$CH_4\f$ values
    integer :: fixedYearCH4     !< set the year to use for atmospheric \f$CH_4\f$ if transientCH4 is false. (ppmv)

    logical :: dofire           !< boolean, if true allow fire disturbance, if false no fire occurs.
    logical :: transientPOPD    !< if set true use time series of population density data to calculate
    !< fire extinguishing probability and probability of fire due to human causes, false use
    !< value from single year (fixedYearPOPD)
    character(350) :: POPDFile  !< Location of the netcdf file containing population density values
    integer :: fixedYearPOPD    !< set the year to use for population density values if transientPOPD is false. (\f$people/km^2\f$)

    logical :: transientLGHT    !< use lightning strike time series, otherwise use fixedYearLGHT
    character(350) :: LGHTFile  !< Location of the netcdf file containing lightning strike values
    integer :: fixedYearLGHT    !< set the year to use for lightning strikes if transientLGHT is false.

    logical :: PFTCompetition   !< logical boolean telling if competition between pfts is on or not
    logical :: start_bare       !< set this to true if competition is on, and if you wish to start from bare ground.
    !< if this is set to false, the init file info will be used to set up the run.
    !< NOTE: This still keeps the crop fractions (while setting all pools to zero)
    logical :: inibioclim       !< switch telling if bioclimatic parameters are being initialized
    !< from scratch (false) or being initialized from some spun up
    !< values(true).

    logical :: lnduseon         !< If true then the land cover is read in from LUCFile and changes annually
    character(350) :: LUCFile   !< Location of the netcdf file containing land use change information
    integer :: fixedYearLUC     !< Set the year to use for land cover if lnduseon is false. If set to -9999,
    !< we use the PFT distribution found in the initialization file. Any other year
    !< we search for that year in the LUCFile

    logical :: fertilizeron     !< If true then fertilizer is read in from FERFile and changes annually
    character(350) :: FERFile   !< Location of the netcdf file containing fertilizer information
    integer :: fixedYearFER     !< Set the year to use for fertilizer if fertilizeron is false.
    logical :: transientFER     !< use fertilizertime series, if false, fixedYearFER is used

    logical :: depositionon     !< If true then deposition is read in from DEPFile and changes annually
    character(350) :: DEPFile   !< Location of the netcdf file containing deposition information
    integer :: fixedYearDEP     !< Set the year to use for deposition if depositionon is false.
    logical :: transientDEP     !< use depositiontime series, if false, fixedYearDEP is used

    logical :: transientOBSWETF    !< use observed wetland fraction time series, otherwise use fixedYearOBSWETF
    character(350) :: OBSWETFFile  !< Location of the netcdf file containing observed wetland fraction
    integer :: fixedYearOBSWETF    !< set the year to use for observed wetland fraction if transientOBSWETF is false.

    logical :: allLocalTime     !< If your gridded meteorology is relative to Greenwich then set this 
                                !! to false. If the meteorology is all in local time set it to true. To
                                !! determine which, look at your shortwave radiation. As you move through time 
                                !! do you see the sun move across longitudes (allLocalTime = .false.) or across 
                                !! latitudes (allLocalTime = .true.). It seems reanalysis will generally be false 
                                !! while climate model outputs are generally true.
    character(350) :: metFileFss        !< location of the incoming total shortwave radiation meteorology file
    character(350) :: metFilefracFsf        !< location of the incoming diffuse shortwave radiation meteorology file
    character(350) :: metFileFdl        !< location of the incoming longwave radiation meteorology file
    character(350) :: metFilePre        !< location of the precipitation meteorology file
    character(350) :: metFileTa         !< location of the air temperature meteorology file
    character(350) :: metFileQa         !< location of the specific humidity meteorology file
    character(350) :: metFileUv         !< location of the wind speed meteorology file
    character(350) :: metFilePres       !< location of the atmospheric pressure meteorology file
    character(350) :: init_file         !< location of the netcdf initialization file
    character(350) :: rs_file_to_overwrite !< location of the netcdf file that will be written for the restart file
    character(350) :: runparams_file    !< location of the namelist file containing the model parameters
    character(350) :: Comment           !< Comment about the run that will be written to the output netcdfs

    character(350) :: output_directory  !< Directory where the output netcdfs will be placed
    character(350) :: xmlFile           !< location of the xml file that outlines the possible netcdf output files

    logical :: doperpftoutput           !< Switch for making extra output files that are at the per PFT level
    logical :: dopertileoutput          !< Switch for making extra output files that are at the per tile level
    logical :: doChecksums              !< Switch for doing checksum calculations for the run

    logical :: doAnnualOutput           !< Switch for making annual output files
    logical :: doMonthOutput            !< Switch for making monthly output files
    integer :: jmosty                   !< Year to start writing out the monthly output files. If you want to write monthly outputs right
    !< from the start then put in a negative number (like -9999)

    logical :: doDayOutput              !< Switch for making daily output files
    integer :: jdstd                    !< day of the year to start writing the daily output
    integer :: jdendd                   !< day of the year to stop writing the daily output
    integer :: jdsty                    !< simulation year (iyear) to start writing the daily output
    integer :: jdendy                   !< simulation year (iyear) to stop writing the daily output

    logical :: doHhOutput               !< Switch for making half hourly output files
    integer :: jhhstd                   !< day of the year to start writing the half-hourly output
    integer :: jhhendd                  !< day of the year to stop writing the half-hourly output
    integer :: jhhsty                   !< simulation year (iyear) to start writing the half-hourly output
    integer :: jhhendy                  !< simulation year (iyear) to stop writing the half-hourly output

    ! Physics switches:

    integer :: idisp    !< if idisp=0, vegetation displacement heights are ignored,
    !< because the atmospheric model considers these to be part
    !< of the "terrain".
    !< if idisp=1, vegetation displacement heights are calculated.

    integer :: izref    !< if izref=1, the bottom of the atmospheric model is taken
    !< to lie at the ground surface.
    !< if izref=2, the bottom of the atmospheric model is taken
    !< to lie at the local roughness height.

    integer :: islfd    !< if islfd=0, drcoef is called for surface stability corrections
    !< and the original gcm set of screen-level diagnostic calculations
    !< is done.
    !< if islfd=1, drcoef is called for surface stability corrections
    !< and sldiag is called for screen-level diagnostic calculations.
    !< if islfd=2, flxsurfz is called for surface stability corrections
    !< and diasurf is called for screen-level diagnostic calculations.

    integer :: ipcp     !< if ipcp=1, the rainfall-snowfall cutoff is taken to lie at 0 c.
    !< if ipcp=2, a linear partitioning of precipitation betweeen
    !< rainfall and snowfall is done between 0 c and 2 c.
    !< if ipcp=3, rainfall and snowfall are partitioned according to
    !< a polynomial curve between 0 c and 6 c.

    integer :: iwf     !< if iwf=0, only overland flow and baseflow are modelled, and
    !< the ground surface slope is not modelled.
    !< if iwf=n (0<n<4), the watflood calculations of overland flow
    !< and interflow are performed; interflow is drawn from the top
    !< n soil layers.

    integer :: ITC !< itc, itcg and itg are switches to choose the iteration scheme to
    !< be used in calculating the canopy or ground surface temperature
    !< respectively.  if the switch is set to 1, a bisection method is
    !< used; if to 2, the newton-raphson method is used.
    integer :: ITCG !< itc, itcg and itg are switches to choose the iteration scheme to
    !< be used in calculating the canopy or ground surface temperature
    !< respectively.  if the switch is set to 1, a bisection method is
    !< used; if to 2, the newton-raphson method is used.
    integer :: ITG !< itc, itcg and itg are switches to choose the iteration scheme to
    !< be used in calculating the canopy or ground surface temperature
    !< respectively.  if the switch is set to 1, a bisection method is
    !< used; if to 2, the newton-raphson method is used.

    integer :: IPAI !< if ipai, ihgt, ialc, ials and ialg are zero, the values of
    !< plant area index, vegetation height, canopy albedo, snow albedo
    !< and soil albedo respectively calculated by class are used.
    !< if any of these switches is set to 1, the value of the
    !< corresponding parameter calculated by class is overridden by
    !< a user-supplied input value.
    integer :: IHGT !< if ipai, ihgt, ialc, ials and ialg are zero, the values of
    !< plant area index, vegetation height, canopy albedo, snow albedo
    !< and soil albedo respectively calculated by class are used.
    !< if any of these switches is set to 1, the value of the
    !< corresponding parameter calculated by class is overridden by
    !< a user-supplied input value.
    integer :: IALC !< if ipai, ihgt, ialc, ials and ialg are zero, the values of
    !< plant area index, vegetation height, canopy albedo, snow albedo
    !< and soil albedo respectively calculated by class are used.
    !< if any of these switches is set to 1, the value of the
    !< corresponding parameter calculated by class is overridden by
    !< a user-supplied input value.
    integer :: IALS !< if ipai, ihgt, ialc, ials and ialg are zero, the values of
    !< plant area index, vegetation height, canopy albedo, snow albedo
    !< and soil albedo respectively calculated by class are used.
    !< if any of these switches is set to 1, the value of the
    !< corresponding parameter calculated by class is overridden by
    !< a user-supplied input value.
    integer :: IALG !< if ipai, ihgt, ialc, ials and ialg are zero, the values of
    !< plant area index, vegetation height, canopy albedo, snow albedo
    !< and soil albedo respectively calculated by class are used.
    !< if any of these switches is set to 1, the value of the
    !< corresponding parameter calculated by class is overridden by
    !< a user-supplied input value.
    integer :: isnoalb !< if isnoalb is set to 0, the original two-band snow albedo algorithms are used.
    !< if it is set to 1, the new four-band routines are used.
    character(350) :: alb4BandParamsFile ! Look up table file for the 4-band albedo parameterization

  end type ctem_switches

  type (ctem_switches), save, target :: c_switch

  !=================================================================================
  !> CTEM's 'rot' vars
  type veg_rot

    logical, dimension(nlat,nmos,icc) :: pftexist  !< logical array indicating pfts exist(t) or not(f)
    integer, dimension(nlat,nmos,icc) :: lfstatus  !< leaf phenology status
    integer, dimension(nlat,nmos,icc) :: pandays   !< days with positive net photosynthesis(an) for use in
    !< the phenology subroutine
    real, dimension(nlat,nmos,icc) :: gleafmas     !< green leaf mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: gleafmas_ns  !< non-structural green leaf mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: gleafmas_s   !< structural green leaf mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: leafns2s     !< carbon flux from non-structural to structural leaf pool, \f$kg c/m^2.day\f$
    real, dimension(nlat,nmos,icc) :: stemns2s     !< carbon flux from non-structural to structural stem pool, \f$kg c/m^2.day\f$
    real, dimension(nlat,nmos,icc) :: rootns2s     !< carbon flux from non-structural to structural root pool, \f$kg c/m^2.day\f$
    real, dimension(nlat,nmos,icc) :: re_alloc_s2l !< amount of nsc reallocated from stem to leaves during leafout
    real, dimension(nlat,nmos,icc) :: re_alloc_r2l !< amount of nsc reallocated from root to leaves during leafout
    real, dimension(nlat,nmos,icc) :: re_alloc_sr2l!< amount of nsc reallocated from stem and root to leaves during leafout
    real, dimension(nlat,nmos,icc) :: bleafmas     !< brown leaf mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: stemmass     !< stem mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: stemmass_ns  !< non-structural stem mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: stemmass_s   !< structural stem mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: rootmass     !< root mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: rootmass_ns  !< non-structural root mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: rootmass_s   !< structural root mass for each of the ctem pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: pstemmass    !< stem mass from previous timestep, is value before fire. used by burntobare subroutine
    real, dimension(nlat,nmos,icc) :: pgleafmass   !< root mass from previous timestep, is value before fire. used by burntobare subroutine
    real, dimension(nlat,nmos,icc) :: fcancmx      !< max. fractional coverage of ctem's pfts, but this can be
    !< modified by land-use change,and competition between pfts
    real, dimension(nlat,nmos,icc) :: ngleafmas    !< green leaf nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$
    real, dimension(nlat,nmos,icc) :: ngleafmas_ns !< non-structural green leaf nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$
    real, dimension(nlat,nmos,icc) :: ngleafmas_s  !< structural green leaf nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$
    real, dimension(nlat,nmos,icc) :: nbleafmas    !< brown leaf nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$
    real, dimension(nlat,nmos,icc) :: nstemmass    !< stem nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$
    real, dimension(nlat,nmos,icc) :: nstemmass_ns !<non-structural stem nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$
    real, dimension(nlat,nmos,icc) :: nstemmass_s  !<structural stem nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$
    real, dimension(nlat,nmos,icc) :: nrootmass    !<root nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$
    real, dimension(nlat,nmos,icc) :: nrootmass_ns !<non-structural root nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$
    real, dimension(nlat,nmos,icc) :: nrootmass_s  !<structural root nitrogen mass for each of the ctem pfts, \f$g N/m^2\f$

    real, dimension(nlat,nmos,icc) :: ailcg        !< Green LAI for CTEM's pfts
    real, dimension(nlat,nmos,icc) :: ailcgs       !< Green LAI for canopy over snow sub-area
    real, dimension(nlat,nmos,icc) :: fcancs       !< Fraction of canopy over snow for ctem's pfts
    real, dimension(nlat,nmos,icc) :: fcanc        !< Fractional coverage of carbon pfts, canopy over snow
    real, dimension(nlat,nmos,icc) :: co2i1cg      !< Intercellular CO2 conc for pfts for canopy over ground subarea(Pa) - for single/sunlit leaf
    real, dimension(nlat,nmos,icc) :: co2i1cs      !< Same as above but for shaded leaf(above being co2i1cg)
    real, dimension(nlat,nmos,icc) :: co2i2cg      !< Intercellular CO2 conc for pfts for canopy over snowsubarea(pa) - for single/sunlit leaf
    real, dimension(nlat,nmos,icc) :: co2i2cs      !< Same as above but for shaded leaf(above being co2i2cg)
    real, dimension(nlat,nmos,icc) :: ancsveg      !< Net photosynthetic rate for CTEM's pfts for canopy over snow subarea
    real, dimension(nlat,nmos,icc) :: ancgveg      !< Net photosynthetic rate for CTEM's pfts for canopy over ground subarea
    real, dimension(nlat,nmos,icc) :: rmlcsveg     !< Leaf respiration rate for CTEM' pfts forcanopy over snow subarea
    real, dimension(nlat,nmos,icc) :: rmlcgveg     !< Leaf respiration rate for CTEM' pfts forcanopy over ground subarea
    real, dimension(nlat,nmos,icc) :: slai         !< storage/imaginary lai for phenology purposes
    real, dimension(nlat,nmos,icc) :: ailcb        !< brown lai for ctem's 9 pfts. for now we assume only grasses can have brown lai
    real, dimension(nlat,nmos,icc) :: flhrloss     !< fall or harvest loss for deciduous trees and crops, respectively, \f$kg c/m^2\f$il1
    real, dimension(nlat,nmos,icc) :: flhrloss_ns     !< fall or harvest loss for deciduous trees and crops, respectively, \f$kg c/m^2\f$il1
    real, dimension(nlat,nmos,icc) :: flhrloss_s     !< fall or harvest loss for deciduous trees and crops, respectively, \f$kg c/m^2\f$il1
    real, dimension(nlat,nmos,icc) :: grwtheff     !< growth efficiency. change in biomass per year per unit max.
    !< lai(\f$kg c/m^2\f$)/(m2/m2),for use in mortality subroutine
    real, dimension(nlat,nmos,icc) :: lystmmas     !< stem mass at the end of last year
    real, dimension(nlat,nmos,icc) :: lyrotmas     !< root mass at the end of last year
    real, dimension(nlat,nmos,icc) :: tymaxlai     !< this year's maximum lai
    real, dimension(nlat,nmos,icc) :: stmhrlos     !< stem harvest loss for crops, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: vgbiomas_veg !< vegetation biomass for each pft
    real, dimension(nlat,nmos,icc) :: emit_co2     !< carbon dioxide
    real, dimension(nlat,nmos,icc) :: emit_co      !< carbon monoxide
    real, dimension(nlat,nmos,icc) :: emit_ch4     !< methane
    real, dimension(nlat,nmos,icc) :: emit_nmhc    !< non-methane hydrocarbons
    real, dimension(nlat,nmos,icc) :: emit_h2      !< hydrogen gas
    real, dimension(nlat,nmos,icc) :: emit_nox     !< nitrogen oxides
    real, dimension(nlat,nmos,icc) :: emit_n2o     !< nitrous oxide
    real, dimension(nlat,nmos,icc) :: emit_pm25    !< particulate matter less than 2.5 um in diameter
    real, dimension(nlat,nmos,icc) :: emit_tpm     !< total particulate matter
    real, dimension(nlat,nmos,icc) :: emit_tc      !< total carbon
    real, dimension(nlat,nmos,icc) :: emit_oc      !< organic carbon
    real, dimension(nlat,nmos,icc) :: emit_bc      !< black carbon
    real, dimension(nlat,nmos,icc) :: burnvegf     !< per PFT fraction burned of that PFT's area
    real, dimension(nlat,nmos,icc) :: smfuncveg    !<
    real, dimension(nlat,nmos,icc) :: bterm        !< biomass term for fire probabilty calc
    real, dimension(nlat,nmos,icc) :: mterm        !< moisture term for fire probabilty calc
    real, dimension(nlat,nmos,icc) :: bmasveg      !< total(gleaf + stem + root) biomass for each ctem pft, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: veghght      !< vegetation height(meters)
    real, dimension(nlat,nmos,icc) :: rootdpth     !< 99% soil rooting depth(meters)
    !< both veghght & rootdpth can be used as diagnostics to see
    !< how vegetation grows above and below ground, respectively
    real, dimension(nlat,nmos,icc) :: tltrleaf     !< total leaf litter fall rate(u-mol co2/m2.sec)
    real, dimension(nlat,nmos,icc) :: tltrstem     !< total stem litter fall rate(u-mol co2/m2.sec)
    real, dimension(nlat,nmos,icc) :: tltrroot     !< total root litter fall rate(u-mol co2/m2.sec)
    real, dimension(nlat,nmos,icc) :: leaflitr     !< leaf litter fall rate(u-mol co2/m2.sec). this leaf litter
    !< does not include litter generated due to mortality/fire
    real, dimension(nlat,nmos,icc) :: roottemp     !< root temperature, k
    real, dimension(nlat,nmos,icc) :: afrleaf      !< allocation fraction for leaves
    real, dimension(nlat,nmos,icc) :: afrstem      !< allocation fraction for stem
    real, dimension(nlat,nmos,icc) :: afrroot      !< allocation fraction for root
    real, dimension(nlat,nmos,icc) :: wtstatus     !< soil water status used for calculating allocation fractions
    real, dimension(nlat,nmos,icc) :: ltstatus     !< light status used for calculating allocation fractions
    real, dimension(nlat,nmos,icc) :: gppveg       !< ! gross primary productity for each pft
    real, dimension(nlat,nmos,icc) :: vcmax0       !< max. photosynthetic rate at the top of canopy(\f$(mol CO_2 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos,icc) :: nppveg       !< npp for individual pfts, u-mol co2/m2.sec
    real, dimension(nlat,nmos,icc) :: autoresveg   !<
    real, dimension(nlat,nmos,icc) :: rmlvegacc    !<
    real, dimension(nlat,nmos,icc) :: rmsveg       !< stem maintenance resp. rate for each pft
    real, dimension(nlat,nmos,icc) :: rmrveg       !< root maintenance resp. rate for each pft
    real, dimension(nlat,nmos,icc) :: rgveg        !< growth resp. rate for each pft
    real, dimension(nlat,nmos,icc) :: litrfallveg  !< litter fall in for each pft(\f$\mu mol CO_2 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos,icc) :: rothrlos     !< root death as crops are harvested, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: pfcancmx     !< previous year's fractional coverages of pfts
    real, dimension(nlat,nmos,icc) :: nfcancmx     !< next year's fractional coverages of pfts
    real, dimension(nlat,nmos,icc) :: anveg        !< net photosynthesis rate for each pft
    real, dimension(nlat,nmos,icc) :: rmlveg       !< leaf maintenance resp. rate for each pft

    real, dimension(nlat,nmos,icc) :: bnf_free         !< free-living biological nitrogen fixation(\f$g N/m^2day\f$)
    real, dimension(nlat,nmos,icc) :: bnf_ant          !< anthropogenic biological nitrogen fixation(\f$g N/m^2day\f$)
    real, dimension(nlat,nmos,icc) :: bnf_nat          !< natural biological nitrogen fixation(\f$g N/m^2day\f$)
    real, dimension(nlat,nmos,icc) :: bnf_tot          !< total biological nitrogen fixation(\f$g N/m^2day\f$)
    real, dimension(nlat,nmos,icc) :: bnf_s_Cveg       !< symbiotic biological nitrogen fixation(\f$g N kg C^{-1} day^{-1}\f$)
    real, dimension(nlat,nmos,icc) :: nstress          !< N stress
    real, dimension(nlat,nmos,icc) :: nitrifveg              !< nitrification flux from nh4_mass to no3_mass pool(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: no_nitveg              !< NO loss through nitrification(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: no_denitveg            !< NO loss through denitrification(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: no_nitdenitveg         !< total NO loss from denitrification and nitrification(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: n2o_nitveg             !< N2O loss through nitrification(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: n2o_denitveg           !< N2O loss through denitrification(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: n2o_nitdenitveg        !< total N2O loss from denitrification and nitrification(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: n2_denitveg            !< N2 loss through denitrification(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: nvolveg                !< nitrogen volatilization(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: nleachveg              !< nitrogen leaching(\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(nlat,nmos,icc) :: appl_fert              !< applied nitrogen fertilizer \f$(g N m^{-2} cropland day^{-1}\f$
    real, dimension(nlat,nmos,icc) :: ndep_nh4               !< deposition influx into the Ammonium pool for individual PFTs + bareground \f$(g N m^{-2} day^{-1}\f$
    real, dimension(nlat,nmos,icc) :: ndep_no3               !< deposition influx into the Nitrate pool for individual PFTs + bareground \f$(g N m^{-2} day^{-1}\f$
    real, dimension(nlat,nmos,icc) :: ndemandveg_wp_npp      !< whole plant npp-based nitrogen demand for individual PFTs(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nuptakeveg_p_nh4       !< passive nh4+ uptake for individual PFTs(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nuptakeveg_p_no3       !< passive no3- uptake for individual PFTs(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nuptakeveg_a_actl_nh4  !< actual active nh4+ uptake for individual PFTs(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nuptakeveg_a_actl_no3  !< actual active no3- uptake for individual PFTs(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nleafns2sveg           !< nitrogen flux from non-structural to structural leaf pool(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nstemns2sveg           !< nitrogen flux from non-structural to structural stem pool(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nrootns2sveg           !< nitrogen flux from non-structural to structural root pool(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nallocveg_l            !< nitrogen allocation to leaves for individual PFTs(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nallocveg_s            !< nitrogen allocation to stem for individual PFTs(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nallocveg_r            !< nitrogen allocation to root for individual PFTs(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nresorpedveg_s         !< resorped N from leaves to be allocated to stem(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nresorpedveg_r         !< resorped N from leaves to be allocated to root(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nre_allocveg_s2l       !< reallocated N from S to L during leaf out period(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nre_allocveg_r2l       !< reallocated N from R to L during leaf out period(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nlitrveg_l             !< leaf N litterfall(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nlitrveg_s             !< stem N litterfall(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nlitrveg_r             !< root N litterfall(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: gl2bl_grass_nflux      !< N flux from ngleafmas to nbleafmas(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: c2nveg_l               !< simulated C:N ratio for leaves(\f$g C/g N\f$)
    real, dimension(nlat,nmos,icc) :: c2nveg_s               !< simulated C:N ratio for stem(\f$g C/g N\f$)
    real, dimension(nlat,nmos,icc) :: c2nveg_r               !< simulated C:N ratio for roots(\f$g C/g N\f$)
    real, dimension(nlat,nmos,icc) :: c2nveg_wp              !< simulated C:N ratio for the whole plant(\f$g C/g N\f$)
    real, dimension(nlat,nmos,icc) :: c2nveg_litr            !< simulated C:N ratio for litter mass(\f$g C/g N\f$)
    real, dimension(nlat,nmos,icc) :: c2nveg_humus           !< simulated C:N ratio for humus mass(\f$g C/g N\f$)
    real, dimension(nlat,nmos,icc) :: nhumtrsveg             !< N humification for individual PFTs + bare(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nmineralveg_litr       !< N mineralization from litter pool(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nmineralveg_humus      !< N mineralization from organic soil pool(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nimmobilveg_nh4        !< N immobilization from NH4+ pool to soilnmas(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nimmobilveg_no3        !< N immobilization from NO3- pool to soilnmas(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: nvgbiomas_veg          !< N vegetation biomass for individual PFTs(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: fNnetlandveg           !< net terrestrial N flux(\f$g N/m^2 day\f$)
    real, dimension(nlat,nmos,icc) :: redcoeff_vcmax         !< Reduction coeff. passed to the Photosynthesis subroutine

    ! allocated with nlat,nmos:
    real, dimension(nlat,nmos) :: gavglai               !< grid averaged green leaf area index
    real, dimension(nlat,nmos) :: co2conc               !< ATMOS. CO2 CONC. IN PPM
    real, dimension(nlat,nmos) :: ch4conc               !<
    real, dimension(nlat,nmos) :: canres                !<
    real, dimension(nlat,nmos) :: vgbiomas              !< grid averaged vegetation biomass, \f$kg c/m^2\f$
    real, dimension(nlat,nmos) :: gavgltms              !< grid averaged litter mass, \f$kg c/m^2\f$
    real, dimension(nlat,nmos) :: gavgscms              !< grid averaged soil c mass, \f$kg c/m^2\f$
    real, dimension(nlat,nmos) :: burnfrac              !< areal :: fraction burned due to fire for every grid cell(%)
    real, dimension(nlat,nmos) :: popdin                !< population density \f$(people / km^2)\f$
    real, dimension(nlat,nmos) :: soilpH                !< soil PH
    real, dimension(nlat,nmos) :: nfertil               !< nitrogen fertilizer \f$(g N m^{-2} cropland yr^{-1}\f$
    real, dimension(nlat,nmos) :: ndeposit              !< nitrogen deposition \f$(g N m^{-2} yr^{-1}\f$
    real, dimension(nlat,nmos) :: lterm                 !< lightning term for fire probabilty calc
    real, dimension(nlat,nmos) :: extnprob              !< fire extingusinging probability
    real, dimension(nlat,nmos) :: prbfrhuc              !< probability of fire due to human causes
    real, dimension(nlat,nmos) :: rml                   !< leaf maintenance respiration(\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos) :: rms                   !< stem maintenance respiration(\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos) :: rmr                   !< root maintenance respiration(\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos) :: ch4WetSpec            !< methane flux from wetlands calculated using hetrores in umol ch4/m2.s
    real, dimension(nlat,nmos) :: wetfdyn               !< dynamic wetland fraction
    real, dimension(nlat,nmos) :: wetfrac_pres          !< Prescribed wetland fraction read in from OBSWETFFile
    real, dimension(nlat,nmos) :: ch4WetDyn                !< methane flux from wetlands calculated using hetrores and wetfdyn, in umol ch4/m2.s
    real, dimension(nlat,nmos) :: ch4_soills            !< Methane uptake into the soil column(\f$mg CH_4 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos) :: lucemcom              !< land use change(luc) related combustion emission losses(\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos) :: lucltrin              !< luc related inputs to litter pool(\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos) :: lucsocin              !< luc related inputs to soil c pool(\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos) :: npp                   !< net primary productivity
    real, dimension(nlat,nmos) :: nep                   !< net ecosystem productivity
    real, dimension(nlat,nmos) :: nbp                   !< net biome productivity
    real, dimension(nlat,nmos) :: gpp                   !< gross primary productivity
    real, dimension(nlat,nmos) :: hetrores              !< heterotrophic respiration
    real, dimension(nlat,nmos) :: autores               !< autotrophic respiration
    real, dimension(nlat,nmos) :: soilcresp             !<
    real, dimension(nlat,nmos) :: rm                    !< maintenance respiration
    real, dimension(nlat,nmos) :: rg                    !< growth respiration
    real, dimension(nlat,nmos) :: litres                !< litter respiration
    real, dimension(nlat,nmos) :: socres                !< soil carbon respiration
    real, dimension(nlat,nmos) :: dstcemls              !< carbon emission losses due to disturbance, mainly fire
    real, dimension(nlat,nmos) :: litrfall              !< total litter fall(from leaves, stem, and root) due to
    !< all causes(mortality,turnover,and disturbance)(\f$\mu mol CO_2 m^{-2} s^{-1}\f$)
    real, dimension(nlat,nmos) :: humiftrs              !< transfer of humidified litter from litter to soil c pool
    real, dimension(nlat,nmos) :: cfluxcg               !<
    real, dimension(nlat,nmos) :: cfluxcs               !<
    real, dimension(nlat,nmos) :: ROFB                  !< Base flow from bottom of soil column \f$[kg m^{-2} s^{-1} ]\f$
    real, dimension(nlat,nmos) :: dstcemls3             !< carbon emission losses due to disturbance(fire at present) from litter pool
    real, dimension(nlat,nmos) :: uvaccrow_m            !<
    real, dimension(nlat,nmos) :: vvaccrow_m            !<
    real, dimension(nlat,nmos) :: qevpacc_m_save        !<
    real, dimension(nlat,nmos) :: twarmm                !< temperature of the warmest month(c)
    real, dimension(nlat,nmos) :: tcoldm                !< temperature of the coldest month(c)
    real, dimension(nlat,nmos) :: gdd5                  !< growing degree days above 5 c
    real, dimension(nlat,nmos) :: aridity               !< aridity index, ratio of potential evaporation to precipitation
    real, dimension(nlat,nmos) :: srplsmon              !< number of months in a year with surplus water i.e. precipitation more than potential evaporation
    real, dimension(nlat,nmos) :: defctmon              !< number of months in a year with water deficit i.e. precipitation less than potential evaporation
    real, dimension(nlat,nmos) :: anndefct              !< annual water deficit(mm)
    real, dimension(nlat,nmos) :: annsrpls              !< annual water surplus(mm)
    real, dimension(nlat,nmos) :: annpcp                !< annual precipitation(mm)
    real, dimension(nlat,nmos) :: dry_season_length     !< length of dry season(months)

    integer, dimension(nlat,nmos) :: ipeatland !< Peatland flag: 0 = not a peatland, 1 = bog, 2 = fen
    real, dimension(nlat,nmos) :: litrmsmoss
    real, dimension(nlat,nmos) :: Cmossmas
    real, dimension(nlat,nmos) :: dmoss
    real, dimension(nlat,nmos) :: peatSoilC         !< peat soil C mass, \f$kg C/m^2\f$
    real, dimension(nlat,nmos) :: nppmoss
    real, dimension(nlat,nmos) :: rmlmoss
    real, dimension(nlat,nmos) :: gppmoss
    real, dimension(nlat,nmos) :: anmoss
    real, dimension(nlat,nmos) :: armoss
    real, dimension(nlat,nmos) :: peatdep
    real, dimension(nlat,nmos) :: pdd
    integer, dimension(nlat,nmos) :: colddays_leaffall          !< cold days counter for tracking days below a certain
    !< temperature threshold for ndl dcd tree.
    integer, dimension(nlat,nmos) :: colddays_harvest          !< cold days counter for tracking days below a certain
    !< temperature threshold for crops.

    ! allocated with nlat,nmos,ican:
    real, dimension(nlat,nmos,ican) :: zolnc            !< lumped log of roughness length for class' 4 pfts
    real, dimension(nlat,nmos,ican) :: ailc             !< lumped lai for class' 4 pfts
    real, dimension(nlat,nmos,ican) :: cmasvegc         !< total canopy mass for each of the 4 class pfts. recall that
    !< class requires canopy mass as an input,and this is now provided by ctem. \f$kg/m^2\f$.
    real, dimension(nlat,nmos,ican) :: alvsctm          !<
    real, dimension(nlat,nmos,ican) :: paic             !< plant area index for class' 4 pfts. this is the sum of leaf
    !< area index and stem area index.
    real, dimension(nlat,nmos,ican) :: slaic            !< storage lai. this will be used as min. lai that class sees
    !< so that it doesn't blow up in its stomatal conductance calculations.
    real, dimension(nlat,nmos,ican) :: alirctm          !<

    ! allocated with nlat,nmos,ican,ignd:
    real, dimension(nlat,nmos,ican,ignd) :: rmatc       !< fraction of roots for each of class' 4 pfts in each soil layer

    ! allocated with nlat,nmos,icc,ignd:
    real, dimension(nlat,nmos,icc,ignd) :: rmatctem     !< fraction of roots for each of ctem's 9 pfts in each soil layer

    ! allocated with nlat,nmos,iccp1:
    real, dimension(nlat,nmos,iccp1) :: nepveg      !< net ecosystem productity for each pft
    real, dimension(nlat,nmos,iccp1) :: nbpveg      !< net biome productity for bare fraction OR net biome productity for each pft
    real, dimension(nlat,nmos,iccp1) :: hetroresveg !<

    ! allocated with nlat,nmos,iccp2,ignd:
    real, dimension(nlat,nmos,iccp2,ignd) :: litrmass    !< litter mass for each of the 9 ctem pfts + bare, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,iccp2,ignd) :: soilcmas    !< soil carbon mass for each of the 9 ctem pfts + bare, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,iccp2,ignd) :: litresveg   !<
    real, dimension(nlat,nmos,iccp2,ignd) :: soilcresveg !<
    real, dimension(nlat,nmos,iccp2,ignd) :: humiftrsveg !< Transfer of humidified litter from litter to soil C pool 

    real, dimension(nlat,nmos,iccp1) :: nh4_mass    !< ammonium mass for individual PFTs + bare, \f$g N/m^2\f$
    real, dimension(nlat,nmos,iccp1) :: no3_mass    !< nitrate mass for individual PFTs + bare, \f$g N/m^2\f$
    real, dimension(nlat,nmos,iccp2) :: nlitrmass   !< litter nitrogen mass for individual PFTs + bare, \f$g N/m^2\f$
    real, dimension(nlat,nmos,iccp2) :: soilnmas    !< soil organic nitrogen mass for individual PFTs + bare, \f$g N/m^2\f$

    ! allocated with nlat,nmos,{some number}:
    real, dimension(nlat,nmos,8)  :: slopefrac          !< prescribed fraction of wetlands based on slope
    !< only(0.025,0.05,0.1,0.15,0.20,0.25,0.3 and 0.35 percent slope thresholds)

    ! allocated with nlat:
    real, dimension(nlat)    :: dayl_max        !< maximum daylength for that location(hours)
    real, dimension(nlat)    :: dayl            !< daylength for that location(hours)
    real, dimension(nlat)    :: grclarearow     !< area of the grid cell, \f$km^2\f$

    ! allocated with nlat,nmos,icc:
    real, dimension(nlat,nmos,icc) :: lygleafmasmax        !< last year maximum of the gleafmas
    real, dimension(nlat,nmos,icc) :: lystemmassmax        !< last year maximum of the stemmass
    real, dimension(nlat,nmos,icc) :: lyrootmassmax        !< last year maximum of the rootmass
    real, dimension(nlat,nmos,icc) :: lmaxt, smaxt, rmaxt  !< temp vars to find previous year C pool max

  end type veg_rot

  type (veg_rot),save,target :: vrot

  !=================================================================================
  !> CTEM's 'gat' vars
  type veg_gat

    ! This is the basic data structure that contains the state variables
    ! for the Plant Functional Type (PFT). The dimensions are ilg,{icc,iccp1,iccp2}

    real, dimension(ilg,icc) :: gleafmas   !< Green leaf mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: gleafmas_ns  !< non-structural green leaf mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: gleafmas_s   !< structural green leaf mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: leafns2s     !< carbon flux from non-structural to structural leaf pool, \f$kg c/m^2.day\f$
    real, dimension(ilg,icc) :: stemns2s     !< carbon flux from non-structural to structural stem pool, \f$kg c/m^2.day\f$
    real, dimension(ilg,icc) :: rootns2s     !< carbon flux from non-structural to structural root pool, \f$kg c/m^2.day\f$
    real, dimension(ilg,icc) :: re_alloc_s2l !< amount of nsc reallocated from stem to leaves during leaf out, \f$g c/m^2\f$.
    real, dimension(ilg,icc) :: re_alloc_r2l !< amount of nsc reallocated from root to leaves during leaf out, \f$g c/m^2\f$.
    real, dimension(ilg,icc) :: re_alloc_sr2l!< amount of nsc reallocated from stem and root to leaves during leaf out, \f$g c/m^2\f$.
    real, dimension(ilg,icc) :: bleafmas   !< Brown leaf mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: stemmass   !< Stem mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: stemmass_ns  !< non-structural stem mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: stemmass_s   !< structural stem mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: rootmass   !< Root mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: rootmass_ns  !< non-structural root mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: rootmass_s   !< structural root mass for each of the CTEM PFTs, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: pstemmass  !< Stem mass from previous timestep, is value before fire. used by burntobare subroutine
    real, dimension(ilg,icc) :: pgleafmass !< Root mass from previous timestep, is value before fire. used by burntobare subroutine
    real, dimension(ilg,icc) :: fcancmx    !< max. fractional coverage of ctem's 9 pfts, but this can be
    !< modified by land-use change,and competition between pfts
    real, dimension(ilg,icc) :: ngleafmas    !< green leaf nitrogen mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: ngleafmas_ns !< non-structural green leaf nitrogen mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: ngleafmas_s  !< structural green leaf nitrogen mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: nbleafmas    !< brown leaf nitrogen mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: nstemmass    !< stem nitrogen mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: nstemmass_ns !< non-structural stem nitrogen mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: nstemmass_s  !< structural stem nitrogen mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: nrootmass    !< root nitrogen mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: nrootmass_ns !< non-structural nitrogen root mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: nrootmass_s  !< structural root nitrogen mass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg,icc) :: nvgbiomas_veg!< N vegetation biomass for each of the CTEM PFTs, \f$g N/m^2\f$
    real, dimension(ilg) :: gavglai        !< grid averaged green leaf area index

    real, dimension(ilg) :: lightng        !< total lightning frequency, flashes/km2.year

    real, dimension(ilg,ican) :: zolnc     !< lumped log of roughness length for class' 4 pfts
    real, dimension(ilg,ican) :: ailc      !< lumped lai for class' 4 pfts

    real, dimension(ilg,icc) :: ailcg      !< green lai for ctem's 9 pfts
    real, dimension(ilg,icc) :: ailcgs     !< GREEN LAI FOR CANOPY OVER SNOW SUB-AREA
    real, dimension(ilg,icc) :: fcancs     !< FRACTION OF CANOPY OVER SNOW FOR CTEM's 9 PFTs
    real, dimension(ilg,icc) :: fcanc      !< FRACTIONAL COVERAGE OF 8 CARBON PFTs, CANOPY OVER GROUND

    real, dimension(ilg)   :: co2conc    !< ATMOS. CO2 CONC. IN PPM
    real, dimension(ilg)   :: ch4conc    !<

    real, dimension(ilg,icc) :: co2i1cg    !< INTERCELLULAR CO2 CONC FOR 8 PFTs FOR CANOPY OVER GROUND SUBAREA (Pa) - FOR SINGLE/SUNLIT LEAF
    real, dimension(ilg,icc) :: co2i1cs    !< SAME AS ABOVE BUT FOR SHADED LEAF (above being co2i1cg)
    real, dimension(ilg,icc) :: co2i2cg    !< INTERCELLULAR CO2 CONC FOR 8 PFTs FOR CANOPY OVER SNOWSUBAREA (Pa) - FOR SINGLE/SUNLIT LEAF
    real, dimension(ilg,icc) :: co2i2cs    !< SAME AS ABOVE BUT FOR SHADED LEAF (above being co2i2cg)
    real, dimension(ilg,icc) :: ancsveg    !< net photosynthetic rate for ctems 9 pfts for canopy over snow subarea
    real, dimension(ilg,icc) :: ancgveg    !< net photosynthetic rate for ctems 9 pfts for canopy over ground subarea
    real, dimension(ilg,icc) :: rmlcsveg   !< leaf respiration rate for ctems 9 pfts forcanopy over snow subarea
    real, dimension(ilg,icc) :: rmlcgveg   !< leaf respiration rate for ctems 9 pfts forcanopy over ground subarea
    real, dimension(ilg,icc) :: slai       !< storage/imaginary lai for phenology purposes
    real, dimension(ilg,icc) :: ailcb      !< brown lai for ctem's 9 pfts. for now we assume only grasses can have brown lai
    real, dimension(ilg)   :: canres     !<
    real, dimension(ilg,icc) :: flhrloss   !< fall or harvest loss for deciduous trees and crops, respectively, \f$kg c/m^2\f$il1
    real, dimension(ilg,icc) :: flhrloss_ns     !< fall or harvest loss for deciduous trees and crops, respectively, \f$kg c/m^2\f$il1
    real, dimension(ilg,icc) :: flhrloss_s     !< fall or harvest loss for deciduous trees and crops, respectively, \f$kg c/m^2\f$il1
    real, dimension(ilg,icc) :: grwtheff   !< growth efficiency. change in biomass per year per unit max.
    !< lai (\f$kg c/m^2\f$)/(m2/m2),for use in mortality subroutine
    real, dimension(ilg,icc) :: lystmmas   !< stem mass at the end of last year
    real, dimension(ilg,icc) :: lyrotmas   !< root mass at the end of last year
    real, dimension(ilg,icc) :: tymaxlai   !< this year's maximum lai
    real, dimension(ilg)   :: vgbiomas   !< grid averaged vegetation biomass, \f$kg c/m^2\f$
    real, dimension(ilg)   :: gavgltms   !< grid averaged litter mass, \f$kg c/m^2\f$
    real, dimension(ilg)   :: gavgscms   !< grid averaged soil c mass, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: stmhrlos   !< stem harvest loss for crops, \f$kg c/m^2\f$
    real, dimension(ilg,ican,ignd) :: rmatc    !< fraction of roots for each of class' 4 pfts in each soil layer
    real, dimension(ilg,ican,ignd) :: rmatctem !< fraction of roots for each of ctem's 9 pfts in each soil layer
    real, dimension(ilg,iccp2,ignd) :: litrmass   !< Litter mass for each of the CTEM PFTs + bare + LUC product pools, \f$kg c/m^2\f$
    real, dimension(ilg,iccp2,ignd) :: soilcmas   !< Soil carbon mass for each of the CTEM PFTs + bare + LUC product pools, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: vgbiomas_veg !< vegetation biomass for each pft
    real, dimension(ilg,iccp1) :: nh4_mass   !< ammonium mass for each of the 9 ctem pfts + bare, \f$g N/m^2\f$
    real, dimension(ilg,iccp1) :: no3_mass   !< nitrate mass for each of the 9 ctem pfts + bare, \f$g N/m^2\f$
    real, dimension(ilg,iccp2) :: nlitrmass  !< litter nitrogen mass for each of the 9 ctem pfts + bare, \f$g N/m^2\f$
    real, dimension(ilg,iccp2) :: soilnmas   !< soil nitrogen mass for each of the 9 ctem pfts + bare, \f$g N/m^2\f$

    real, dimension(ilg,icc) :: emit_co2   !< carbon dioxide (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_co    !< carbon monoxide (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_ch4   !< methane (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_nmhc  !< non-methane hydrocarbons (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_h2    !< hydrogen gas (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_nox   !< nitrogen oxides (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_n2o   !< nitrous oxide (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_pm25  !< particulate matter less than 2.5 um in diameter (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_tpm   !< total particulate matter (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_tc    !< total carbon (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_oc    !< organic carbon (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg,icc) :: emit_bc    !< black carbon (kg <species> $m^{-2}$$s^{-1}$)
    real, dimension(ilg)   :: burnfrac   !< areal :: fraction burned due to fire for every grid cell (%)
    real, dimension(ilg,icc) :: burnvegf   !< per PFT fraction burned of that PFT's area
    real, dimension(ilg,icc) :: smfuncveg  !<
    real, dimension(ilg)   :: popdin     !< population density (people / \f$km^2\f$)
    real, dimension(ilg)   :: soilpH     !< soil PH
    real, dimension(ilg)   :: nfertil    !< nitrogen fertilizer \f$(g N m^{-2} cropland yr^{-1}\f$
    real, dimension(ilg)   :: ndeposit   !< nitrogen deposition \f$(g N m^{-2} yr^{-1}\f$
    real, dimension(ilg,icc) :: bterm      !< biomass term for fire probabilty calc
    real, dimension(ilg)   :: lterm      !< lightning term for fire probabilty calc
    real, dimension(ilg,icc) :: mterm      !< moisture term for fire probabilty calc
    real, dimension(ilg,icc) :: glcaemls  !< green leaf carbon emission disturbance losses, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: blcaemls  !< brown leaf carbon emission disturbance losses, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: rtcaemls  !< root carbon emission disturbance losses, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: stcaemls  !< stem carbon emission disturbance losses, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: ltrcemls  !< litter carbon emission disturbance losses, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: ntchlveg  !< fluxes for each pft: Net change in leaf biomass, u-mol CO2/m2.sec
    real, dimension(ilg,icc) :: ntchsveg  !< fluxes for each pft: Net change in stem biomass, u-mol CO2/m2.sec
    real, dimension(ilg,icc) :: ntchrveg  !< fluxes for each pft: Net change in root biomass,
    !! the net change is the difference between allocation and
    !! autotrophic respiratory fluxes, u-mol CO2/m2.sec

    real, dimension(ilg)   :: extnprob   !< fire extingusinging probability
    real, dimension(ilg)   :: prbfrhuc   !< probability of fire due to human causes
    real, dimension(ilg)   :: dayl_max   !< maximum daylength for that location (hours)
    real, dimension(ilg)   :: dayl       !< daylength for that location (hours)

    real, dimension(ilg,icc) :: bmasveg    !< total (gleaf + stem + root) biomass for each ctem pft, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: cmasvegc   !< total canopy mass for each of the 4 class pfts. recall that
    !< class requires canopy mass as an input,and this is now provided by ctem. \f$kg/m^2\f$.
    real, dimension(ilg,icc) :: veghght    !< vegetation height (meters)
    real, dimension(ilg,icc) :: rootdpth   !< 99% soil rooting depth (meters)
    !< both veghght & rootdpth can be used as diagnostics to see
    !< how vegetation grows above and below ground, respectively
    real, dimension(ilg)   :: rml        !< leaf maintenance respiration (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg)   :: rms        !< stem maintenance respiration (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg,icc) :: tltrleaf   !< total leaf litter fall rate (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg,icc) :: blfltrdt !< brown leaf litter generated due to disturbance \f$(kg c/m^2)\f$
    real, dimension(ilg,icc) :: glfltrdt !< brown leaf litter generated due to disturbance \f$(kg c/m^2)\f$
    real, dimension(ilg,icc) :: tltrstem   !< total stem litter fall rate (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg,icc) :: tltrroot   !< total root litter fall rate (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg,icc) :: leaflitr   !< leaf litter fall rate (\f$\mu mol CO2 m^{-2} s^{-1}\f$). this leaf litter
    !< does not include litter generated due to mortality/fire
    real, dimension(ilg,icc) :: roottemp   !< root temperature, k
    real, dimension(ilg,icc) :: afrleaf    !< allocation fraction for leaves
    real, dimension(ilg,icc) :: afrstem    !< allocation fraction for stem
    real, dimension(ilg,icc) :: afrroot    !< allocation fraction for root
    real, dimension(ilg,icc) :: wtstatus   !< soil water status used for calculating allocation fractions
    real, dimension(ilg,icc) :: ltstatus   !< light status used for calculating allocation fractions
    real, dimension(ilg)   :: rmr        !< root maintenance respiration (\f$\mu mol CO2 m^{-2} s^{-1}\f$)

    real, dimension(ilg,8) :: slopefrac      !< prescribed fraction of wetlands based on slope
    !< only(0.025,0.05,0.1,0.15,0.20,0.25,0.3 and 0.35 percent slope thresholds)
    real, dimension(ilg)   :: wetfrac_pres  !< Prescribed fraction of wetlands in a grid cell
    real, dimension(ilg)   :: ch4WetSpec       !< methane flux from wetlands calculated using hetrores (\f$\mu mol CH_4 m^{-2} s^{-1}\f$)
    real, dimension(ilg)   :: wetfdyn       !< dynamic wetland fraction
    real, dimension(ilg)   :: ch4WetDyn       !< methane flux from wetlands calculated using hetrores
    !< and wetfdyn, (\f$\mu mol CH_4 m^{-2} s^{-1}\f$)
    real, dimension(ilg)   :: ch4_soills    !< Methane uptake into the soil column (\f$mg CH_4 m^{-2} s^{-1}\f$)

    real, dimension(ilg)   :: lucemcom   !< land use change (luc) related combustion emission losses, (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg)   :: lucltrin   !< luc related inputs to litter pool, (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg)   :: lucsocin   !< luc related inputs to soil c pool, (\f$\mu mol CO2 m^{-2} s^{-1}\f$)

    real, dimension(ilg)   :: npp        !< net primary productivity
    real, dimension(ilg)   :: nep        !< net ecosystem productivity
    real, dimension(ilg)   :: nbp        !< net biome productivity
    real, dimension(ilg)   :: gpp        !< gross primary productivity
    real, dimension(ilg)   :: hetrores   !< heterotrophic respiration
    real, dimension(ilg)   :: autores    !< autotrophic respiration
    real, dimension(ilg)   :: soilcresp  !<
    real, dimension(ilg)   :: rm         !< maintenance respiration
    real, dimension(ilg)   :: rg         !< growth respiration
    real, dimension(ilg)   :: litres     !< litter respiration
    real, dimension(ilg)   :: socres     !< soil carbon respiration
    real, dimension(ilg)   :: dstcemls   !< carbon emission losses due to disturbance, mainly fire
    real, dimension(ilg)   :: litrfall   !< total litter fall (from leaves, stem, and root) due to
    !< all causes (mortality,turnover,and disturbance)(\f$\mu mol CO_2 m^{-2} s^{-1}\f$)
    real, dimension(ilg)   :: humiftrs   !< transfer of humidified litter from litter to soil c pool

    real, dimension(ilg,icc) :: gppveg     !< gross primary productity for each pft
    real, dimension(ilg,icc) :: vcmax0     !< max. photosynthetic rate at the top of canopy (\f$(mol CO_2 m^{-2} s^{-1}\f$)
    real, dimension(ilg,icc) :: nepveg     !< net ecosystem productity for bare fraction expnbaln(i)=0.0 amount
    !< of c related to spatial expansion Not used JM Jun 2014
    !< OR net ecosystem productity for each pft

    real, dimension(ilg,iccp1) :: bnf_free         !< free-living biological nitrogen fixation (\f$g N/m^2day\f$)
    real, dimension(ilg,icc) :: bnf_ant          !< anthropogenic biological nitrogen fixation (\f$g N/m^2day\f$)
    real, dimension(ilg,icc) :: bnf_nat          !< natural biological nitrogen fixation (\f$g N/m^2day\f$)
    real, dimension(ilg,iccp1) :: bnf_tot          !< total biological nitrogen fixation (\f$g N/m^2day\f$)
    real, dimension(ilg,icc) :: bnf_s_Cveg       !< symbiotic biological nitrogen fixation (\f$g N kg C^{-1} day^{-1}\f$)
    real, dimension(ilg,icc) :: nstress          !< N stress
    real, dimension(ilg,iccp1) :: nitrifveg             !< nitrification for individual PFTs + bareground (\f$g N/m^2 day\f$)
    real, dimension(ilg,iccp1) :: no_nitveg             !< NO loss through nitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(ilg,iccp1) :: no_denitveg           !< NO loss through denitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(ilg,iccp1) :: no_nitdenitveg        !< total NO loss from denitrification and nitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(ilg,iccp1) :: n2o_nitveg            !< N2O loss through nitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(ilg,iccp1) :: n2o_denitveg          !< N2O loss through denitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(ilg,iccp1) :: n2o_nitdenitveg       !< total N2O loss from denitrification and nitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(ilg,iccp1) :: n2_denitveg           !< N2 loss through denitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(ilg,iccp1) :: nvolveg               !< volatilization loss from ammonium pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(ilg,iccp1) :: nleachveg             !< leaching from nitrate pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
    real, dimension(ilg,iccp1) :: appl_fert             !< applied nitrogen fertilizer \f$(g N m^{-2} cropland day^{-1}\f$
    real, dimension(ilg,iccp1) :: ndep_nh4              !< deposition influx into the Ammonium pool for individual PFTs + bareground \f$(g N m^{-2} day^{-1}\f$
    real, dimension(ilg,iccp1) :: ndep_no3              !< deposition influx into the Nitrate pool for individual PFTs + bareground \f$(g N m^{-2} day^{-1}\f$
    real, dimension(ilg,icc) :: ndemandveg_wp_npp     !< whole plant npp-based nitrogen demand for each of the 9 ctem pfts (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nuptakeveg_p_nh4      !< passive nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nuptakeveg_p_no3      !< passive no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nuptakeveg_a_actl_nh4 !< actual active nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nuptakeveg_a_actl_no3 !< actual active no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nleafns2sveg          !< nitrogen flux from non-structural to structural leaf pool (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nstemns2sveg          !< nitrogen flux from non-structural to structural stem pool (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nrootns2sveg          !< nitrogen flux from non-structural to structural root pool (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nallocveg_l           !< nitrogen allocation to leaves for individual PFTs (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nallocveg_s           !< nitrogen allocation to stem for individual PFTs (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nallocveg_r           !< nitrogen allocation to root for individual PFTs (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nresorpedveg_s        !< resorped N from leaves to be allocated to stem (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nresorpedveg_r        !< resorped N from leaves to be allocated to root (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nre_allocveg_s2l      !< reallocated N from S to L during leaf out period (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nre_allocveg_r2l      !< reallocated N from R to L during leaf out period (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nlitrveg_l            !< leaf N litterfall (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nlitrveg_s            !< stem N litterfall (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: nlitrveg_r            !< root N litterfall (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: gl2bl_grass_nflux     !< N flux from ngleafmas to nbleafmas (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: c2nveg_l              !< simulated C:N ratio for leaves (\f$g C/g N\f$)
    real, dimension(ilg,icc) :: c2nveg_s              !< simulated C:N ratio for stem (\f$g C/g N\f$)
    real, dimension(ilg,icc) :: c2nveg_r              !< simulated C:N ratio for roots (\f$g C/g N\f$)
    real, dimension(ilg,icc) :: c2nveg_wp             !< simulated C:N ratio for the whole plant (\f$g C/g N\f$)
    real, dimension(ilg,iccp1) :: c2nveg_litr           !< simulated C:N ratio for litter mass (\f$g C/g N\f$)
    real, dimension(ilg,iccp1) :: c2nveg_humus          !< simulated C:N ratio for humus mass (\f$g C/g N\f$)
    real, dimension(ilg,iccp1) :: nhumtrsveg            !< N humification for individual PFTs + bare (\f$g N/m^2 day\f$)
    real, dimension(ilg,iccp1) :: nmineralveg_litr      !< N mineralization from litter pool (\f$g N/m^2 day\f$)
    real, dimension(ilg,iccp1) :: nmineralveg_humus     !< N mineralization from organic soil pool (\f$g N/m^2 day\f$)
    real, dimension(ilg,iccp1) :: nimmobilveg_nh4       !< N immobilization from NH4+ pool to soilnmas (\f$g N/m^2 day\f$)
    real, dimension(ilg,iccp1) :: nimmobilveg_no3       !< N immobilization from NO3- pool to soilnmas (\f$g N/m^2 day\f$)
    real, dimension(ilg,iccp1) :: fNnetlandveg          !< net terrestrial N flux (\f$g N/m^2 day\f$)
    real, dimension(ilg,icc) :: redcoeff_vcmax        !< Reduction coeff. passed to the Photosynthesis subroutine

    integer, dimension(ilg) :: ipeatland !< Peatland flag: 0 = not a peatland, 1 = bog, 2 = fen
    real, dimension(ilg) :: peatdep      !< Depth of peat column (m)
    real, dimension(ilg) :: anmoss     !< net photosynthetic rate of moss (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: rmlmoss    !< maintenance respiration rate of moss (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: gppmoss    !< gross primaray production of moss (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: nppmoss    !< net primary production of moss (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: armoss     !< autotrophic respiration of moss (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: litrmsmoss !< moss litter mass, \f$kg C/m^2\f$
    real, dimension(ilg) :: Cmossmas   !< C in moss biomass, \f$kg C/m^2\f$
    real, dimension(ilg) :: dmoss      !< depth of living moss (m)
    real, dimension(ilg) :: peatSoilC  !< peat soil C mass, \f$kg C/m^2\f$
    real, dimension(ilg) :: pdd        !< peatland degree days above 0 deg C.
    real, dimension(ilg) :: ancsmoss   !< moss net photosynthesis in canopy snow subarea (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: angsmoss   !< moss net photosynthesis in snow ground subarea (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: ancmoss    !< moss net photosynthesis in canopy ground subarea (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: angmoss    !< moss net photosynthesis in bare ground subarea (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: rmlcsmoss  !< moss maintenance respiration in canopy snow subarea (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: rmlgsmoss  !< moss maintenance respiration in ground snow subarea (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: rmlcmoss   !< moss maintenance respiration in canopy ground subarea (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg) :: rmlgmoss   !< moss maintenance respiration in bare ground subarea (\f$\mu mol CO2 m^{-2} s^{-1}\f$)

    real, dimension(ilg,iccp1) :: nbpveg     !< net biome productity for bare fraction OR net biome productity for each pft
    real, dimension(ilg,iccp1) :: nppveg     !< npp for individual pfts, (\f$\mu mol CO2 m^{-2} s^{-1}\f$)
    real, dimension(ilg,iccp1) :: hetroresveg !<
    real, dimension(ilg,icc) :: autoresveg !<
    real, dimension(ilg,iccp2,ignd) :: litresveg  !<
    real, dimension(ilg,iccp2,ignd) :: soilcresveg !<
    real, dimension(ilg,iccp2,ignd) :: humiftrsveg !<
    real, dimension(ilg,icc) :: rmlvegacc  !<
    real, dimension(ilg,icc) :: rmsveg     !< stem maintenance resp. rate for each pft
    real, dimension(ilg,icc) :: rmrveg     !< root maintenance resp. rate for each pft
    real, dimension(ilg,icc) :: rgveg      !< growth resp. rate for each pft
    real, dimension(ilg,icc) :: litrfallveg !< litter fall for each pft (\f$\mu mol CO_2 m^{-2} s^{-1}\f$)
    real, dimension(ilg,icc) :: reprocost   !< Cost of making reproductive tissues, only non-zero when NPP is positive (\f$\mu mol CO_2 m^{-2} s^{-1}\f$)

    real, dimension(ilg,icc) :: rothrlos !< root death as crops are harvested, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: pfcancmx !< previous year's fractional coverages of pfts
    real, dimension(ilg,icc) :: nfcancmx !< next year's fractional coverages of pfts
    real, dimension(ilg,ican) :: alvsctm  !<
    real, dimension(ilg,ican) :: paic     !< plant area index for class' 4 pfts. this is the sum of leaf
    !< area index and stem area index.
    real, dimension(ilg,ican) :: slaic    !< storage lai. this will be used as min. lai that class sees
    !< so that it doesn't blow up in its stomatal conductance calculations.
    real, dimension(ilg,ican) :: alirctm  !<
    real, dimension(ilg)   :: cfluxcg  !<
    real, dimension(ilg)   :: cfluxcs  !<
    real, dimension(ilg)   :: CFLUX_GA !< Product of surface drag coefficient and wind speed \f$[m s^{-1} ]\f$
    real, dimension(ilg)   :: USTARBS_GA !< Friction velocity to be used in nitrogen volatilization  \f$[m s^{-1} ]\f$
    real, dimension(ilg)   :: ROFB     !< Base flow from bottom of soil column \f$[kg m^{-2} s^{-1} ]\f$
    real, dimension(ilg)   :: dstcemls3 !< carbon emission losses due to disturbance (fire at present) from litter pool
    real, dimension(ilg,icc) :: anveg    !< net photosynthesis rate for each pft
    real, dimension(ilg,icc) :: rmlveg   !< leaf maintenance resp. rate for each pft

    real, dimension(ilg) :: twarmm            !< temperature of the warmest month (c)
    real, dimension(ilg) :: tcoldm            !< temperature of the coldest month (c)
    real, dimension(ilg) :: gdd5              !< growing degree days above 5 c
    real, dimension(ilg) :: aridity           !< aridity index, ratio of potential evaporation to precipitation
    real, dimension(ilg) :: srplsmon          !< number of months in a year with surplus water i.e. precipitation more than potential evaporation
    real, dimension(ilg) :: defctmon          !< number of months in a year with water deficit i.e. precipitation less than potential evaporation
    real, dimension(ilg) :: anndefct          !< annual water deficit (mm)
    real, dimension(ilg) :: annsrpls          !< annual water surplus (mm)
    real, dimension(ilg) :: annpcp            !< annual precipitation (mm)
    real, dimension(ilg) :: dry_season_length !< length of dry season (months)
    integer, dimension(ilg) :: colddays_leaffall !< cold days counter for tracking days below a certain
    !< temperature threshold for ndl dcd.
    integer, dimension(ilg) :: colddays_harvest !< cold days counter for tracking days below a certain
    !< temperature threshold for crop.

    ! These go into CTEM and are used to keep track of the bioclim limits.
    real, dimension(ilg) :: tcurm     !< temperature of the current month (c)
    real, dimension(ilg) :: srpcuryr  !< water surplus for the current year
    real, dimension(ilg) :: dftcuryr  !< water deficit for the current year
    real, dimension(12,ilg) :: tmonth  !< monthly temperatures
    real, dimension(ilg) :: anpcpcur  !< annual precipitation for current year (mm)
    real, dimension(ilg) :: anpecur   !< annual potential evaporation for current year (mm)
    real, dimension(ilg) :: gdd5cur   !< growing degree days above 5 c for current year
    real, dimension(ilg) :: surmncur  !< number of months with surplus water for current year
    real, dimension(ilg) :: defmncur  !< number of months with water deficit for current year
    real, dimension(ilg) :: srplscur  !< water surplus for the current month
    real, dimension(ilg) :: defctcur  !< water deficit for the current month

    real, dimension(ilg,icc) :: geremort !< growth efficiency related mortality (1/day)
    real, dimension(ilg,icc) :: intrmort !< intrinsic (age related) mortality (1/day)
    real, dimension(ilg,icc) :: lambda   !< Used to determine the colonization rate
    real, dimension(ilg,icc) :: cc       !< colonization rate & mortality rate
    real, dimension(ilg,icc) :: mm       !< colonization rate & mortality rate

    logical, dimension(ilg,icc) :: pftexist !< logical array indicating pfts exist (t) or not (f)
    integer, dimension(ilg,icc) :: lfstatus !< leaf phenology status
    integer, dimension(ilg,icc) :: pandays  !< days with positive net photosynthesis (an) for use in
    !< the phenology subroutine
    real, dimension(ilg) :: grclarea      !< area of the grid cell, \f$km^2\f$

    integer, dimension(ilg) :: altotcount_ctm ! nlat  !< Counter used for calculating total albedo
    real, dimension(ilg,icc)  :: todfrac  !(ilg,icc)   !< Max. fractional coverage of ctem's 9 pfts by the end of the day, for use by land use subroutine
    real, dimension(ilg)    :: fsinacc_gat !(ilg)    !<
    real, dimension(ilg)    :: flutacc_gat !(ilg)    !<
    real, dimension(ilg)    :: flinacc_gat !(ilg)    !<
    ! real, dimension(ilg)    :: pregacc_gat !(ilg)    !<
    real, dimension(ilg)    :: altotacc_gat !(ilg)   !<
    real, dimension(ilg)    :: netrad_gat !(ilg)     !<
    real, dimension(ilg)    :: preacc_gat !(ilg)     !<
    real, dimension(ilg)    :: sdepgat !(ilg)        !<
    !     real, dimension(ilg,ignd)  :: rgmgat !(ilg,ignd)    !<
    real, dimension(ilg,ignd)  :: sandgat !(ilg,ignd)   !<
    real, dimension(ilg,ignd)  :: claygat !(ilg,ignd)   !<
    real, dimension(ilg,ignd)  :: orgmgat !(ilg,ignd)   !<
    real, dimension(ilg)    :: xdiffusgat !(ilg)
    real, dimension(ilg)    :: faregat !(ilg)

    real, dimension(ilg,icc) :: lygleafmasmax       !< last year maximum of the gleafmas
    real, dimension(ilg,icc) :: lystemmassmax       !< last year maximum of the stemmass
    real, dimension(ilg,icc) :: lyrootmassmax       !< last year maximum of the rootmass
    real, dimension(ilg,icc) :: lmaxt, smaxt, rmaxt !< temp vars to find previous year C pool

  end type veg_gat

  type (veg_gat), save, target :: vgat

  !=================================================================================
  type tracersType
    !   Simple tracer variables. Only written to if useTracer > 0.

    ! NOTE: Units may vary depending on the tracer used, see convertTracerUnits in tracer.f90

    ! Pools:
    ! allocated with nlat, nmos, ...:
    real, dimension(nlat,nmos) :: mossCMassrot      !< Tracer mass in moss biomass, \f$kg C/m^2\f$
    real, dimension(nlat,nmos) :: mossLitrMassrot   !< Tracer mass in moss litter, \f$kg C/m^2\f$
    real, dimension(nlat,nmos) :: tracerCO2rot     !< Atmopspheric tracer CO2 concentration (units vary)

    ! allocated with nlat, nmos, icc:
    real, dimension(nlat,nmos,icc) :: gLeafMassrot      !< Tracer mass in the green leaf pool for each of the CTEM pfts, \f$kg C/m^2\f$
    real, dimension(nlat,nmos,icc) :: bLeafMassrot      !< Tracer mass in the brown leaf pool for each of the CTEM pfts, \f$kg C/m^2\f$
    real, dimension(nlat,nmos,icc) :: stemMassrot       !< Tracer mass in the stem for each of the CTEM pfts, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,icc) :: rootMassrot       !< Tracer mass in the roots for each of the CTEM pfts, \f$kg c/m^2\f$
    ! allocated with nlat, nmos, iccp2, ignd:
    real, dimension(nlat,nmos,iccp2,ignd) :: litrMassrot       !< Tracer mass in the litter pool for each of the CTEM pfts + bareground and LUC products, \f$kg c/m^2\f$
    real, dimension(nlat,nmos,iccp2,ignd) :: soilCMassrot      !< Tracer mass in the soil carbon pool for each of the CTEM pfts + bareground and LUC products, \f$kg c/m^2\f$

    ! allocated with ilg, ...:
    real, dimension(ilg) :: mossCMassgat      !< Tracer mass in moss biomass, \f$kg C/m^2\f$
    real, dimension(ilg) :: mossLitrMassgat   !< Tracer mass in moss litter, \f$kg C/m^2\f$
    real, dimension(ilg) :: tracerCO2gat     !< Atmopspheric tracer CO2 concentration (units vary)
    ! allocated with nlat, nmos, icc:
    real, dimension(ilg,icc) :: gLeafMassgat      !< Tracer mass in the green leaf pool for each of the CTEM pfts, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: bLeafMassgat      !< Tracer mass in the brown leaf pool for each of the CTEM pfts, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: stemMassgat       !< Tracer mass in the stem for each of the CTEM pfts, \f$kg c/m^2\f$
    real, dimension(ilg,icc) :: rootMassgat       !< Tracer mass in the roots for each of the CTEM pfts, \f$kg c/m^2\f$
    ! allocated with nlat, nmos, iccp2, ignd:
    real, dimension(ilg,iccp2,ignd) :: litrMassgat       !< Tracer mass in the litter pool for each of the CTEM pfts + bareground and LUC products, \f$kg c/m^2\f$
    real, dimension(ilg,iccp2,ignd) :: soilCMassgat      !< Tracer mass in the soil carbon pool for each of the CTEM pfts + bareground and LUC products, \f$kg c/m^2\f$

  end type tracersType

  type (tracersType), save, target :: tracer

  !=================================================================================
  !> CTEM's variables per tile
  type ctem_tile_level

    !   Tile-level variables (denoted by an ending of "_t")

    real, dimension(ilg) :: fsnowacc_t       !<
    real, dimension(ilg) :: CFLUX_GAacc_t    !<daily accu. boundary layer aerodynamic conductance \f$[m day^{-1} ]\f$
    real, dimension(ilg) :: USTARBS_GAacc_t  !<daily accu. friction velocity to be used in nitrogen volatilization  \f$[m day^{-1} ]\f$
    real, dimension(ilg) :: ROFBacc_t        !<daily accu. base flow from bottom of soil column \f$[kg m^{-2} day^{-1} ]\f$
    real, dimension(ilg) :: tcansacc_t       !<
    real, dimension(ilg) :: tcanoaccgat_t    !<
    real, dimension(ilg) :: taaccgat_t       !<
    real, dimension(ilg) :: uvaccgat_t       !<
    real, dimension(ilg) :: vvaccgat_t       !<
    real, dimension(ilg) :: anmossac_t       !< daily averaged moss net photosynthesis accumulated (\f$\mu mol /m^2 /s\f$)
    real, dimension(ilg) :: rmlmossac_t      !< daily averaged moss maintainence respiration (\f$\mu mol /m^2 /s\f$)
    real, dimension(ilg) :: gppmossac_t      !< daily averaged gross primary production (\f$\mu mol /m^2 /s\f$)

    ! allocated with ilg, ignd:
    real, dimension(ilg,ignd) :: QFCacc_t    !< daily accu. water removed from soil layers by transpiration \f$[kg m^{-2} day^{-1}]\f$
    real, dimension(ilg,ignd) :: tbaraccgat_t !<
    real, dimension(ilg,ignd) :: thliqacc_t  !<
    real, dimension(ilg,ignd) :: thiceacc_t  !< Added in place of YW's thicaccgat_m. EC Dec 23 2016.

    ! allocated with ilg, icc:
    real, dimension(ilg,icc) :: ancgvgac_t  !<
    real, dimension(ilg,icc) :: rmlcgvga_t  !<

    real, dimension(ilg,nmos) :: leafns2s_t      !<
    real, dimension(ilg,nmos) :: stemns2s_t      !<
    real, dimension(ilg,nmos) :: rootns2s_t      !<
    real, dimension(ilg,nmos) :: re_alloc_s2l_t  !<
    real, dimension(ilg,nmos) :: re_alloc_r2l_t  !<
    real, dimension(ilg,nmos) :: re_alloc_sr2l_t !<
    real, dimension(ilg,nmos) :: bnf_tot_t     !<
    real, dimension(ilg,nmos) :: bnf_s_Cveg_t     !<
    real, dimension(ilg,nmos) :: bnf_free_t   !<
    real, dimension(ilg,nmos) :: bnf_ant_t   !<
    real, dimension(ilg,nmos) :: bnf_nat_t   !<
    real, dimension(ilg,nmos) :: nstress_t         !<
    real, dimension(ilg,nmos) :: nitrif_t        !<
    real, dimension(ilg,nmos) :: no_nit_t        !<
    real, dimension(ilg,nmos) :: no_denit_t      !<
    real, dimension(ilg,nmos) :: no_nitdenit_t   !<
    real, dimension(ilg,nmos) :: n2o_nit_t       !<
    real, dimension(ilg,nmos) :: n2o_denit_t     !<
    real, dimension(ilg,nmos) :: n2o_nitdenit_t  !<
    real, dimension(ilg,nmos) :: n2_denit_t      !<
    real, dimension(ilg,nmos) :: nvol_t          !<
    real, dimension(ilg,nmos) :: nleach_t        !<
    real, dimension(ilg,nmos) :: appl_fert_t     !<
    real, dimension(ilg,nmos) :: ndep_nh4_t      !<
    real, dimension(ilg,nmos) :: ndep_no3_t      !<
    real, dimension(ilg,nmos) :: ndemand_wp_npp_t!<
    real, dimension(ilg,nmos) :: nuptake_p_nh4_t !<
    real, dimension(ilg,nmos) :: nuptake_p_no3_t !<
    real, dimension(ilg,nmos) :: nuptake_a_actl_nh4_t !<
    real, dimension(ilg,nmos) :: nuptake_a_actl_no3_t !<
    real, dimension(ilg,nmos) :: nleafns2s_t     !<
    real, dimension(ilg,nmos) :: nstemns2s_t     !<
    real, dimension(ilg,nmos) :: nrootns2s_t     !<
    real, dimension(ilg,nmos) :: nalloc_l_t      !<
    real, dimension(ilg,nmos) :: nalloc_s_t      !<
    real, dimension(ilg,nmos) :: nalloc_r_t      !<
    real, dimension(ilg,nmos) :: nresorped_s_t   !<
    real, dimension(ilg,nmos) :: nresorped_r_t   !<
    real, dimension(ilg,nmos) :: nre_alloc_s2l_t !<
    real, dimension(ilg,nmos) :: nre_alloc_r2l_t !<
    real, dimension(ilg,nmos) :: nlitr_l_t       !<
    real, dimension(ilg,nmos) :: nlitr_s_t       !<
    real, dimension(ilg,nmos) :: nlitr_r_t       !<
    real, dimension(ilg,nmos) :: gl2bl_grass_nflux_t !<
    real, dimension(ilg,nmos) :: c2n_l_t         !<
    real, dimension(ilg,nmos) :: c2n_s_t         !<
    real, dimension(ilg,nmos) :: c2n_r_t         !<
    real, dimension(ilg,nmos) :: c2n_wp_t        !<
    real, dimension(ilg,nmos) :: c2n_litr_t      !<
    real, dimension(ilg,nmos) :: c2n_humus_t     !<
    real, dimension(ilg,nmos) :: nhumtrs_t       !<
    real, dimension(ilg,nmos) :: nmineral_litr_t !<
    real, dimension(ilg,nmos) :: nmineral_humus_t!<
    real, dimension(ilg,nmos) :: nimmobil_nh4_t  !<
    real, dimension(ilg,nmos) :: nimmobil_no3_t  !<
    real, dimension(ilg,nmos) :: fNnetland_t     !<
    real, dimension(ilg,nmos) :: vcmax0_t        !<

  end type ctem_tile_level

  type (ctem_tile_level), save, target :: ctem_tile

  !=================================================================================
  !> CTEM's variables monthly averaged (per pft)
  type ctem_monthly

    !     Tile-level monthly variables (denoted by name ending in "_mo_t")

    ! allocated with nlat, nmos, icc/iccp1/iccp2:

    real, dimension(nlat,nmos,icc) :: laimaxg_mo    !<
    real, dimension(nlat,nmos,icc) :: gleafmas_mo   !<
    real, dimension(nlat,nmos,icc) :: gleafmas_NS_mo !<
    real, dimension(nlat,nmos,icc) :: gleafmass_mo  !<
    real, dimension(nlat,nmos,icc) :: stemmass_mo   !<
    real, dimension(nlat,nmos,icc) :: stemmass_NS_mo !<
    real, dimension(nlat,nmos,icc) :: stemmasss_mo  !<
    real, dimension(nlat,nmos,icc) :: rootmass_mo   !<
    real, dimension(nlat,nmos,icc) :: rootmass_NS_mo !<
    real, dimension(nlat,nmos,icc) :: rootmasss_mo  !<    
    real, dimension(nlat,nmos,icc) :: rootdpth_mo   !<
    real, dimension(nlat,nmos,icc) :: litrfallveg_mo !<
    real, dimension(nlat,nmos,iccp2) :: humiftrsveg_mo !<
    real, dimension(nlat,nmos,icc) :: npp_mo        !<
    real, dimension(nlat,nmos,icc) :: gpp_mo        !<
    real, dimension(nlat,nmos,icc) :: vcmax0_mo     !<
    real, dimension(nlat,nmos,icc) :: vgbiomas_mo   !<
    real, dimension(nlat,nmos,icc) :: autores_mo    !<
    real, dimension(nlat,nmos,icc) :: soilres_mo    !<
    real, dimension(nlat,nmos,iccp1) :: totcmass_mo   !<
    real, dimension(nlat,nmos,iccp1) :: nep_mo        !<
    real, dimension(nlat,nmos,iccp1) :: hetrores_mo   !<
    real, dimension(nlat,nmos,iccp1) :: nbp_mo        !<
    real, dimension(nlat,nmos,icc) :: emit_co2_mo  !<
    real, dimension(nlat,nmos,icc) :: emit_co_mo   !<
    real, dimension(nlat,nmos,icc) :: emit_ch4_mo  !<
    real, dimension(nlat,nmos,icc) :: emit_nmhc_mo !<
    real, dimension(nlat,nmos,icc) :: emit_h2_mo   !<
    real, dimension(nlat,nmos,icc) :: emit_nox_mo  !<
    real, dimension(nlat,nmos,icc) :: emit_n2o_mo  !<
    real, dimension(nlat,nmos,icc) :: emit_pm25_mo !<
    real, dimension(nlat,nmos,icc) :: emit_tpm_mo  !<
    real, dimension(nlat,nmos,icc) :: emit_tc_mo   !<
    real, dimension(nlat,nmos,icc) :: emit_oc_mo   !<
    real, dimension(nlat,nmos,icc) :: emit_bc_mo   !<
    real, dimension(nlat,nmos,icc) :: burnfrac_mo  !<
    real, dimension(nlat,nmos,icc) :: bterm_mo     !<
    real, dimension(nlat,nmos,icc) :: mterm_mo     !<
    real, dimension(nlat,nmos,icc) :: smfuncveg_mo !<
    ! allocated with nlat, nmos, icc/iccp1/iccp2, ignd:

    real, dimension(nlat,nmos,iccp1) :: nh4_mass_mo    !<
    real, dimension(nlat,nmos,iccp1) :: no3_mass_mo    !<
    real, dimension(nlat,nmos,icc) :: ngleafmas_mo   !<
    real, dimension(nlat,nmos,icc) :: ngleafmas_NS_mo !<
    real, dimension(nlat,nmos,icc) :: ngleafmass_mo  !<
    real, dimension(nlat,nmos,icc) :: nbleafmas_mo   !<
    real, dimension(nlat,nmos,icc) :: nstemmass_mo   !<
    real, dimension(nlat,nmos,icc) :: nstemmass_NS_mo !<
    real, dimension(nlat,nmos,icc) :: nstemmasss_mo  !<
    real, dimension(nlat,nmos,icc) :: nrootmass_mo   !<
    real, dimension(nlat,nmos,icc) :: nrootmass_NS_mo !<
    real, dimension(nlat,nmos,icc) :: nrootmasss_mo  !<
    real, dimension(nlat,nmos,iccp2) :: nlitrmass_mo   !<
    real, dimension(nlat,nmos,iccp2) :: soilnmas_mo    !<
    real, dimension(nlat,nmos,icc) :: nvgbiomas_mo   !<
    real, dimension(nlat,nmos,iccp2,ignd) :: litrmass_mo   !<
    real, dimension(nlat,nmos,iccp2,ignd) :: soilcmas_mo   !<
    real, dimension(nlat,nmos,iccp2,ignd) :: litres_mo     !<
    real, dimension(nlat,nmos,iccp2,ignd) :: soilcres_mo   !<
    real, dimension(nlat,nmos,icc) :: leafns2s_mo      !<
    real, dimension(nlat,nmos,icc) :: stemns2s_mo      !<
    real, dimension(nlat,nmos,icc) :: rootns2s_mo      !<
    real, dimension(nlat,nmos,icc) :: re_alloc_s2l_mo  !<
    real, dimension(nlat,nmos,icc) :: re_alloc_r2l_mo  !<
    real, dimension(nlat,nmos,icc) :: re_alloc_sr2l_mo !<
    real, dimension(nlat,nmos,iccp1) :: bnf_tot_mo     !<
    real, dimension(nlat,nmos,icc) :: bnf_s_Cveg_mo     !<
    real, dimension(nlat,nmos,iccp1) :: bnf_free_mo     !<
    real, dimension(nlat,nmos,icc) :: bnf_ant_mo     !<
    real, dimension(nlat,nmos,icc) :: bnf_nat_mo     !<
    real, dimension(nlat,nmos,icc) :: nstress_mo
    real, dimension(nlat,nmos,iccp1) :: nitrif_mo        !<
    real, dimension(nlat,nmos,iccp1) :: no_nit_mo        !<
    real, dimension(nlat,nmos,iccp1) :: no_denit_mo      !<
    real, dimension(nlat,nmos,iccp1) :: no_nitdenit_mo   !<
    real, dimension(nlat,nmos,iccp1) :: n2o_nit_mo       !<
    real, dimension(nlat,nmos,iccp1) :: n2o_denit_mo     !<
    real, dimension(nlat,nmos,iccp1) :: n2o_nitdenit_mo  !<
    real, dimension(nlat,nmos,iccp1) :: n2_denit_mo      !<
    real, dimension(nlat,nmos,iccp1) :: nvol_mo          !<
    real, dimension(nlat,nmos,iccp1) :: nleach_mo        !<
    real, dimension(nlat,nmos,iccp1) :: appl_fert_mo     !<
    real, dimension(nlat,nmos,iccp1) :: ndep_nh4_mo      !<
    real, dimension(nlat,nmos,iccp1) :: ndep_no3_mo      !<
    real, dimension(nlat,nmos,icc) :: ndemand_wp_npp_mo!<
    real, dimension(nlat,nmos,icc) :: nuptake_p_nh4_mo !<
    real, dimension(nlat,nmos,icc) :: nuptake_p_no3_mo !<
    real, dimension(nlat,nmos,icc) :: nuptake_a_actl_nh4_mo !<
    real, dimension(nlat,nmos,icc) :: nuptake_a_actl_no3_mo !<
    real, dimension(nlat,nmos,icc) :: nleafns2s_mo     !<
    real, dimension(nlat,nmos,icc) :: nstemns2s_mo     !<
    real, dimension(nlat,nmos,icc) :: nrootns2s_mo     !<
    real, dimension(nlat,nmos,icc) :: nalloc_l_mo      !<
    real, dimension(nlat,nmos,icc) :: nalloc_s_mo      !<
    real, dimension(nlat,nmos,icc) :: nalloc_r_mo      !<
    real, dimension(nlat,nmos,icc) :: nresorped_s_mo   !<
    real, dimension(nlat,nmos,icc) :: nresorped_r_mo   !<
    real, dimension(nlat,nmos,icc) :: nre_alloc_s2l_mo !<
    real, dimension(nlat,nmos,icc) :: nre_alloc_r2l_mo !<
    real, dimension(nlat,nmos,icc) :: nlitr_l_mo       !<
    real, dimension(nlat,nmos,icc) :: nlitr_s_mo       !<
    real, dimension(nlat,nmos,icc) :: nlitr_r_mo       !<
    real, dimension(nlat,nmos,icc) :: gl2bl_grass_nflux_mo !<
    real, dimension(nlat,nmos,icc) :: c2n_l_mo         !<
    real, dimension(nlat,nmos,icc) :: c2n_s_mo         !<
    real, dimension(nlat,nmos,icc) :: c2n_r_mo         !<
    real, dimension(nlat,nmos,icc) :: c2n_wp_mo        !<
    real, dimension(nlat,nmos,iccp1) :: c2n_litr_mo      !<
    real, dimension(nlat,nmos,iccp1) :: c2n_humus_mo     !<
    real, dimension(nlat,nmos,iccp1) :: nhumtrs_mo       !<
    real, dimension(nlat,nmos,iccp1) :: nmineral_litr_mo !<
    real, dimension(nlat,nmos,iccp1) :: nmineral_humus_mo!<
    real, dimension(nlat,nmos,iccp1) :: nimmobil_nh4_mo  !<
    real, dimension(nlat,nmos,iccp1) :: nimmobil_no3_mo  !<
    real, dimension(nlat,nmos,iccp1) :: fNnetland_mo     !<

  end type ctem_monthly

  type (ctem_monthly), save, target :: ctem_mo

  !=================================================================================
  !> CTEM's grid average monthly values
  type ctem_gridavg_monthly

    !  Grid averaged monthly variables (denoted by name ending in "_mo_g")

    ! allocated with nlat:
    real, dimension(nlat) :: laimaxg_mo_g  !<
    real, dimension(nlat) :: gleafmas_mo_g !<
    real, dimension(nlat) :: gleafmas_NS_mo_g !<
    real, dimension(nlat) :: gleafmass_mo_g !<
    real, dimension(nlat) :: stemmass_mo_g !<
    real, dimension(nlat) :: stemmass_NS_mo_g !<
    real, dimension(nlat) :: stemmasss_mo_g  !<
    real, dimension(nlat) :: rootmass_mo_g !<
    real, dimension(nlat) :: rootmass_NS_mo_g  !<
    real, dimension(nlat) :: rootmasss_mo_g   !<
    real, dimension(nlat) :: nh4_mass_mo_g    !<
    real, dimension(nlat) :: no3_mass_mo_g    !<
    real, dimension(nlat) :: ngleafmas_mo_g   !<
    real, dimension(nlat) :: ngleafmas_NS_mo_g !<
    real, dimension(nlat) :: ngleafmass_mo_g  !<
    real, dimension(nlat) :: nbleafmas_mo_g   !<
    real, dimension(nlat) :: nstemmass_mo_g   !<
    real, dimension(nlat) :: nstemmass_NS_mo_g !<
    real, dimension(nlat) :: nstemmasss_mo_g  !<
    real, dimension(nlat) :: nrootmass_mo_g   !<
    real, dimension(nlat) :: nrootmass_NS_mo_g !<
    real, dimension(nlat) :: nrootmasss_mo_g  !<
    real, dimension(nlat) :: nlitrmass_mo_g   !<
    real, dimension(nlat) :: soilnmas_mo_g    !<
    real, dimension(nlat) :: nvgbiomas_mo_g   !<

    real, dimension(nlat) :: litrfall_mo_g !<
    real, dimension(nlat) :: humiftrs_mo_g !<
    real, dimension(nlat) :: npp_mo_g      !<
    real, dimension(nlat) :: gpp_mo_g      !<
    real, dimension(nlat) :: vcmax0_mo_g   !<
    real, dimension(nlat) :: nep_mo_g      !<
    real, dimension(nlat) :: nbp_mo_g      !<
    real, dimension(nlat) :: hetrores_mo_g !<
    real, dimension(nlat) :: autores_mo_g  !<
    real, dimension(nlat) :: soilres_mo_g  !<
    real, dimension(nlat) :: vgbiomas_mo_g !<
    real, dimension(nlat) :: totcmass_mo_g !<
    real, dimension(nlat) :: emit_co2_mo_g !<
    real, dimension(nlat) :: emit_co_mo_g  !<
    real, dimension(nlat) :: emit_ch4_mo_g !<
    real, dimension(nlat) :: emit_nmhc_mo_g !<
    real, dimension(nlat) :: emit_h2_mo_g  !<
    real, dimension(nlat) :: emit_nox_mo_g !<
    real, dimension(nlat) :: emit_n2o_mo_g !<
    real, dimension(nlat) :: emit_pm25_mo_g !<
    real, dimension(nlat) :: emit_tpm_mo_g !<
    real, dimension(nlat) :: emit_tc_mo_g  !<
    real, dimension(nlat) :: emit_oc_mo_g  !<
    real, dimension(nlat) :: emit_bc_mo_g  !<
    real, dimension(nlat) :: smfuncveg_mo_g !<
    real, dimension(nlat) :: luc_emc_mo_g  !<
    real, dimension(nlat) :: lucltrin_mo_g !<
    real, dimension(nlat) :: lucsocin_mo_g !<
    real, dimension(nlat) :: burnfrac_mo_g !<
    real, dimension(nlat) :: bterm_mo_g    !<
    real, dimension(nlat) :: lterm_mo_g    !<
    real, dimension(nlat) :: mterm_mo_g    !<
    real, dimension(nlat) :: ch4WetSpec_mo_g  !<
    real, dimension(nlat) :: wetfdyn_mo_g  !<
    real, dimension(nlat) :: wetfpres_mo_g  !<
    real, dimension(nlat) :: ch4WetDyn_mo_g  !<
    real, dimension(nlat) :: ch4soills_mo_g !<
    real, dimension(nlat) :: cProduct_mo_g          !< Carbon in the LUC product pools (litter and soil C iccp2 position) \f$[kg C m^{-2}]\f$
    real, dimension(nlat) :: nProduct_mo_g          !< Nitrogen in the LUC product pools (litter and soil N iccp2 position) \f$[g N m^{-2}]\f$
    real, dimension(nlat) :: fProductDecomp_mo_g    !< Respiration of carbon from the LUC product pools (litter and soil C iccp2 position) \f$[kg C m^{-2} s^{-1}]\f$

    ! allocated with nlat, ignd:
    real, dimension(nlat,ignd) :: litrmass_mo_g !<
    real, dimension(nlat,ignd) :: soilcmas_mo_g !<
    real, dimension(nlat,ignd) :: litres_mo_g   !<
    real, dimension(nlat,ignd) :: soilcres_mo_g !<
    real, dimension(nlat) :: leafns2s_mo_g      !<
    real, dimension(nlat) :: stemns2s_mo_g      !<
    real, dimension(nlat) :: rootns2s_mo_g      !<
    real, dimension(nlat) :: re_alloc_s2l_mo_g  !<
    real, dimension(nlat) :: re_alloc_r2l_mo_g  !<
    real, dimension(nlat) :: re_alloc_sr2l_mo_g !<
    real, dimension(nlat) :: bnf_tot_mo_g     !<
    real, dimension(nlat) :: bnf_s_Cveg_mo_g     !<
    real, dimension(nlat) :: bnf_free_mo_g     !<
    real, dimension(nlat) :: bnf_ant_mo_g     !<
    real, dimension(nlat) :: bnf_nat_mo_g     !<
    real, dimension(nlat) :: nstress_mo_g
    real, dimension(nlat) :: nitrif_mo_g        !<
    real, dimension(nlat) :: no_nit_mo_g        !<
    real, dimension(nlat) :: no_denit_mo_g      !<
    real, dimension(nlat) :: no_nitdenit_mo_g   !<
    real, dimension(nlat) :: n2o_nit_mo_g       !<
    real, dimension(nlat) :: n2o_denit_mo_g     !<
    real, dimension(nlat) :: n2o_nitdenit_mo_g  !<
    real, dimension(nlat) :: n2_denit_mo_g      !<
    real, dimension(nlat) :: nvol_mo_g          !<
    real, dimension(nlat) :: nleach_mo_g        !<
    real, dimension(nlat) :: appl_fert_mo_g     !<
    real, dimension(nlat) :: ndep_nh4_mo_g      !<
    real, dimension(nlat) :: ndep_no3_mo_g      !<
    real, dimension(nlat) :: ndemand_wp_npp_mo_g!<
    real, dimension(nlat) :: nuptake_p_nh4_mo_g !<
    real, dimension(nlat) :: nuptake_p_no3_mo_g !<
    real, dimension(nlat) :: nuptake_a_actl_nh4_mo_g !<
    real, dimension(nlat) :: nuptake_a_actl_no3_mo_g !<
    real, dimension(nlat) :: nleafns2s_mo_g     !<
    real, dimension(nlat) :: nstemns2s_mo_g     !<
    real, dimension(nlat) :: nrootns2s_mo_g     !<
    real, dimension(nlat) :: nalloc_l_mo_g      !<
    real, dimension(nlat) :: nalloc_s_mo_g      !<
    real, dimension(nlat) :: nalloc_r_mo_g      !<
    real, dimension(nlat) :: nresorped_s_mo_g   !<
    real, dimension(nlat) :: nresorped_r_mo_g   !<
    real, dimension(nlat) :: nre_alloc_s2l_mo_g !<
    real, dimension(nlat) :: nre_alloc_r2l_mo_g !<
    real, dimension(nlat) :: nlitr_l_mo_g       !<
    real, dimension(nlat) :: nlitr_s_mo_g       !<
    real, dimension(nlat) :: nlitr_r_mo_g       !<
    real, dimension(nlat) :: gl2bl_grass_nflux_mo_g !<
    real, dimension(nlat) :: c2n_l_mo_g         !<
    real, dimension(nlat) :: c2n_s_mo_g         !<
    real, dimension(nlat) :: c2n_r_mo_g         !<
    real, dimension(nlat) :: c2n_wp_mo_g        !<
    real, dimension(nlat) :: c2n_litr_mo_g      !<
    real, dimension(nlat) :: c2n_humus_mo_g     !<
    real, dimension(nlat) :: nhumtrs_mo_g       !<
    real, dimension(nlat) :: nmineral_litr_mo_g !<
    real, dimension(nlat) :: nmineral_humus_mo_g!<
    real, dimension(nlat) :: nimmobil_nh4_mo_g  !<
    real, dimension(nlat) :: nimmobil_no3_mo_g  !<
    real, dimension(nlat) :: fNnetland_mo_g     !<

  end type ctem_gridavg_monthly

  type (ctem_gridavg_monthly), save, target :: ctem_grd_mo

  !=================================================================================
  !> CTEM's variables per tile monthly values
  type ctem_tileavg_monthly

    !     Tile-level monthly variables (denoted by name ending in "_mo_t")

    ! allocated with nlat, nmos:

    real, dimension(nlat,nmos) :: laimaxg_mo_t  !<
    real, dimension(nlat,nmos) :: gleafmas_mo_t    !<
    real, dimension(nlat,nmos) :: gleafmas_NS_mo_t  !<
    real, dimension(nlat,nmos) :: gleafmass_mo_t   !<
    real, dimension(nlat,nmos) :: stemmass_mo_t !<
    real, dimension(nlat,nmos) :: stemmass_NS_mo_t  !<
    real, dimension(nlat,nmos) :: stemmasss_mo_t   !<
    real, dimension(nlat,nmos) :: rootmass_mo_t !<
    real, dimension(nlat,nmos) :: rootmass_NS_mo_t !<
    real, dimension(nlat,nmos) :: rootmasss_mo_t   !<
    real, dimension(nlat,nmos) :: litrfall_mo_t !<
    real, dimension(nlat,nmos) :: humiftrs_mo_t !<
    real, dimension(nlat,nmos) :: npp_mo_t      !<
    real, dimension(nlat,nmos) :: gpp_mo_t      !<
    real, dimension(nlat,nmos) :: vcmax0_mo_t      !<
    real, dimension(nlat,nmos) :: vgbiomas_mo_t !<
    real, dimension(nlat,nmos) :: autores_mo_t  !<
    real, dimension(nlat,nmos) :: soilres_mo_t  !<
    real, dimension(nlat,nmos) :: totcmass_mo_t !<
    real, dimension(nlat,nmos) :: nh4_mass_mo_t    !<
    real, dimension(nlat,nmos) :: no3_mass_mo_t    !<
    real, dimension(nlat,nmos) :: ngleafmas_mo_t   !<
    real, dimension(nlat,nmos) :: ngleafmas_NS_mo_t !<
    real, dimension(nlat,nmos) :: ngleafmass_mo_t  !<
    real, dimension(nlat,nmos) :: nbleafmas_mo_t   !<
    real, dimension(nlat,nmos) :: nstemmass_mo_t   !<
    real, dimension(nlat,nmos) :: nstemmass_NS_mo_t !<
    real, dimension(nlat,nmos) :: nstemmasss_mo_t  !<
    real, dimension(nlat,nmos) :: nrootmass_mo_t   !<
    real, dimension(nlat,nmos) :: nrootmass_NS_mo_t !<
    real, dimension(nlat,nmos) :: nrootmasss_mo_t  !<
    real, dimension(nlat,nmos) :: nlitrmass_mo_t   !<
    real, dimension(nlat,nmos) :: soilnmas_mo_t    !<
    real, dimension(nlat,nmos) :: nvgbiomas_mo_t   !<
    real, dimension(nlat,nmos) :: nep_mo_t      !<
    real, dimension(nlat,nmos) :: hetrores_mo_t !<
    real, dimension(nlat,nmos) :: nbp_mo_t      !<
    real, dimension(nlat,nmos) :: emit_co2_mo_t !<
    real, dimension(nlat,nmos) :: emit_co_mo_t  !<
    real, dimension(nlat,nmos) :: emit_ch4_mo_t !<
    real, dimension(nlat,nmos) :: emit_nmhc_mo_t !<
    real, dimension(nlat,nmos) :: emit_h2_mo_t  !<
    real, dimension(nlat,nmos) :: emit_nox_mo_t !<
    real, dimension(nlat,nmos) :: emit_n2o_mo_t !<
    real, dimension(nlat,nmos) :: emit_pm25_mo_t !<
    real, dimension(nlat,nmos) :: emit_tpm_mo_t !<
    real, dimension(nlat,nmos) :: emit_tc_mo_t  !<
    real, dimension(nlat,nmos) :: emit_oc_mo_t  !<
    real, dimension(nlat,nmos) :: emit_bc_mo_t  !<
    real, dimension(nlat,nmos) :: burnfrac_mo_t !<
    real, dimension(nlat,nmos) :: smfuncveg_mo_t !<
    real, dimension(nlat,nmos) :: bterm_mo_t    !<
    real, dimension(nlat,nmos) :: luc_emc_mo_t  !<
    real, dimension(nlat,nmos) :: lterm_mo_t    !<
    real, dimension(nlat,nmos) :: lucsocin_mo_t !<
    real, dimension(nlat,nmos) :: mterm_mo_t    !<
    real, dimension(nlat,nmos) :: lucltrin_mo_t !<
    real, dimension(nlat,nmos) :: ch4WetSpec_mo_t  !<
    real, dimension(nlat,nmos) :: wetfdyn_mo_t  !<
    real, dimension(nlat,nmos) :: wetfpres_mo_t  !<
    real, dimension(nlat,nmos) :: ch4WetDyn_mo_t  !<
    real, dimension(nlat,nmos) :: ch4soills_mo_t !<
    real, dimension(nlat,nmos) :: wind_mo_t     !<
    real, dimension(nlat,nmos) :: fProductDecomp_mo_t    !< Respiration of carbon from the LUC product pools (litter and soil C iccp2 position) \f$[kg C m^{-2} s^{-1}]\f$

    ! allocated with nlat, nmos, ignd:
    real, dimension(nlat,nmos,ignd) :: litrmass_mo_t !<
    real, dimension(nlat,nmos,ignd) :: soilcmas_mo_t !<
    real, dimension(nlat,nmos,ignd) :: litres_mo_t   !<
    real, dimension(nlat,nmos,ignd) :: soilcres_mo_t !<
    real, dimension(nlat,nmos) :: leafns2s_mo_t      !<
    real, dimension(nlat,nmos) :: stemns2s_mo_t      !<
    real, dimension(nlat,nmos) :: rootns2s_mo_t      !<
    real, dimension(nlat,nmos) :: re_alloc_s2l_mo_t  !<
    real, dimension(nlat,nmos) :: re_alloc_r2l_mo_t  !<
    real, dimension(nlat,nmos) :: re_alloc_sr2l_mo_t !<
    real, dimension(nlat,nmos) :: bnf_tot_mo_t     !<
    real, dimension(nlat,nmos) :: bnf_s_Cveg_mo_t     !<
    real, dimension(nlat,nmos) :: bnf_free_mo_t     !<
    real, dimension(nlat,nmos) :: bnf_ant_mo_t     !<
    real, dimension(nlat,nmos) :: bnf_nat_mo_t     !<
    real, dimension(nlat,nmos) :: nstress_mo_t
    real, dimension(nlat,nmos) :: nitrif_mo_t        !<
    real, dimension(nlat,nmos) :: no_nit_mo_t        !<
    real, dimension(nlat,nmos) :: no_denit_mo_t      !<
    real, dimension(nlat,nmos) :: no_nitdenit_mo_t   !<
    real, dimension(nlat,nmos) :: n2o_nit_mo_t       !<
    real, dimension(nlat,nmos) :: n2o_denit_mo_t     !<
    real, dimension(nlat,nmos) :: n2o_nitdenit_mo_t  !<
    real, dimension(nlat,nmos) :: n2_denit_mo_t      !<
    real, dimension(nlat,nmos) :: nvol_mo_t          !<
    real, dimension(nlat,nmos) :: nleach_mo_t        !<
    real, dimension(nlat,nmos) :: appl_fert_mo_t     !<
    real, dimension(nlat,nmos) :: ndep_nh4_mo_t      !<
    real, dimension(nlat,nmos) :: ndep_no3_mo_t      !<
    real, dimension(nlat,nmos) :: ndemand_wp_npp_mo_t!<
    real, dimension(nlat,nmos) :: nuptake_p_nh4_mo_t !<
    real, dimension(nlat,nmos) :: nuptake_p_no3_mo_t !<
    real, dimension(nlat,nmos) :: nuptake_a_actl_nh4_mo_t !<
    real, dimension(nlat,nmos) :: nuptake_a_actl_no3_mo_t !<
    real, dimension(nlat,nmos) :: nleafns2s_mo_t     !<
    real, dimension(nlat,nmos) :: nstemns2s_mo_t     !<
    real, dimension(nlat,nmos) :: nrootns2s_mo_t     !<
    real, dimension(nlat,nmos) :: nalloc_l_mo_t      !<
    real, dimension(nlat,nmos) :: nalloc_s_mo_t      !<
    real, dimension(nlat,nmos) :: nalloc_r_mo_t      !<
    real, dimension(nlat,nmos) :: nresorped_s_mo_t   !<
    real, dimension(nlat,nmos) :: nresorped_r_mo_t   !<
    real, dimension(nlat,nmos) :: nre_alloc_s2l_mo_t !<
    real, dimension(nlat,nmos) :: nre_alloc_r2l_mo_t !<
    real, dimension(nlat,nmos) :: nlitr_l_mo_t       !<
    real, dimension(nlat,nmos) :: nlitr_s_mo_t       !<
    real, dimension(nlat,nmos) :: nlitr_r_mo_t       !<
    real, dimension(nlat,nmos) :: gl2bl_grass_nflux_mo_t !<
    real, dimension(nlat,nmos) :: c2n_l_mo_t         !<
    real, dimension(nlat,nmos) :: c2n_s_mo_t         !<
    real, dimension(nlat,nmos) :: c2n_r_mo_t         !<
    real, dimension(nlat,nmos) :: c2n_wp_mo_t        !<
    real, dimension(nlat,nmos) :: c2n_litr_mo_t      !<
    real, dimension(nlat,nmos) :: c2n_humus_mo_t     !<
    real, dimension(nlat,nmos) :: nhumtrs_mo_t       !<
    real, dimension(nlat,nmos) :: nmineral_litr_mo_t !<
    real, dimension(nlat,nmos) :: nmineral_humus_mo_t!<
    real, dimension(nlat,nmos) :: nimmobil_nh4_mo_t  !<
    real, dimension(nlat,nmos) :: nimmobil_no3_mo_t  !<
    real, dimension(nlat,nmos) :: fNnetland_mo_t     !<

  end type ctem_tileavg_monthly

  type (ctem_tileavg_monthly), save, target :: ctem_tile_mo


  !=================================================================================
  !> CTEM's average annual values (per PFT)
  type ctem_annual

    ! c      Annual output for CTEM mosaic variables:
    ! c      (denoted by name ending in "_yr_m")
    !
    ! allocated with nlat, nmos, icc/iccp1/iccp2:

    real, dimension(nlat,nmos,icc) :: laimaxg_yr   !<
    real, dimension(nlat,nmos,icc) :: gleafmas_yr    !<
    real, dimension(nlat,nmos,icc) :: gleafmas_NS_yr  !<
    real, dimension(nlat,nmos,icc) :: gleafmass_yr   !<
    real, dimension(nlat,nmos,icc) :: bleafmas_yr    !<
    real, dimension(nlat,nmos,icc) :: stemmass_yr  !<
    real, dimension(nlat,nmos,icc) :: stemmass_NS_yr  !<
    real, dimension(nlat,nmos,icc) :: stemmasss_yr   !<
    real, dimension(nlat,nmos,icc) :: rootmass_yr  !<
    real, dimension(nlat,nmos,icc) :: rootmass_NS_yr  !<
    real, dimension(nlat,nmos,icc) :: rootmasss_yr   !<
    real, dimension(nlat,nmos,icc) :: npp_yr       !<
    real, dimension(nlat,nmos,icc) :: gpp_yr       !<
    real, dimension(nlat,nmos,icc) :: vcmax0_yr      !<
    real, dimension(nlat,nmos,icc) :: leafns2s_yr      !<
    real, dimension(nlat,nmos,icc) :: stemns2s_yr      !<
    real, dimension(nlat,nmos,icc) :: rootns2s_yr      !<
    real, dimension(nlat,nmos,icc) :: re_alloc_s2l_yr  !<
    real, dimension(nlat,nmos,icc) :: re_alloc_r2l_yr  !<
    real, dimension(nlat,nmos,icc) :: re_alloc_sr2l_yr !<
    real, dimension(nlat,nmos,icc) :: vgbiomas_yr  !<
    real, dimension(nlat,nmos,icc) :: autores_yr   !<
    real, dimension(nlat,nmos,iccp1) :: totcmass_yr !<
    real, dimension(nlat,nmos,iccp1) :: nh4_mass_yr     !<
    real, dimension(nlat,nmos,iccp1) :: no3_mass_yr     !<
    real, dimension(nlat,nmos,icc) :: ngleafmas_yr    !<
    real, dimension(nlat,nmos,icc) :: ngleafmas_NS_yr  !<
    real, dimension(nlat,nmos,icc) :: ngleafmass_yr   !<
    real, dimension(nlat,nmos,icc) :: nbleafmas_yr    !<
    real, dimension(nlat,nmos,icc) :: nstemmass_yr    !<
    real, dimension(nlat,nmos,icc) :: nstemmass_NS_yr  !<
    real, dimension(nlat,nmos,icc) :: nstemmasss_yr   !<
    real, dimension(nlat,nmos,icc) :: nrootmass_yr    !<
    real, dimension(nlat,nmos,icc) :: nrootmass_NS_yr  !<
    real, dimension(nlat,nmos,icc) :: nrootmasss_yr   !<
    real, dimension(nlat,nmos,iccp2) :: nlitrmass_yr    !<
    real, dimension(nlat,nmos,iccp2) :: soilnmas_yr     !<
    real, dimension(nlat,nmos,icc) :: nvgbiomas_yr    !<
    real, dimension(nlat,nmos,iccp1) :: nep_yr     !<
    real, dimension(nlat,nmos,icc) :: litrfall_yr    !<
    real, dimension(nlat,nmos,iccp1) :: hetrores_yr !<
    real, dimension(nlat,nmos,iccp1) :: nbp_yr     !<
    real, dimension(nlat,nmos,icc) :: emit_co2_yr  !<
    real, dimension(nlat,nmos,icc) :: emit_co_yr   !<
    real, dimension(nlat,nmos,icc) :: emit_ch4_yr  !<
    real, dimension(nlat,nmos,icc) :: emit_nmhc_yr !<
    real, dimension(nlat,nmos,icc) :: emit_h2_yr   !<
    real, dimension(nlat,nmos,icc) :: emit_nox_yr  !<
    real, dimension(nlat,nmos,icc) :: emit_n2o_yr  !<
    real, dimension(nlat,nmos,icc) :: emit_pm25_yr !<
    real, dimension(nlat,nmos,icc) :: emit_tpm_yr  !<
    real, dimension(nlat,nmos,icc) :: emit_tc_yr   !<
    real, dimension(nlat,nmos,icc) :: emit_oc_yr   !<
    real, dimension(nlat,nmos,icc) :: emit_bc_yr   !<
    real, dimension(nlat,nmos,icc) :: bterm_yr     !<
    real, dimension(nlat,nmos,icc) :: mterm_yr     !<
    real, dimension(nlat,nmos,icc) :: burnfrac_yr  !<
    real, dimension(nlat,nmos,icc) :: smfuncveg_yr !<
    real, dimension(nlat,nmos,icc) :: veghght_yr   !<

    ! allocated with nlat, nmos, iccp2, ignd:
    real, dimension(nlat,nmos,iccp2,ignd) :: litrmass_yr !<
    real, dimension(nlat,nmos,iccp2,ignd) :: soilcmas_yr !<
    real, dimension(nlat,nmos,iccp2,ignd) :: litres_yr  !<
    real, dimension(nlat,nmos,iccp2,ignd) :: soilcres_yr !<
    real, dimension(nlat,nmos,iccp1) :: bnf_tot_yr   !<
    real, dimension(nlat,nmos,icc) :: bnf_s_Cveg_yr   !<
    real, dimension(nlat,nmos,iccp1) :: bnf_free_yr   !<
    real, dimension(nlat,nmos,icc) :: bnf_ant_yr   !<
    real, dimension(nlat,nmos,icc) :: bnf_nat_yr   !<
    real, dimension(nlat,nmos,icc) :: nstress_yr
    real, dimension(nlat,nmos,iccp1) :: nitrif_yr      !<
    real, dimension(nlat,nmos,iccp1) :: no_nit_yr      !<
    real, dimension(nlat,nmos,iccp1) :: no_denit_yr    !<
    real, dimension(nlat,nmos,iccp1) :: no_nitdenit_yr !<
    real, dimension(nlat,nmos,iccp1) :: n2o_nit_yr     !<
    real, dimension(nlat,nmos,iccp1) :: n2o_denit_yr   !<
    real, dimension(nlat,nmos,iccp1) :: n2o_nitdenit_yr!<
    real, dimension(nlat,nmos,iccp1) :: n2_denit_yr    !<
    real, dimension(nlat,nmos,iccp1) :: nvol_yr        !<
    real, dimension(nlat,nmos,iccp1) :: nleach_yr      !<
    real, dimension(nlat,nmos,iccp1) :: appl_fert_yr   !<
    real, dimension(nlat,nmos,iccp1) :: ndep_nh4_yr    !<
    real, dimension(nlat,nmos,iccp1) :: ndep_no3_yr    !<
    real, dimension(nlat,nmos,icc) :: ndemand_wp_npp_yr     !<
    real, dimension(nlat,nmos,icc) :: nuptake_p_nh4_yr      !<
    real, dimension(nlat,nmos,icc) :: nuptake_p_no3_yr      !<
    real, dimension(nlat,nmos,icc) :: nuptake_a_actl_nh4_yr !<
    real, dimension(nlat,nmos,icc) :: nuptake_a_actl_no3_yr !<
    real, dimension(nlat,nmos,icc) :: nleafns2s_yr     !<
    real, dimension(nlat,nmos,icc) :: nstemns2s_yr     !<
    real, dimension(nlat,nmos,icc) :: nrootns2s_yr     !<
    real, dimension(nlat,nmos,icc) :: nalloc_l_yr      !<
    real, dimension(nlat,nmos,icc) :: nalloc_s_yr      !<
    real, dimension(nlat,nmos,icc) :: nalloc_r_yr      !<
    real, dimension(nlat,nmos,icc) :: nresorped_s_yr   !<
    real, dimension(nlat,nmos,icc) :: nresorped_r_yr   !<
    real, dimension(nlat,nmos,icc) :: nre_alloc_s2l_yr !<
    real, dimension(nlat,nmos,icc) :: nre_alloc_r2l_yr !<
    real, dimension(nlat,nmos,icc) :: nlitr_l_yr       !<
    real, dimension(nlat,nmos,icc) :: nlitr_s_yr       !<
    real, dimension(nlat,nmos,icc) :: nlitr_r_yr       !<
    real, dimension(nlat,nmos,icc) :: gl2bl_grass_nflux_yr !<
    real, dimension(nlat,nmos,icc) :: c2n_l_yr         !<
    real, dimension(nlat,nmos,icc) :: c2n_s_yr         !<
    real, dimension(nlat,nmos,icc) :: c2n_r_yr         !<
    real, dimension(nlat,nmos,icc) :: c2n_wp_yr        !<
    real, dimension(nlat,nmos,iccp1) :: c2n_litr_yr      !<
    real, dimension(nlat,nmos,iccp1) :: c2n_humus_yr     !<
    real, dimension(nlat,nmos,iccp1) :: nhumtrs_yr       !<
    real, dimension(nlat,nmos,iccp1) :: nmineral_litr_yr !<
    real, dimension(nlat,nmos,iccp1) :: nmineral_humus_yr!<
    real, dimension(nlat,nmos,iccp1) :: nimmobil_nh4_yr  !<
    real, dimension(nlat,nmos,iccp1) :: nimmobil_no3_yr  !<
    real, dimension(nlat,nmos,iccp1) :: fNnetland_yr     !<

  end type ctem_annual

  type (ctem_annual), save, target :: ctem_yr

  !=================================================================================
  !> CTEM's grid average annual values
  type ctem_gridavg_annual

    ! Annual output for CTEM grid-averaged variables:
    ! (denoted by name ending in "_yr_g")

    ! allocated with nlat:
    real, dimension(nlat) :: laimaxg_yr_g  !<
    real, dimension(nlat) :: gleafmas_yr_g    !<
    real, dimension(nlat) :: gleafmas_NS_yr_g  !<
    real, dimension(nlat) :: gleafmass_yr_g   !<
    real, dimension(nlat) :: bleafmas_yr_g    !<
    real, dimension(nlat) :: stemmass_yr_g !<
    real, dimension(nlat) :: stemmass_NS_yr_g  !<
    real, dimension(nlat) :: stemmasss_yr_g   !<
    real, dimension(nlat) :: rootmass_yr_g !<
    real, dimension(nlat) :: rootmass_NS_yr_g  !<
    real, dimension(nlat) :: rootmasss_yr_g   !<
    real, dimension(nlat) :: nh4_mass_yr_g    !<
    real, dimension(nlat) :: no3_mass_yr_g    !<
    real, dimension(nlat) :: ngleafmas_yr_g   !<
    real, dimension(nlat) :: ngleafmas_NS_yr_g !<
    real, dimension(nlat) :: ngleafmass_yr_g  !<
    real, dimension(nlat) :: nbleafmas_yr_g   !<
    real, dimension(nlat) :: nstemmass_yr_g   !<
    real, dimension(nlat) :: nstemmass_NS_yr_g !<
    real, dimension(nlat) :: nstemmasss_yr_g  !<
    real, dimension(nlat) :: nrootmass_yr_g   !<
    real, dimension(nlat) :: nrootmass_NS_yr_g !<
    real, dimension(nlat) :: nrootmasss_yr_g  !<
    real, dimension(nlat) :: nlitrmass_yr_g   !<
    real, dimension(nlat) :: soilnmas_yr_g    !<
    real, dimension(nlat) :: nvgbiomas_yr_g   !<
    real, dimension(nlat) :: npp_yr_g      !<
    real, dimension(nlat) :: gpp_yr_g      !<
    real, dimension(nlat) :: vcmax0_yr_g        !<
    real, dimension(nlat) :: leafns2s_yr_g      !<
    real, dimension(nlat) :: stemns2s_yr_g      !<
    real, dimension(nlat) :: rootns2s_yr_g      !<
    real, dimension(nlat) :: re_alloc_s2l_yr_g  !<
    real, dimension(nlat) :: re_alloc_r2l_yr_g  !<
    real, dimension(nlat) :: re_alloc_sr2l_yr_g !<
    real, dimension(nlat) :: nep_yr_g      !<
    real, dimension(nlat) :: nbp_yr_g      !<
    real, dimension(nlat) :: hetrores_yr_g !<
    real, dimension(nlat) :: autores_yr_g  !<
    real, dimension(nlat) :: litrfall_yr_g    !<
    real, dimension(nlat) :: vgbiomas_yr_g !<
    real, dimension(nlat) :: totcmass_yr_g !<
    real, dimension(nlat) :: emit_co2_yr_g !<
    real, dimension(nlat) :: emit_co_yr_g  !<
    real, dimension(nlat) :: emit_ch4_yr_g !<
    real, dimension(nlat) :: emit_nmhc_yr_g !<
    real, dimension(nlat) :: emit_h2_yr_g  !<
    real, dimension(nlat) :: emit_nox_yr_g !<
    real, dimension(nlat) :: emit_n2o_yr_g !<
    real, dimension(nlat) :: emit_pm25_yr_g !<
    real, dimension(nlat) :: emit_tpm_yr_g !<
    real, dimension(nlat) :: emit_tc_yr_g  !<
    real, dimension(nlat) :: emit_oc_yr_g  !<
    real, dimension(nlat) :: emit_bc_yr_g  !<
    real, dimension(nlat) :: smfuncveg_yr_g !<
    real, dimension(nlat) :: luc_emc_yr_g  !<
    real, dimension(nlat) :: lucltrin_yr_g !<
    real, dimension(nlat) :: lucsocin_yr_g !<
    real, dimension(nlat) :: burnfrac_yr_g !<
    real, dimension(nlat) :: bterm_yr_g    !<
    real, dimension(nlat) :: lterm_yr_g    !<
    real, dimension(nlat) :: mterm_yr_g    !<
    real, dimension(nlat) :: ch4WetSpec_yr_g  !<
    real, dimension(nlat) :: wetfdyn_yr_g  !<
    real, dimension(nlat) :: ch4WetDyn_yr_g  !<
    real, dimension(nlat) :: ch4soills_yr_g !<
    real, dimension(nlat) :: veghght_yr_g  !<
    real, dimension(nlat) :: peatdep_yr_g  !<
    real, dimension(nlat) :: peatSoilC_yr_g  !<
    real, dimension(nlat) :: cProduct_yr_g          !< Carbon in the LUC product pools (litter and soil C iccp2 position) \f$[kg C m^{-2}]\f$
    real, dimension(nlat) :: nProduct_yr_g          !< Nitrogen in the LUC product pools (litter and soil N iccp2 position) \f$[g N m^{-2}]\f$
    real, dimension(nlat) :: fProductDecomp_yr_g    !< Respiration of carbon from the LUC product pools (litter and soil C iccp2 position) \f$[kg C m^{-2} s^{-1}]\f$

    ! allocated with nlat, ignd:
    real, dimension(nlat,ignd) :: litrmass_yr_g !<
    real, dimension(nlat, ignd) :: soilcmas_yr_g !<
    real, dimension(nlat,ignd) :: litres_yr_g   !<
    real, dimension(nlat,ignd) :: soilcres_yr_g !<
    real, dimension(nlat) :: bnf_tot_yr_g  !<
    real, dimension(nlat) :: bnf_s_Cveg_yr_g  !<
    real, dimension(nlat) :: bnf_free_yr_g  !<
    real, dimension(nlat) :: bnf_ant_yr_g  !<
    real, dimension(nlat) :: bnf_nat_yr_g  !<
    real, dimension(nlat) :: nstress_yr_g
    real, dimension(nlat) :: nitrif_yr_g      !<
    real, dimension(nlat) :: no_nit_yr_g      !<
    real, dimension(nlat) :: no_denit_yr_g    !<
    real, dimension(nlat) :: no_nitdenit_yr_g !<
    real, dimension(nlat) :: n2o_nit_yr_g     !<
    real, dimension(nlat) :: n2o_denit_yr_g   !<
    real, dimension(nlat) :: n2o_nitdenit_yr_g!<
    real, dimension(nlat) :: n2_denit_yr_g    !<
    real, dimension(nlat) :: nvol_yr_g        !<
    real, dimension(nlat) :: nleach_yr_g      !<
    real, dimension(nlat) :: appl_fert_yr_g   !<
    real, dimension(nlat) :: ndep_nh4_yr_g    !<
    real, dimension(nlat) :: ndep_no3_yr_g    !<
    real, dimension(nlat) :: ndemand_wp_npp_yr_g     !<
    real, dimension(nlat) :: nuptake_p_nh4_yr_g      !<
    real, dimension(nlat) :: nuptake_p_no3_yr_g      !<
    real, dimension(nlat) :: nuptake_a_actl_nh4_yr_g !<
    real, dimension(nlat) :: nuptake_a_actl_no3_yr_g !<
    real, dimension(nlat) :: nleafns2s_yr_g     !<
    real, dimension(nlat) :: nstemns2s_yr_g     !<
    real, dimension(nlat) :: nrootns2s_yr_g     !<
    real, dimension(nlat) :: nalloc_l_yr_g      !<
    real, dimension(nlat) :: nalloc_s_yr_g      !<
    real, dimension(nlat) :: nalloc_r_yr_g      !<
    real, dimension(nlat) :: nresorped_s_yr_g   !<
    real, dimension(nlat) :: nresorped_r_yr_g   !<
    real, dimension(nlat) :: nre_alloc_s2l_yr_g !<
    real, dimension(nlat) :: nre_alloc_r2l_yr_g !<
    real, dimension(nlat) :: nlitr_l_yr_g       !<
    real, dimension(nlat) :: nlitr_s_yr_g       !<
    real, dimension(nlat) :: nlitr_r_yr_g       !<
    real, dimension(nlat) :: gl2bl_grass_nflux_yr_g !<
    real, dimension(nlat) :: c2n_l_yr_g         !<
    real, dimension(nlat) :: c2n_s_yr_g         !<
    real, dimension(nlat) :: c2n_r_yr_g         !<
    real, dimension(nlat) :: c2n_wp_yr_g        !<
    real, dimension(nlat) :: c2n_litr_yr_g      !<
    real, dimension(nlat) :: c2n_humus_yr_g     !<
    real, dimension(nlat) :: nhumtrs_yr_g       !<
    real, dimension(nlat) :: nmineral_litr_yr_g !<
    real, dimension(nlat) :: nmineral_humus_yr_g!<
    real, dimension(nlat) :: nimmobil_nh4_yr_g  !<
    real, dimension(nlat) :: nimmobil_no3_yr_g  !<
    real, dimension(nlat) :: fNnetland_yr_g     !<

  end type ctem_gridavg_annual

  type (ctem_gridavg_annual), save, target :: ctem_grd_yr

  !=================================================================================
  !> CTEM's variables per tile annual values
  type ctem_tileavg_annual

    ! c      Annual output for CTEM mosaic variables:
    ! c      (denoted by name ending in "_yr_m")
    !
    ! allocated with nlat, nmos:
    real, dimension(nlat,nmos) :: laimaxg_yr_t  !<
    real, dimension(nlat,nmos) :: gleafmas_yr_t   !<
    real, dimension(nlat,nmos) :: gleafmas_NS_yr_t !<
    real, dimension(nlat,nmos) :: gleafmass_yr_t  !<
    real, dimension(nlat,nmos) :: bleafmas_yr_t   !<
    real, dimension(nlat,nmos) :: stemmass_yr_t !<
    real, dimension(nlat,nmos) :: stemmass_NS_yr_t !<
    real, dimension(nlat,nmos) :: stemmasss_yr_t  !<
    real, dimension(nlat,nmos) :: rootmass_yr_t !<
    real, dimension(nlat,nmos) :: rootmass_NS_yr_t !<
    real, dimension(nlat,nmos) :: rootmasss_yr_t  !<
    real, dimension(nlat,nmos) :: npp_yr_t      !<
    real, dimension(nlat,nmos) :: gpp_yr_t      !<
    real, dimension(nlat,nmos) :: vcmax0_yr_t     !<
    real, dimension(nlat,nmos) :: leafns2s_yr_t      !<
    real, dimension(nlat,nmos) :: stemns2s_yr_t      !<
    real, dimension(nlat,nmos) :: rootns2s_yr_t      !<
    real, dimension(nlat,nmos) :: re_alloc_s2l_yr_t  !<
    real, dimension(nlat,nmos) :: re_alloc_r2l_yr_t  !<
    real, dimension(nlat,nmos) :: re_alloc_sr2l_yr_t !<
    real, dimension(nlat,nmos) :: vgbiomas_yr_t !<
    real, dimension(nlat,nmos) :: autores_yr_t  !<
    real, dimension(nlat,nmos) :: totcmass_yr_t !<
    real, dimension(nlat,nmos) :: nh4_mass_yr_t    !<
    real, dimension(nlat,nmos) :: no3_mass_yr_t    !<
    real, dimension(nlat,nmos) :: ngleafmas_yr_t   !<
    real, dimension(nlat,nmos) :: ngleafmas_NS_yr_t !<
    real, dimension(nlat,nmos) :: ngleafmass_yr_t  !<
    real, dimension(nlat,nmos) :: nbleafmas_yr_t   !<
    real, dimension(nlat,nmos) :: nstemmass_yr_t   !<
    real, dimension(nlat,nmos) :: nstemmass_NS_yr_t !<
    real, dimension(nlat,nmos) :: nstemmasss_yr_t  !<
    real, dimension(nlat,nmos) :: nrootmass_yr_t   !<
    real, dimension(nlat,nmos) :: nrootmass_NS_yr_t !<
    real, dimension(nlat,nmos) :: nrootmasss_yr_t  !<
    real, dimension(nlat,nmos) :: nlitrmass_yr_t   !<
    real, dimension(nlat,nmos) :: soilnmas_yr_t    !<
    real, dimension(nlat,nmos) :: nvgbiomas_yr_t   !<
    real, dimension(nlat,nmos) :: nep_yr_t      !<
    real, dimension(nlat,nmos) :: litrfall_yr_t   !<
    real, dimension(nlat,nmos) :: hetrores_yr_t !<
    real, dimension(nlat,nmos) :: nbp_yr_t      !<
    real, dimension(nlat,nmos) :: emit_co2_yr_t !<
    real, dimension(nlat,nmos) :: emit_co_yr_t  !<
    real, dimension(nlat,nmos) :: emit_ch4_yr_t !<
    real, dimension(nlat,nmos) :: emit_nmhc_yr_t !<
    real, dimension(nlat,nmos) :: emit_h2_yr_t  !<
    real, dimension(nlat,nmos) :: emit_nox_yr_t !<
    real, dimension(nlat,nmos) :: emit_n2o_yr_t !<
    real, dimension(nlat,nmos) :: emit_pm25_yr_t !<
    real, dimension(nlat,nmos) :: emit_tpm_yr_t !<
    real, dimension(nlat,nmos) :: emit_tc_yr_t  !<
    real, dimension(nlat,nmos) :: emit_oc_yr_t  !<
    real, dimension(nlat,nmos) :: emit_bc_yr_t  !<
    real, dimension(nlat,nmos) :: burnfrac_yr_t !<
    real, dimension(nlat,nmos) :: smfuncveg_yr_t !<
    real, dimension(nlat,nmos) :: bterm_yr_t    !<
    real, dimension(nlat,nmos) :: luc_emc_yr_t  !<
    real, dimension(nlat,nmos) :: lterm_yr_t    !<
    real, dimension(nlat,nmos) :: lucsocin_yr_t !<
    real, dimension(nlat,nmos) :: mterm_yr_t    !<
    real, dimension(nlat,nmos) :: lucltrin_yr_t !<
    real, dimension(nlat,nmos) :: ch4WetSpec_yr_t  !<
    real, dimension(nlat,nmos) :: wetfdyn_yr_t  !<
    real, dimension(nlat,nmos) :: ch4WetDyn_yr_t  !<
    real, dimension(nlat,nmos) :: ch4soills_yr_t !<
    real, dimension(nlat,nmos) :: veghght_yr_t  !<
    real, dimension(nlat,nmos) :: peatdep_yr_t  !<
    real, dimension(nlat,nmos) :: peatSoilC_yr_t  !<
    real, dimension(nlat,nmos) :: fProductDecomp_yr_t    !< Respiration of carbon from the LUC product pools (litter and soil C iccp2 position) \f$[kg C m^{-2} s^{-1}]\f$

    ! allocated with nlat, nmos, ignd:
    real, dimension(nlat,nmos,ignd) :: litrmass_yr_t !<
    real, dimension(nlat,nmos,ignd) :: soilcmas_yr_t !<
    real, dimension(nlat,nmos,ignd) :: litres_yr_t   !<
    real, dimension(nlat,nmos,ignd) :: soilcres_yr_t !<
    real, dimension(nlat,nmos) :: bnf_tot_yr_t  !<
    real, dimension(nlat,nmos) :: bnf_s_Cveg_yr_t  !<
    real, dimension(nlat,nmos) :: bnf_free_yr_t  !<
    real, dimension(nlat,nmos) :: bnf_ant_yr_t  !<
    real, dimension(nlat,nmos) :: bnf_nat_yr_t  !<
    real, dimension(nlat,nmos) :: nstress_yr_t
    real, dimension(nlat,nmos) :: nitrif_yr_t      !<
    real, dimension(nlat,nmos) :: no_nit_yr_t      !<
    real, dimension(nlat,nmos) :: no_denit_yr_t    !<
    real, dimension(nlat,nmos) :: no_nitdenit_yr_t !<
    real, dimension(nlat,nmos) :: n2o_nit_yr_t     !<
    real, dimension(nlat,nmos) :: n2o_denit_yr_t   !<
    real, dimension(nlat,nmos) :: n2o_nitdenit_yr_t!<
    real, dimension(nlat,nmos) :: n2_denit_yr_t    !<
    real, dimension(nlat,nmos) :: nvol_yr_t        !<
    real, dimension(nlat,nmos) :: nleach_yr_t      !<
    real, dimension(nlat,nmos) :: appl_fert_yr_t   !<
    real, dimension(nlat,nmos) :: ndep_nh4_yr_t    !<
    real, dimension(nlat,nmos) :: ndep_no3_yr_t    !<
    real, dimension(nlat,nmos) :: ndemand_wp_npp_yr_t     !<
    real, dimension(nlat,nmos) :: nuptake_p_nh4_yr_t      !<
    real, dimension(nlat,nmos) :: nuptake_p_no3_yr_t      !<
    real, dimension(nlat,nmos) :: nuptake_a_actl_nh4_yr_t !<
    real, dimension(nlat,nmos) :: nuptake_a_actl_no3_yr_t !<
    real, dimension(nlat,nmos) :: nleafns2s_yr_t     !<
    real, dimension(nlat,nmos) :: nstemns2s_yr_t     !<
    real, dimension(nlat,nmos) :: nrootns2s_yr_t     !<
    real, dimension(nlat,nmos) :: nalloc_l_yr_t      !<
    real, dimension(nlat,nmos) :: nalloc_s_yr_t      !<
    real, dimension(nlat,nmos) :: nalloc_r_yr_t      !<
    real, dimension(nlat,nmos) :: nresorped_s_yr_t   !<
    real, dimension(nlat,nmos) :: nresorped_r_yr_t   !<
    real, dimension(nlat,nmos) :: nre_alloc_s2l_yr_t !<
    real, dimension(nlat,nmos) :: nre_alloc_r2l_yr_t !<
    real, dimension(nlat,nmos) :: nlitr_l_yr_t       !<
    real, dimension(nlat,nmos) :: nlitr_s_yr_t       !<
    real, dimension(nlat,nmos) :: nlitr_r_yr_t       !<
    real, dimension(nlat,nmos) :: gl2bl_grass_nflux_yr_t !<
    real, dimension(nlat,nmos) :: c2n_l_yr_t         !<
    real, dimension(nlat,nmos) :: c2n_s_yr_t         !<
    real, dimension(nlat,nmos) :: c2n_r_yr_t         !<
    real, dimension(nlat,nmos) :: c2n_wp_yr_t        !<
    real, dimension(nlat,nmos) :: c2n_litr_yr_t      !<
    real, dimension(nlat,nmos) :: c2n_humus_yr_t     !<
    real, dimension(nlat,nmos) :: nhumtrs_yr_t       !<
    real, dimension(nlat,nmos) :: nmineral_litr_yr_t !<
    real, dimension(nlat,nmos) :: nmineral_humus_yr_t!<
    real, dimension(nlat,nmos) :: nimmobil_nh4_yr_t  !<
    real, dimension(nlat,nmos) :: nimmobil_no3_yr_t  !<
    real, dimension(nlat,nmos) :: fNnetland_yr_t     !<

  end type ctem_tileavg_annual

  type (ctem_tileavg_annual), save, target :: ctem_tile_yr

contains

  !=================================================================================
  !> \ingroup ctemstatevars_allocCtemVars
  !! @{
  !> Allocate the biogeochemistry (CTEM) variables in preparation for a simulation
  subroutine allocCtemVars

    use classicParams,    only : ican, icc, iccp2, iccp1, ilg, nlat, nmos, ignd

    implicit none

    !-----------

    ! allocated with nlat, nmos, icc:

    !allocate(!tracer%gLeafMassrot(nlat,nmos,icc), & !S.R.C moved up to avoid issues
             !vrot%pftexist(nlat,nmos,icc), &
             !vrot%lfstatus(nlat,nmos,icc), &
             !vrot%pandays (nlat,nmos,icc), &
             !vrot%gleafmas(nlat,nmos,icc), &
             !vrot%gleafmas_ns(nlat,nmos,icc), &
             !vrot%gleafmas_s(nlat,nmos,icc), &
             !vrot%bleafmas(nlat,nmos,icc), &
             !vrot%stemmass(nlat,nmos,icc), &
             !vrot%stemmass_ns(nlat,nmos,icc), &
             !vrot%stemmass_s(nlat,nmos,icc), &
             !vrot%rootmass(nlat,nmos,icc), &
             !vrot%rootmass_ns(nlat,nmos,icc), &
             !vrot%rootmass_s(nlat,nmos,icc), &
             !vrot%pstemmass (nlat,nmos,icc), &
             !vrot%pgleafmass (nlat,nmos,icc), &
             !vrot%fcancmx (nlat,nmos,icc), &
             !vrot%ailcg   (nlat,nmos,icc), &
             !vrot%ailcgs  (nlat,nmos,icc), &
             !vrot%fcancs  (nlat,nmos,icc), &
             !vrot%fcanc   (nlat,nmos,icc), &
             !vrot%co2i1cg (nlat,nmos,icc), &
             !vrot%co2i1cs (nlat,nmos,icc), &
             !vrot%co2i2cg (nlat,nmos,icc), &
             !vrot%co2i2cs (nlat,nmos,icc), &
             !vrot%ancsveg (nlat,nmos,icc), &
             !vrot%ancgveg (nlat,nmos,icc), &
             !vrot%rmlcsveg(nlat,nmos,icc), &
             !vrot%rmlcgveg(nlat,nmos,icc), &
             !vrot%slai    (nlat,nmos,icc), &
             !vrot%ailcb   (nlat,nmos,icc), &
             !vrot%flhrloss(nlat,nmos,icc), &
             !vrot%flhrloss_ns(nlat,nmos,icc), &
             !vrot%flhrloss_s(nlat,nmos,icc), &
             !vrot%grwtheff(nlat,nmos,icc), &
             !vrot%lystmmas(nlat,nmos,icc), &
             !vrot%lyrotmas(nlat,nmos,icc), &
             !vrot%tymaxlai(nlat,nmos,icc), &
             !vrot%stmhrlos(nlat,nmos,icc), &
             !vrot%vgbiomas_veg(nlat,nmos,icc), &
             !vrot%emit_co2(nlat,nmos,icc), &
             !vrot%emit_co (nlat,nmos,icc), &
             !vrot%emit_ch4(nlat,nmos,icc), &
             !vrot%emit_nmhc(nlat,nmos,icc), &
             !vrot%emit_h2 (nlat,nmos,icc), &
             !vrot%emit_nox(nlat,nmos,icc), &
             !vrot%emit_n2o(nlat,nmos,icc), &
             !vrot%emit_pm25(nlat,nmos,icc), &
             !vrot%emit_tpm(nlat,nmos,icc), &
             !vrot%emit_tc (nlat,nmos,icc), &
             !vrot%emit_oc (nlat,nmos,icc), &
             !vrot%emit_bc (nlat,nmos,icc), &
             !vrot%burnvegf(nlat,nmos,icc), &
             !vrot%smfuncveg(nlat,nmos,icc), &
             !vrot%bterm   (nlat,nmos,icc), &
             !vrot%mterm   (nlat,nmos,icc), &
             !vrot%bmasveg (nlat,nmos,icc), &
             !vrot%veghght (nlat,nmos,icc), &
             !vrot%rootdpth(nlat,nmos,icc), &
             !vrot%tltrleaf(nlat,nmos,icc), &
             !vrot%tltrstem(nlat,nmos,icc), &
             !vrot%tltrroot(nlat,nmos,icc), &
             !vrot%leaflitr(nlat,nmos,icc), &
             !vrot%roottemp(nlat,nmos,icc), &
             !vrot%afrleaf (nlat,nmos,icc), &
             !vrot%afrstem (nlat,nmos,icc), &
             !vrot%afrroot (nlat,nmos,icc), &
             !vrot%wtstatus(nlat,nmos,icc), &
             !vrot%ltstatus(nlat,nmos,icc), &
             !vrot%gppveg  (nlat,nmos,icc), &
             !vrot%vcmax0  (nlat,nmos,icc), &
             !vrot%nppveg  (nlat,nmos,icc), &
             !vrot%autoresveg(nlat,nmos,icc), &
             !vrot%rmlvegacc (nlat,nmos,icc), &
             !vrot%rmsveg  (nlat,nmos,icc), &
             !vrot%rmrveg  (nlat,nmos,icc), &
             !vrot%rgveg   (nlat,nmos,icc), &
             !vrot%litrfallveg(nlat,nmos,icc), &
             !vrot%rothrlos(nlat,nmos,icc), &
             !vrot%pfcancmx(nlat,nmos,icc), &
             !vrot%nfcancmx(nlat,nmos,icc), &
             !vrot%anveg   (nlat,nmos,icc), &
             !vrot%rmlveg  (nlat,nmos,icc), &

             !tracer%bLeafMassrot(nlat,nmos,icc), &
             !tracer%stemMassrot(nlat,nmos,icc), &
             !tracer%rootMassrot(nlat,nmos,icc), &

             !vrot%leafns2s(nlat,nmos,icc), &
             !vrot%stemns2s(nlat,nmos,icc), &
             !vrot%rootns2s(nlat,nmos,icc), &
             !vrot%re_alloc_s2l(nlat,nmos,icc), &
             !vrot%re_alloc_r2l(nlat,nmos,icc), &
             !vrot%re_alloc_sr2l(nlat,nmos,icc), &
             !vrot%lmaxt(nlat,nmos,icc), &
             !vrot%smaxt(nlat,nmos,icc), &
             !vrot%rmaxt(nlat,nmos,icc), &
             !vrot%lygleafmasmax(nlat,nmos,icc), &
             !vrot%lystemmassmax(nlat,nmos,icc), &
             !vrot%lyrootmassmax(nlat,nmos,icc), &
             !vrot%ngleafmas(nlat,nmos,icc), &
             !vrot%ngleafmas_ns(nlat,nmos,icc), &
             !vrot%ngleafmas_s(nlat,nmos,icc), &
             !vrot%nbleafmas(nlat,nmos,icc), &
             !vrot%nstemmass(nlat,nmos,icc), &
             !vrot%nstemmass_ns(nlat,nmos,icc), &
             !vrot%nstemmass_s(nlat,nmos,icc), &
             !vrot%nrootmass(nlat,nmos,icc), &
             !vrot%nrootmass_ns(nlat,nmos,icc), &
             !vrot%nrootmass_s(nlat,nmos,icc), &
             !vrot%nvgbiomas_veg(nlat,nmos,icc), &
             !vrot%ndemandveg_wp_npp(nlat,nmos,icc), &
             !vrot%nuptakeveg_p_nh4(nlat,nmos,icc), &
             !vrot%nuptakeveg_p_no3(nlat,nmos,icc), &
             !vrot%nuptakeveg_a_actl_nh4(nlat,nmos,icc), &
             !vrot%nuptakeveg_a_actl_no3(nlat,nmos,icc), &
             !vrot%nallocveg_l(nlat,nmos,icc), &
             !vrot%nallocveg_s(nlat,nmos,icc), &
             !vrot%nallocveg_r(nlat,nmos,icc), &
             !vrot%nresorpedveg_s(nlat,nmos,icc), &
             !vrot%nresorpedveg_r(nlat,nmos,icc), &
             !vrot%nre_allocveg_s2l(nlat,nmos,icc), &
             !vrot%nre_allocveg_r2l(nlat,nmos,icc), &
             !vrot%nleafns2sveg(nlat,nmos,icc), &
             !vrot%nstemns2sveg(nlat,nmos,icc), &
             !vrot%nrootns2sveg(nlat,nmos,icc), &
             !vrot%nlitrveg_l(nlat,nmos,icc), &
             !vrot%nlitrveg_s(nlat,nmos,icc), &
             !vrot%nlitrveg_r(nlat,nmos,icc), &
             !vrot%gl2bl_grass_nflux(nlat,nmos,icc), &
             !vrot%c2nveg_l(nlat,nmos,icc), &
             !vrot%c2nveg_s(nlat,nmos,icc), &
             !vrot%c2nveg_r(nlat,nmos,icc), &
             !vrot%c2nveg_wp(nlat,nmos,icc), &
             !vrot%redcoeff_vcmax(nlat,nmos,icc), &

             ! allocated with nlat,nmos:
             !vrot%gavglai (nlat,nmos), &
             !vrot%co2conc (nlat,nmos), &
             !vrot%ch4conc (nlat,nmos), &
             !vrot%canres  (nlat,nmos), &
             !vrot%vgbiomas(nlat,nmos), &
             !vrot%gavgltms(nlat,nmos), &
             !vrot%gavgscms(nlat,nmos), &
             !vrot%burnfrac(nlat,nmos), &
             !vrot%popdin  (nlat,nmos), &
             !vrot%soilpH (nlat,nmos), &
             !vrot%nfertil (nlat,nmos), &
             !vrot%ndeposit (nlat,nmos), &
             !vrot%lterm   (nlat,nmos), &
             !vrot%extnprob(nlat,nmos), &
             !vrot%prbfrhuc(nlat,nmos), &
             !vrot%rml     (nlat,nmos), &
             !vrot%rms     (nlat,nmos), &
             !vrot%rmr     (nlat,nmos), &
             !vrot%ch4WetSpec (nlat,nmos), &
             !vrot%wetfdyn (nlat,nmos), &
             !vrot%wetfrac_pres(nlat,nmos), &
             !vrot%ch4WetDyn (nlat,nmos), &
             !vrot%ch4_soills(nlat,nmos), &
             !vrot%lucemcom(nlat,nmos), &
             !vrot%lucltrin(nlat,nmos), &
             !vrot%lucsocin(nlat,nmos), &
             !vrot%npp     (nlat,nmos), &
             !vrot%nep     (nlat,nmos), &
             !vrot%nbp     (nlat,nmos), &
             !vrot%gpp     (nlat,nmos), &
             !vrot%hetrores(nlat,nmos), &
             !vrot%autores (nlat,nmos), &
             !vrot%soilcresp(nlat,nmos), &
             !vrot%rm      (nlat,nmos), &
             !vrot%rg      (nlat,nmos), &
             !vrot%litres  (nlat,nmos), &
             !vrot%socres  (nlat,nmos), &
             !vrot%dstcemls(nlat,nmos), &
             !vrot%litrfall(nlat,nmos), &
             !vrot%humiftrs(nlat,nmos), &
             !vrot%cfluxcg (nlat,nmos), &
             !vrot%cfluxcs (nlat,nmos), &
             !vrot%ROFB (nlat,nmos), &
             !vrot%dstcemls3 (nlat,nmos), &
             !vrot%uvaccrow_m(nlat,nmos), &
             !vrot%vvaccrow_m (nlat,nmos), &
             !vrot%qevpacc_m_save(nlat,nmos), &
             !vrot%twarmm  (nlat,nmos), &
             !vrot%tcoldm  (nlat,nmos), &
             !vrot%gdd5    (nlat,nmos), &
             !vrot%aridity (nlat,nmos), &
             !vrot%srplsmon(nlat,nmos), &
             !vrot%defctmon(nlat,nmos), &
             !vrot%anndefct(nlat,nmos), &
             !vrot%annsrpls(nlat,nmos), &
             !vrot%annpcp  (nlat,nmos), &
             !vrot%dry_season_length(nlat,nmos), &
             !vrot%ipeatland(nlat,nmos), &
             !vrot%litrmsmoss(nlat,nmos), &
             !vrot%Cmossmas(nlat,nmos), &
             !vrot%dmoss(nlat,nmos), &
             !vrot%peatSoilC(nlat,nmos), &
             !vrot%nppmoss(nlat,nmos), &
             !vrot%rmlmoss(nlat,nmos), &
             !vrot%gppmoss(nlat,nmos), &
             !vrot%anmoss(nlat,nmos), &
             !vrot%armoss(nlat,nmos), &
             !vrot%peatdep(nlat,nmos), &
             !vrot%pdd(nlat,nmos), &
             !vrot%colddays_leaffall(nlat,nmos), &
             !vrot%colddays_harvest(nlat,nmos), &

             !tracer%tracerCO2rot(nlat,nmos), &
             !tracer%mossCMassrot(nlat,nmos), &
             !tracer%mossLitrMassrot(nlat,nmos), &

    ! allocated with nlat, nmos, ican:
             !vrot%zolnc(nlat,nmos,ican), &
             !vrot%ailc(nlat,nmos,ican), &
             !vrot%cmasvegc(nlat,nmos,ican), &
             !vrot%alvsctm(nlat,nmos,ican), &
             !vrot%paic(nlat,nmos,ican), &
             !vrot%slaic(nlat,nmos,ican), &
             !vrot%alirctm(nlat,nmos,ican), &
    ! allocated with nlat, nmos, ican, ignd:
             !vrot%rmatc(nlat,nmos,ican,ignd), &

    ! allocated with nlat, nmos, icc, ignd:
             !vrot%rmatctem(nlat,nmos,icc,ignd), &

    ! allocated with nlat, nmos, iccp1:
             !vrot%nepveg(nlat,nmos,iccp1), &
             !vrot%nbpveg(nlat,nmos,iccp1), &
             !vrot%hetroresveg(nlat,nmos,iccp1), &
             !vrot%nh4_mass(nlat,nmos,iccp1), &
             !vrot%no3_mass(nlat,nmos,iccp1), &
             !vrot%nlitrmass(nlat,nmos,iccp2), &
             !vrot%soilnmas(nlat,nmos,iccp2), &
             !vrot%bnf_free(nlat,nmos,iccp1), &
             !vrot%bnf_ant(nlat,nmos,icc), &
             !vrot%bnf_nat(nlat,nmos,icc), &
             !vrot%bnf_tot(nlat,nmos,iccp1), &
             !vrot%bnf_s_Cveg(nlat,nmos,icc), &
             !vrot%nstress(nlat,nmos,icc), &
             !vrot%nitrifveg(nlat,nmos,iccp1), &
             !vrot%no_nitveg(nlat,nmos,iccp1), &
             !vrot%no_denitveg(nlat,nmos,iccp1), &
             !vrot%no_nitdenitveg(nlat,nmos,iccp1), &
             !vrot%n2o_nitveg(nlat,nmos,iccp1), &
             !vrot%n2o_denitveg(nlat,nmos,iccp1), &
             !vrot%n2o_nitdenitveg(nlat,nmos,iccp1), &
             !vrot%n2_denitveg(nlat,nmos,iccp1), &
             !vrot%nvolveg(nlat,nmos,iccp1), &
             !vrot%nleachveg(nlat,nmos,iccp1), &
             !vrot%appl_fert(nlat,nmos,iccp1), &
             !vrot%ndep_nh4(nlat,nmos,iccp1), &
             !vrot%ndep_no3(nlat,nmos,iccp1), &
             !vrot%c2nveg_litr(nlat,nmos,iccp1), &
             !vrot%c2nveg_humus(nlat,nmos,iccp1), &
             !vrot%nhumtrsveg(nlat,nmos,iccp1), &
             !vrot%nmineralveg_litr(nlat,nmos,iccp1), &
             !vrot%nmineralveg_humus(nlat,nmos,iccp1), &
             !vrot%nimmobilveg_nh4(nlat,nmos,iccp1), &
             !vrot%nimmobilveg_no3(nlat,nmos,iccp1), &
             !vrot%fNnetlandveg(nlat,nmos,iccp1), &

    ! allocated with nlat, nmos, iccp2, ignd:
             !vrot%litrmass(nlat,nmos,iccp2,ignd), &
             !vrot%soilcmas(nlat,nmos,iccp2,ignd), &
             !vrot%litresveg(nlat,nmos,iccp2,ignd), &
             !vrot%soilcresveg(nlat,nmos,iccp2,ignd), &
             !vrot%humiftrsveg(nlat,nmos,iccp2,ignd), &

             !tracer%litrMassrot(nlat,nmos,iccp2,ignd), &
             !tracer%soilCMassrot(nlat,nmos,iccp2,ignd), &

             ! allocated with nlat, nmos, {some number}:
             !vrot%slopefrac(nlat,nmos,8), &

             ! allocated with nlat:
             !vrot%dayl_max(nlat), &
             !vrot%dayl(nlat), &
             !vrot%grclarearow(nlat), &
             !vgat%altotcount_ctm(nlat)) ! FLAG, EC: should be vrot?


    ! Now on to the veg_gat vars

    ! ilg = nlat * nmos S.R.C commented out

    ! allocated with ilg

    !allocate(!vgat%grclarea(ilg), &
             !vgat%gavglai (ilg), &
             !vgat%lightng (ilg), &
             !vgat%co2conc (ilg), &
             !vgat%ch4conc (ilg), &
             !vgat%canres (ilg), &
             !vgat%vgbiomas (ilg), &
             !vgat%gavgltms (ilg), &
             !vgat%gavgscms (ilg), &
             !vgat%lterm (ilg), &
             !vgat%ch4WetSpec (ilg), &
             !vgat%wetfdyn (ilg), &
             !vgat%ch4WetDyn (ilg), &

             !vgat%ch4_soills (ilg), &
             !vgat%lucemcom (ilg), &
             !vgat%lucltrin (ilg), &
             !vgat%lucsocin (ilg), &
             !vgat%npp (ilg), &
             !vgat%nep (ilg), &
             !vgat%nbp (ilg), &
             !vgat%gpp (ilg), &
             !vgat%hetrores (ilg), &
             !vgat%autores (ilg), &
             !vgat%soilcresp (ilg), &
             !vgat%rm (ilg), &
             !vgat%rg (ilg), &
             !vgat%litres (ilg), &
             !vgat%socres (ilg), &
             !vgat%dstcemls (ilg), &
             !vgat%litrfall (ilg), &
             !vgat%humiftrs (ilg), &
             !vgat%rml (ilg), &
             !vgat%rms (ilg), &
             !vgat%rmr (ilg), &
             !vgat%burnfrac (ilg), &
             !vgat%popdin (ilg), &
             !vgat%soilpH (ilg), &
             !vgat%nfertil (ilg), &
             !vgat%ndeposit (ilg), &
             !vgat%extnprob (ilg), &
             !vgat%prbfrhuc (ilg), &
             !vgat%dayl_max (ilg), &
             !vgat%dayl (ilg), &
             !vgat%wetfrac_pres (ilg), &
             !vgat%twarmm (ilg), &
             !vgat%tcoldm (ilg), &
             !vgat%gdd5 (ilg), &
             !vgat%aridity (ilg), &
             !vgat%srplsmon (ilg), &
             !vgat%defctmon (ilg), &
             !vgat%anndefct (ilg), &
             !vgat%annsrpls (ilg), &
             !vgat%annpcp (ilg), &
             !vgat%dry_season_length (ilg), &
             !vgat%cfluxcg (ilg), &
             !vgat%cfluxcs (ilg), &
             !vgat%CFLUX_GA (ilg), &
             !vgat%ROFB (ilg), &
             !vgat%USTARBS_GA (ilg), &
             !vgat%dstcemls3 (ilg), &
             !vgat%tcurm (ilg), &
             !vgat%srpcuryr (ilg), &
             !vgat%dftcuryr (ilg), &
             !vgat%anpcpcur (ilg), &
             !vgat%anpecur (ilg), &
             !vgat%gdd5cur (ilg), &
             !vgat%surmncur (ilg), &
             !vgat%defmncur (ilg), &
             !vgat%srplscur (ilg), &
             !vgat%defctcur (ilg), &
             !vgat%ipeatland (ilg), &
             !vgat%anmoss (ilg), &
             !vgat%rmlmoss (ilg), &
             !vgat%gppmoss (ilg), &
             !vgat%nppmoss (ilg), &
             !vgat%armoss  (ilg), &
             !vgat%litrmsmoss (ilg), &
             !vgat%Cmossmas (ilg), &
             !vgat%dmoss (ilg), &
             !vgat%peatSoilC(ilg), &
             !vgat%pdd   (ilg), &
             !vgat%peatdep(ilg), &
             !vgat%ancsmoss (ilg), &
             !vgat%angsmoss (ilg), &
             !vgat%ancmoss (ilg), &
             !vgat%angmoss (ilg), &
             !vgat%rmlcsmoss (ilg), &
             !vgat%rmlgsmoss (ilg), &
             !vgat%rmlcmoss (ilg), &
             !vgat%rmlgmoss (ilg), &
             !vgat%fsinacc_gat(ilg), &
             !vgat%flutacc_gat(ilg), &
             !vgat%flinacc_gat(ilg), &
             !vgat%altotacc_gat(ilg), &
             !vgat%netrad_gat(ilg), &
             !vgat%preacc_gat(ilg), &
             !vgat%sdepgat(ilg), &
             !vgat%xdiffusgat(ilg), & ! the corresponding ROW is CLASS's XDIFFUS
             !vgat%faregat(ilg), &    ! the ROT is FAREROT
             !tracer%mossCMassgat(ilg), &
             !tracer%mossLitrMassgat(ilg), &
             !tracer%tracerCO2gat(ilg), &
             !vgat%colddays_leaffall (ilg), &
             !vgat%colddays_harvest (ilg), &

             ! allocated with ilg, icc
             !vgat%gleafmas (ilg,icc), &
             !vgat%gleafmas_ns (ilg,icc), &
             !vgat%gleafmas_s (ilg,icc), &
             !vgat%bleafmas (ilg,icc), &
             !vgat%stemmass (ilg,icc), &
             !vgat%stemmass_ns (ilg,icc), &
             !vgat%stemmass_s (ilg,icc), &
             !vgat%rootmass (ilg,icc), &
             !vgat%rootmass_ns (ilg,icc), &
             !vgat%rootmass_s (ilg,icc), &
             !vgat%pstemmass (ilg,icc), &
             !vgat%pgleafmass (ilg,icc), &
             !vgat%fcancmx (ilg,icc), &
             !vgat%ailcg (ilg,icc), &
             !vgat%ailcgs (ilg,icc), &
             !vgat%fcancs (ilg,icc), &
             !vgat%fcanc (ilg,icc), &
             !vgat%co2i1cg (ilg,icc), &
             !vgat%co2i1cs (ilg,icc), &
             !vgat%co2i2cg (ilg,icc), &
             !vgat%co2i2cs (ilg,icc), &
             !vgat%ancsveg (ilg,icc), &
             !vgat%ancgveg (ilg,icc), &
             !vgat%rmlcsveg (ilg,icc), &
             !vgat%rmlcgveg (ilg,icc), &
             !vgat%slai (ilg,icc), &
             !vgat%ailcb (ilg,icc), &
             !vgat%flhrloss (ilg,icc), &
             !vgat%flhrloss_ns (ilg,icc), &
             !vgat%flhrloss_s (ilg,icc), &
             !vgat%grwtheff (ilg,icc), &
             !vgat%lystmmas (ilg,icc), &
             !vgat%lyrotmas (ilg,icc), &
             !vgat%tymaxlai (ilg,icc), &
             !vgat%stmhrlos (ilg,icc), &
             !vgat%vgbiomas_veg (ilg,icc), &
             !vgat%emit_co2 (ilg,icc), &
             !vgat%emit_co (ilg,icc), &
             !vgat%emit_ch4 (ilg,icc), &
             !vgat%emit_nmhc (ilg,icc), &
             !vgat%emit_h2 (ilg,icc), &
             !vgat%emit_nox (ilg,icc), &
             !vgat%emit_n2o (ilg,icc), &
             !vgat%emit_pm25 (ilg,icc), &
             !vgat%emit_tpm (ilg,icc), &
             !vgat%emit_tc (ilg,icc), &
             !vgat%emit_oc (ilg,icc), &
             !vgat%emit_bc (ilg,icc), &
             !vgat%burnvegf (ilg,icc), &
             !vgat%smfuncveg (ilg,icc), &
             !vgat%bterm (ilg,icc), &
             !vgat%mterm (ilg,icc), &
             !vgat%bmasveg (ilg,icc), &
             !vgat%veghght (ilg,icc), &
             !vgat%rootdpth (ilg,icc), &
             !vgat%tltrleaf (ilg,icc), &
             !vgat%blfltrdt (ilg,icc), &
             !vgat%glfltrdt (ilg,icc), &
             !vgat%glcaemls(ilg,icc), &
             !vgat%blcaemls(ilg,icc), &
             !vgat%rtcaemls(ilg,icc), &
             !vgat%stcaemls(ilg,icc), &
             !vgat%ltrcemls(ilg,icc), &
             !vgat%ntchlveg(ilg,icc), &
             !vgat%ntchsveg(ilg,icc), &
             !vgat%ntchrveg(ilg,icc), &
             !vgat%tltrstem (ilg,icc), &
             !vgat%tltrroot (ilg,icc), &
             !vgat%leaflitr (ilg,icc), &
             !vgat%roottemp (ilg,icc), &
             !vgat%afrleaf (ilg,icc), &
             !vgat%afrstem (ilg,icc), &
             !vgat%afrroot (ilg,icc), &
             !vgat%wtstatus (ilg,icc), &
             !vgat%ltstatus (ilg,icc), &
             !vgat%gppveg (ilg,icc), &
             !vgat%vcmax0 (ilg,icc), &
             !vgat%nppveg (ilg,icc), &
             !vgat%autoresveg (ilg,icc), &
             !vgat%rmlvegacc (ilg,icc), &
             !vgat%rmsveg (ilg,icc), &
             !vgat%rmrveg (ilg,icc), &
             !vgat%rgveg (ilg,icc), &
             !vgat%litrfallveg (ilg,icc), &
             !vgat%reprocost(ilg,icc), &
             !!vgat%anveg (ilg,icc), &
             !vgat%rmlveg (ilg,icc), &
             !vgat%geremort (ilg,icc), &
             !vgat%intrmort (ilg,icc), &
             !vgat%lambda (ilg,icc), &
             !vgat%cc (ilg,icc), &
             !vgat%mm (ilg,icc), &
             !vgat%pftexist (ilg,icc), &
             !vgat%rothrlos (ilg,icc), &
             !vgat%pfcancmx (ilg,icc), &
             !vgat%nfcancmx (ilg,icc), &
             !vgat%lfstatus (ilg,icc), &
             !vgat%pandays (ilg,icc), &
             !vgat%todfrac(ilg,icc), &
             !tracer%gLeafMassgat(ilg,icc), &
             !tracer%bLeafMassgat(ilg,icc), &
             !tracer%stemMassgat(ilg,icc), &
             !tracer%rootMassgat(ilg,icc), &

             !!vgat%leafns2s(ilg,icc), &
             !vgat%stemns2s(ilg,icc), &
             !vgat%rootns2s(ilg,icc), &
             !vgat%re_alloc_s2l(ilg,icc), &
             !vgat%re_alloc_r2l(ilg,icc), &
             !vgat%re_alloc_sr2l(ilg,icc), &
             !vgat%lmaxt(ilg,icc), &
             !vgat%smaxt(ilg,icc), &
             !vgat%rmaxt(ilg,icc), &
             !vgat%lygleafmasmax(ilg,icc), &
             !vgat%lystemmassmax(ilg,icc), &
             !vgat%lyrootmassmax(ilg,icc), &
             !vgat%ngleafmas (ilg,icc), &
             !vgat%ngleafmas_ns (ilg,icc), &
             !vgat%ngleafmas_s (ilg,icc), &
             !vgat%nbleafmas (ilg,icc), &
             !vgat%nstemmass (ilg,icc), &
             !vgat%nstemmass_ns (ilg,icc), &
             !vgat%nstemmass_s (ilg,icc), &
             !vgat%nrootmass (ilg,icc), &
             !vgat%nrootmass_ns (ilg,icc), &
             !vgat%nrootmass_s (ilg,icc), &
             !vgat%nvgbiomas_veg (ilg,icc), &
             !vgat%ndemandveg_wp_npp(ilg,icc), &
             !vgat%nuptakeveg_p_nh4(ilg,icc), &
             !vgat%nuptakeveg_p_no3(ilg,icc), &
             !vgat%nuptakeveg_a_actl_nh4(ilg,icc), &
             !vgat%nuptakeveg_a_actl_no3(ilg,icc), &
             !vgat%nallocveg_l(ilg,icc), &
             !vgat%nallocveg_s(ilg,icc), &
             !vgat%nallocveg_r(ilg,icc), &
             !vgat%nresorpedveg_s(ilg,icc), &
             !vgat%nresorpedveg_r(ilg,icc), &
             !vgat%nre_allocveg_s2l(ilg,icc), &
             !vgat%nre_allocveg_r2l(ilg,icc), &
             !vgat%nleafns2sveg(ilg,icc), &
             !vgat%nstemns2sveg(ilg,icc), &
             !vgat%nrootns2sveg(ilg,icc), &
             !vgat%nlitrveg_l(ilg,icc), &
             !vgat%nlitrveg_s(ilg,icc), &
             !vgat%nlitrveg_r(ilg,icc), &
             !vgat%gl2bl_grass_nflux(ilg,icc), &
             !vgat%c2nveg_l(ilg,icc), &
             !vgat%c2nveg_s(ilg,icc), &
             !vgat%c2nveg_r(ilg,icc), &
             !vgat%c2nveg_wp(ilg,icc), &
             !vgat%redcoeff_vcmax(ilg,icc), &

             ! allocated with ilg, ican:
             !vgat%zolnc (ilg,ican), &
             !vgat%ailc (ilg,ican), &
             !vgat%cmasvegc (ilg,ican), &
             !vgat%alvsctm (ilg,ican), &
             !vgat%paic (ilg,ican), &
             !vgat%slaic (ilg,ican), &
             !vgat%alirctm (ilg,ican), &

             ! allocated with ilg, iccp1:
             !vgat%nepveg (ilg,iccp1), &
             !vgat%nbpveg (ilg,iccp1), &
             !vgat%hetroresveg (ilg,iccp1), &
             !vgat%nh4_mass (ilg,iccp1), &
             !vgat%no3_mass (ilg,iccp1), &
             !vgat%nlitrmass (ilg,iccp2), &
             !vgat%soilnmas (ilg,iccp2), &
             !vgat%bnf_free(ilg,iccp1), &
             !vgat%bnf_ant(ilg,icc), &
             !vgat%bnf_nat(ilg,icc), &
             !vgat%bnf_tot(ilg,iccp1), &
             !vgat%bnf_s_Cveg(ilg,icc), &
             !vgat%nstress(ilg,icc), &
             !vgat%nitrifveg(ilg,iccp1), &
             !vgat%no_nitveg(ilg,iccp1), &
             !vgat%no_denitveg(ilg,iccp1), &
             !vgat%no_nitdenitveg(ilg,iccp1), &
             !vgat%n2o_nitveg(ilg,iccp1), &
             !vgat%n2o_denitveg(ilg,iccp1), &
             !vgat%n2o_nitdenitveg(ilg,iccp1), &
             !vgat%n2_denitveg(ilg,iccp1), &
             !vgat%nvolveg(ilg,iccp1), &
             !vgat%nleachveg(ilg,iccp1), &
             !vgat%appl_fert(ilg,iccp1), &
             !vgat%ndep_nh4(ilg,iccp1), &
             !vgat%ndep_no3(ilg,iccp1), &
             !vgat%c2nveg_litr(ilg,iccp1), &
             !vgat%c2nveg_humus(ilg,iccp1), &
             !vgat%nhumtrsveg(ilg,iccp1), &
             !vgat%nmineralveg_litr(ilg,iccp1), &
             !vgat%nmineralveg_humus(ilg,iccp1), &
             !vgat%nimmobilveg_nh4(ilg,iccp1), &
             !vgat%nimmobilveg_no3(ilg,iccp1), &
             !vgat%fNnetlandveg(ilg,iccp1), &

             ! allocated with ilg, iccp2, ignd:
             !vgat%litrmass (ilg,iccp2,ignd), &
             !vgat%soilcmas (ilg,iccp2,ignd), &
             !vgat%litresveg (ilg,iccp2,ignd), &
             !vgat%soilcresveg (ilg,iccp2,ignd), &
             !vgat%humiftrsveg (ilg,iccp2,ignd), &
             !tracer%litrMassgat(ilg,iccp2,ignd), &
             !tracer%soilCMassgat(ilg,iccp2,ignd), &

             ! allocated with ilg, ignd:
             !          !vgat%rgmgat(ilg,ignd), &
             !vgat%sandgat(ilg,ignd), &
             !vgat%claygat(ilg,ignd), &
             !vgat%orgmgat(ilg,ignd), &

             ! allocated with ilg, ican, ignd:
             !vgat%rmatc (ilg,ican,ignd), &

             ! allocated with ilg, icc, ignd:
             !vgat%rmatctem (ilg,icc,ignd), &

             ! allocated with ilg, icc, {some number}:             
             !vgat%slopefrac (ilg,8), &
             !vgat%tmonth (12,ilg), &

             ! allocated with ilg
             !ctem_tile%fsnowacc_t (ilg), &
             !ctem_tile%CFLUX_GAacc_t (ilg), &
             !ctem_tile%USTARBS_GAacc_t (ilg), &
             !ctem_tile%ROFBacc_t (ilg), &
             !ctem_tile%QFCacc_t(ilg,ignd), &
             !ctem_tile%tcansacc_t (ilg), &
             !ctem_tile%tcanoaccgat_t (ilg), &
             !ctem_tile%taaccgat_t (ilg), &
             !ctem_tile%uvaccgat_t (ilg), &
             !ctem_tile%vvaccgat_t (ilg), &
             !ctem_tile%anmossac_t (ilg), &
             !ctem_tile%rmlmossac_t (ilg), &
             !ctem_tile%gppmossac_t (ilg), &
             !ctem_tile%tbaraccgat_t (ilg,ignd), &
             !ctem_tile%thliqacc_t (ilg,ignd), &
             !ctem_tile%thiceacc_t (ilg,ignd), &
             !ctem_tile%ancgvgac_t (ilg,icc), &
             !ctem_tile%rmlcgvga_t (ilg,icc), &

             !ctem_mo%laimaxg_mo (nlat,nmos,icc), &
             !ctem_mo%gleafmas_mo (nlat,nmos,icc), &
             !ctem_mo%gleafmas_NS_mo (nlat,nmos,icc), &
             !ctem_mo%gleafmass_mo (nlat,nmos,icc), &
             !ctem_mo%stemmass_mo (nlat,nmos,icc), &
             !ctem_mo%stemmass_NS_mo (nlat,nmos,icc), &
             !ctem_mo%stemmasss_mo (nlat,nmos,icc), &
             !ctem_mo%rootmass_mo (nlat,nmos,icc), &
             !ctem_mo%rootmass_NS_mo (nlat,nmos,icc), &
             !ctem_mo%rootmasss_mo (nlat,nmos,icc), &
             !ctem_mo%rootdpth_mo (nlat,nmos,icc), &
             !ctem_mo%litrfallveg_mo (nlat,nmos,icc), &
             !ctem_mo%npp_mo (nlat,nmos,icc), &
             !ctem_mo%gpp_mo (nlat,nmos,icc), &
             !ctem_mo%vcmax0_mo (nlat,nmos,icc), &
             !ctem_mo%leafns2s_mo (nlat,nmos,icc), &
             !ctem_mo%stemns2s_mo (nlat,nmos,icc), &
             !ctem_mo%rootns2s_mo (nlat,nmos,icc), &
             !ctem_mo%re_alloc_s2l_mo (nlat,nmos,icc), &
             !ctem_mo%re_alloc_r2l_mo (nlat,nmos,icc), &
             !ctem_mo%re_alloc_sr2l_mo (nlat,nmos,icc), &
             !ctem_mo%vgbiomas_mo (nlat,nmos,icc), &
             !ctem_mo%autores_mo (nlat,nmos,icc), &
             !ctem_mo%soilres_mo (nlat,nmos,icc), &
             !ctem_mo%humiftrsveg_mo (nlat,nmos,iccp2), &
             !ctem_mo%totcmass_mo (nlat,nmos,iccp1), &
             !ctem_mo%litrmass_mo (nlat,nmos,iccp2,ignd), &
             !ctem_mo%soilcmas_mo (nlat,nmos,iccp2,ignd), &
             !ctem_mo%litres_mo (nlat,nmos,iccp2,ignd), &
             !ctem_mo%soilcres_mo (nlat,nmos,iccp2,ignd), &
             !ctem_mo%ngleafmas_mo (nlat,nmos,icc), &
             !ctem_mo%ngleafmas_NS_mo (nlat,nmos,icc), &
             !ctem_mo%ngleafmass_mo (nlat,nmos,icc), &
             !ctem_mo%nbleafmas_mo (nlat,nmos,icc), &
             !ctem_mo%nstemmass_mo (nlat,nmos,icc), &
             !ctem_mo%nstemmass_NS_mo (nlat,nmos,icc), &
             !ctem_mo%nstemmasss_mo (nlat,nmos,icc), &
             !ctem_mo%nrootmass_mo (nlat,nmos,icc), &
             !ctem_mo%nrootmass_NS_mo (nlat,nmos,icc), &
             !ctem_mo%nrootmasss_mo (nlat,nmos,icc), &
             !ctem_mo%nvgbiomas_mo (nlat,nmos,icc), &
             !ctem_mo%ndemand_wp_npp_mo (nlat,nmos,icc), &
             !ctem_mo%nuptake_p_nh4_mo (nlat,nmos,icc), &
             !ctem_mo%nuptake_p_no3_mo (nlat,nmos,icc), &
             !ctem_mo%nuptake_a_actl_nh4_mo (nlat,nmos,icc), &
             !ctem_mo%nuptake_a_actl_no3_mo (nlat,nmos,icc), &
             !ctem_mo%nalloc_l_mo (nlat,nmos,icc), &
             !ctem_mo%nalloc_s_mo (nlat,nmos,icc), &
             !ctem_mo%nalloc_r_mo (nlat,nmos,icc), &
             !ctem_mo%nresorped_s_mo (nlat,nmos,icc), &
             !ctem_mo%nresorped_r_mo (nlat,nmos,icc), &
             !ctem_mo%nre_alloc_s2l_mo (nlat,nmos,icc), &
             !ctem_mo%nre_alloc_r2l_mo (nlat,nmos,icc), &
             !ctem_mo%nleafns2s_mo (nlat,nmos,icc), &
             !ctem_mo%nstemns2s_mo (nlat,nmos,icc), &
             !ctem_mo%nrootns2s_mo (nlat,nmos,icc), &
             !ctem_mo%nlitr_l_mo (nlat,nmos,icc), &
             !ctem_mo%nlitr_s_mo (nlat,nmos,icc), &
             !ctem_mo%nlitr_r_mo (nlat,nmos,icc), &
             !ctem_mo%gl2bl_grass_nflux_mo (nlat,nmos,icc), &
             !ctem_mo%c2n_l_mo (nlat,nmos,icc), &
             !ctem_mo%c2n_s_mo (nlat,nmos,icc), &
             !ctem_mo%c2n_r_mo (nlat,nmos,icc), &
             !ctem_mo%c2n_wp_mo (nlat,nmos,icc), &
             !ctem_mo%c2n_litr_mo (nlat,nmos,iccp1), &
             !ctem_mo%c2n_humus_mo (nlat,nmos,iccp1), &
             !ctem_mo%nhumtrs_mo (nlat,nmos,iccp1), &
             !ctem_mo%nmineral_litr_mo(nlat,nmos,iccp1), &
             !ctem_mo%nmineral_humus_mo(nlat,nmos,iccp1), &
             !ctem_mo%nimmobil_nh4_mo(nlat,nmos,iccp1), &
             !ctem_mo%nimmobil_no3_mo(nlat,nmos,iccp1), &
             !ctem_mo%fNnetland_mo(nlat,nmos,iccp1), &
             !ctem_mo%nep_mo (nlat,nmos,iccp1), &
             !ctem_mo%hetrores_mo (nlat,nmos,iccp1), &
             !ctem_mo%nbp_mo (nlat,nmos,iccp1), &
             !ctem_mo%emit_co2_mo (nlat,nmos,icc), &
             !ctem_mo%emit_co_mo (nlat,nmos,icc), &
             !ctem_mo%emit_ch4_mo (nlat,nmos,icc), &
             !ctem_mo%emit_nmhc_mo (nlat,nmos,icc), &
             !ctem_mo%emit_h2_mo (nlat,nmos,icc), &
             !ctem_mo%emit_nox_mo (nlat,nmos,icc), &
             !ctem_mo%emit_n2o_mo (nlat,nmos,icc), &
             !ctem_mo%emit_pm25_mo (nlat,nmos,icc), &
             !ctem_mo%emit_tpm_mo (nlat,nmos,icc), &
             !ctem_mo%emit_tc_mo (nlat,nmos,icc), &
             !ctem_mo%emit_oc_mo (nlat,nmos,icc), &
             !ctem_mo%emit_bc_mo (nlat,nmos,icc), &
             !ctem_mo%burnfrac_mo (nlat,nmos,icc), &
             !ctem_mo%bterm_mo (nlat,nmos,icc), &
             !ctem_mo%mterm_mo (nlat,nmos,icc), &
             !ctem_mo%smfuncveg_mo (nlat,nmos,icc), &

             !ctem_mo%nh4_mass_mo (nlat,nmos,iccp1), &
             !ctem_mo%no3_mass_mo (nlat,nmos,iccp1), &
             !ctem_mo%nlitrmass_mo (nlat,nmos,iccp2), &
             !ctem_mo%soilnmas_mo (nlat,nmos,iccp2), &
             !ctem_mo%bnf_tot_mo (nlat,nmos,iccp1), &
             !ctem_mo%bnf_s_Cveg_mo (nlat,nmos,icc), &
             !ctem_mo%bnf_free_mo (nlat,nmos,iccp1), &
             !ctem_mo%bnf_ant_mo (nlat,nmos,icc), &
             !ctem_mo%bnf_nat_mo (nlat,nmos,icc), &
             !ctem_mo%nstress_mo (nlat,nmos,icc), &
             !ctem_mo%nitrif_mo (nlat,nmos,iccp1), &
             !ctem_mo%no_nit_mo (nlat,nmos,iccp1), &
             !ctem_mo%no_denit_mo (nlat,nmos,iccp1), &
             !ctem_mo%no_nitdenit_mo (nlat,nmos,iccp1), &
             !ctem_mo%n2o_nit_mo (nlat,nmos,iccp1), &
             !ctem_mo%n2o_denit_mo (nlat,nmos,iccp1), &
             !ctem_mo%n2o_nitdenit_mo (nlat,nmos,iccp1), &
             !ctem_mo%n2_denit_mo (nlat,nmos,iccp1), &
             !ctem_mo%nvol_mo (nlat,nmos,iccp1), &
             !ctem_mo%nleach_mo (nlat,nmos,iccp1), &
             !ctem_mo%appl_fert_mo (nlat,nmos,iccp1), &
             !ctem_mo%ndep_nh4_mo (nlat,nmos,iccp1), &
             !ctem_mo%ndep_no3_mo (nlat,nmos,iccp1), &
!
             !ctem_grd_mo%laimaxg_mo_g (nlat), &
             !ctem_grd_mo%gleafmas_mo_g (nlat), &
             !ctem_grd_mo%gleafmas_NS_mo_g (nlat), &
             !ctem_grd_mo%gleafmass_mo_g (nlat), &
             !ctem_grd_mo%stemmass_mo_g (nlat), &
             !ctem_grd_mo%stemmass_NS_mo_g (nlat), &
             !ctem_grd_mo%stemmasss_mo_g (nlat), &
             !ctem_grd_mo%rootmass_mo_g (nlat), &
             !ctem_grd_mo%rootmass_NS_mo_g (nlat), &
             !ctem_grd_mo%rootmasss_mo_g (nlat), &
             !ctem_grd_mo%litrmass_mo_g (nlat,ignd), &
             !ctem_grd_mo%soilcmas_mo_g (nlat,ignd), &
             !ctem_grd_mo%litres_mo_g (nlat,ignd), &
             !ctem_grd_mo%soilcres_mo_g (nlat,ignd), &
             !ctem_grd_mo%nh4_mass_mo_g (nlat), &
             !ctem_grd_mo%no3_mass_mo_g (nlat), &
             !ctem_grd_mo%ngleafmas_mo_g (nlat), &
             !ctem_grd_mo%ngleafmas_NS_mo_g (nlat), &
             !ctem_grd_mo%ngleafmass_mo_g (nlat), &
             !ctem_grd_mo%nbleafmas_mo_g (nlat), &
             !ctem_grd_mo%nstemmass_mo_g (nlat), &
             !ctem_grd_mo%nstemmass_NS_mo_g (nlat), &
             !ctem_grd_mo%nstemmasss_mo_g (nlat), &
             !ctem_grd_mo%nrootmass_mo_g (nlat), &
             !ctem_grd_mo%nrootmass_NS_mo_g (nlat), &
             !ctem_grd_mo%nrootmasss_mo_g (nlat), &
             !ctem_grd_mo%ndemand_wp_npp_mo_g (nlat), &
             !ctem_grd_mo%nlitrmass_mo_g (nlat), &
             !ctem_grd_mo%soilnmas_mo_g (nlat), &
             !ctem_grd_mo%nvgbiomas_mo_g (nlat), &
             !ctem_grd_mo%litrfall_mo_g (nlat), &
             !ctem_grd_mo%humiftrs_mo_g (nlat), &
             !ctem_grd_mo%npp_mo_g (nlat), &
             !ctem_grd_mo%gpp_mo_g (nlat), &
             !ctem_grd_mo%vcmax0_mo_g (nlat), &
             !ctem_grd_mo%leafns2s_mo_g(nlat), &
             !ctem_grd_mo%stemns2s_mo_g(nlat), &
             !ctem_grd_mo%rootns2s_mo_g(nlat), &
             !ctem_grd_mo%re_alloc_s2l_mo_g(nlat), &
             !ctem_grd_mo%re_alloc_r2l_mo_g(nlat), &
             !ctem_grd_mo%re_alloc_sr2l_mo_g(nlat), &
             !ctem_grd_mo%nep_mo_g (nlat), &
             !ctem_grd_mo%nbp_mo_g (nlat), &
             !ctem_grd_mo%hetrores_mo_g (nlat), &
             !ctem_grd_mo%autores_mo_g (nlat), &
             !ctem_grd_mo%soilres_mo_g (nlat), &
             !ctem_grd_mo%vgbiomas_mo_g (nlat), &
             !ctem_grd_mo%totcmass_mo_g (nlat), &
             !ctem_grd_mo%emit_co2_mo_g (nlat), &
             !ctem_grd_mo%emit_co_mo_g (nlat), &
             !ctem_grd_mo%emit_ch4_mo_g (nlat), &
             !ctem_grd_mo%emit_nmhc_mo_g (nlat), &
             !ctem_grd_mo%emit_h2_mo_g (nlat), &
             !ctem_grd_mo%emit_nox_mo_g (nlat), &
             !ctem_grd_mo%emit_n2o_mo_g (nlat), &
             !ctem_grd_mo%emit_pm25_mo_g (nlat), &
             !ctem_grd_mo%emit_tpm_mo_g (nlat), &
             !ctem_grd_mo%emit_tc_mo_g (nlat), &
             !ctem_grd_mo%emit_oc_mo_g (nlat), &
             !ctem_grd_mo%emit_bc_mo_g (nlat), &
             !ctem_grd_mo%smfuncveg_mo_g (nlat), &
             !ctem_grd_mo%luc_emc_mo_g (nlat), &
             !ctem_grd_mo%lucltrin_mo_g (nlat), &
             !ctem_grd_mo%lucsocin_mo_g (nlat), &
             !ctem_grd_mo%burnfrac_mo_g (nlat), &
             !ctem_grd_mo%bterm_mo_g (nlat), &
             !ctem_grd_mo%lterm_mo_g(nlat), &
             !ctem_grd_mo%mterm_mo_g (nlat), &
             !ctem_grd_mo%ch4WetSpec_mo_g (nlat), &
             !ctem_grd_mo%wetfdyn_mo_g (nlat), &
             !ctem_grd_mo%wetfpres_mo_g (nlat), &
             !ctem_grd_mo%ch4WetDyn_mo_g (nlat), &
             !ctem_grd_mo%ch4soills_mo_g (nlat), &
             !ctem_grd_mo%cProduct_mo_g (nlat), &
             !ctem_grd_mo%nProduct_mo_g (nlat), &
             !ctem_grd_mo%fProductDecomp_mo_g (nlat), &
             !ctem_grd_mo%bnf_tot_mo_g (nlat), &
             !ctem_grd_mo%bnf_s_Cveg_mo_g (nlat), &
             !ctem_grd_mo%bnf_free_mo_g (nlat), &
             !ctem_grd_mo%bnf_ant_mo_g (nlat), &
             !ctem_grd_mo%bnf_nat_mo_g (nlat), &
             !ctem_grd_mo%nstress_mo_g (nlat), &
             !ctem_grd_mo%nitrif_mo_g (nlat), &
             !ctem_grd_mo%no_nit_mo_g (nlat), &
             !ctem_grd_mo%no_denit_mo_g (nlat), &
             !ctem_grd_mo%no_nitdenit_mo_g (nlat), &
             !ctem_grd_mo%n2o_nit_mo_g (nlat), &
             !ctem_grd_mo%n2o_denit_mo_g (nlat), &
             !ctem_grd_mo%n2o_nitdenit_mo_g (nlat), &
             !ctem_grd_mo%n2_denit_mo_g (nlat), &
             !ctem_grd_mo%nvol_mo_g (nlat), &
             !ctem_grd_mo%nleach_mo_g (nlat), &
             !ctem_grd_mo%appl_fert_mo_g (nlat), &
             !ctem_grd_mo%ndep_nh4_mo_g (nlat), &
             !ctem_grd_mo%ndep_no3_mo_g (nlat), &
             !ctem_grd_mo%nuptake_p_nh4_mo_g (nlat), &
             !ctem_grd_mo%nuptake_p_no3_mo_g (nlat), &
             !ctem_grd_mo%nuptake_a_actl_nh4_mo_g (nlat), &
             !ctem_grd_mo%nuptake_a_actl_no3_mo_g (nlat), &
             !ctem_grd_mo%nalloc_l_mo_g (nlat), &
             !ctem_grd_mo%nalloc_s_mo_g (nlat), &
             !ctem_grd_mo%nalloc_r_mo_g (nlat), &
             !ctem_grd_mo%nresorped_s_mo_g (nlat), &
             !ctem_grd_mo%nresorped_r_mo_g (nlat), &
             !ctem_grd_mo%nre_alloc_s2l_mo_g (nlat), &
             !ctem_grd_mo%nre_alloc_r2l_mo_g (nlat), &
             !ctem_grd_mo%nleafns2s_mo_g (nlat), &
             !ctem_grd_mo%nstemns2s_mo_g (nlat), &
             !ctem_grd_mo%nrootns2s_mo_g (nlat), &
             !ctem_grd_mo%nlitr_l_mo_g (nlat), &
             !ctem_grd_mo%nlitr_s_mo_g (nlat), &
             !ctem_grd_mo%nlitr_r_mo_g (nlat), &
             !ctem_grd_mo%gl2bl_grass_nflux_mo_g (nlat), &
             !ctem_grd_mo%c2n_l_mo_g (nlat), &
             !ctem_grd_mo%c2n_s_mo_g (nlat), &
             !ctem_grd_mo%c2n_r_mo_g (nlat), &
             !ctem_grd_mo%c2n_wp_mo_g (nlat), &
             !ctem_grd_mo%c2n_litr_mo_g (nlat), &
             !ctem_grd_mo%c2n_humus_mo_g (nlat), &
             !ctem_grd_mo%nhumtrs_mo_g (nlat), &
             !ctem_grd_mo%nmineral_litr_mo_g(nlat), &
             !ctem_grd_mo%nmineral_humus_mo_g(nlat), &
             !ctem_grd_mo%nimmobil_nh4_mo_g(nlat), &
             !ctem_grd_mo%nimmobil_no3_mo_g(nlat), &
             !ctem_grd_mo%fNnetland_mo_g(nlat), &

             !ctem_tile_mo%laimaxg_mo_t (nlat,nmos), &
             !ctem_tile_mo%gleafmas_mo_t (nlat,nmos), &
             !ctem_tile_mo%gleafmas_NS_mo_t (nlat,nmos), &
             !ctem_tile_mo%gleafmass_mo_t (nlat,nmos), &
             !ctem_tile_mo%stemmass_mo_t (nlat,nmos), &
             !ctem_tile_mo%stemmass_NS_mo_t (nlat,nmos), &
             !ctem_tile_mo%stemmasss_mo_t (nlat,nmos), &
             !ctem_tile_mo%rootmass_mo_t (nlat,nmos), &
             !ctem_tile_mo%rootmass_NS_mo_t (nlat,nmos), &
             !ctem_tile_mo%rootmasss_mo_t (nlat,nmos), &
             !ctem_tile_mo%litrfall_mo_t (nlat,nmos), &
             !ctem_tile_mo%humiftrs_mo_t (nlat,nmos), &
             !ctem_tile_mo%npp_mo_t (nlat,nmos), &
             !ctem_tile_mo%gpp_mo_t (nlat,nmos), &
             !ctem_tile_mo%vcmax0_mo_t (nlat,nmos), &
             !ctem_tile_mo%leafns2s_mo_t (nlat,nmos), &
             !ctem_tile_mo%stemns2s_mo_t (nlat,nmos), &
             !ctem_tile_mo%rootns2s_mo_t (nlat,nmos), &
             !ctem_tile_mo%re_alloc_s2l_mo_t (nlat,nmos), &
             !ctem_tile_mo%re_alloc_r2l_mo_t (nlat,nmos), &
             !ctem_tile_mo%re_alloc_sr2l_mo_t (nlat,nmos), &
             !ctem_tile_mo%vgbiomas_mo_t (nlat,nmos), &
             !ctem_tile_mo%autores_mo_t (nlat,nmos), &
             !ctem_tile_mo%soilres_mo_t (nlat,nmos), &
             !ctem_tile_mo%totcmass_mo_t (nlat,nmos), &
             !ctem_tile_mo%nh4_mass_mo_t (nlat,nmos), &
             !ctem_tile_mo%no3_mass_mo_t (nlat,nmos), &
             !ctem_tile_mo%ngleafmas_mo_t (nlat,nmos), &
             !ctem_tile_mo%ngleafmas_NS_mo_t (nlat,nmos), &
             !ctem_tile_mo%ngleafmass_mo_t (nlat,nmos), &
             !ctem_tile_mo%nbleafmas_mo_t (nlat,nmos), &
             !ctem_tile_mo%nstemmass_mo_t (nlat,nmos), &
             !ctem_tile_mo%nstemmass_NS_mo_t (nlat,nmos), &
             !ctem_tile_mo%nstemmasss_mo_t (nlat,nmos), &
             !ctem_tile_mo%nrootmass_mo_t (nlat,nmos), &
             !ctem_tile_mo%nrootmass_NS_mo_t (nlat,nmos), &
             !ctem_tile_mo%nrootmasss_mo_t (nlat,nmos), &
             !ctem_tile_mo%ndemand_wp_npp_mo_t (nlat,nmos), &
             !ctem_tile_mo%nlitrmass_mo_t (nlat,nmos), &
             !ctem_tile_mo%soilnmas_mo_t (nlat,nmos), &
             !ctem_tile_mo%nvgbiomas_mo_t (nlat,nmos), &
             !ctem_tile_mo%litrmass_mo_t (nlat,nmos,ignd), &
             !ctem_tile_mo%soilcmas_mo_t (nlat,nmos,ignd), &
             !ctem_tile_mo%litres_mo_t (nlat,nmos,ignd), &
             !ctem_tile_mo%soilcres_mo_t (nlat,nmos,ignd), &
             !ctem_tile_mo%nep_mo_t (nlat,nmos), &
             !ctem_tile_mo%hetrores_mo_t (nlat,nmos), &
             !ctem_tile_mo%nbp_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_co2_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_co_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_ch4_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_nmhc_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_h2_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_nox_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_n2o_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_pm25_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_tpm_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_tc_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_oc_mo_t (nlat,nmos), &
             !ctem_tile_mo%emit_bc_mo_t (nlat,nmos), &
             !ctem_tile_mo%burnfrac_mo_t (nlat,nmos), &
             !ctem_tile_mo%smfuncveg_mo_t (nlat,nmos), &
             !ctem_tile_mo%bterm_mo_t (nlat,nmos), &
             !ctem_tile_mo%luc_emc_mo_t (nlat,nmos), &
             !ctem_tile_mo%lterm_mo_t (nlat,nmos), &
             !ctem_tile_mo%lucsocin_mo_t (nlat,nmos), &
             !ctem_tile_mo%mterm_mo_t (nlat,nmos), &
             !ctem_tile_mo%lucltrin_mo_t (nlat,nmos), &
             !ctem_tile_mo%ch4WetSpec_mo_t (nlat,nmos), &
             !ctem_tile_mo%wetfdyn_mo_t (nlat,nmos), &
             !ctem_tile_mo%wetfpres_mo_t (nlat,nmos), &
             !ctem_tile_mo%ch4WetDyn_mo_t (nlat,nmos), &
             !ctem_tile_mo%ch4soills_mo_t (nlat,nmos), &
             !ctem_tile_mo%wind_mo_t (nlat,nmos), &
             !ctem_tile_mo%fProductDecomp_mo_t (nlat,nmos), &
             !ctem_tile_mo%bnf_tot_mo_t (nlat,nmos), &
             !ctem_tile_mo%bnf_s_Cveg_mo_t (nlat,nmos), &
             !ctem_tile_mo%bnf_free_mo_t (nlat,nmos), &
             !ctem_tile_mo%bnf_ant_mo_t (nlat,nmos), &
             !ctem_tile_mo%bnf_nat_mo_t (nlat,nmos), &
             !ctem_tile_mo%nstress_mo_t (nlat,nmos), &
             !ctem_tile_mo%nitrif_mo_t (nlat,nmos), &
             !ctem_tile_mo%no_nit_mo_t (nlat,nmos), &
             !ctem_tile_mo%no_denit_mo_t (nlat,nmos), &
             !ctem_tile_mo%no_nitdenit_mo_t (nlat,nmos), &
             !ctem_tile_mo%n2o_nit_mo_t (nlat,nmos), &
             !ctem_tile_mo%n2o_denit_mo_t (nlat,nmos), &
             !ctem_tile_mo%n2o_nitdenit_mo_t (nlat,nmos), &
             !ctem_tile_mo%n2_denit_mo_t (nlat,nmos), &
             !ctem_tile_mo%nvol_mo_t (nlat,nmos), &
             !ctem_tile_mo%nleach_mo_t (nlat,nmos), &
             !ctem_tile_mo%appl_fert_mo_t (nlat,nmos), &
             !ctem_tile_mo%ndep_nh4_mo_t (nlat,nmos), &
             !ctem_tile_mo%ndep_no3_mo_t (nlat,nmos), &
             !ctem_tile_mo%nuptake_p_nh4_mo_t (nlat,nmos), &
             !ctem_tile_mo%nuptake_p_no3_mo_t (nlat,nmos), &
             !ctem_tile_mo%nuptake_a_actl_nh4_mo_t (nlat,nmos), &
             !ctem_tile_mo%nuptake_a_actl_no3_mo_t (nlat,nmos), &
             !ctem_tile_mo%nalloc_l_mo_t (nlat,nmos), &
             !ctem_tile_mo%nalloc_s_mo_t (nlat,nmos), &
             !ctem_tile_mo%nalloc_r_mo_t (nlat,nmos), &
             !ctem_tile_mo%nresorped_s_mo_t (nlat,nmos), &
             !ctem_tile_mo%nresorped_r_mo_t (nlat,nmos), &
             !ctem_tile_mo%nre_alloc_s2l_mo_t (nlat,nmos), &
             !ctem_tile_mo%nre_alloc_r2l_mo_t (nlat,nmos), &
             !ctem_tile_mo%nleafns2s_mo_t (nlat,nmos), &
             !ctem_tile_mo%nstemns2s_mo_t (nlat,nmos), &
             !ctem_tile_mo%nrootns2s_mo_t (nlat,nmos), &
             !ctem_tile_mo%nlitr_l_mo_t (nlat,nmos), &
             !ctem_tile_mo%nlitr_s_mo_t (nlat,nmos), &
             !ctem_tile_mo%nlitr_r_mo_t (nlat,nmos), &
             !ctem_tile_mo%gl2bl_grass_nflux_mo_t (nlat,nmos), &
             !ctem_tile_mo%c2n_l_mo_t (nlat,nmos), &
             !ctem_tile_mo%c2n_s_mo_t (nlat,nmos), &
             !ctem_tile_mo%c2n_r_mo_t (nlat,nmos), &
             !ctem_tile_mo%c2n_wp_mo_t (nlat,nmos), &
             !ctem_tile_mo%c2n_litr_mo_t (nlat,nmos), &
             !ctem_tile_mo%c2n_humus_mo_t (nlat,nmos), &
             !ctem_tile_mo%nhumtrs_mo_t (nlat,nmos), &
             !ctem_tile_mo%nmineral_litr_mo_t(nlat,nmos), &
             !ctem_tile_mo%nmineral_humus_mo_t(nlat,nmos), &
             !ctem_tile_mo%nimmobil_nh4_mo_t(nlat,nmos), &
             !ctem_tile_mo%nimmobil_no3_mo_t(nlat,nmos), &
             !ctem_tile_mo%fNnetland_mo_t(nlat,nmos), &

             !ctem_yr%laimaxg_yr (nlat,nmos,icc), &
             !ctem_yr%gleafmas_yr (nlat,nmos,icc), &
             !ctem_yr%gleafmas_NS_yr (nlat,nmos,icc), &
             !ctem_yr%gleafmass_yr (nlat,nmos,icc), &
             !ctem_yr%bleafmas_yr (nlat,nmos,icc), &
             !ctem_yr%stemmass_yr (nlat,nmos,icc), &
             !ctem_yr%stemmass_NS_yr (nlat,nmos,icc), &
             !ctem_yr%stemmasss_yr (nlat,nmos,icc), &
             !ctem_yr%rootmass_yr (nlat,nmos,icc), &
             !ctem_yr%rootmass_NS_yr (nlat,nmos,icc), &
             !ctem_yr%rootmasss_yr (nlat,nmos,icc), &
             !ctem_yr%npp_yr (nlat,nmos,icc), &
             !ctem_yr%gpp_yr (nlat,nmos,icc), &
             !ctem_yr%vcmax0_yr (nlat,nmos,icc), &
             !ctem_yr%leafns2s_yr (nlat,nmos,icc), &
             !ctem_yr%stemns2s_yr (nlat,nmos,icc), &
             !ctem_yr%rootns2s_yr (nlat,nmos,icc), &
             !ctem_yr%re_alloc_s2l_yr (nlat,nmos,icc), &
             !ctem_yr%re_alloc_r2l_yr (nlat,nmos,icc), &
             !ctem_yr%re_alloc_sr2l_yr (nlat,nmos,icc), &
             !ctem_yr%vgbiomas_yr (nlat,nmos,icc), &
             !ctem_yr%autores_yr (nlat,nmos,icc), &
             !ctem_yr%totcmass_yr (nlat,nmos,iccp1), &
             !ctem_yr%litrmass_yr (nlat,nmos,iccp2,ignd), &
             !ctem_yr%soilcmas_yr (nlat,nmos,iccp2,ignd), &
             !ctem_yr%litres_yr (nlat,nmos,iccp2,ignd), &
             !ctem_yr%soilcres_yr (nlat,nmos,iccp2,ignd), &
             !ctem_yr%ngleafmas_yr (nlat,nmos,icc), &
             !ctem_yr%ngleafmas_NS_yr (nlat,nmos,icc), &
             !ctem_yr%ngleafmass_yr (nlat,nmos,icc), &
             !ctem_yr%nbleafmas_yr (nlat,nmos,icc), &
             !ctem_yr%nstemmass_yr (nlat,nmos,icc), &
             !ctem_yr%nstemmass_NS_yr (nlat,nmos,icc), &
             !ctem_yr%nstemmasss_yr (nlat,nmos,icc), &
             !ctem_yr%nrootmass_yr (nlat,nmos,icc), &
             !ctem_yr%nrootmass_NS_yr (nlat,nmos,icc), &
             !ctem_yr%nrootmasss_yr (nlat,nmos,icc), &
             !ctem_yr%nvgbiomas_yr (nlat,nmos,icc), &
             !ctem_yr%ndemand_wp_npp_yr (nlat,nmos,icc), &
             !ctem_yr%nuptake_p_nh4_yr (nlat,nmos,icc), &
             !ctem_yr%nuptake_p_no3_yr (nlat,nmos,icc), &
             !ctem_yr%nuptake_a_actl_nh4_yr (nlat,nmos,icc), &
             !ctem_yr%nuptake_a_actl_no3_yr (nlat,nmos,icc), &
             !ctem_yr%nalloc_l_yr (nlat,nmos,icc), &
             !ctem_yr%nalloc_s_yr (nlat,nmos,icc), &
             !ctem_yr%nalloc_r_yr (nlat,nmos,icc), &
             !ctem_yr%nresorped_s_yr (nlat,nmos,icc), &
             !ctem_yr%nresorped_r_yr (nlat,nmos,icc), &
             !ctem_yr%nre_alloc_s2l_yr (nlat,nmos,icc), &
             !ctem_yr%nre_alloc_r2l_yr (nlat,nmos,icc), &
             !ctem_yr%nleafns2s_yr (nlat,nmos,icc), &
             !ctem_yr%nstemns2s_yr (nlat,nmos,icc), &
             !ctem_yr%nrootns2s_yr (nlat,nmos,icc), &
             !ctem_yr%nlitr_l_yr (nlat,nmos,icc), &
             !ctem_yr%nlitr_s_yr (nlat,nmos,icc), &
             !ctem_yr%nlitr_r_yr (nlat,nmos,icc), &
             !ctem_yr%gl2bl_grass_nflux_yr (nlat,nmos,icc), &
             !ctem_yr%c2n_l_yr (nlat,nmos,icc), &
             !ctem_yr%c2n_s_yr (nlat,nmos,icc), &
             !ctem_yr%c2n_r_yr (nlat,nmos,icc), &
             !ctem_yr%c2n_wp_yr (nlat,nmos,icc), &
             !ctem_yr%c2n_litr_yr (nlat,nmos,iccp1), &
             !ctem_yr%c2n_humus_yr (nlat,nmos,iccp1), &
             !ctem_yr%nhumtrs_yr (nlat,nmos,iccp1), &
             !ctem_yr%nmineral_litr_yr(nlat,nmos,iccp1), &
             !ctem_yr%nmineral_humus_yr(nlat,nmos,iccp1), &
             !ctem_yr%nimmobil_nh4_yr(nlat,nmos,iccp1), &
             !ctem_yr%nimmobil_no3_yr(nlat,nmos,iccp1), &
             !ctem_yr%fNnetland_yr(nlat,nmos,iccp1), &
             !ctem_yr%nlitrmass_yr (nlat,nmos,iccp2), &
             !ctem_yr%soilnmas_yr (nlat,nmos,iccp2), &
             !ctem_yr%nh4_mass_yr (nlat,nmos,iccp1), &
             !ctem_yr%no3_mass_yr (nlat,nmos,iccp1), &
             !ctem_yr%nep_yr (nlat,nmos,iccp1), &
             !ctem_yr%hetrores_yr (nlat,nmos,iccp1), &
             !ctem_yr%nbp_yr (nlat,nmos,iccp1), &
             !ctem_yr%emit_co2_yr (nlat,nmos,icc), &
             !ctem_yr%emit_co_yr (nlat,nmos,icc), &
             !ctem_yr%emit_ch4_yr (nlat,nmos,icc), &
             !ctem_yr%emit_nmhc_yr (nlat,nmos,icc), &
             !ctem_yr%emit_h2_yr (nlat,nmos,icc), &
             !ctem_yr%emit_nox_yr (nlat,nmos,icc), &
             !ctem_yr%emit_n2o_yr (nlat,nmos,icc), &
             !ctem_yr%emit_pm25_yr (nlat,nmos,icc), &
             !ctem_yr%emit_tpm_yr (nlat,nmos,icc), &
             !ctem_yr%emit_tc_yr (nlat,nmos,icc), &
             !ctem_yr%emit_oc_yr (nlat,nmos,icc), &
             !ctem_yr%emit_bc_yr (nlat,nmos,icc), &
             !ctem_yr%bterm_yr (nlat,nmos,icc), &
             !ctem_yr%mterm_yr (nlat,nmos,icc), &
             !ctem_yr%burnfrac_yr (nlat,nmos,icc), &
             !ctem_yr%smfuncveg_yr (nlat,nmos,icc), &
             !ctem_yr%veghght_yr (nlat,nmos,icc), &
             !ctem_yr%litrfall_yr (nlat,nmos,icc), &
             !ctem_yr%bnf_tot_yr (nlat,nmos,iccp1), &
             !ctem_yr%bnf_s_Cveg_yr (nlat,nmos,icc), &
             !ctem_yr%bnf_free_yr (nlat,nmos,iccp1), &
             !ctem_yr%bnf_ant_yr (nlat,nmos,icc), &
             !ctem_yr%bnf_nat_yr (nlat,nmos,icc), &
             !ctem_yr%nstress_yr (nlat,nmos,icc), &
             !ctem_yr%nitrif_yr (nlat,nmos,iccp1), &
             !ctem_yr%no_nit_yr (nlat,nmos,iccp1), &
             !ctem_yr%no_denit_yr (nlat,nmos,iccp1), &
             !ctem_yr%no_nitdenit_yr (nlat,nmos,iccp1), &
             !ctem_yr%n2o_nit_yr (nlat,nmos,iccp1), &
             !ctem_yr%n2o_denit_yr (nlat,nmos,iccp1), &
             !ctem_yr%n2o_nitdenit_yr (nlat,nmos,iccp1), &
             !ctem_yr%n2_denit_yr (nlat,nmos,iccp1), &
             !ctem_yr%nvol_yr (nlat,nmos,iccp1), &
             !ctem_yr%nleach_yr (nlat,nmos,iccp1), &
             !ctem_yr%appl_fert_yr (nlat,nmos,iccp1), &
             !ctem_yr%ndep_nh4_yr (nlat,nmos,iccp1), &
             !ctem_yr%ndep_no3_yr (nlat,nmos,iccp1), &

             !ctem_grd_yr%laimaxg_yr_g (nlat), &
             !ctem_grd_yr%gleafmas_yr_g (nlat), &
             !ctem_grd_yr%gleafmas_NS_yr_g (nlat), &
             !ctem_grd_yr%gleafmass_yr_g (nlat), &
             !ctem_grd_yr%bleafmas_yr_g (nlat), &
             !ctem_grd_yr%stemmass_yr_g (nlat), &
             !ctem_grd_yr%stemmass_NS_yr_g (nlat), &
             !ctem_grd_yr%stemmasss_yr_g (nlat), &
             !ctem_grd_yr%rootmass_yr_g (nlat), &
             !ctem_grd_yr%rootmass_NS_yr_g (nlat), &
             !ctem_grd_yr%rootmasss_yr_g (nlat), &
             !ctem_grd_yr%litrmass_yr_g (nlat,ignd), &
             !ctem_grd_yr%soilcmas_yr_g (nlat,ignd), &
             !ctem_grd_yr%litres_yr_g (nlat,ignd), &
             !ctem_grd_yr%soilcres_yr_g (nlat,ignd), &
             !ctem_grd_yr%nh4_mass_yr_g (nlat), &
             !ctem_grd_yr%no3_mass_yr_g (nlat), &
             !ctem_grd_yr%ngleafmas_yr_g (nlat), &
             !ctem_grd_yr%ngleafmas_NS_yr_g (nlat), &
             !ctem_grd_yr%ngleafmass_yr_g (nlat), &
             !ctem_grd_yr%nbleafmas_yr_g (nlat), &
             !ctem_grd_yr%nstemmass_yr_g (nlat), &
             !ctem_grd_yr%nstemmass_NS_yr_g (nlat), &
             !ctem_grd_yr%nstemmasss_yr_g (nlat), &
             !ctem_grd_yr%nrootmass_yr_g (nlat), &
             !ctem_grd_yr%nrootmass_NS_yr_g (nlat), &
             !ctem_grd_yr%nrootmasss_yr_g (nlat), &
             !ctem_grd_yr%nvgbiomas_yr_g (nlat), &
             !ctem_grd_yr%ndemand_wp_npp_yr_g (nlat), &
             !ctem_grd_yr%nlitrmass_yr_g (nlat), &
             !ctem_grd_yr%soilnmas_yr_g (nlat), &
             !ctem_grd_yr%npp_yr_g (nlat), &
             !ctem_grd_yr%gpp_yr_g (nlat), &
             !ctem_grd_yr%vcmax0_yr_g (nlat), &
             !ctem_grd_yr%leafns2s_yr_g (nlat), &
             !ctem_grd_yr%stemns2s_yr_g (nlat), &
             !ctem_grd_yr%rootns2s_yr_g (nlat), &
             !ctem_grd_yr%re_alloc_s2l_yr_g (nlat), &
             !ctem_grd_yr%re_alloc_r2l_yr_g (nlat), &
             !ctem_grd_yr%re_alloc_sr2l_yr_g (nlat), &
             !ctem_grd_yr%nep_yr_g (nlat), &
             !ctem_grd_yr%nbp_yr_g (nlat), &
             !ctem_grd_yr%hetrores_yr_g (nlat), &
             !ctem_grd_yr%autores_yr_g (nlat), &
             !ctem_grd_yr%vgbiomas_yr_g (nlat), &
             !ctem_grd_yr%totcmass_yr_g (nlat), &
             !ctem_grd_yr%emit_co2_yr_g (nlat), &
             !ctem_grd_yr%emit_co_yr_g (nlat), &
             !ctem_grd_yr%emit_ch4_yr_g (nlat), &
             !ctem_grd_yr%emit_nmhc_yr_g (nlat), &
             !ctem_grd_yr%emit_h2_yr_g (nlat), &
             !ctem_grd_yr%emit_nox_yr_g (nlat), &
             !ctem_grd_yr%emit_n2o_yr_g (nlat), &
             !ctem_grd_yr%emit_pm25_yr_g (nlat), &
             !ctem_grd_yr%emit_tpm_yr_g (nlat), &
             !ctem_grd_yr%emit_tc_yr_g (nlat), &
             !ctem_grd_yr%emit_oc_yr_g (nlat), &
             !ctem_grd_yr%emit_bc_yr_g (nlat), &
             !ctem_grd_yr%smfuncveg_yr_g (nlat), &
             !ctem_grd_yr%luc_emc_yr_g (nlat), &
             !ctem_grd_yr%lucltrin_yr_g (nlat), &
             !ctem_grd_yr%lucsocin_yr_g (nlat), &
             !ctem_grd_yr%burnfrac_yr_g (nlat), &
             !ctem_grd_yr%bterm_yr_g (nlat), &
             !ctem_grd_yr%lterm_yr_g (nlat), &
             !ctem_grd_yr%mterm_yr_g (nlat), &
             !ctem_grd_yr%ch4WetSpec_yr_g (nlat), &
             !ctem_grd_yr%wetfdyn_yr_g (nlat), &
             !ctem_grd_yr%ch4WetDyn_yr_g (nlat), &
             !ctem_grd_yr%ch4soills_yr_g (nlat), &
             !ctem_grd_yr%veghght_yr_g (nlat), &
             !ctem_grd_yr%peatdep_yr_g (nlat), &
             !ctem_grd_yr%peatSoilC_yr_g (nlat), & 
             !ctem_grd_yr%cProduct_yr_g (nlat), &
             !ctem_grd_yr%nProduct_yr_g (nlat), &
             !ctem_grd_yr%fProductDecomp_yr_g (nlat), &
             !ctem_grd_yr%litrfall_yr_g (nlat), &
             !ctem_grd_yr%bnf_tot_yr_g (nlat), &
             !ctem_grd_yr%bnf_s_Cveg_yr_g (nlat), &
             !ctem_grd_yr%bnf_free_yr_g (nlat), &
             !ctem_grd_yr%bnf_ant_yr_g (nlat), &
             !ctem_grd_yr%bnf_nat_yr_g (nlat), &
             !ctem_grd_yr%nstress_yr_g (nlat), &
             !ctem_grd_yr%nitrif_yr_g (nlat), &
             !ctem_grd_yr%no_nit_yr_g (nlat), &
             !ctem_grd_yr%no_denit_yr_g (nlat), &
             !ctem_grd_yr%no_nitdenit_yr_g (nlat), &
             !ctem_grd_yr%n2o_nit_yr_g (nlat), &
             !ctem_grd_yr%n2o_denit_yr_g (nlat), &
             !ctem_grd_yr%n2o_nitdenit_yr_g (nlat), &
             !ctem_grd_yr%n2_denit_yr_g (nlat), &
             !ctem_grd_yr%nvol_yr_g (nlat), &
             !ctem_grd_yr%nleach_yr_g (nlat), &
             !ctem_grd_yr%appl_fert_yr_g (nlat), &
             !ctem_grd_yr%ndep_nh4_yr_g (nlat), &
             !ctem_grd_yr%ndep_no3_yr_g (nlat), &
             !ctem_grd_yr%nuptake_p_nh4_yr_g (nlat), &
             !ctem_grd_yr%nuptake_p_no3_yr_g (nlat), &
             !ctem_grd_yr%nuptake_a_actl_nh4_yr_g (nlat), &
             !ctem_grd_yr%nuptake_a_actl_no3_yr_g (nlat), &
             !ctem_grd_yr%nalloc_l_yr_g (nlat), &
             !ctem_grd_yr%nalloc_s_yr_g (nlat), &
             !ctem_grd_yr%nalloc_r_yr_g (nlat), &
             !ctem_grd_yr%nresorped_s_yr_g (nlat), &
             !ctem_grd_yr%nresorped_r_yr_g (nlat), &
             !ctem_grd_yr%nre_alloc_s2l_yr_g (nlat), &
             !ctem_grd_yr%nre_alloc_r2l_yr_g (nlat), &
             !ctem_grd_yr%nleafns2s_yr_g (nlat), &
             !ctem_grd_yr%nstemns2s_yr_g (nlat), &
             !ctem_grd_yr%nrootns2s_yr_g (nlat), &
             !ctem_grd_yr%nlitr_l_yr_g (nlat), &
             !ctem_grd_yr%nlitr_s_yr_g (nlat), &
             !ctem_grd_yr%nlitr_r_yr_g (nlat), &
             !ctem_grd_yr%gl2bl_grass_nflux_yr_g (nlat), &
             !ctem_grd_yr%c2n_l_yr_g (nlat), &
             !ctem_grd_yr%c2n_s_yr_g (nlat), &
             !ctem_grd_yr%c2n_r_yr_g (nlat), &
             !ctem_grd_yr%c2n_wp_yr_g (nlat), &
             !ctem_grd_yr%c2n_litr_yr_g (nlat), &
             !ctem_grd_yr%c2n_humus_yr_g (nlat), &
             !ctem_grd_yr%nhumtrs_yr_g (nlat), &
             !ctem_grd_yr%nmineral_litr_yr_g(nlat), &
             !ctem_grd_yr%nmineral_humus_yr_g(nlat), &
             !ctem_grd_yr%nimmobil_nh4_yr_g(nlat), &
             !ctem_grd_yr%nimmobil_no3_yr_g(nlat), &
             !ctem_grd_yr%fNnetland_yr_g(nlat), &

             !ctem_tile_yr%laimaxg_yr_t (nlat,nmos), &
             !ctem_tile_yr%gleafmas_yr_t (nlat,nmos), &
             !ctem_tile_yr%gleafmas_NS_yr_t (nlat,nmos), &
             !ctem_tile_yr%gleafmass_yr_t (nlat,nmos), &
             !ctem_tile_yr%bleafmas_yr_t (nlat,nmos), &
             !ctem_tile_yr%stemmass_yr_t (nlat,nmos), &
             !ctem_tile_yr%stemmass_NS_yr_t (nlat,nmos), &
             !ctem_tile_yr%stemmasss_yr_t (nlat,nmos), &
             !ctem_tile_yr%rootmass_yr_t (nlat,nmos), &
             !ctem_tile_yr%rootmass_NS_yr_t (nlat,nmos), &
             !ctem_tile_yr%rootmasss_yr_t (nlat,nmos), &
             !ctem_tile_yr%npp_yr_t (nlat,nmos), &
             !ctem_tile_yr%gpp_yr_t (nlat,nmos), &
             !ctem_tile_yr%vcmax0_yr_t (nlat,nmos), &
             !ctem_tile_yr%leafns2s_yr_t (nlat,nmos), &
             !ctem_tile_yr%stemns2s_yr_t (nlat,nmos), &
             !ctem_tile_yr%rootns2s_yr_t (nlat,nmos), &
             !ctem_tile_yr%re_alloc_s2l_yr_t (nlat,nmos), &
             !ctem_tile_yr%re_alloc_r2l_yr_t (nlat,nmos), &
             !ctem_tile_yr%re_alloc_sr2l_yr_t (nlat,nmos), &
             !ctem_tile_yr%vgbiomas_yr_t (nlat,nmos), &
             !ctem_tile_yr%autores_yr_t (nlat,nmos), &
             !ctem_tile_yr%totcmass_yr_t (nlat,nmos), &
             !ctem_tile_yr%nh4_mass_yr_t (nlat,nmos), &
             !ctem_tile_yr%no3_mass_yr_t (nlat,nmos), &
             !ctem_tile_yr%ngleafmas_yr_t (nlat,nmos), &
             !ctem_tile_yr%ngleafmas_NS_yr_t (nlat,nmos), &
             !ctem_tile_yr%ngleafmass_yr_t (nlat,nmos), &
             !ctem_tile_yr%nbleafmas_yr_t (nlat,nmos), &
             !ctem_tile_yr%nstemmass_yr_t (nlat,nmos), &
             !ctem_tile_yr%nstemmass_NS_yr_t (nlat,nmos), &
             !ctem_tile_yr%nstemmasss_yr_t (nlat,nmos), &
             !ctem_tile_yr%nrootmass_yr_t (nlat,nmos), &
             !ctem_tile_yr%nrootmass_NS_yr_t (nlat,nmos), &
             !ctem_tile_yr%nrootmasss_yr_t (nlat,nmos), &
             !ctem_tile_yr%ndemand_wp_npp_yr_t (nlat,nmos), &
             !ctem_tile_yr%nlitrmass_yr_t (nlat,nmos), &
             !ctem_tile_yr%soilnmas_yr_t (nlat,nmos), &
             !ctem_tile_yr%nvgbiomas_yr_t (nlat,nmos), &
             !ctem_tile_yr%litrmass_yr_t (nlat,nmos,ignd), &
             !ctem_tile_yr%soilcmas_yr_t (nlat,nmos,ignd), &
             !ctem_tile_yr%litres_yr_t (nlat,nmos,ignd), &
             !ctem_tile_yr%soilcres_yr_t (nlat,nmos,ignd), &
             !ctem_tile_yr%nep_yr_t (nlat,nmos), &
             !ctem_tile_yr%hetrores_yr_t (nlat,nmos), &
             !ctem_tile_yr%nbp_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_co2_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_co_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_ch4_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_nmhc_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_h2_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_nox_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_n2o_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_pm25_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_tpm_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_tc_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_oc_yr_t (nlat,nmos), &
             !ctem_tile_yr%emit_bc_yr_t (nlat,nmos), &
             !ctem_tile_yr%burnfrac_yr_t (nlat,nmos), &
             !ctem_tile_yr%smfuncveg_yr_t (nlat,nmos), &
             !ctem_tile_yr%bterm_yr_t (nlat,nmos), &
             !ctem_tile_yr%luc_emc_yr_t (nlat,nmos), &
             !ctem_tile_yr%lterm_yr_t (nlat,nmos), &
             !ctem_tile_yr%lucsocin_yr_t (nlat,nmos), &
             !ctem_tile_yr%mterm_yr_t (nlat,nmos), &
             !ctem_tile_yr%lucltrin_yr_t (nlat,nmos), &
             !ctem_tile_yr%ch4WetSpec_yr_t (nlat,nmos), &
             !ctem_tile_yr%wetfdyn_yr_t (nlat,nmos), &
             !ctem_tile_yr%ch4WetDyn_yr_t (nlat,nmos), &
             !ctem_tile_yr%ch4soills_yr_t (nlat,nmos), &
             !ctem_tile_yr%veghght_yr_t (nlat,nmos), &
             !ctem_tile_yr%peatdep_yr_t (nlat,nmos), &
             !ctem_tile_yr%peatSoilC_yr_t (nlat,nmos), &
             !ctem_tile_yr%fProductDecomp_yr_t (nlat,nmos), &
             !ctem_tile_yr%litrfall_yr_t (nlat,nmos), &
             !ctem_tile_yr%bnf_tot_yr_t (nlat,nmos), &
             !ctem_tile_yr%bnf_s_Cveg_yr_t (nlat,nmos), &
             !ctem_tile_yr%bnf_free_yr_t (nlat,nmos), &
             !ctem_tile_yr%bnf_ant_yr_t (nlat,nmos), &
             !ctem_tile_yr%bnf_nat_yr_t (nlat,nmos), &
             !ctem_tile_yr%nstress_yr_t (nlat,nmos), &
             !ctem_tile_yr%nitrif_yr_t (nlat,nmos), &
             !ctem_tile_yr%no_nit_yr_t (nlat,nmos), &
             !ctem_tile_yr%no_denit_yr_t (nlat,nmos), &
             !ctem_tile_yr%no_nitdenit_yr_t (nlat,nmos), &
             !ctem_tile_yr%n2o_nit_yr_t (nlat,nmos), &
             !ctem_tile_yr%n2o_denit_yr_t (nlat,nmos), &
             !ctem_tile_yr%n2o_nitdenit_yr_t (nlat,nmos), &
             !ctem_tile_yr%n2_denit_yr_t (nlat,nmos), &
             !ctem_tile_yr%nvol_yr_t (nlat,nmos), &
             !ctem_tile_yr%nleach_yr_t (nlat,nmos), &
             !ctem_tile_yr%appl_fert_yr_t (nlat,nmos), &
             !ctem_tile_yr%ndep_nh4_yr_t (nlat,nmos), &
             !ctem_tile_yr%ndep_no3_yr_t (nlat,nmos), &
             !ctem_tile_yr%nuptake_p_nh4_yr_t (nlat,nmos), &
             !ctem_tile_yr%nuptake_p_no3_yr_t (nlat,nmos), &
             !ctem_tile_yr%nuptake_a_actl_nh4_yr_t (nlat,nmos), &
             !ctem_tile_yr%nuptake_a_actl_no3_yr_t (nlat,nmos), &
             !ctem_tile_yr%nalloc_l_yr_t (nlat,nmos), &
             !ctem_tile_yr%nalloc_s_yr_t (nlat,nmos), &
             !ctem_tile_yr%nalloc_r_yr_t (nlat,nmos), &
             !ctem_tile_yr%nresorped_s_yr_t (nlat,nmos), &
             !ctem_tile_yr%nresorped_r_yr_t (nlat,nmos), &
             !ctem_tile_yr%nre_alloc_s2l_yr_t (nlat,nmos), &
             !ctem_tile_yr%nre_alloc_r2l_yr_t (nlat,nmos), &
             !ctem_tile_yr%nleafns2s_yr_t (nlat,nmos), &
             !ctem_tile_yr%nstemns2s_yr_t (nlat,nmos), &
             !ctem_tile_yr%nrootns2s_yr_t (nlat,nmos), &
             !ctem_tile_yr%nlitr_l_yr_t (nlat,nmos), &
             !ctem_tile_yr%nlitr_s_yr_t (nlat,nmos), &
             !ctem_tile_yr%nlitr_r_yr_t (nlat,nmos), &
             !ctem_tile_yr%gl2bl_grass_nflux_yr_t (nlat,nmos), &
             !ctem_tile_yr%c2n_l_yr_t (nlat,nmos), &
             !ctem_tile_yr%c2n_s_yr_t (nlat,nmos), &
             !ctem_tile_yr%c2n_r_yr_t (nlat,nmos), &
             !ctem_tile_yr%c2n_wp_yr_t (nlat,nmos), &
             !ctem_tile_yr%c2n_litr_yr_t (nlat,nmos), &
             !ctem_tile_yr%c2n_humus_yr_t (nlat,nmos), &
             !ctem_tile_yr%nhumtrs_yr_t (nlat,nmos), &
             !ctem_tile_yr%nmineral_litr_yr_t(nlat,nmos), &
             !ctem_tile_yr%nmineral_humus_yr_t(nlat,nmos), &
             !ctem_tile_yr%nimmobil_nh4_yr_t(nlat,nmos), &
             !ctem_tile_yr%nimmobil_no3_yr_t(nlat,nmos), &
             !ctem_tile_yr%fNnetland_yr_t(nlat,nmos))

  end subroutine allocCtemVars
  !! @}

  ! -----------------------------------------------------

  !> \ingroup ctemstatevars_initRowVarsBioGeoChem
  !! @{
  !> Initializes 'row' variables
  subroutine initRowVarsBioGeoChem

    implicit none

    ! nlat, nmos
    vrot%co2conc    = 0.0
    vrot%npp        = 0.0
    vrot%nep        = 0.0
    vrot%hetrores   = 0.0
    vrot%autores    = 0.0
    vrot%soilcresp  = 0.0
    vrot%rm         = 0.0
    vrot%rg         = 0.0
    vrot%nbp        = 0.0
    vrot%litres     = 0.0
    vrot%socres     = 0.0
    vrot%gpp        = 0.0
    vrot%dstcemls   = 0.0
    vrot%dstcemls3  = 0.0
    vrot%litrfall   = 0.0
    vrot%humiftrs   = 0.0
    vrot%canres     = 0.0
    vrot%rml        = 0.0
    vrot%rms        = 0.0
    vrot%rmr        = 0.0
    vrot%lucemcom   = 0.0
    vrot%lucltrin   = 0.0
    vrot%lucsocin   = 0.0
    vrot%burnfrac   = 0.0
    vrot%lterm      = 0.0
!   vrot%cfluxcg    = 0.0
!   vrot%cfluxcs    = 0.0
    vrot%ROFB       = 0.0
    vrot%ch4WetSpec = 0.0
    vrot%wetfdyn    = 0.0
    vrot%ch4WetDyn  = 0.0
    vrot%ch4_soills = 0.0
    vrot%nppmoss    = 0.0
    vrot%rmlmoss    = 0.0
    vrot%gppmoss    = 0.0
    vrot%anmoss     = 0.0
    vrot%armoss     = 0.0
    vrot%peatdep    = 0.0
    vrot%peatSoilC  = 0.0
    vrot%pdd        = 0.0

    vrot%ZOLNC      = 0.0
    vrot%AILC       = 0.0
    vrot%CMASVEGC   = 0.0
    vrot%ALVSCTM    = 0.0
    vrot%ALIRCTM    = 0.0
    vrot%PAIC       = 0.0
    vrot%SLAIC      = 0.0
    vrot%RMATC      = 0.0

    vrot%smfuncveg  = 0.0
    vrot%gleafmas   = 0.
    vrot%gleafmas_ns = 0.
    vrot%gleafmas_s = 0.
    vrot%bleafmas   = 0.
    vrot%stemmass   = 0.
    vrot%stemmass_ns = 0.
    vrot%stemmass_s = 0.
    vrot%rootmass   = 0.
    vrot%rootmass_ns = 0.
    vrot%rootmass_s = 0.
    vrot%pstemmass  = 0.
    vrot%pgleafmass = 0.
    vrot%litrfallveg = 0.
    vrot%bterm       = 0.0
    vrot%mterm       = 0.0
    vrot%ailcg       = 0.0
    vrot%ailcgs      = 0.0
    vrot%fcancs      = 0.0
    vrot%fcanc       = 0.0
    vrot%fcancmx     = 0.0
    ! vrot%co2i1cg     = 0.0
    ! vrot%co2i1cs     = 0.0
    ! vrot%co2i2cg     = 0.0
    ! vrot%co2i2cs     = 0.0
    vrot%ancsveg     = 0.0
    vrot%ancgveg     = 0.0
    vrot%rmlcsveg    = 0.0
    vrot%rmlcgveg    = 0.0
    vrot%ailcb       = 0.0
    vrot%grwtheff    = 0.0
    vrot%bmasveg     = 0.0
    vrot%tltrleaf    = 0.0
    vrot%tltrstem    = 0.0
    vrot%tltrroot    = 0.0
    vrot%leaflitr    = 0.0
    vrot%roottemp    = 0.0
    vrot%afrleaf     = 0.0
    vrot%afrstem     = 0.0
    vrot%afrroot     = 0.0
    vrot%wtstatus    = 0.0
    vrot%ltstatus    = 0.0
    vrot%pfcancmx    = 0.0
    vrot%nfcancmx    = 0.0
    vrot%nppveg      = 0.0
    vrot%veghght     = 0.0
    vrot%rootdpth    = 0.0
    vrot%anveg       = 0.0
    vrot%rmlveg      = 0.0
    vrot%rmlvegacc   = 0.0
    vrot%rmsveg      = 0.0
    vrot%rmrveg      = 0.0
    vrot%rgveg       = 0.0
    vrot%vgbiomas_veg = 0.0
    vrot%gppveg      = 0.0
    vrot%vcmax0      = 0.0
    vrot%autoresveg  = 0.0
    vrot%emit_co2    = 0.0
    vrot%emit_co     = 0.0
    vrot%emit_ch4    = 0.0
    vrot%emit_nmhc   = 0.0
    vrot%emit_h2     = 0.0
    vrot%emit_nox    = 0.0
    vrot%emit_n2o    = 0.0
    vrot%emit_pm25   = 0.0
    vrot%emit_tpm    = 0.0
    vrot%emit_tc     = 0.0
    vrot%emit_oc     = 0.0
    vrot%emit_bc     = 0.0
    vrot%burnvegf    = 0.0

    vrot%leafns2s      = 0.0
    vrot%stemns2s      = 0.0
    vrot%rootns2s      = 0.0
    vrot%re_alloc_s2l  = 0.0
    vrot%re_alloc_r2l  = 0.0
    vrot%re_alloc_sr2l = 0.0
    vrot%ngleafmas     = 0.0
    vrot%ngleafmas_ns  = 0.0
    vrot%ngleafmas_s   = 0.0
    vrot%nbleafmas     = 0.0
    vrot%nstemmass     = 0.0
    vrot%nstemmass_ns  = 0.0
    vrot%nstemmass_s   = 0.0
    vrot%nrootmass     = 0.0
    vrot%nrootmass_ns  = 0.0
    vrot%nrootmass_s   = 0.0
    vrot%nvgbiomas_veg = 0.0
    vrot%ndemandveg_wp_npp = 0.0
    vrot%nuptakeveg_p_nh4  = 0.0
    vrot%nuptakeveg_p_no3  = 0.0
    vrot%nuptakeveg_a_actl_nh4 = 0.0
    vrot%nuptakeveg_a_actl_no3 = 0.0
    vrot%nallocveg_l   = 0.0
    vrot%nallocveg_s   = 0.0
    vrot%nallocveg_r   = 0.0
    vrot%nresorpedveg_s = 0.0
    vrot%nresorpedveg_r = 0.0
    vrot%nre_allocveg_s2l = 0.0
    vrot%nre_allocveg_r2l = 0.0
    vrot%nleafns2sveg = 0.0
    vrot%nstemns2sveg = 0.0
    vrot%nrootns2sveg = 0.0
    vrot%gl2bl_grass_nflux = 0.0
    vrot%nlitrveg_l   = 0.0
    vrot%nlitrveg_s   = 0.0
    vrot%nlitrveg_r   = 0.0
    vrot%c2nveg_l     = 0.0
    vrot%c2nveg_s     = 0.0
    vrot%c2nveg_r     = 0.0
    vrot%c2nveg_wp    = 0.0
    vrot%rmatctem    = 0.0
    vrot%hetroresveg = 0.0
    vrot%nepveg      = 0.0
    vrot%nbpveg      = 0.0
    vrot%litrmass    = 0.0
    vrot%soilcmas    = 0.0
    vrot%litresveg   = 0.0
    vrot%soilcresveg = 0.0
    vrot%humiftrsveg = 0.0
    vrot%bnf_free        = 0.0
    vrot%bnf_ant         = 0.0
    vrot%bnf_nat         = 0.0
    vrot%bnf_tot         = 0.0
    vrot%bnf_s_Cveg      = 0.0
    vrot%nstress         = 0.0
    vrot%nitrifveg       = 0.0
    vrot%no_nitveg       = 0.0
    vrot%no_denitveg     = 0.0
    vrot%no_nitdenitveg  = 0.0
    vrot%n2o_nitveg      = 0.0
    vrot%n2o_denitveg    = 0.0
    vrot%n2o_nitdenitveg = 0.0
    vrot%n2_denitveg     = 0.0
    vrot%nvolveg         = 0.0
    vrot%nleachveg       = 0.0
    vrot%nh4_mass        = 0.0
    vrot%no3_mass        = 0.0
    vrot%nlitrmass       = 0.0
    vrot%soilnmas        = 0.0
    vrot%appl_fert       = 0.0
    vrot%ndep_nh4        = 0.0
    vrot%ndep_no3        = 0.0
    vrot%c2nveg_litr     = 0.0
    vrot%c2nveg_humus    = 0.0
    vrot%nhumtrsveg      = 0.0
    vrot%nmineralveg_litr= 0.0
    vrot%nmineralveg_humus= 0.0
    vrot%nimmobilveg_nh4 = 0.0
    vrot%nimmobilveg_no3 = 0.0
    vrot%fNnetlandveg    = 0.0
    vrot%redcoeff_vcmax  = 0.0

  end subroutine initRowVarsBioGeoChem
  !! @}

  !==================================================

  !> \ingroup ctemstatevars_resetMonthEnd
  !! @{
  !> Resets monthly variables at month end in preparation for next month
  subroutine resetMonthEnd (nltest, nmtest)

    use classicParams,    only : iccp2, icc, iccp1, ignd

    implicit none

    integer, intent(in) :: nltest
    integer, intent(in) :: nmtest

    integer :: i, m, j

    ! These are assigned to mid-month, but are not accumulated so can be
    ! zeroed out at the same time as the other month-end vars.
    do i = 1,nltest
      ctem_grd_mo%gleafmas_mo_g(i)  = 0.0
      ctem_grd_mo%gleafmas_NS_mo_g(i) = 0.0
      ctem_grd_mo%gleafmass_mo_g(i) = 0.0
      ctem_grd_mo%stemmass_mo_g(i) = 0.0
      ctem_grd_mo%stemmass_NS_mo_g(i) = 0.0
      ctem_grd_mo%stemmasss_mo_g(i) = 0.0
      ctem_grd_mo%rootmass_mo_g(i) = 0.0
      ctem_grd_mo%rootmass_NS_mo_g(i) = 0.0
      ctem_grd_mo%rootmasss_mo_g(i) = 0.0
      ctem_grd_mo%litrmass_mo_g(i,1:ignd)=0.0
      ctem_grd_mo%soilcmas_mo_g(i,1:ignd)=0.0
      ctem_grd_mo%vgbiomas_mo_g(i) = 0.0
      ctem_grd_mo%totcmass_mo_g(i) = 0.0
      ctem_grd_mo%nh4_mass_mo_g(i) = 0.0
      ctem_grd_mo%no3_mass_mo_g(i) = 0.0
      ctem_grd_mo%ngleafmas_mo_g(i) = 0.0
      ctem_grd_mo%ngleafmas_NS_mo_g(i) = 0.0
      ctem_grd_mo%ngleafmass_mo_g(i) = 0.0
      ctem_grd_mo%nbleafmas_mo_g(i) = 0.0
      ctem_grd_mo%nstemmass_mo_g(i) = 0.0
      ctem_grd_mo%nstemmass_NS_mo_g(i) = 0.0
      ctem_grd_mo%nstemmasss_mo_g(i) = 0.0
      ctem_grd_mo%nrootmass_mo_g(i) = 0.0
      ctem_grd_mo%nrootmass_NS_mo_g(i) = 0.0
      ctem_grd_mo%nrootmasss_mo_g(i) = 0.0
      ctem_grd_mo%nvgbiomas_mo_g(i) = 0.0
      ctem_grd_mo%ndemand_wp_npp_mo_g(i) = 0.0
      ctem_grd_mo%c2n_l_mo_g(i) = 0.0
      ctem_grd_mo%c2n_s_mo_g(i) = 0.0
      ctem_grd_mo%c2n_r_mo_g(i) = 0.0
      ctem_grd_mo%c2n_wp_mo_g(i) = 0.0
      ctem_grd_mo%c2n_litr_mo_g(i) = 0.0
      ctem_grd_mo%c2n_humus_mo_g(i) = 0.0
      ctem_grd_mo%nlitrmass_mo_g(i) = 0.0
      ctem_grd_mo%soilnmas_mo_g(i) = 0.0
      do m = 1,nmtest
        ctem_tile_mo%gleafmas_mo_t(i,m)  = 0.0
        ctem_tile_mo%gleafmas_NS_mo_t(i,m)= 0.0
        ctem_tile_mo%gleafmass_mo_t(i,m) = 0.0
        ctem_tile_mo%stemmass_mo_t(i,m) = 0.0
        ctem_tile_mo%stemmass_NS_mo_t(i,m) = 0.0
        ctem_tile_mo%stemmasss_mo_t(i,m) = 0.0
        ctem_tile_mo%rootmass_mo_t(i,m) = 0.0
        ctem_tile_mo%rootmass_NS_mo_t(i,m) = 0.0
        ctem_tile_mo%rootmasss_mo_t(i,m) = 0.0
        ctem_tile_mo%litrmass_mo_t(i,m,1:ignd)=0.0
        ctem_tile_mo%soilcmas_mo_t(i,m,1:ignd)=0.0
        ctem_tile_mo%vgbiomas_mo_t(i,m) = 0.0
        ctem_tile_mo%totcmass_mo_t(i,m) = 0.0
        ctem_tile_mo%nh4_mass_mo_t(i,m) = 0.0
        ctem_tile_mo%no3_mass_mo_t(i,m) = 0.0
        ctem_tile_mo%ngleafmas_mo_t(i,m) = 0.0
        ctem_tile_mo%ngleafmas_NS_mo_t(i,m) = 0.0
        ctem_tile_mo%ngleafmass_mo_t(i,m) = 0.0
        ctem_tile_mo%nbleafmas_mo_t(i,m) = 0.0
        ctem_tile_mo%nstemmass_mo_t(i,m) = 0.0
        ctem_tile_mo%nstemmass_NS_mo_t(i,m) = 0.0
        ctem_tile_mo%nstemmasss_mo_t(i,m) = 0.0
        ctem_tile_mo%nrootmass_mo_t(i,m) = 0.0
        ctem_tile_mo%nrootmass_NS_mo_t(i,m) = 0.0
        ctem_tile_mo%nrootmasss_mo_t(i,m) = 0.0
        ctem_tile_mo%ndemand_wp_npp_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_l_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_s_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_r_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_wp_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_litr_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_humus_mo_t(i,m) = 0.0
        ctem_tile_mo%nlitrmass_mo_t(i,m) = 0.0
        ctem_tile_mo%soilnmas_mo_t(i,m) = 0.0
        ctem_tile_mo%nvgbiomas_mo_t(i,m) = 0.0
        do j = 1,icc
          ctem_mo%gleafmas_mo(i,m,j) = 0.0
          ctem_mo%gleafmas_NS_mo(i,m,j) = 0.0
          ctem_mo%gleafmass_mo(i,m,j) = 0.0
          ctem_mo%stemmass_mo(i,m,j) = 0.0
          ctem_mo%stemmass_NS_mo(i,m,j) = 0.0
          ctem_mo%stemmasss_mo(i,m,j) = 0.0
          ctem_mo%rootmass_mo(i,m,j) = 0.0
          ctem_mo%rootmass_NS_mo(i,m,j) = 0.0
          ctem_mo%rootmasss_mo(i,m,j) = 0.0
          ctem_mo%rootdpth_mo(i,m,j) = 0.0
          ctem_mo%litrmass_mo(i,m,j,1:ignd)=0.0
          ctem_mo%soilcmas_mo(i,m,j,1:ignd)=0.0
          ctem_mo%vgbiomas_mo(i,m,j) = 0.0
          ctem_mo%totcmass_mo(i,m,j) = 0.0
          ctem_mo%nh4_mass_mo(i,m,j) = 0.0
          ctem_mo%no3_mass_mo(i,m,j) = 0.0
          ctem_mo%ngleafmas_mo(i,m,j) = 0.0
          ctem_mo%ngleafmas_NS_mo(i,m,j)= 0.0
          ctem_mo%ngleafmass_mo(i,m,j) = 0.0
          ctem_mo%nbleafmas_mo(i,m,j) = 0.0
          ctem_mo%nstemmass_mo(i,m,j) = 0.0
          ctem_mo%nstemmass_NS_mo(i,m,j)= 0.0
          ctem_mo%nstemmasss_mo(i,m,j) = 0.0
          ctem_mo%nrootmass_mo(i,m,j) = 0.0
          ctem_mo%nrootmass_NS_mo(i,m,j)= 0.0
          ctem_mo%nrootmasss_mo(i,m,j) = 0.0
          ctem_mo%ndemand_wp_npp_mo(i,m,j) = 0.0
          ctem_mo%c2n_l_mo(i,m,j) = 0.0
          ctem_mo%c2n_s_mo(i,m,j) = 0.0
          ctem_mo%c2n_r_mo(i,m,j) = 0.0
          ctem_mo%c2n_wp_mo(i,m,j) = 0.0
          ctem_mo%c2n_litr_mo(i,m,j) = 0.0
          ctem_mo%c2n_humus_mo(i,m,j) = 0.0
          ctem_mo%nlitrmass_mo(i,m,j) = 0.0
          ctem_mo%soilnmas_mo(i,m,j) = 0.0
          ctem_mo%nvgbiomas_mo(i,m,j) = 0.0
        end do
        ctem_mo%totcmass_mo(i,m,iccp1) = 0.0
        ctem_mo%litrmass_mo(i,m,iccp1,1:ignd)=0.0
        ctem_mo%soilcmas_mo(i,m,iccp1,1:ignd)=0.0
        ctem_mo%litrmass_mo(i,m,iccp2,1:ignd)=0.0
        ctem_mo%soilcmas_mo(i,m,iccp2,1:ignd)=0.0
        ctem_mo%nh4_mass_mo(i,m,iccp1) = 0.0
        ctem_mo%no3_mass_mo(i,m,iccp1) = 0.0
        ctem_mo%nlitrmass_mo(i,m,iccp1)= 0.0
        ctem_mo%soilnmas_mo(i,m,iccp1) = 0.0
        ctem_mo%nlitrmass_mo(i,m,iccp2)= 0.0
        ctem_mo%soilnmas_mo(i,m,iccp2) = 0.0
        ctem_mo%c2n_litr_mo(i,m,iccp1) = 0.0
        ctem_mo%c2n_humus_mo(i,m,iccp1)= 0.0
      end do
    end do

    ! Now zero out the month end vars.
    do i = 1,nltest
      ! Grid avg
      ctem_grd_mo%laimaxg_mo_g(i) = 0.0
      ctem_grd_mo%npp_mo_g(i) = 0.0
      ctem_grd_mo%gpp_mo_g(i) = 0.0
      ctem_grd_mo%vcmax0_mo_g(i) = 0.0
      ctem_grd_mo%leafns2s_mo_g(i) = 0.0
      ctem_grd_mo%stemns2s_mo_g(i) = 0.0
      ctem_grd_mo%rootns2s_mo_g(i) = 0.0
      ctem_grd_mo%re_alloc_s2l_mo_g(i) = 0.0
      ctem_grd_mo%re_alloc_r2l_mo_g(i) = 0.0
      ctem_grd_mo%re_alloc_sr2l_mo_g(i)= 0.0
      ctem_grd_mo%nep_mo_g(i) = 0.0
      ctem_grd_mo%nbp_mo_g(i) = 0.0
      ctem_grd_mo%hetrores_mo_g(i) = 0.0
      ctem_grd_mo%autores_mo_g(i) = 0.0
      ctem_grd_mo%soilres_mo_g(i) = 0.0
      ctem_grd_mo%litres_mo_g(i,1:ignd)=0.0
      ctem_grd_mo%soilcres_mo_g(i,1:ignd)=0.0
      ctem_grd_mo%litrfall_mo_g(i) = 0.0
      ctem_grd_mo%humiftrs_mo_g(i) = 0.0
      ctem_grd_mo%emit_co2_mo_g(i) = 0.0
      ctem_grd_mo%emit_co_mo_g(i) = 0.0
      ctem_grd_mo%emit_ch4_mo_g(i) = 0.0
      ctem_grd_mo%emit_nmhc_mo_g(i) = 0.0
      ctem_grd_mo%emit_h2_mo_g(i) = 0.0
      ctem_grd_mo%emit_nox_mo_g(i) = 0.0
      ctem_grd_mo%emit_n2o_mo_g(i) = 0.0
      ctem_grd_mo%emit_pm25_mo_g(i) = 0.0
      ctem_grd_mo%emit_tpm_mo_g(i) = 0.0
      ctem_grd_mo%emit_tc_mo_g(i) = 0.0
      ctem_grd_mo%emit_oc_mo_g(i) = 0.0
      ctem_grd_mo%emit_bc_mo_g(i) = 0.0
      ctem_grd_mo%smfuncveg_mo_g(i) = 0.0
      ctem_grd_mo%luc_emc_mo_g(i) = 0.0
      ctem_grd_mo%lucsocin_mo_g(i) = 0.0
      ctem_grd_mo%lucltrin_mo_g(i) = 0.0
      ctem_grd_mo%burnfrac_mo_g(i) = 0.0
      ctem_grd_mo%bterm_mo_g(i)    = 0.0
      ctem_grd_mo%lterm_mo_g(i)    = 0.0
      ctem_grd_mo%mterm_mo_g(i)    = 0.0
      ctem_grd_mo%ch4WetSpec_mo_g(i)  = 0.0
      ctem_grd_mo%wetfdyn_mo_g(i)  = 0.0
      ctem_grd_mo%wetfpres_mo_g(i)  = 0.0
      ctem_grd_mo%ch4WetDyn_mo_g(i)  = 0.0
      ctem_grd_mo%ch4soills_mo_g(i)  = 0.0
      ctem_grd_mo%cProduct_mo_g(i)  = 0.0
      ctem_grd_mo%nProduct_mo_g(i)  = 0.0
      ctem_grd_mo%fProductDecomp_mo_g(i)  = 0.0
      ctem_grd_mo%bnf_tot_mo_g(i) = 0.0
      ctem_grd_mo%bnf_s_Cveg_mo_g(i) = 0.0
      ctem_grd_mo%bnf_free_mo_g(i) = 0.0
      ctem_grd_mo%bnf_ant_mo_g(i) = 0.0
      ctem_grd_mo%bnf_nat_mo_g(i) = 0.0
      ctem_grd_mo%nstress_mo_g(i) = 0.0
      ctem_grd_mo%nitrif_mo_g(i) = 0.0
      ctem_grd_mo%no_nit_mo_g(i) = 0.0
      ctem_grd_mo%no_denit_mo_g(i) = 0.0
      ctem_grd_mo%no_nitdenit_mo_g(i) = 0.0
      ctem_grd_mo%n2o_nit_mo_g(i) = 0.0
      ctem_grd_mo%n2o_denit_mo_g(i) = 0.0
      ctem_grd_mo%n2o_nitdenit_mo_g(i) = 0.0
      ctem_grd_mo%n2_denit_mo_g(i) = 0.0
      ctem_grd_mo%nvol_mo_g(i) = 0.0
      ctem_grd_mo%nleach_mo_g(i) = 0.0
      ctem_grd_mo%appl_fert_mo_g(i) = 0.0
      ctem_grd_mo%ndep_nh4_mo_g(i) = 0.0
      ctem_grd_mo%ndep_no3_mo_g(i) = 0.0
      ctem_grd_mo%nuptake_p_nh4_mo_g(i) = 0.0
      ctem_grd_mo%nuptake_p_no3_mo_g(i) = 0.0
      ctem_grd_mo%nuptake_a_actl_nh4_mo_g(i) = 0.0
      ctem_grd_mo%nuptake_a_actl_no3_mo_g(i) = 0.0
      ctem_grd_mo%nalloc_l_mo_g(i) = 0.0
      ctem_grd_mo%nalloc_s_mo_g(i) = 0.0
      ctem_grd_mo%nalloc_r_mo_g(i) = 0.0
      ctem_grd_mo%nresorped_s_mo_g(i) = 0.0
      ctem_grd_mo%nresorped_r_mo_g(i) = 0.0
      ctem_grd_mo%nre_alloc_s2l_mo_g(i)= 0.0
      ctem_grd_mo%nre_alloc_r2l_mo_g(i)= 0.0
      ctem_grd_mo%nleafns2s_mo_g(i)  = 0.0
      ctem_grd_mo%nstemns2s_mo_g(i) = 0.0
      ctem_grd_mo%nrootns2s_mo_g(i) = 0.0
      ctem_grd_mo%nlitr_l_mo_g(i) = 0.0
      ctem_grd_mo%nlitr_s_mo_g(i) = 0.0
      ctem_grd_mo%nlitr_r_mo_g(i) = 0.0
      ctem_grd_mo%gl2bl_grass_nflux_mo_g(i) = 0.0
      ! ctem_grd_mo%c2n_l_mo_g(i) = 0.0
      ! ctem_grd_mo%c2n_s_mo_g(i) = 0.0
      ! ctem_grd_mo%c2n_r_mo_g(i) = 0.0
      ! ctem_grd_mo%c2n_wp_mo_g(i) = 0.0
      ! ctem_grd_mo%c2n_litr_mo_g(i) = 0.0
      ! ctem_grd_mo%c2n_humus_mo_g(i) = 0.0
      ctem_grd_mo%nhumtrs_mo_g(i) = 0.0
      ctem_grd_mo%nmineral_litr_mo_g(i) = 0.0
      ctem_grd_mo%nmineral_humus_mo_g(i) = 0.0
      ctem_grd_mo%nimmobil_nh4_mo_g(i) = 0.0
      ctem_grd_mo%nimmobil_no3_mo_g(i) = 0.0
      ctem_grd_mo%fNnetland_mo_g(i) = 0.0

      do m = 1,nmtest
        ! Tile avg
        ctem_tile_mo%laimaxg_mo_t(i,m) = 0.0
        ctem_tile_mo%npp_mo_t(i,m) = 0.0
        ctem_tile_mo%gpp_mo_t(i,m) = 0.0
        ctem_tile_mo%vcmax0_mo_t(i,m) = 0.0
        ctem_tile_mo%leafns2s_mo_t(i,m) = 0.0
        ctem_tile_mo%stemns2s_mo_t(i,m) = 0.0
        ctem_tile_mo%rootns2s_mo_t(i,m) = 0.0
        ctem_tile_mo%re_alloc_s2l_mo_t(i,m) = 0.0
        ctem_tile_mo%re_alloc_r2l_mo_t(i,m) = 0.0
        ctem_tile_mo%re_alloc_sr2l_mo_t(i,m) = 0.0
        ctem_tile_mo%nep_mo_t(i,m) = 0.0
        ctem_tile_mo%nbp_mo_t(i,m) = 0.0
        ctem_tile_mo%hetrores_mo_t(i,m) = 0.0
        ctem_tile_mo%autores_mo_t(i,m) = 0.0
        ctem_tile_mo%soilres_mo_t(i,m) = 0.0
        ctem_tile_mo%litres_mo_t(i,m,1:ignd)=0.0
        ctem_tile_mo%soilcres_mo_t(i,m,1:ignd)=0.0
        ctem_tile_mo%litrfall_mo_t(i,m) = 0.0
        ctem_tile_mo%humiftrs_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_co2_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_co_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_ch4_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_nmhc_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_h2_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_nox_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_n2o_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_pm25_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_tpm_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_tc_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_oc_mo_t(i,m) = 0.0
        ctem_tile_mo%emit_bc_mo_t(i,m) = 0.0
        ctem_tile_mo%smfuncveg_mo_t(i,m) = 0.0
        ctem_tile_mo%luc_emc_mo_t(i,m) = 0.0
        ctem_tile_mo%lucsocin_mo_t(i,m) = 0.0
        ctem_tile_mo%lucltrin_mo_t(i,m) = 0.0
        ctem_tile_mo%burnfrac_mo_t(i,m) = 0.0
        ctem_tile_mo%bterm_mo_t(i,m)    = 0.0
        ctem_tile_mo%lterm_mo_t(i,m)    = 0.0
        ctem_tile_mo%mterm_mo_t(i,m)    = 0.0
        ctem_tile_mo%ch4WetSpec_mo_t(i,m)  = 0.0
        ctem_tile_mo%wetfdyn_mo_t(i,m)  = 0.0
        ctem_tile_mo%wetfpres_mo_t(i,m)  = 0.0
        ctem_tile_mo%ch4WetDyn_mo_t(i,m)  = 0.0
        ctem_tile_mo%ch4soills_mo_t(i,m)  = 0.0
        ctem_tile_mo%wind_mo_t(i,m) = 0.0
        ctem_tile_mo%fProductDecomp_mo_t(i,m) = 0.0
        ctem_tile_mo%bnf_tot_mo_t(i,m) = 0.0
        ctem_tile_mo%bnf_s_Cveg_mo_t(i,m) = 0.0
        ctem_tile_mo%bnf_free_mo_t(i,m) = 0.0
        ctem_tile_mo%bnf_ant_mo_t(i,m) = 0.0
        ctem_tile_mo%bnf_nat_mo_t(i,m) = 0.0
        ctem_tile_mo%nstress_mo_t(i,m) = 0.0
        ctem_tile_mo%nitrif_mo_t(i,m) = 0.0
        ctem_tile_mo%no_nit_mo_t(i,m) = 0.0
        ctem_tile_mo%no_denit_mo_t(i,m) = 0.0
        ctem_tile_mo%no_nitdenit_mo_t(i,m) = 0.0
        ctem_tile_mo%n2o_nit_mo_t(i,m) = 0.0
        ctem_tile_mo%n2o_denit_mo_t(i,m) = 0.0
        ctem_tile_mo%n2o_nitdenit_mo_t(i,m) = 0.0
        ctem_tile_mo%n2_denit_mo_t(i,m) = 0.0
        ctem_tile_mo%nvol_mo_t(i,m) = 0.0
        ctem_tile_mo%nleach_mo_t(i,m) = 0.0
        ctem_tile_mo%appl_fert_mo_t(i,m) = 0.0
        ctem_tile_mo%ndep_nh4_mo_t(i,m) = 0.0
        ctem_tile_mo%ndep_no3_mo_t(i,m) = 0.0
        ctem_tile_mo%nuptake_p_nh4_mo_t(i,m) = 0.0
        ctem_tile_mo%nuptake_p_no3_mo_t(i,m) = 0.0
        ctem_tile_mo%nuptake_a_actl_nh4_mo_t(i,m) = 0.0
        ctem_tile_mo%nuptake_a_actl_no3_mo_t(i,m) = 0.0
        ctem_tile_mo%nalloc_l_mo_t(i,m) = 0.0
        ctem_tile_mo%nalloc_s_mo_t(i,m) = 0.0
        ctem_tile_mo%nalloc_r_mo_t(i,m) = 0.0
        ctem_tile_mo%nresorped_s_mo_t(i,m) = 0.0
        ctem_tile_mo%nresorped_r_mo_t(i,m) = 0.0
        ctem_tile_mo%nre_alloc_s2l_mo_t(i,m) = 0.0
        ctem_tile_mo%nre_alloc_r2l_mo_t(i,m) = 0.0
        ctem_tile_mo%nleafns2s_mo_t(i,m) = 0.0
        ctem_tile_mo%nstemns2s_mo_t(i,m) = 0.0
        ctem_tile_mo%nrootns2s_mo_t(i,m) = 0.0
        ctem_tile_mo%nlitr_l_mo_t(i,m) = 0.0
        ctem_tile_mo%nlitr_s_mo_t(i,m) = 0.0
        ctem_tile_mo%nlitr_r_mo_t(i,m) = 0.0
        ctem_tile_mo%gl2bl_grass_nflux_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_l_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_s_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_r_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_wp_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_litr_mo_t(i,m) = 0.0
        ctem_tile_mo%c2n_humus_mo_t(i,m) = 0.0
        ctem_tile_mo%nhumtrs_mo_t(i,m) = 0.0
        ctem_tile_mo%nmineral_litr_mo_t(i,m) = 0.0
        ctem_tile_mo%nmineral_humus_mo_t(i,m) = 0.0
        ctem_tile_mo%nimmobil_nh4_mo_t(i,m) = 0.0
        ctem_tile_mo%nimmobil_no3_mo_t(i,m) = 0.0
        ctem_tile_mo%fNnetland_mo_t(i,m) = 0.0

        do j = 1,icc
          ! per pft
          ctem_mo%laimaxg_mo(i,m,j) = 0.0
          ctem_mo%npp_mo(i,m,j) = 0.0
          ctem_mo%gpp_mo(i,m,j) = 0.0
          ctem_mo%vcmax0_mo(i,m,j) = 0.0
          ctem_mo%leafns2s_mo(i,m,j) = 0.0
          ctem_mo%stemns2s_mo(i,m,j) = 0.0
          ctem_mo%rootns2s_mo(i,m,j) = 0.0
          ctem_mo%re_alloc_s2l_mo(i,m,j) = 0.0
          ctem_mo%re_alloc_r2l_mo(i,m,j) = 0.0
          ctem_mo%re_alloc_sr2l_mo(i,m,j) = 0.0
          ctem_mo%nep_mo(i,m,j) = 0.0
          ctem_mo%nbp_mo(i,m,j) = 0.0
          ctem_mo%hetrores_mo(i,m,j) = 0.0
          ctem_mo%autores_mo(i,m,j) = 0.0
          ctem_mo%soilres_mo(i,m,j) = 0.0
          ctem_mo%litres_mo(i,m,j,1:ignd)=0.0
          ctem_mo%soilcres_mo(i,m,j,1:ignd)=0.0
          ctem_mo%litrfallveg_mo(i,m,j) = 0.0
          ctem_mo%humiftrsveg_mo(i,m,j) = 0.0
          ctem_mo%emit_co2_mo(i,m,j) = 0.0
          ctem_mo%emit_co_mo(i,m,j) = 0.0
          ctem_mo%emit_ch4_mo(i,m,j) = 0.0
          ctem_mo%emit_nmhc_mo(i,m,j) = 0.0
          ctem_mo%emit_h2_mo(i,m,j) = 0.0
          ctem_mo%emit_nox_mo(i,m,j) = 0.0
          ctem_mo%emit_n2o_mo(i,m,j) = 0.0
          ctem_mo%emit_pm25_mo(i,m,j) = 0.0
          ctem_mo%emit_tpm_mo(i,m,j) = 0.0
          ctem_mo%emit_tc_mo(i,m,j) = 0.0
          ctem_mo%emit_oc_mo(i,m,j) = 0.0
          ctem_mo%emit_bc_mo(i,m,j) = 0.0
          ctem_mo%burnfrac_mo(i,m,j) = 0.0
          ctem_mo%bterm_mo(i,m,j) = 0.0
          ctem_mo%mterm_mo(i,m,j) = 0.0
          ctem_mo%smfuncveg_mo(i,m,j) = 0.0
          ctem_mo%bnf_tot_mo(i,m,j) = 0.0
          ctem_mo%bnf_s_Cveg_mo(i,m,j) = 0.0
          ctem_mo%bnf_free_mo(i,m,j) = 0.0
          ctem_mo%bnf_ant_mo(i,m,j) = 0.0
          ctem_mo%bnf_nat_mo(i,m,j) = 0.0
          ctem_mo%nstress_mo(i,m,j) = 0.0
          ctem_mo%nitrif_mo(i,m,j) = 0.0
          ctem_mo%no_nit_mo(i,m,j) = 0.0
          ctem_mo%no_denit_mo(i,m,j) = 0.0
          ctem_mo%no_nitdenit_mo(i,m,j) = 0.0
          ctem_mo%n2o_nit_mo(i,m,j) = 0.0
          ctem_mo%n2o_denit_mo(i,m,j) = 0.0
          ctem_mo%n2o_nitdenit_mo(i,m,j) = 0.0
          ctem_mo%n2_denit_mo(i,m,j) = 0.0
          ctem_mo%nvol_mo(i,m,j) = 0.0
          ctem_mo%nleach_mo(i,m,j) = 0.0
          ctem_mo%appl_fert_mo(i,m,j) = 0.0
          ctem_mo%ndep_nh4_mo(i,m,j) = 0.0
          ctem_mo%ndep_no3_mo(i,m,j) = 0.0
          ctem_mo%nuptake_p_nh4_mo(i,m,j) = 0.0
          ctem_mo%nuptake_p_no3_mo(i,m,j) = 0.0
          ctem_mo%nuptake_a_actl_nh4_mo(i,m,j) = 0.0
          ctem_mo%nuptake_a_actl_no3_mo(i,m,j) = 0.0
          ctem_mo%nalloc_l_mo(i,m,j) = 0.0
          ctem_mo%nalloc_s_mo(i,m,j) = 0.0
          ctem_mo%nalloc_r_mo(i,m,j) = 0.0
          ctem_mo%nresorped_s_mo(i,m,j) = 0.0
          ctem_mo%nresorped_r_mo(i,m,j) = 0.0
          ctem_mo%nre_alloc_s2l_mo(i,m,j) = 0.0
          ctem_mo%nre_alloc_r2l_mo(i,m,j) = 0.0
          ctem_mo%nleafns2s_mo(i,m,j) = 0.0
          ctem_mo%nstemns2s_mo(i,m,j) = 0.0
          ctem_mo%nrootns2s_mo(i,m,j) = 0.0
          ctem_mo%nlitr_l_mo(i,m,j) = 0.0
          ctem_mo%nlitr_s_mo(i,m,j) = 0.0
          ctem_mo%nlitr_r_mo(i,m,j) = 0.0
          ctem_mo%gl2bl_grass_nflux_mo(i,m,j) = 0.0
          ctem_mo%c2n_l_mo(i,m,j) = 0.0
          ctem_mo%c2n_s_mo(i,m,j) = 0.0
          ctem_mo%c2n_r_mo(i,m,j) = 0.0
          ctem_mo%c2n_wp_mo(i,m,j) = 0.0
          ctem_mo%c2n_litr_mo(i,m,j) = 0.0
          ctem_mo%c2n_humus_mo(i,m,j) = 0.0
          ctem_mo%nhumtrs_mo(i,m,j) = 0.0
          ctem_mo%nmineral_litr_mo(i,m,j) = 0.0
          ctem_mo%nmineral_humus_mo(i,m,j) = 0.0
          ctem_mo%nimmobil_nh4_mo(i,m,j) = 0.0
          ctem_mo%nimmobil_no3_mo(i,m,j) = 0.0
          ctem_mo%fNnetland_mo(i,m,j) = 0.0
        end do

        ctem_mo%nep_mo(i,m,iccp1) = 0.0
        ctem_mo%nbp_mo(i,m,iccp1) = 0.0
        ctem_mo%hetrores_mo(i,m,iccp1) = 0.0
        ctem_mo%humiftrsveg_mo(i,m,iccp1) = 0.0
        ctem_mo%humiftrsveg_mo(i,m,iccp2) = 0.0


        ctem_mo%bnf_tot_mo(i,m,iccp1) = 0.0
        ctem_mo%bnf_free_mo(i,m,iccp1) = 0.0
        ctem_mo%nitrif_mo(i,m,iccp1) = 0.0
        ctem_mo%no_nit_mo(i,m,iccp1) = 0.0
        ctem_mo%no_denit_mo(i,m,iccp1) = 0.0
        ctem_mo%no_nitdenit_mo(i,m,iccp1) = 0.0
        ctem_mo%n2o_nit_mo(i,m,iccp1) = 0.0
        ctem_mo%n2o_denit_mo(i,m,iccp1) = 0.0
        ctem_mo%n2o_nitdenit_mo(i,m,iccp1) = 0.0
        ctem_mo%n2_denit_mo(i,m,iccp1) = 0.0
        ctem_mo%nvol_mo(i,m,iccp1) = 0.0
        ctem_mo%nleach_mo(i,m,iccp1) = 0.0
        ctem_mo%appl_fert_mo(i,m,iccp1) = 0.0
        ctem_mo%ndep_nh4_mo(i,m,iccp1) = 0.0
        ctem_mo%ndep_no3_mo(i,m,iccp1) = 0.0
        ctem_mo%c2n_litr_mo(i,m,iccp1) = 0.0
        ctem_mo%c2n_humus_mo(i,m,iccp1) = 0.0
        ctem_mo%nhumtrs_mo(i,m,iccp1) = 0.0
        ctem_mo%nmineral_litr_mo(i,m,iccp1) = 0.0
        ctem_mo%nmineral_humus_mo(i,m,iccp1) = 0.0
        ctem_mo%nimmobil_nh4_mo(i,m,iccp1) = 0.0
        ctem_mo%nimmobil_no3_mo(i,m,iccp1) = 0.0
        ctem_mo%fNnetland_mo(i,m,iccp1) = 0.0

        ctem_mo%litres_mo(i,m,iccp1,1:ignd)=0.0
        ctem_mo%soilcres_mo(i,m,iccp1,1:ignd)=0.0
        ctem_mo%humiftrsveg_mo(i,m,iccp1)=0.0
        
        ctem_mo%litres_mo(i,m,iccp2,1:ignd)=0.0
        ctem_mo%soilcres_mo(i,m,iccp2,1:ignd)=0.0
        ctem_mo%humiftrsveg_mo(i,m,iccp2)=0.0

      end do ! nmtest
    end do ! nltest

  end subroutine resetMonthEnd
  !! @}
  !==================================================

  !> \ingroup ctemstatevars_resetYearEnd
  !! @{
  !> Resets annual variables in preparation for next year
  subroutine resetYearEnd (nltest, nmtest)

    use classicParams,   only : iccp2, icc, iccp1, ignd

    implicit none

    integer, intent(in) :: nltest
    integer, intent(in) :: nmtest

    integer :: i, m, j

    do i = 1,nltest
      ! Grid avg
      ctem_grd_yr%laimaxg_yr_g(i) = 0.0
      ctem_grd_yr%gleafmas_yr_g(i) = 0.0
      ctem_grd_yr%gleafmas_NS_yr_g(i) = 0.0
      ctem_grd_yr%gleafmass_yr_g(i) = 0.0
      ctem_grd_yr%bleafmas_yr_g(i) = 0.0
      ctem_grd_yr%stemmass_yr_g(i) = 0.0
      ctem_grd_yr%stemmass_NS_yr_g(i) = 0.0
      ctem_grd_yr%stemmasss_yr_g(i) = 0.0
      ctem_grd_yr%rootmass_yr_g(i) = 0.0
      ctem_grd_yr%rootmass_NS_yr_g(i) = 0.0
      ctem_grd_yr%rootmasss_yr_g(i) = 0.0
      ctem_grd_yr%litrmass_yr_g(i,1:ignd)=0.0
      ctem_grd_yr%soilcmas_yr_g(i,1:ignd)=0.0
      ctem_grd_yr%litres_yr_g(i,1:ignd)=0.0
      ctem_grd_yr%soilcres_yr_g(i,1:ignd)=0.0
      ctem_grd_yr%nh4_mass_yr_g(i) = 0.0
      ctem_grd_yr%no3_mass_yr_g(i) = 0.0
      ctem_grd_yr%ngleafmas_yr_g(i) = 0.0
      ctem_grd_yr%ngleafmas_NS_yr_g(i) = 0.0
      ctem_grd_yr%ngleafmass_yr_g(i) = 0.0
      ctem_grd_yr%nbleafmas_yr_g(i) = 0.0
      ctem_grd_yr%nstemmass_yr_g(i) = 0.0
      ctem_grd_yr%nstemmass_NS_yr_g(i) = 0.0
      ctem_grd_yr%nstemmasss_yr_g(i) = 0.0
      ctem_grd_yr%nrootmass_yr_g(i) = 0.0
      ctem_grd_yr%nrootmass_NS_yr_g(i) = 0.0
      ctem_grd_yr%nrootmasss_yr_g(i) = 0.0
      ctem_grd_yr%nvgbiomas_yr_g(i) = 0.0
      ctem_grd_yr%ndemand_wp_npp_yr_g(i) = 0.0
      ctem_grd_yr%c2n_l_yr_g(i) = 0.0
      ctem_grd_yr%c2n_s_yr_g(i) = 0.0
      ctem_grd_yr%c2n_r_yr_g(i) = 0.0
      ctem_grd_yr%c2n_wp_yr_g(i) = 0.0
      ctem_grd_yr%c2n_litr_yr_g(i) = 0.0
      ctem_grd_yr%c2n_humus_yr_g(i) = 0.0
      ctem_grd_yr%nlitrmass_yr_g(i) = 0.0
      ctem_grd_yr%soilnmas_yr_g(i) = 0.0
      ctem_grd_yr%vgbiomas_yr_g(i) = 0.0
      ctem_grd_yr%totcmass_yr_g(i) = 0.0
      ctem_grd_yr%veghght_yr_g(i) = 0.0
      ctem_grd_yr%npp_yr_g(i) = 0.0
      ctem_grd_yr%gpp_yr_g(i) = 0.0
      ctem_grd_yr%vcmax0_yr_g(i) = 0.0
      ctem_grd_yr%leafns2s_yr_g(i) = 0.0
      ctem_grd_yr%stemns2s_yr_g(i) = 0.0
      ctem_grd_yr%rootns2s_yr_g(i) = 0.0
      ctem_grd_yr%re_alloc_s2l_yr_g(i) = 0.0
      ctem_grd_yr%re_alloc_r2l_yr_g(i) = 0.0
      ctem_grd_yr%re_alloc_sr2l_yr_g(i)= 0.0
      ctem_grd_yr%nep_yr_g(i) = 0.0
      ctem_grd_yr%nbp_yr_g(i) = 0.0
      ctem_grd_yr%hetrores_yr_g(i) = 0.0
      ctem_grd_yr%autores_yr_g(i) = 0.0
      ctem_grd_yr%litrfall_yr_g(i) = 0.0
      ctem_grd_yr%emit_co2_yr_g(i) = 0.0
      ctem_grd_yr%emit_co_yr_g(i) = 0.0
      ctem_grd_yr%emit_ch4_yr_g(i) = 0.0
      ctem_grd_yr%emit_nmhc_yr_g(i) = 0.0
      ctem_grd_yr%emit_h2_yr_g(i) = 0.0
      ctem_grd_yr%emit_nox_yr_g(i) = 0.0
      ctem_grd_yr%emit_n2o_yr_g(i) = 0.0
      ctem_grd_yr%emit_pm25_yr_g(i) = 0.0
      ctem_grd_yr%emit_tpm_yr_g(i) = 0.0
      ctem_grd_yr%emit_tc_yr_g(i) = 0.0
      ctem_grd_yr%emit_oc_yr_g(i) = 0.0
      ctem_grd_yr%emit_bc_yr_g(i) = 0.0
      ctem_grd_yr%smfuncveg_yr_g(i) = 0.0
      ctem_grd_yr%luc_emc_yr_g(i) = 0.0
      ctem_grd_yr%lucsocin_yr_g(i) = 0.0
      ctem_grd_yr%lucltrin_yr_g(i) = 0.0
      ctem_grd_yr%burnfrac_yr_g(i) = 0.0
      ctem_grd_yr%bterm_yr_g(i) = 0.0
      ctem_grd_yr%lterm_yr_g(i) = 0.0
      ctem_grd_yr%mterm_yr_g(i) = 0.0
      ctem_grd_yr%ch4WetSpec_yr_g(i)  = 0.0
      ctem_grd_yr%wetfdyn_yr_g(i)  = 0.0
      ctem_grd_yr%ch4WetDyn_yr_g(i)  = 0.0
      ctem_grd_yr%ch4soills_yr_g(i)  = 0.0
      ctem_grd_yr%peatdep_yr_g(i)  = 0.0
      ctem_grd_yr%peatSoilC_yr_g(i)  = 0.0
      ctem_grd_yr%cProduct_yr_g(i)  = 0.0
      ctem_grd_yr%nProduct_yr_g(i)  = 0.0
      ctem_grd_yr%fProductDecomp_yr_g(i)  = 0.0
      ctem_grd_yr%bnf_tot_yr_g(i) = 0.0
      ctem_grd_yr%bnf_s_Cveg_yr_g(i) = 0.0
      ctem_grd_yr%bnf_free_yr_g(i) = 0.0
      ctem_grd_yr%bnf_ant_yr_g(i) = 0.0
      ctem_grd_yr%bnf_nat_yr_g(i) = 0.0
      ctem_grd_yr%nstress_yr_g(i) = 0.0
      ctem_grd_yr%nitrif_yr_g(i) = 0.0
      ctem_grd_yr%no_nit_yr_g(i) = 0.0
      ctem_grd_yr%no_denit_yr_g(i) = 0.0
      ctem_grd_yr%no_nitdenit_yr_g(i) = 0.0
      ctem_grd_yr%n2o_nit_yr_g(i) = 0.0
      ctem_grd_yr%n2o_denit_yr_g(i) = 0.0
      ctem_grd_yr%n2o_nitdenit_yr_g(i) = 0.0
      ctem_grd_yr%n2_denit_yr_g(i) = 0.0
      ctem_grd_yr%nvol_yr_g(i) = 0.0
      ctem_grd_yr%nleach_yr_g(i) = 0.0
      ctem_grd_yr%appl_fert_yr_g(i) = 0.0
      ctem_grd_yr%ndep_nh4_yr_g(i) = 0.0
      ctem_grd_yr%ndep_no3_yr_g(i) = 0.0
      ctem_grd_yr%nuptake_p_nh4_yr_g(i) = 0.0
      ctem_grd_yr%nuptake_p_no3_yr_g(i) = 0.0
      ctem_grd_yr%nuptake_a_actl_nh4_yr_g(i) = 0.0
      ctem_grd_yr%nuptake_a_actl_no3_yr_g(i) = 0.0
      ctem_grd_yr%nalloc_l_yr_g(i) = 0.0
      ctem_grd_yr%nalloc_s_yr_g(i) = 0.0
      ctem_grd_yr%nalloc_r_yr_g(i) = 0.0
      ctem_grd_yr%nresorped_s_yr_g(i) = 0.0
      ctem_grd_yr%nresorped_r_yr_g(i) = 0.0
      ctem_grd_yr%nre_alloc_s2l_yr_g(i) = 0.0
      ctem_grd_yr%nre_alloc_r2l_yr_g(i) = 0.0
      ctem_grd_yr%nleafns2s_yr_g(i) = 0.0
      ctem_grd_yr%nstemns2s_yr_g(i) = 0.0
      ctem_grd_yr%nrootns2s_yr_g(i) = 0.0
      ctem_grd_yr%nlitr_l_yr_g(i) = 0.0
      ctem_grd_yr%nlitr_s_yr_g(i) = 0.0
      ctem_grd_yr%nlitr_r_yr_g(i) = 0.0
      ctem_grd_yr%gl2bl_grass_nflux_yr_g(i) = 0.0
      ctem_grd_yr%nhumtrs_yr_g(i) = 0.0
      ctem_grd_yr%nmineral_litr_yr_g(i) = 0.0
      ctem_grd_yr%nmineral_humus_yr_g(i) = 0.0
      ctem_grd_yr%nimmobil_nh4_yr_g(i) = 0.0
      ctem_grd_yr%nimmobil_no3_yr_g(i) = 0.0
      ctem_grd_yr%fNnetland_yr_g(i) = 0.0

      do m = 1,nmtest
        ! Tile avg
        ctem_tile_yr%laimaxg_yr_t(i,m) = 0.0
        ctem_tile_yr%gleafmas_yr_t(i,m) = 0.0
        ctem_tile_yr%gleafmas_NS_yr_t(i,m) = 0.0
        ctem_tile_yr%gleafmass_yr_t(i,m) = 0.0
        ctem_tile_yr%bleafmas_yr_t(i,m) = 0.0
        ctem_tile_yr%stemmass_yr_t(i,m) = 0.0
        ctem_tile_yr%stemmass_NS_yr_t(i,m) = 0.0
        ctem_tile_yr%stemmasss_yr_t(i,m) = 0.0
        ctem_tile_yr%rootmass_yr_t(i,m) = 0.0
        ctem_tile_yr%rootmass_NS_yr_t(i,m) = 0.0
        ctem_tile_yr%rootmasss_yr_t(i,m) = 0.0
        ctem_tile_yr%litrmass_yr_t(i,m,1:ignd)=0.0
        ctem_tile_yr%soilcmas_yr_t(i,m,1:ignd)=0.0
        ctem_tile_yr%litres_yr_t(i,m,1:ignd)=0.0
        ctem_tile_yr%soilcres_yr_t(i,m,1:ignd)=0.0
        ctem_tile_yr%nh4_mass_yr_t(i,m) = 0.0
        ctem_tile_yr%no3_mass_yr_t(i,m) = 0.0
        ctem_tile_yr%ngleafmas_yr_t(i,m) = 0.0
        ctem_tile_yr%ngleafmas_NS_yr_t(i,m) = 0.0
        ctem_tile_yr%ngleafmass_yr_t(i,m) = 0.0
        ctem_tile_yr%nbleafmas_yr_t(i,m)  = 0.0
        ctem_tile_yr%nstemmass_yr_t(i,m) = 0.0
        ctem_tile_yr%nstemmass_NS_yr_t(i,m)= 0.0
        ctem_tile_yr%nstemmasss_yr_t(i,m) = 0.0
        ctem_tile_yr%nrootmass_yr_t(i,m) = 0.0
        ctem_tile_yr%nrootmass_NS_yr_t(i,m)= 0.0
        ctem_tile_yr%nrootmasss_yr_t(i,m) = 0.0
        ctem_tile_yr%nvgbiomas_yr_t(i,m) = 0.0
        ctem_tile_yr%ndemand_wp_npp_yr_t(i,m) = 0.0
        ctem_tile_yr%c2n_l_yr_t(i,m) = 0.0
        ctem_tile_yr%c2n_s_yr_t(i,m) = 0.0
        ctem_tile_yr%c2n_r_yr_t(i,m) = 0.0
        ctem_tile_yr%c2n_wp_yr_t(i,m) = 0.0
        ctem_tile_yr%c2n_litr_yr_t(i,m) = 0.0
        ctem_tile_yr%c2n_humus_yr_t(i,m) = 0.0
        ctem_tile_yr%nlitrmass_yr_t(i,m) = 0.0
        ctem_tile_yr%soilnmas_yr_t(i,m) = 0.0
        ctem_tile_yr%vgbiomas_yr_t(i,m) = 0.0
        ctem_tile_yr%totcmass_yr_t(i,m) = 0.0
        ctem_tile_yr%veghght_yr_t(i,m) = 0.0
        ctem_tile_yr%npp_yr_t(i,m) = 0.0
        ctem_tile_yr%gpp_yr_t(i,m) = 0.0
        ctem_tile_yr%vcmax0_yr_t(i,m) = 0.0
        ctem_tile_yr%leafns2s_yr_t(i,m) = 0.0
        ctem_tile_yr%stemns2s_yr_t(i,m) = 0.0
        ctem_tile_yr%rootns2s_yr_t(i,m) = 0.0
        ctem_tile_yr%re_alloc_s2l_yr_t(i,m) = 0.0
        ctem_tile_yr%re_alloc_r2l_yr_t(i,m) = 0.0
        ctem_tile_yr%re_alloc_sr2l_yr_t(i,m) = 0.0
        ctem_tile_yr%nep_yr_t(i,m) = 0.0
        ctem_tile_yr%nbp_yr_t(i,m) = 0.0
        ctem_tile_yr%hetrores_yr_t(i,m) = 0.0
        ctem_tile_yr%autores_yr_t(i,m) = 0.0
        ctem_tile_yr%litrfall_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_co2_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_co_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_ch4_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_nmhc_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_h2_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_nox_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_n2o_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_pm25_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_tpm_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_tc_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_oc_yr_t(i,m) = 0.0
        ctem_tile_yr%emit_bc_yr_t(i,m) = 0.0
        ctem_tile_yr%smfuncveg_yr_t(i,m) = 0.0
        ctem_tile_yr%luc_emc_yr_t(i,m) = 0.0
        ctem_tile_yr%lucsocin_yr_t(i,m) = 0.0
        ctem_tile_yr%lucltrin_yr_t(i,m) = 0.0
        ctem_tile_yr%burnfrac_yr_t(i,m) = 0.0
        ctem_tile_yr%bterm_yr_t(i,m) = 0.0
        ctem_tile_yr%lterm_yr_t(i,m) = 0.0
        ctem_tile_yr%mterm_yr_t(i,m) = 0.0
        ctem_tile_yr%ch4WetSpec_yr_t(i,m)  = 0.0
        ctem_tile_yr%wetfdyn_yr_t(i,m)  = 0.0
        ctem_tile_yr%ch4WetDyn_yr_t(i,m)  = 0.0
        ctem_tile_yr%ch4soills_yr_t(i,m)  = 0.0
        ctem_tile_yr%peatdep_yr_t(i,m)  = 0.0
        ctem_tile_yr%peatSoilC_yr_t(i,m)  = 0.0
        ctem_tile_yr%fProductDecomp_yr_t(i,m) = 0.0
        ctem_tile_yr%bnf_tot_yr_t(i,m) = 0.0
        ctem_tile_yr%bnf_s_Cveg_yr_t(i,m) = 0.0
        ctem_tile_yr%bnf_free_yr_t(i,m) = 0.0
        ctem_tile_yr%bnf_ant_yr_t(i,m) = 0.0
        ctem_tile_yr%bnf_nat_yr_t(i,m) = 0.0
        ctem_tile_yr%nstress_yr_t(i,m) = 0.0
        ctem_tile_yr%nitrif_yr_t(i,m) = 0.0
        ctem_tile_yr%no_nit_yr_t(i,m) = 0.0
        ctem_tile_yr%no_denit_yr_t(i,m) = 0.0
        ctem_tile_yr%no_nitdenit_yr_t(i,m) = 0.0
        ctem_tile_yr%n2o_nit_yr_t(i,m) = 0.0
        ctem_tile_yr%n2o_denit_yr_t(i,m) = 0.0
        ctem_tile_yr%n2o_nitdenit_yr_t(i,m) = 0.0
        ctem_tile_yr%n2_denit_yr_t(i,m) = 0.0
        ctem_tile_yr%nvol_yr_t(i,m) = 0.0
        ctem_tile_yr%nleach_yr_t(i,m) = 0.0
        ctem_tile_yr%appl_fert_yr_t(i,m) = 0.0
        ctem_tile_yr%ndep_nh4_yr_t(i,m) = 0.0
        ctem_tile_yr%ndep_no3_yr_t(i,m) = 0.0
        ctem_tile_yr%nuptake_p_nh4_yr_t(i,m) = 0.0
        ctem_tile_yr%nuptake_p_no3_yr_t(i,m) = 0.0
        ctem_tile_yr%nuptake_a_actl_nh4_yr_t(i,m) = 0.0
        ctem_tile_yr%nuptake_a_actl_no3_yr_t(i,m) = 0.0
        ctem_tile_yr%nalloc_l_yr_t(i,m) = 0.0
        ctem_tile_yr%nalloc_s_yr_t(i,m) = 0.0
        ctem_tile_yr%nalloc_r_yr_t(i,m) = 0.0
        ctem_tile_yr%nresorped_s_yr_t(i,m) = 0.0
        ctem_tile_yr%nresorped_r_yr_t(i,m) = 0.0
        ctem_tile_yr%nre_alloc_s2l_yr_t(i,m) = 0.0
        ctem_tile_yr%nre_alloc_r2l_yr_t(i,m) = 0.0
        ctem_tile_yr%nleafns2s_yr_t(i,m) = 0.0
        ctem_tile_yr%nstemns2s_yr_t(i,m) = 0.0
        ctem_tile_yr%nrootns2s_yr_t(i,m) = 0.0
        ctem_tile_yr%nlitr_l_yr_t(i,m) = 0.0
        ctem_tile_yr%nlitr_s_yr_t(i,m) = 0.0
        ctem_tile_yr%nlitr_r_yr_t(i,m) = 0.0
        ctem_tile_yr%gl2bl_grass_nflux_yr_t(i,m) = 0.0
        ctem_tile_yr%nhumtrs_yr_t(i,m) = 0.0
        ctem_tile_yr%nmineral_litr_yr_t(i,m) = 0.0
        ctem_tile_yr%nmineral_humus_yr_t(i,m) = 0.0
        ctem_tile_yr%nimmobil_nh4_yr_t(i,m) = 0.0
        ctem_tile_yr%nimmobil_no3_yr_t(i,m) = 0.0
        ctem_tile_yr%fNnetland_yr_t(i,m) = 0.0

        do j = 1,icc
          ! per pft
          ctem_yr%laimaxg_yr(i,m,j) = 0.0
          ctem_yr%gleafmas_yr(i,m,j) = 0.0
          ctem_yr%gleafmas_NS_yr(i,m,j) = 0.0
          ctem_yr%gleafmass_yr(i,m,j) = 0.0
          ctem_yr%bleafmas_yr(i,m,j) = 0.0
          ctem_yr%stemmass_yr(i,m,j) = 0.0
          ctem_yr%stemmass_NS_yr(i,m,j) = 0.0
          ctem_yr%stemmasss_yr(i,m,j) = 0.0
          ctem_yr%rootmass_yr(i,m,j) = 0.0
          ctem_yr%rootmass_NS_yr(i,m,j) = 0.0
          ctem_yr%rootmasss_yr(i,m,j) = 0.0
          ctem_yr%litrmass_yr(i,m,j,1:ignd)=0.0
          ctem_yr%soilcmas_yr(i,m,j,1:ignd)=0.0
          ctem_yr%litres_yr(i,m,j,1:ignd)=0.0
          ctem_yr%soilcres_yr(i,m,j,1:ignd)=0.0
          ctem_yr%nh4_mass_yr(i,m,j) = 0.0
          ctem_yr%no3_mass_yr(i,m,j) = 0.0
          ctem_yr%ngleafmas_yr(i,m,j) = 0.0
          ctem_yr%ngleafmas_NS_yr(i,m,j) = 0.0
          ctem_yr%ngleafmass_yr(i,m,j) = 0.0
          ctem_yr%nbleafmas_yr(i,m,j) = 0.0
          ctem_yr%nstemmass_yr(i,m,j) = 0.0
          ctem_yr%nstemmass_NS_yr(i,m,j) = 0.0
          ctem_yr%nstemmasss_yr(i,m,j) = 0.0
          ctem_yr%nrootmass_yr(i,m,j) = 0.0
          ctem_yr%nrootmass_NS_yr(i,m,j) = 0.0
          ctem_yr%nrootmasss_yr(i,m,j) = 0.0
          ctem_yr%nvgbiomas_yr(i,m,j) = 0.0
          ctem_yr%ndemand_wp_npp_yr(i,m,j) = 0.0
          ctem_yr%c2n_l_yr(i,m,j) = 0.0
          ctem_yr%c2n_s_yr(i,m,j) = 0.0
          ctem_yr%c2n_r_yr(i,m,j) = 0.0
          ctem_yr%c2n_wp_yr(i,m,j) = 0.0
          ctem_yr%c2n_litr_yr(i,m,j) = 0.0
          ctem_yr%c2n_humus_yr(i,m,j) = 0.0
          ctem_yr%nlitrmass_yr(i,m,j) = 0.0
          ctem_yr%soilnmas_yr(i,m,j) = 0.0
          ctem_yr%vgbiomas_yr(i,m,j) = 0.0
          ctem_yr%totcmass_yr(i,m,j) = 0.0
          ctem_yr%veghght_yr(i,m,j) = 0.0
          ctem_yr%npp_yr(i,m,j) = 0.0
          ctem_yr%gpp_yr(i,m,j) = 0.0
          ctem_yr%vcmax0_yr(i,m,j) = 0.0
          ctem_yr%leafns2s_yr(i,m,j) = 0.0
          ctem_yr%stemns2s_yr(i,m,j) = 0.0
          ctem_yr%rootns2s_yr(i,m,j) = 0.0
          ctem_yr%re_alloc_s2l_yr(i,m,j) = 0.0
          ctem_yr%re_alloc_r2l_yr(i,m,j) = 0.0
          ctem_yr%re_alloc_sr2l_yr(i,m,j) = 0.0
          ctem_yr%nep_yr(i,m,j) = 0.0
          ctem_yr%nbp_yr(i,m,j) = 0.0
          ctem_yr%hetrores_yr(i,m,j) = 0.0
          ctem_yr%autores_yr(i,m,j) = 0.0
          ctem_yr%litrfall_yr(i,m,j) = 0.0
          ctem_yr%emit_co2_yr(i,m,j) = 0.0
          ctem_yr%emit_co_yr(i,m,j) = 0.0
          ctem_yr%emit_ch4_yr(i,m,j) = 0.0
          ctem_yr%emit_nmhc_yr(i,m,j) = 0.0
          ctem_yr%emit_h2_yr(i,m,j) = 0.0
          ctem_yr%emit_nox_yr(i,m,j) = 0.0
          ctem_yr%emit_n2o_yr(i,m,j) = 0.0
          ctem_yr%emit_pm25_yr(i,m,j) = 0.0
          ctem_yr%emit_tpm_yr(i,m,j) = 0.0
          ctem_yr%emit_tc_yr(i,m,j) = 0.0
          ctem_yr%emit_oc_yr(i,m,j) = 0.0
          ctem_yr%emit_bc_yr(i,m,j) = 0.0
          ctem_yr%bterm_yr(i,m,j) = 0.0
          ctem_yr%mterm_yr(i,m,j) = 0.0
          ctem_yr%burnfrac_yr(i,m,j) = 0.0
          ctem_yr%smfuncveg_yr(i,m,j) = 0.0
          ctem_yr%bnf_tot_yr(i,m,j) = 0.0
          ctem_yr%bnf_s_Cveg_yr(i,m,j) = 0.0
          ctem_yr%bnf_free_yr(i,m,j) = 0.0
          ctem_yr%bnf_ant_yr(i,m,j) = 0.0
          ctem_yr%bnf_nat_yr(i,m,j) = 0.0
          ctem_yr%nstress_yr(i,m,j) = 0.0
          ctem_yr%nitrif_yr(i,m,j) = 0.0
          ctem_yr%no_nit_yr(i,m,j) = 0.0
          ctem_yr%no_denit_yr(i,m,j) = 0.0
          ctem_yr%no_nitdenit_yr(i,m,j) = 0.0
          ctem_yr%n2o_nit_yr(i,m,j) = 0.0
          ctem_yr%n2o_denit_yr(i,m,j) = 0.0
          ctem_yr%n2o_nitdenit_yr(i,m,j) = 0.0
          ctem_yr%n2_denit_yr(i,m,j) = 0.0
          ctem_yr%nvol_yr(i,m,j) = 0.0
          ctem_yr%nleach_yr(i,m,j) = 0.0
          ctem_yr%appl_fert_yr(i,m,j) = 0.0
          ctem_yr%ndep_nh4_yr(i,m,j) = 0.0
          ctem_yr%ndep_no3_yr(i,m,j) = 0.0
          ctem_yr%nuptake_p_nh4_yr(i,m,j) = 0.0
          ctem_yr%nuptake_p_no3_yr(i,m,j) = 0.0
          ctem_yr%nuptake_a_actl_nh4_yr(i,m,j) = 0.0
          ctem_yr%nuptake_a_actl_no3_yr(i,m,j) = 0.0
          ctem_yr%nalloc_l_yr(i,m,j) = 0.0
          ctem_yr%nalloc_s_yr(i,m,j) = 0.0
          ctem_yr%nalloc_r_yr(i,m,j) = 0.0
          ctem_yr%nresorped_s_yr(i,m,j) = 0.0
          ctem_yr%nresorped_r_yr(i,m,j) = 0.0
          ctem_yr%nre_alloc_s2l_yr(i,m,j) = 0.0
          ctem_yr%nre_alloc_r2l_yr(i,m,j) = 0.0
          ctem_yr%nleafns2s_yr(i,m,j) = 0.0
          ctem_yr%nstemns2s_yr(i,m,j) = 0.0
          ctem_yr%nrootns2s_yr(i,m,j) = 0.0
          ctem_yr%nlitr_l_yr(i,m,j) = 0.0
          ctem_yr%nlitr_s_yr(i,m,j) = 0.0
          ctem_yr%nlitr_r_yr(i,m,j) = 0.0
          ctem_yr%gl2bl_grass_nflux_yr(i,m,j) = 0.0
          ctem_yr%nhumtrs_yr(i,m,j) = 0.0
          ctem_yr%nmineral_litr_yr(i,m,j) = 0.0
          ctem_yr%nmineral_humus_yr(i,m,j) = 0.0
          ctem_yr%nimmobil_nh4_yr(i,m,j) = 0.0
          ctem_yr%nimmobil_no3_yr(i,m,j) = 0.0
          ctem_yr%fNnetland_yr(i,m,j) = 0.0
        end do

        ctem_yr%hetrores_yr(i,m,iccp1) = 0.0
        ctem_yr%nep_yr(i,m,iccp1) = 0.0
        ctem_yr%nbp_yr(i,m,iccp1) = 0.0
        ctem_yr%totcmass_yr(i,m,iccp1) = 0.0

        ctem_yr%litres_yr(i,m,iccp1,1:ignd)=0.0
        ctem_yr%soilcres_yr(i,m,iccp1,1:ignd)=0.0
        ctem_yr%litrmass_yr(i,m,iccp1,1:ignd)=0.0
        ctem_yr%soilcmas_yr(i,m,iccp1,1:ignd)=0.0

        ctem_yr%litrmass_yr(i,m,iccp2,1:ignd)=0.0
        ctem_yr%soilcmas_yr(i,m,iccp2,1:ignd)=0.0
        ctem_yr%litres_yr(i,m,iccp2,1:ignd)=0.0
        ctem_yr%soilcres_yr(i,m,iccp2,1:ignd)=0.0
        ctem_yr%bnf_tot_yr(i,m,iccp1) = 0.0
        ctem_yr%bnf_free_yr(i,m,iccp1) = 0.0
        ctem_yr%nitrif_yr(i,m,iccp1) = 0.0
        ctem_yr%no_nit_yr(i,m,iccp1) = 0.0
        ctem_yr%no_denit_yr(i,m,iccp1) = 0.0
        ctem_yr%no_nitdenit_yr(i,m,iccp1) = 0.0
        ctem_yr%n2o_nit_yr(i,m,iccp1) = 0.0
        ctem_yr%n2o_denit_yr(i,m,iccp1) = 0.0
        ctem_yr%n2o_nitdenit_yr(i,m,iccp1) = 0.0
        ctem_yr%n2_denit_yr(i,m,iccp1) = 0.0
        ctem_yr%nvol_yr(i,m,iccp1) = 0.0
        ctem_yr%nleach_yr(i,m,iccp1) = 0.0
        ctem_yr%nh4_mass_yr(i,m,iccp1) = 0.0
        ctem_yr%no3_mass_yr(i,m,iccp1) = 0.0
        ctem_yr%nlitrmass_yr(i,m,iccp1) = 0.0
        ctem_yr%soilnmas_yr(i,m,iccp1) = 0.0
        ctem_yr%nlitrmass_yr(i,m,iccp2) = 0.0
        ctem_yr%soilnmas_yr(i,m,iccp2) = 0.0
        ctem_yr%appl_fert_yr(i,m,iccp1) = 0.0
        ctem_yr%ndep_nh4_yr(i,m,iccp1) = 0.0
        ctem_yr%ndep_no3_yr(i,m,iccp1) = 0.0
        ctem_yr%c2n_litr_yr(i,m,iccp1) = 0.0
        ctem_yr%c2n_humus_yr(i,m,iccp1) = 0.0
        ctem_yr%nhumtrs_yr(i,m,iccp1) = 0.0
        ctem_yr%nmineral_litr_yr(i,m,iccp1) = 0.0
        ctem_yr%nmineral_humus_yr(i,m,iccp1) = 0.0
        ctem_yr%nimmobil_nh4_yr(i,m,iccp1) = 0.0
        ctem_yr%nimmobil_no3_yr(i,m,iccp1) = 0.0
        ctem_yr%fNnetland_yr(i,m,iccp1) = 0.0

      end do ! nmtest
    end do ! nltest

  end subroutine resetYearEnd
  !! @}
  !==================================================
  !> \ingroup ctemstatevars_resetMosaicAccum
  !! @{
  !> Resets physics accumulator variables (used as input to CTEM) after CTEM has been called
  subroutine resetMosaicAccum

    implicit none

    vgat%fsinacc_gat(:) = 0.
    vgat%flinacc_gat(:) = 0.
    vgat%flutacc_gat(:) = 0.
    vgat%preacc_gat(:) = 0.
    ctem_tile%fsnowacc_t(:) = 0.0
    ctem_tile%CFLUX_GAacc_t(:) = 0.0
    ctem_tile%USTARBS_GAacc_t(:) = 0.0
    ctem_tile%ROFBacc_t(:) = 0.0
    ctem_tile%QFCacc_t(:,:) = 0.0
    ctem_tile%tcanoaccgat_t(:) = 0.0
    ctem_tile%tcansacc_t(:) = 0.0
    ctem_tile%taaccgat_t(:) = 0.0
    ctem_tile%uvaccgat_t(:) = 0.0
    ctem_tile%vvaccgat_t(:) = 0.0
    vgat%altotacc_gat(:) = 0.0
    vgat%altotcount_ctm(:) = 0
    ctem_tile%thliqacc_t(:,:) = 0.0
    ctem_tile%thiceacc_t(:,:) = 0.0
    ctem_tile%ancgvgac_t(:,:) = 0.0
    ctem_tile%rmlcgvga_t(:,:) = 0.0

    !-reset peatland accumulators-------------------------------
    ctem_tile%anmossac_t(:)  = 0.0
    ctem_tile%rmlmossac_t(:) = 0.0
    ctem_tile%gppmossac_t(:) = 0.0

  end subroutine resetMosaicAccum
  !! @}
  !=================================================================================


  !> \namespace ctemstatevars
  !> Contains the biogeochemistry-related variable type structures.
  !! 1. c_switch - switches for running CTEM, read from the joboptions file
  !! 2. vrot - CTEM's 'rot' vars
  !! 3. vgat - CTEM's 'gat' vars
  !! 4. ctem_grd - CTEM's grid average variables
  !! 5. ctem_tile - CTEM's variables per tile
  !! 6. ctem_mo - CTEM's variables monthly averaged (per pft)
  !! 7. ctem_grd_mo - CTEM's grid average monthly values
  !! 8. ctem_tile_mo - CTEM's variables per tile monthly values
  !! 9. ctem_yr - CTEM's average annual values (per PFT)
  !! 10. ctem_grd_yr - CTEM's grid average annual values
  !! 11. ctem_tile_yr - CTEM's variables per tile annual values
  !
end module ctemStateVars
