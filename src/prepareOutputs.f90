!>Central module that handles all preparation and writing to output files
module prepareOutputs

! J. Melton Mar 30 2015

implicit none

! subroutines contained in this module:

public  :: class_hh_w           ! Prepares and writes the CLASS (physics) half hourly file
public  :: class_daily_aw       ! Accumulates and writes the CLASS (physics) daily outputs
public  :: class_monthly_aw     ! Accumulates and writes the CLASS (physics) monthly outputs
public  :: class_annual_aw      ! Accumulates and writes the CLASS (physics) annual outputs
public  :: ctem_daily_aw        ! Accumulates and writes the CTEM (biogeochemistry) daily outputs
public  :: ctem_monthly_aw      ! Accumulates and writes the CTEM (biogeochemistry) monthly outputs
public  :: ctem_annual_aw       ! Accumulates and writes the CTEM (biogeochemistry) annual outputs


contains

    !>\ingroup prepareOutputs_class_halfhourly_aw
    !>@{
    !> Prepares and writes the CLASS (physics) half hourly file
    subroutine class_hh_w(lonLocalIndex,latLocalIndex,nltest,nmtest,ncount,nday,iday,realyr,SBC,TFREZ)

        use class_statevars, only : class_rot,class_gat,initRowVars
        use ctem_statevars, only  : c_switch,vrot
        use ctem_params, only     : ignd,icc
        use outputManager, only   : writeOutput1D,refyr

        implicit none

        ! arguments
        integer, intent(in) :: lonLocalIndex,latLocalIndex
        integer, intent(in) :: nltest
        integer, intent(in) :: nmtest
        integer, intent(in) :: ncount
        integer, intent(in) :: nday
        integer, intent(in) :: iday
        integer, intent(in) :: realyr
        real, intent(in)    :: SBC   !CLASS common block items,
        real, intent(in)    :: TFREZ !CLASS common block items,


        ! local variables
        real, dimension(1) :: timeStamp
        real :: ALTOT           !< Broadband albedo [-] (temporary variable)
        real :: EVAPSUM         !< Total evapotranspiration \f$[kg m^{-2} s^{-1} ]\f$ (temporary variable)
        real :: FLSTAR
        real :: FSSTAR
        real :: TCN,TPN,TSN,TSURF,ZSN
        real :: an_grd, rml_grd, totvegarea
        real, dimension(:), allocatable :: anveggrd,rmlveggrd,fcanctot
        integer :: i,j,m

        ! pointers
        logical, pointer :: ctem_on              !< True if this run includes the biogeochemistry parameterizations (CTEM)
        logical, pointer :: Ncycle_on            !< True if this run includes Nitrogen Cycle processes
        logical, pointer :: dopertileoutput      !< Switch for making extra output files that are at the per tile level
        logical, pointer :: doperpftoutput       !< Switch for making extra output files that are at the per pft level
        real, pointer, dimension(:,:) :: TSFSGAT !< Ground surface temperature over subarea [K]
        real, pointer, dimension(:) :: FG        !< Subarea fractional coverage of modelled area - bare ground [ ]
        real, pointer, dimension(:) :: FC        !< Subarea fractional coverage of modelled area - ground under canopy [ ]
        real, pointer, dimension(:) :: FCS       !< Subarea fractional coverage of modelled area - snow-covered ground under canopy  [ ]
        real, pointer, dimension(:) :: FGS       !< Subarea fractional coverage of modelled area - snow-covered bare ground [ ]

        real, pointer, dimension(:,:,:) :: ailcgrow     !<Green LAI for CTEM's pfts
        real, pointer, dimension(:,:,:) :: anvegrow     !<Net photosynthesis rate for each pft
        real, pointer, dimension(:,:,:) :: rmlvegrow    !<Leaf maintenance respiration rate for each pft
        real, pointer, dimension(:,:,:) :: ancsvegrow   !<Net photosynthetic rate for CTEM's pfts for canopy over snow subarea
        real, pointer, dimension(:,:,:) :: ancgvegrow   !<Net photosynthetic rate for CTEM's pfts for canopy over ground subarea
        real, pointer, dimension(:,:,:) :: rmlcsvegrow  !<Leaf respiration rate for CTEM' pfts forcanopy over snow subarea
        real, pointer, dimension(:,:,:) :: rmlcgvegrow  !<Leaf respiration rate for CTEM' pfts forcanopy over ground subarea

        real, pointer, dimension(:,:) :: FAREROT !< Fractional coverage of mosaic tile on modelled area
        real, pointer, dimension(:,:) :: CDHROT  !< Surface drag coefficient for heat [ ]
        real, pointer, dimension(:,:) :: CDMROT  !< Surface drag coefficient for momentum [ ]
        real, pointer, dimension(:,:) :: HFSROT  !< Diagnosed total surface sensible heat flux over modelled area \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: TFXROT  !< Product of surface drag coefficient, wind speed and surface-air temperature difference \f$[K m s^{-1} ]\f$
        real, pointer, dimension(:,:) :: QEVPROT !< Diagnosed total surface latent heat flux over modelled area \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: QFSROT  !< Diagnosed total surface water vapour flux over modelled area \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: QFXROT  !< Product of surface drag coefficient, wind speed and surface-air specific humidity difference \f$[m s^{-1} ]\f$
        real, pointer, dimension(:,:) :: PETROT  !< Diagnosed potential evapotranspiration \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: GAROT   !< Diagnosed product of drag coefficient and wind speed over modelled area \f$[m s^{-1} ]\f$
        real, pointer, dimension(:,:) :: EFROT   !< Evaporation efficiency at ground surface [ ]
        real, pointer, dimension(:,:) :: GTROT   !< Diagnosed effective surface black-body temperature [K]
        real, pointer, dimension(:,:) :: QGROT   !< Diagnosed surface specific humidity \f$[kg kg^{-1} ]\f$
        real, pointer, dimension(:,:) :: ALIRROT !< Diagnosed total near-infrared albedo of land surface [ ]
        real, pointer, dimension(:,:) :: ALVSROT !< Diagnosed total visible albedo of land surface [ ]
        real, pointer, dimension(:,:) :: SFCQROT !< Diagnosed screen-level specific humidity \f$[kg kg^{-1} ]\f$
        real, pointer, dimension(:,:) :: SFCTROT !< Diagnosed screen-level air temperature [K]
        real, pointer, dimension(:,:) :: SFCUROT !< Diagnosed anemometer-level zonal wind \f$[m s^{-1} ]\f$
        real, pointer, dimension(:,:) :: SFCVROT !< Diagnosed anemometer-level meridional wind \f$[m s^{-1} ]\f$
        real, pointer, dimension(:,:) :: SFRHROT !<
        real, pointer, dimension(:,:) :: FSNOROT !< Diagnosed fractional snow coverage [ ]
        real, pointer, dimension(:,:) :: FLGGROT !< Diagnosed net longwave radiation at soil surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: FLGSROT !< Diagnosed net longwave radiation at snow surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: FLGVROT !< Diagnosed net longwave radiation on vegetation canopy \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: FSGGROT !< Diagnosed net shortwave radiation at soil surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: FSGSROT !< Diagnosed net shortwave radiation at snow surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: FSGVROT !< Diagnosed net shortwave radiation on vegetation canopy \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HEVCROT !< Diagnosed latent heat flux on vegetation canopy \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HEVGROT !< Diagnosed latent heat flux at soil surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HEVSROT !< Diagnosed latent heat flux at snow surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HFSGROT !< Diagnosed sensible heat flux at soil surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HFSCROT !< Diagnosed sensible heat flux on vegetation canopy \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HFSSROT !< Diagnosed sensible heat flux at snow surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HMFCROT !< Diagnosed energy associated with phase change of water on vegetation \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HMFNROT !< Diagnosed energy associated with phase change of water in snow pack \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HTCCROT !< Diagnosed internal energy change of vegetation canopy due to conduction and/or change in mass \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HTCSROT !< Diagnosed internal energy change of snow pack due to conduction and/or change in mass \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: PCFCROT !< Diagnosed frozen precipitation intercepted by vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: PCLCROT !< Diagnosed liquid precipitation intercepted by vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: PCPGROT !< Diagnosed precipitation incident on ground \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: PCPNROT !< Diagnosed precipitation incident on snow pack \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: QFCFROT !< Diagnosed vapour flux from frozen water on vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: QFCLROT !< Diagnosed vapour flux from liquid water on vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: QFGROT  !< Diagnosed water vapour flux from ground \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: QFNROT  !< Diagnosed water vapour flux from snow pack \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: ROFROT  !< Total runoff from soil \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: ROFBROT !< Base flow from bottom of soil column \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: ROFCROT !< Liquid/frozen water runoff from vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: ROFNROT !< Liquid water runoff from snow pack \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: ROFOROT !< Overland flow from top of soil column \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: ROFSROT !< Interflow from sides of soil column \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: ROVGROT !< Diagnosed liquid/frozen water runoff from vegetation to ground surface \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: WTRCROT !< Diagnosed residual water transferred off the vegetation canopy \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: WTRGROT !< Diagnosed residual water transferred into or out of the soil \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: WTRSROT !< Diagnosed residual water transferred into or out of the snow pack \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: DRROT   !< Surface drag coefficient under neutral stability [ ]
        real, pointer, dimension(:,:) :: ILMOROT !< Inverse of Monin-Obukhov roughness length \f$(m^{-1} ]\f$
        real, pointer, dimension(:,:) :: UEROT   !< Friction velocity of air \f$[m s^{-1} ]\f$
        real, pointer, dimension(:,:) :: HBLROT  !< Height of the atmospheric boundary layer [m]
        real, pointer, dimension(:,:,:) :: HMFGROT !< Diagnosed energy associated with phase change of water in soil layers \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:,:) :: GFLXROT !< Heat conduction between soil layers \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:,:) :: HTCROT  !< Diagnosed internal energy change of soil layer due to conduction and/or change in mass \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:,:) :: QFCROT  !< Diagnosed vapour flux from transpiration over modelled area \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:,:) :: TBARROT !< Temperature of soil layers [K]
        real, pointer, dimension(:,:,:) :: THICROT !< Volumetric frozen water content of soil layers \f$[m^3 m^{-3} ]\f$
        real, pointer, dimension(:,:,:) :: THLQROT !< Volumetric liquid water content of soil layers \f$[m^3 m^{-3} ]\f$
        real, pointer, dimension(:,:) :: RHOSROT   !< Density of snow \f$[kg m^{-3}]\f$
        real, pointer, dimension(:,:) :: SCANROT !< Intercepted frozen water stored on canopy \f$[kg m^{-2} ]\f$
        real, pointer, dimension(:,:) :: RCANROT !< Intercepted liquid water stored on canopy \f$[kg m^{-2} ]\f$
        real, pointer, dimension(:,:) :: SNOROT  !< Mass of snow pack \f$[kg m^{-2}]\f$
        real, pointer, dimension(:,:) :: WSNOROT !< Liquid water content of snow pack \f$[kg m^{-2} ]\f$
        real, pointer, dimension(:,:) :: TCANROT !< Vegetation canopy temperature [K]
        real, pointer, dimension(:,:) :: TSNOROT !< Snowpack temperature [K]
        real, pointer, dimension(:,:) :: TPNDROT !< Temperature of ponded water [K]
        real, pointer, dimension(:,:) :: ZPNDROT !< Depth of ponded water [m]

        real, dimension(:), pointer :: PREROW    !< Surface precipitation rate \f$[kg m^{-2}  s^{-1} ]\f$
        real, dimension(:), pointer :: UVROW     !< Wind speed at reference height \f$[m s^{-1} ]\f$
        real, dimension(:), pointer :: TAROW     !< Air temperature at reference height [K]
        real, pointer, dimension(:) :: QAROW     !< Specific humidity at reference height \f$[kg kg^{-1}]\f$
        real, pointer, dimension(:) :: PRESROW   !< Surface air pressure [Pa]

!FLAG some of the row variables here can probably be moved to local vars. JM Nov 2017.
        real, pointer, dimension(:) :: CDHROW  !< Surface drag coefficient for heat [ ]
        real, pointer, dimension(:) :: CDMROW  !< Surface drag coefficient for momentum [ ]
        real, pointer, dimension(:) :: HFSROW  !< Diagnosed total surface sensible heat flux over modelled area \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: TFXROW  !< Product of surface drag coefficient, wind speed and surface-air temperature difference \f$[K m s^{-1} ]\f$
        real, pointer, dimension(:) :: QEVPROW !< Diagnosed total surface latent heat flux over modelled area \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: QFSROW  !< Diagnosed total surface water vapour flux over modelled area \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: QFXROW  !< Product of surface drag coefficient, wind speed and surface-air specific humidity difference \f$[m s^{-1} ]\f$
        real, pointer, dimension(:) :: PETROW  !< Diagnosed potential evapotranspiration \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: GAROW   !< Diagnosed product of drag coefficient and wind speed over modelled area \f$[m s^{-1} ]\f$
        real, pointer, dimension(:) :: EFROW   !< Evaporation efficiency at ground surface [ ]
        real, pointer, dimension(:) :: GTROW   !< Diagnosed effective surface black-body temperature [K]
        real, pointer, dimension(:) :: QGROW   !< Diagnosed surface specific humidity \f$[kg kg^{-1} ]\f$
        real, pointer, dimension(:) :: ALIRROW !< Diagnosed total near-infrared albedo of land surface [ ]
        real, pointer, dimension(:) :: ALVSROW !< Diagnosed total visible albedo of land surface [ ]
        real, pointer, dimension(:) :: SFCQROW !< Diagnosed screen-level specific humidity \f$[kg kg^{-1} ]\f$
        real, pointer, dimension(:) :: SFCTROW !< Diagnosed screen-level air temperature [K]
        real, pointer, dimension(:) :: SFCUROW !< Diagnosed anemometer-level zonal wind \f$[m s^{-1} ]\f$
        real, pointer, dimension(:) :: SFCVROW !< Diagnosed anemometer-level meridional wind \f$[m s^{-1} ]\f$
        real, pointer, dimension(:) :: SFRHROW !< Diagnosed screen-level relative humidity [%]
        real, pointer, dimension(:) :: FSNOROW !< Diagnosed fractional snow coverage [ ]
        real, pointer, dimension(:) :: FLGGROW !< Diagnosed net longwave radiation at soil surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: FLGSROW !< Diagnosed net longwave radiation at snow surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: FLGVROW !< Diagnosed net longwave radiation on vegetation canopy \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: FSGGROW !< Diagnosed net shortwave radiation at soil surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: FSGSROW !< Diagnosed net shortwave radiation at snow surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: FSGVROW !< Diagnosed net shortwave radiation on vegetation canopy \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HEVCROW !< Diagnosed latent heat flux on vegetation canopy \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HEVGROW !< Diagnosed latent heat flux at soil surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HEVSROW !< Diagnosed latent heat flux at snow surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HFSGROW !< Diagnosed sensible heat flux at soil surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HFSCROW !< Diagnosed sensible heat flux on vegetation canopy \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HFSSROW !< Diagnosed sensible heat flux at snow surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HMFCROW !< Diagnosed energy associated with phase change of water on vegetation \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HMFNROW !< Diagnosed energy associated with phase change of water in snow pack \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HTCCROW !< Diagnosed internal energy change of vegetation canopy due to conduction and/or change in mass \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: HTCSROW !< Diagnosed internal energy change of snow pack due to conduction and/or change in mass \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: PCFCROW !< Diagnosed frozen precipitation intercepted by vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: PCLCROW !< Diagnosed liquid precipitation intercepted by vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: PCPGROW !< Diagnosed precipitation incident on ground \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: PCPNROW !< Diagnosed precipitation incident on snow pack \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: QFCFROW !< Diagnosed vapour flux from frozen water on vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: QFCLROW !< Diagnosed vapour flux from liquid water on vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: QFGROW  !< Diagnosed water vapour flux from ground \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: QFNROW  !< Diagnosed water vapour flux from snow pack \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: ROFROW  !< Total runoff from soil \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: ROFBROW !< Base flow from bottom of soil column \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: ROFCROW !< Liquid/frozen water runoff from vegetation \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: ROFNROW !< Liquid water runoff from snow pack \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: ROFOROW !< Overland flow from top of soil column \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: ROFSROW !< Interflow from sides of soil column \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: ROVGROW !< Diagnosed liquid/frozen water runoff from vegetation to ground surface \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: WTRCROW !< Diagnosed residual water transferred off the vegetation canopy \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: WTRGROW !< Diagnosed residual water transferred into or out of the soil \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: WTRSROW !< Diagnosed residual water transferred into or out of the snow pack \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:) :: DRROW   !< Surface drag coefficient under neutral stability [ ]
        real, pointer, dimension(:) :: ILMOROW !< Inverse of Monin-Obukhov roughness length \f$(m^{-1} ]\f$
        real, pointer, dimension(:) :: UEROW   !< Friction velocity of air \f$[m s^{-1} ]\f$
        real, pointer, dimension(:) :: HBLROW  !< Height of the atmospheric boundary layer [m]
        real, pointer, dimension(:,:) :: HMFGROW !< Diagnosed energy associated with phase change of water in soil layers \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: GFLXROW !< Heat conduction between soil layers \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HTCROW  !< Diagnosed internal energy change of soil layer due to conduction and/or change in mass \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: QFCROW  !< Diagnosed vapour flux from transpiration over modelled area \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: TBARROW !< Temperature of soil layers [K]
        real, pointer, dimension(:,:) :: THALROW !< Total volumetric water content of soil layers \f$[m^3 m^{-3} ]\f$
        real, pointer, dimension(:,:) :: THICROW !< Volumetric frozen water content of soil layers \f$[m^3 m^{-3} ]\f$
        real, pointer, dimension(:,:) :: THLQROW !< Volumetric liquid water content of soil layers \f$[m^3 m^{-3} ]\f$
        real, pointer, dimension(:) :: FSSROW    !< Shortwave radiation \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: FDLROW    !< Downwelling longwave sky radiation \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: RHOSROW   !< Density of snow \f$[kg m^{-3}]\f$
        real, pointer, dimension(:) :: SNOROW    !< Mass of snow pack \f$[kg m^{-2}]\f$
        real, pointer, dimension(:) :: TCANROW !< Vegetation canopy temperature [K]
        real, pointer, dimension(:) :: SCANROW !< Intercepted frozen water stored on canopy \f$[kg m^{-2} ]\f$
        real, pointer, dimension(:) :: RCANROW !< Intercepted liquid water stored on canopy \f$[kg m^{-2} ]\f$
        real, pointer, dimension(:) :: TSNOROW !<Snowpack temperature [K]
        real, pointer, dimension(:) :: TPNDROW !< Temperature of ponded water [K]
        real, pointer, dimension(:) :: ZPNDROW !< Depth of ponded water [m]
        real, pointer, dimension(:) :: WSNOROW !<Liquid water content of snow pack \f$[kg m^{-2} ]\f$
        real, pointer, dimension(:,:,:) :: fcancmxrow

        ctem_on           => c_switch%ctem_on
        Ncycle_on         => c_switch%Ncycle_on
        dopertileoutput   => c_switch%dopertileoutput
        doperpftoutput    => c_switch%doperpftoutput
        TSFSGAT     => class_gat%TSFSGAT
        FG          => class_gat%FG
        FC          => class_gat%FC
        FGS         => class_gat%FGS
        FCS         => class_gat%FCS
        ailcgrow    => vrot%ailcg
        anvegrow    => vrot%anveg
        rmlvegrow   => vrot%rmlveg
        ancsvegrow  => vrot%ancsveg
        ancgvegrow  => vrot%ancgveg
        rmlcsvegrow => vrot%rmlcsveg
        rmlcgvegrow => vrot%rmlcgveg

        FAREROT => class_rot%FAREROT
        CDHROT  => class_rot%CDHROT
        CDMROT  => class_rot%CDMROT
        HFSROT  => class_rot%HFSROT
        TFXROT  => class_rot%TFXROT
        QEVPROT => class_rot%QEVPROT
        QFSROT  => class_rot%QFSROT
        QFXROT  => class_rot%QFXROT
        PETROT  => class_rot%PETROT
        GAROT   => class_rot%GAROT
        EFROT   => class_rot%EFROT
        GTROT   => class_rot%GTROT
        QGROT   => class_rot%QGROT
        ALIRROT => class_rot%ALIRROT
        ALVSROT => class_rot%ALVSROT
        SFCQROT => class_rot%SFCQROT
        SFCTROT => class_rot%SFCTROT
        SFCUROT => class_rot%SFCUROT
        SFCVROT => class_rot%SFCVROT
        SFRHROT => class_rot%SFRHROT
        FSNOROT => class_rot%FSNOROT
        FLGGROT => class_rot%FLGGROT
        FLGSROT => class_rot%FLGSROT
        FLGVROT => class_rot%FLGVROT
        FSGGROT => class_rot%FSGGROT
        FSGSROT => class_rot%FSGSROT
        FSGVROT => class_rot%FSGVROT
        HEVCROT => class_rot%HEVCROT
        HEVGROT => class_rot%HEVGROT
        HEVSROT => class_rot%HEVSROT
        HFSCROT => class_rot%HFSCROT
        HFSGROT => class_rot%HFSGROT
        HFSSROT => class_rot%HFSSROT
        HMFCROT => class_rot%HMFCROT
        HMFNROT => class_rot%HMFNROT
        HTCCROT => class_rot%HTCCROT
        HTCSROT => class_rot%HTCSROT
        PCFCROT => class_rot%PCFCROT
        PCLCROT => class_rot%PCLCROT
        PCPGROT => class_rot%PCPGROT
        PCPNROT => class_rot%PCPNROT
        QFCFROT => class_rot%QFCFROT
        QFCLROT => class_rot%QFCLROT
        QFGROT  => class_rot%QFGROT
        QFNROT  => class_rot%QFNROT
        ROFROT  => class_rot%ROFROT
        ROFBROT => class_rot%ROFBROT
        ROFCROT => class_rot%ROFCROT
        ROFNROT => class_rot%ROFNROT
        ROFOROT => class_rot%ROFOROT
        ROFSROT => class_rot%ROFSROT
        ROVGROT => class_rot%ROVGROT
        WTRCROT => class_rot%WTRCROT
        WTRGROT => class_rot%WTRGROT
        WTRSROT => class_rot%WTRSROT
        DRROT   => class_rot%DRROT
        ILMOROT => class_rot%ILMOROT
        UEROT   => class_rot%UEROT
        HBLROT  => class_rot%HBLROT
        HMFGROT => class_rot%HMFGROT
        GFLXROT => class_rot%GFLXROT
        HTCROT  => class_rot%HTCROT
        QFCROT  => class_rot%QFCROT
        TBARROT => class_rot%TBARROT
        THICROT => class_rot%THICROT
        THLQROT => class_rot%THLQROT
        RHOSROT => class_rot%RHOSROT
        SCANROT => class_rot%SCANROT
        RCANROT => class_rot%RCANROT
        SNOROT  => class_rot%SNOROT
        WSNOROT => class_rot%WSNOROT
        TCANROT => class_rot%TCANROT
        TSNOROT => class_rot%TSNOROT
        TPNDROT => class_rot%TPNDROT
        ZPNDROT => class_rot%ZPNDROT
        PREROW  => class_rot%PREROW
        UVROW   => class_rot%UVROW
        TAROW   => class_rot%TAROW
        QAROW   => class_rot%QAROW
        PRESROW => class_rot%PRESROW
        FSSROW  => class_rot%FSSROW
        FDLROW  => class_rot%FDLROW
        RHOSROW => class_rot%RHOSROW
        SNOROW  => class_rot%SNOROW
        CDHROW  => class_rot%CDHROW
        CDMROW  => class_rot%CDMROW
        HFSROW  => class_rot%HFSROW
        TFXROW  => class_rot%TFXROW
        QEVPROW => class_rot%QEVPROW
        QFSROW  => class_rot%QFSROW
        QFXROW  => class_rot%QFXROW
        PETROW  => class_rot%PETROW
        GAROW   => class_rot%GAROW
        EFROW   => class_rot%EFROW
        GTROW   => class_rot%GTROW
        QGROW   => class_rot%QGROW
        ALIRROW => class_rot%ALIRROW
        ALVSROW => class_rot%ALVSROW
        SFCQROW => class_rot%SFCQROW
        SFCTROW => class_rot%SFCTROW
        SFCUROW => class_rot%SFCUROW
        SFCVROW => class_rot%SFCVROW
        SFRHROW => class_rot%SFRHROW
        FSNOROW => class_rot%FSNOROW
        FLGGROW => class_rot%FLGGROW
        FLGSROW => class_rot%FLGSROW
        FLGVROW => class_rot%FLGVROW
        FSGGROW => class_rot%FSGGROW
        FSGSROW => class_rot%FSGSROW
        FSGVROW => class_rot%FSGVROW
        HEVCROW => class_rot%HEVCROW
        HEVGROW => class_rot%HEVGROW
        HEVSROW => class_rot%HEVSROW
        HFSCROW => class_rot%HFSCROW
        HFSGROW => class_rot%HFSGROW
        HFSSROW => class_rot%HFSSROW
        HMFCROW => class_rot%HMFCROW
        HMFNROW => class_rot%HMFNROW
        HTCCROW => class_rot%HTCCROW
        HTCSROW => class_rot%HTCSROW
        PCFCROW => class_rot%PCFCROW
        PCLCROW => class_rot%PCLCROW
        PCPGROW => class_rot%PCPGROW
        PCPNROW => class_rot%PCPNROW
        QFCFROW => class_rot%QFCFROW
        QFCLROW => class_rot%QFCLROW
        QFGROW  => class_rot%QFGROW
        QFNROW  => class_rot%QFNROW
        ROFROW  => class_rot%ROFROW
        ROFBROW => class_rot%ROFBROW
        ROFCROW => class_rot%ROFCROW
        ROFNROW => class_rot%ROFNROW
        ROFOROW => class_rot%ROFOROW
        ROFSROW => class_rot%ROFSROW
        ROVGROW => class_rot%ROVGROW
        WTRCROW => class_rot%WTRCROW
        WTRGROW => class_rot%WTRGROW
        WTRSROW => class_rot%WTRSROW
        DRROW   => class_rot%DRROW
        ILMOROW => class_rot%ILMOROW
        UEROW   => class_rot%UEROW
        HBLROW  => class_rot%HBLROW
        HMFGROW => class_rot%HMFGROW
        GFLXROW => class_rot%GFLXROW
        HTCROW  => class_rot%HTCROW
        QFCROW  => class_rot%QFCROW
        TBARROW => class_rot%TBARROW
        THALROW => class_rot%THALROW
        THLQROW => class_rot%THLQROW
        THICROW => class_rot%THICROW
        TCANROW => class_rot%TCANROW
        SCANROW => class_rot%SCANROW
        RCANROW => class_rot%RCANROW
        TSNOROW => class_rot%TSNOROW
        WSNOROW => class_rot%WSNOROW
        TPNDROW => class_rot%TPNDROW
        ZPNDROW => class_rot%ZPNDROW
        fcancmxrow => vrot%fcancmx

        ! Calculate grid cell average diagnostic fields.

        ! First set all to zero
        call initRowVars(nltest)

        DO 600 I=1,NLTEST
            DO 575 M=1,NMTEST
                CDHROW(I) = CDHROW(I)+CDHROT(I,M)*FAREROT(I,M)
                CDMROW(I) = CDMROW(I)+CDMROT(I,M)*FAREROT(I,M)
                HFSROW(I) = HFSROW(I)+HFSROT(I,M)*FAREROT(I,M)
                TFXROW(I) = TFXROW(I)+TFXROT(I,M)*FAREROT(I,M)
                QEVPROW(I)= QEVPROW(I)+QEVPROT(I,M)*FAREROT(I,M)
                QFSROW(I) = QFSROW(I)+QFSROT(I,M)*FAREROT(I,M)
                QFXROW(I) = QFXROW(I)+QFXROT(I,M)*FAREROT(I,M)
                PETROW(I) = PETROW(I)+PETROT(I,M)*FAREROT(I,M)
                RHOSROW(I)= RHOSROW(I)+RHOSROT(I,M)*FAREROT(I,M)
                GAROW(I)  = GAROW(I)+GAROT(I,M)*FAREROT(I,M)
                EFROW(I)  = EFROW(I)+EFROT(I,M)*FAREROT(I,M)
                GTROW(I)  = GTROW(I)+GTROT(I,M)*FAREROT(I,M)
                QGROW(I)  = QGROW(I)+QGROT(I,M)*FAREROT(I,M)
                ALVSROW(I)= ALVSROW(I)+ALVSROT(I,M)*FAREROT(I,M)
                ALIRROW(I)= ALIRROW(I)+ALIRROT(I,M)*FAREROT(I,M)
                SFCTROW(I)= SFCTROW(I)+SFCTROT(I,M)*FAREROT(I,M)
                SFCUROW(I)= SFCUROW(I)+SFCUROT(I,M)*FAREROT(I,M)
                SFCVROW(I)= SFCVROW(I)+SFCVROT(I,M)*FAREROT(I,M)
                SFCQROW(I)= SFCQROW(I)+SFCQROT(I,M)*FAREROT(I,M)
                SFRHROW(I)= SFRHROW(I)+SFRHROT(I,M)*FAREROT(I,M)
                FSNOROW(I)= FSNOROW(I)+FSNOROT(I,M)*FAREROT(I,M)
                FSGVROW(I)= FSGVROW(I)+FSGVROT(I,M)*FAREROT(I,M)
                FSGSROW(I)= FSGSROW(I)+FSGSROT(I,M)*FAREROT(I,M)
                FSGGROW(I)= FSGGROW(I)+FSGGROT(I,M)*FAREROT(I,M)
                FLGVROW(I)= FLGVROW(I)+FLGVROT(I,M)*FAREROT(I,M)
                FLGSROW(I)= FLGSROW(I)+FLGSROT(I,M)*FAREROT(I,M)
                FLGGROW(I)= FLGGROW(I)+FLGGROT(I,M)*FAREROT(I,M)
                HFSCROW(I)= HFSCROW(I)+HFSCROT(I,M)*FAREROT(I,M)
                HFSSROW(I)= HFSSROW(I)+HFSSROT(I,M)*FAREROT(I,M)
                HFSGROW(I)= HFSGROW(I)+HFSGROT(I,M)*FAREROT(I,M)
                HEVCROW(I)= HEVCROW(I)+HEVCROT(I,M)*FAREROT(I,M)
                HEVSROW(I)= HEVSROW(I)+HEVSROT(I,M)*FAREROT(I,M)
                HEVGROW(I)= HEVGROW(I)+HEVGROT(I,M)*FAREROT(I,M)
                HMFCROW(I)= HMFCROW(I)+HMFCROT(I,M)*FAREROT(I,M)
                HMFNROW(I)= HMFNROW(I)+HMFNROT(I,M)*FAREROT(I,M)
                HTCCROW(I)= HTCCROW(I)+HTCCROT(I,M)*FAREROT(I,M)
                HTCSROW(I)= HTCSROW(I)+HTCSROT(I,M)*FAREROT(I,M)
                PCFCROW(I)= PCFCROW(I)+PCFCROT(I,M)*FAREROT(I,M)
                PCLCROW(I)= PCLCROW(I)+PCLCROT(I,M)*FAREROT(I,M)
                PCPNROW(I)= PCPNROW(I)+PCPNROT(I,M)*FAREROT(I,M)
                PCPGROW(I)= PCPGROW(I)+PCPGROT(I,M)*FAREROT(I,M)
                QFGROW(I) = QFGROW(I)+QFGROT(I,M)*FAREROT(I,M)
                QFNROW(I) = QFNROW(I)+QFNROT(I,M)*FAREROT(I,M)
                QFCLROW(I)= QFCLROW(I)+QFCLROT(I,M)*FAREROT(I,M)
                QFCFROW(I)= QFCFROW(I)+QFCFROT(I,M)*FAREROT(I,M)
                ROFROW(I) = ROFROW(I)+ROFROT(I,M)*FAREROT(I,M)
                ROFOROW(I)= ROFOROW(I)+ROFOROT(I,M)*FAREROT(I,M)
                ROFSROW(I)= ROFSROW(I)+ROFSROT(I,M)*FAREROT(I,M)
                ROFBROW(I)= ROFBROW(I)+ROFBROT(I,M)*FAREROT(I,M)
                ROFCROW(I)= ROFCROW(I)+ROFCROT(I,M)*FAREROT(I,M)
                ROFNROW(I)= ROFNROW(I)+ROFNROT(I,M)*FAREROT(I,M)
                ROVGROW(I)= ROVGROW(I)+ROVGROT(I,M)*FAREROT(I,M)
                WTRCROW(I)= WTRCROW(I)+WTRCROT(I,M)*FAREROT(I,M)
                WTRSROW(I)= WTRSROW(I)+WTRSROT(I,M)*FAREROT(I,M)
                WTRGROW(I)= WTRGROW(I)+WTRGROT(I,M)*FAREROT(I,M)
                DRROW(I)  = DRROW(I)+DRROT(I,M)*FAREROT(I,M)
                !wtableROW(I)=wtableROW(I)+wtableROT(I,M)*FAREROT(I,M)  !FLAG
                ILMOROW(I)= ILMOROW(I)+ILMOROT(I,M)*FAREROT(I,M)
                UEROW(I)  = UEROW(I)+UEROT(I,M)*FAREROT(I,M)
                HBLROW(I) = HBLROW(I)+HBLROT(I,M)*FAREROT(I,M)
                DO 550 J=1,IGND
                    HMFGROW(I,J)= HMFGROW(I,J)+HMFGROT(I,M,J)*FAREROT(I,M)
                    HTCROW(I,J) = HTCROW(I,J)+HTCROT(I,M,J)*FAREROT(I,M)
                    QFCROW(I,J) = QFCROW(I,J)+QFCROT(I,M,J)*FAREROT(I,M)
                    GFLXROW(I,J)= GFLXROW(I,J)+GFLXROT(I,M,J)*FAREROT(I,M)
                    TBARROW(i,j)= TBARROW(i,j) + TBARROT(i,m,j)*FAREROT(i,m)
                    THLQROW(i,j)= THLQROW(i,j) + THLQROT(i,m,j)*FAREROT(i,m)
                    THICROW(i,j)= THICROW(i,j) + THICROT(i,m,j)*FAREROT(i,m)
550            CONTINUE
575         CONTINUE
600     CONTINUE


        ! Prepare the timestamp for this timestep.
        timeStamp = (realyr - refyr) * 365. + real(iday-1) + ((real(ncount)-1.) / real(nday))

        ! Now prepare and write out the grid averaged physics variables to output files
        DO I=1,NLTEST

            ! First write out the model meteorological forcing so they can be compared to inputs
            ! or to check on those generated by the dissagregation module.
            call writeOutput1D(lonLocalIndex,latLocalIndex,'fss_hh' ,timeStamp,'rsds', [FSSROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'fdl_hh' ,timeStamp,'rlds', [FDLROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'pre_hh' ,timeStamp,'pr',   [PREROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'uv_hh' ,timeStamp,'uvas',  [UVROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'ta_hh' ,timeStamp,'tas',   [TAROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'qa_hh' ,timeStamp,'huss',  [QAROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'pres_hh' ,timeStamp,'ps',  [PRESROW(I)])

            ALTOT=0.0
            IF(FSSROW(I).GT.0.0) THEN
                ALTOT=(FSSROW(I)-(FSGVROW(I)+FSGSROW(I)&
                    &              +FSGGROW(I)))/FSSROW(I)
            ENDIF
            FSSTAR=FSSROW(I)*(1.0-ALTOT)
            call writeOutput1D(lonLocalIndex,latLocalIndex,'fsstar_hh' ,timeStamp,'rss', [FSSTAR])

            call writeOutput1D(lonLocalIndex,latLocalIndex,'altot_hh' ,timeStamp,'albs', [ALTOT])

            FLSTAR=FDLROW(I)-SBC*GTROW(I)**4
            call writeOutput1D(lonLocalIndex,latLocalIndex,'flstar_hh' ,timeStamp,'rls', [FLSTAR])

            call writeOutput1D(lonLocalIndex,latLocalIndex,'qh_hh'     ,timeStamp,'hfss', [HFSROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'qe_hh'     ,timeStamp,'hfls', [QEVPROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'snm_hh' ,timeStamp,'snm', [HMFNROW(I)])

            IF(RHOSROW(I).GT.0.0) THEN
                ZSN=SNOROW(I)/RHOSROW(I)
            ELSE
                ZSN=0.0
            ENDIF
            call writeOutput1D(lonLocalIndex,latLocalIndex,'sisnthick_hh'   ,timeStamp,'sisnthick', [ZSN])

            IF(TCANROW(I).GT.0.01) THEN
                TCN=TCANROW(I)-TFREZ
            ELSE
                TCN=0.0
            ENDIF
            call writeOutput1D(lonLocalIndex,latLocalIndex,'tcs_hh'   ,timeStamp,'tcs', [TCN])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'scan_hh'   ,timeStamp,'scanopy', [SCANROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'rcan_hh'   ,timeStamp,'rcanopy', [RCANROW(I)])

            ! Find the surface temperature for the grid average over all subareas (1-4)
            TSURF=FCS(I)*TSFSGAT(I,1)+FGS(I)*TSFSGAT(I,2)+FC(I)*TSFSGAT(I,3)+FG(I)*TSFSGAT(I,4)
            call writeOutput1D(lonLocalIndex,latLocalIndex,'tsurf_hh'  ,timeStamp,'ts', [TSURF])

            IF(TSNOROW(I).GT.0.01) THEN
                TSN=TSNOROW(I)-TFREZ
            ELSE
                TSN=0.0
            ENDIF
            call writeOutput1D(lonLocalIndex,latLocalIndex,'tsno_hh'   ,timeStamp,'tsn', [TSN])

            IF(TPNDROW(I).GT.0.01) THEN
                TPN=TPNDROW(I)-TFREZ
            ELSE
                TPN=0.0
            ENDIF
            call writeOutput1D(lonLocalIndex,latLocalIndex,'tpond_hh'   ,timeStamp,'tpond', [TPN])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'zpond_hh'   ,timeStamp,'zpond', [ZPNDROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'gt_hh'   ,timeStamp,'tsblack', [GTROW(I)-TFREZ])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'sno_hh' ,timeStamp,'snw', [SNOROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'wsno_hh',timeStamp,'wsnw', [WSNOROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'snodens_hh',timeStamp,'snwdens', [RHOSROW(I)])

            call writeOutput1D(lonLocalIndex,latLocalIndex,'rof_hh',timeStamp,'mrro', [ROFROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'rofo_hh',timeStamp,'mrros', [ROFOROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'rofs_hh',timeStamp,'mrroi', [ROFSROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'rofb_hh',timeStamp,'mrrob', [ROFBROW(I)])

            call writeOutput1D(lonLocalIndex,latLocalIndex,'cdh_hh',timeStamp,'cdh', [CDHROW(I)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'cdm_hh',timeStamp,'cdm', [CDMROW(I)])
!             call writeOutput1D(lonLocalIndex,latLocalIndex,'windu_hh',timeStamp,'windu', [SFCUROW(I)])  !name
!             call writeOutput1D(lonLocalIndex,latLocalIndex,'windv_hh',timeStamp,'windv', [SFCVROW(I)])  !name
!
            call writeOutput1D(lonLocalIndex,latLocalIndex,'tbar_hh',timeStamp,'tsl', [TBARROW(I,:)-TFREZ])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'thlq_hh',timeStamp,'mrsll', [THLQROW(I,:)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'thic_hh',timeStamp,'mrsfl', [THICROW(I,:)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'gflx_hh',timeStamp,'gflx', [GFLXROW(I,:)])  !name

            ! If requested also prepare and write out the per tile physics variables
            if (dopertileoutput) then
                do m = 1, nmtest

                    ALTOT=0.0
                    IF(FSSROW(I).GT.0.0) THEN !there is no ROT for fss, as it will always be the same for all tiles.
                        ALTOT=(FSSROW(I)-(FSGVROT(I,M)+FSGSROT(I,M)&
                            &              +FSGGROT(I,M)))/FSSROW(I)
                    ENDIF
                    FSSTAR=FSSROW(I)*(1.0-ALTOT)
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'fsstar_hh_t' ,timeStamp,'rss', [FSSTAR])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'altot_hh_t' ,timeStamp,'albs', [ALTOT])

                    FLSTAR=FDLROW(I)-SBC*GTROT(I,M)**4 !there is no ROT for fdl, as it will always be the same for all tiles.
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'flstar_hh_t' ,timeStamp,'rls', [FLSTAR])

                    call writeOutput1D(lonLocalIndex,latLocalIndex,'qh_hh_t'     ,timeStamp,'hfss', [HFSROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'qe_hh_t'     ,timeStamp,'hfls', [QEVPROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'snm_hh_t'   ,timeStamp,'snm', [HMFNROT(I,M)])

                    IF(RHOSROT(I,M).GT.0.0) THEN
                        ZSN=SNOROT(I,M)/RHOSROT(I,M)
                    ELSE
                        ZSN=0.0
                    ENDIF
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'sisnthick_hh_t'   ,timeStamp,'sisnthick', [ZSN])

                    IF(TCANROT(I,M).GT.0.01) THEN
                        TCN=TCANROT(I,M)-TFREZ
                    ELSE
                        TCN=0.0
                    ENDIF
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'tcs_hh_t'   ,timeStamp,'tcs', [TCN])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'scan_hh_t'   ,timeStamp,'scanopy', [SCANROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rcan_hh_t'   ,timeStamp,'rcanopy', [RCANROT(I,M)])

                    !TACGAT(I)-TFREZ  !temp of air within canopy.

                    IF(TSNOROT(I,M).GT.0.01) THEN
                        TSN=TSNOROT(I,M)-TFREZ
                    ELSE
                        TSN=0.0
                    ENDIF
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'tsno_hh_t'   ,timeStamp,'tsn', [TSN])

                    IF(TPNDROT(I,M).GT.0.01) THEN
                        TPN=TPNDROT(I,M)-TFREZ
                    ELSE
                        TPN=0.0
                    ENDIF
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'tpond_hh_t'   ,timeStamp,'tpond', [TPN])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'zpond_hh_t'   ,timeStamp,'zpond', [ZPNDROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'gt_hh_t'   ,timeStamp,'tsblack', [GTROT(I,M)-TFREZ])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'sno_hh_t' ,timeStamp,'snw', [SNOROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'wsnoacc_hh_t',timeStamp,'wsnw', [WSNOROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'snodens_hh_t',timeStamp,'snwdens', [RHOSROT(I,M)])

                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rof_hh_t',timeStamp,'mrro', [ROFROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rofo_hh_t',timeStamp,'mrros', [ROFOROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rofs_hh_t',timeStamp,'mrroi', [ROFSROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rofb_hh_t',timeStamp,'mrrob', [ROFBROT(I,M)])

                    call writeOutput1D(lonLocalIndex,latLocalIndex,'cdh_hh_t',timeStamp,'cdh', [CDHROT(I,M)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'cdm_hh_t',timeStamp,'cdm', [CDMROT(I,M)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'windu_hh_t',timeStamp,'windu', [SFCUROT(I,M)])  !name
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'windv_hh_t',timeStamp,'windv', [SFCVROT(I,M)])  !name

                    EVAPSUM=QFCFROT(I,M)+QFCLROT(I,M)+QFNROT(I,M)+QFGROT(I,M)+QFCROT(I,M,1)+QFCROT(I,M,2)+QFCROT(I,M,3)
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'et_hh_t'   ,timeStamp,'et', [EVAPSUM])

                    call writeOutput1D(lonLocalIndex,latLocalIndex,'tbar_hh_t',timeStamp,'tsl', [TBARROT(I,M,:)])  !name
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'thlq_hh_t',timeStamp,'mrsll', [THLQROT(I,M,:)])  !name
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'thic_hh_t',timeStamp,'mrsfl', [THICROT(I,M,:)])  !name
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'gflx_hh_t',timeStamp,'gflx', [GFLXROT(I,M,:)])  !name

                end do
            end if

    !Other ones to make outputs with later.
!                 call writeOutput1D(lonLocalIndex,latLocalIndex,'groundevap',timeStamp,'evspsblsoi', [GROUNDEVAP(I)])
!                 call writeOutput1D(lonLocalIndex,latLocalIndex,'canopyevap',timeStamp,'evspsblveg', [CANOPYEVAP(I)])
!                 call writeOutput1D(lonLocalIndex,latLocalIndex,'evapacc_mo',timeStamp,'evspsbl', [EVAPACC_MO(I)])
!                 call writeOutput1D(lonLocalIndex,latLocalIndex,'transpacc_mo',timeStamp,'tran', [TRANSPACC_MO(I)])
                    !TROFROT(I,M) !<Temperature of total runoff [K]
                    !TROOROT(I,M) !<Temperature of overland flow from top of soil column [K]
                    !TROSROT(I,M) !<Temperature of interflow from sides of soil column [K]
                    !TROBROT(I,M) !<Temperature of base flow from bottom of soil column [K]

!                                 !
!                                     &                   FCS(M),FGS(M),FC(M),FG(M),'
!                                 WRITE(68,6800) IHOUR,IMIN,IDAY,realyr,&
!                                     &                   FSGVROT(I,M),FSGSROT(I,M),FSGGROT(I,M),&
!                                     &                   FLGVROT(I,M),FLGSROT(I,M),FLGGROT(I,M),&
!                                     &                   HFSCROT(I,M),HFSSROT(I,M),HFSGROT(I,M),&
!                                     &                   HEVCROT(I,M),HEVSROT(I,M),HEVGROT(I,M),&
!                                     &                   HMFCROT(I,M),HMFNROT(I,M),&
!                                     &                   (HMFGROT(I,M,J),J=1,3),&
!                                     &                   HTCCROT(I,M),HTCSROT(I,M),&
!                                     &                   (HTCROT(I,M,J),J=1,3),' TILE ',M
!                                 WRITE(69,6900) IHOUR,IMIN,IDAY,realyr,&
!                                     &                   PCFCROT(I,M),PCLCROT(I,M),PCPNROT(I,M),&
!                                     &                   PCPGROT(I,M),QFCFROT(I,M),QFCLROT(I,M),&
!                                     &                   QFNROT(I,M),QFGROT(I,M),(QFCROT(I,M,J),J=1,3),&
!                                     &                   ROFCROT(I,M),ROFNROT(I,M),
!                                     &                   ROFROT(I,M),WTRCROT(I,M),WTRSROT(I,M),&
!                                     &                   WTRGROT(I,M),' TILE ',M

            ! Write half-hourly CTEM results to file
            !
            ! Net photosynthetic rates (GPP) and leaf maintenance respiration for each pft. however, if ctem_on then physyn subroutine
            ! is using storage lai while actual lai is zero. if actual lai is zero then we make anveg and rmlveg zero as well because these
            ! are imaginary just like storage lai. note that anveg and rmlveg are not passed to ctem. rather ancsveg, ancgveg, rmlcsveg, and
            ! rmlcgveg are passed.
            !
            allocate(anveggrd(icc),rmlveggrd(icc),fcanctot(icc))
            if (ctem_on) then
                do m = 1,nmtest
                    do j = 1,icc
                        if(ailcgrow(i,m,j).le.0.0) then
                            anvegrow(i,m,j)=0.0
                            rmlvegrow(i,m,j)=0.0
                        else
                            anvegrow(i,m,j)=ancsvegrow(i,m,j)*FSNOROT(i,m) +&
                            &                          ancgvegrow(i,m,j)*(1. - FSNOROT(i,m))
                            rmlvegrow(i,m,j)=rmlcsvegrow(i,m,j)*FSNOROT(i,m) +&
                            &                         rmlcgvegrow(i,m,j)*(1. - FSNOROT(i,m))
                        endif
                    end do
                    if (dopertileoutput) then
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_hh_t',timeStamp,'gpp', [anvegrow(I,M,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'rml_hh_t',timeStamp,'rmLeaf', [rmlvegrow(I,M,:)])
                    end if
                    anveggrd = 0.0
                    rmlveggrd = 0.0
                    fcanctot = 0.0
                    do j = 1,icc
                        anveggrd(j)=anveggrd(j)+anvegrow(i,m,j)*FAREROT(i,m)
                        rmlveggrd(j)=rmlveggrd(j)+rmlvegrow(i,m,j)*FAREROT(i,m)
                        fcanctot(j) = fcanctot(j) + fcancmxrow(i,m,j)*FAREROT(i,m)
                    enddo
                end do ! m loop
                if (doperpftoutput) then
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_hh',timeStamp,'gpp', [anveggrd(:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rml_hh',timeStamp,'rmLeaf', [rmlveggrd(:)])
                end if
                ! Grid cell level outputs
                an_grd =0.
                rml_grd=0.
                totvegarea = sum(fcanctot)
                do j = 1,icc
                    an_grd  = an_grd + anveggrd(j)  * fcanctot(j) / totvegarea
                    rml_grd = rml_grd+ rmlveggrd(j) * fcanctot(j) / totvegarea
                enddo
                call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_hh_g',timeStamp,'gpp', [an_grd])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rml_hh_g',timeStamp,'rmLeaf', [rml_grd])
            end if !ctem_on
        end do !nltest loop

    end subroutine class_hh_w
    !<@}

    !==============================================================================================================

    !>\ingroup prepareOutputs_class_daily_aw
    !>@{
    !>Accumlates and writes the daily physics variables. These are kept in pointer structures as
    !! this subroutine is called each physics timestep and we increment the timestep values to produce a daily value.
    !! The pointer to the daily data structures (in class_statevars) keeps the data between calls.

    subroutine class_daily_aw(lonLocalIndex,latLocalIndex,iday,nltest,nmtest,sbc,ncount,nday,lastDOY,realyr,TFREZ)

        use class_statevars, only : class_rot,resetAccVars
        use ctem_params,     only : ignd
        use outputManager,   only : writeOutput1D,refyr

        implicit none

        ! arguments
        integer, intent(in) :: lonLocalIndex,latLocalIndex
        integer, intent(in) :: iday
        integer, intent(in) :: nltest
        integer, intent(in) :: nmtest
        real, intent(in) :: sbc
        integer, intent(in) :: ncount
        integer, intent(in) :: nday
        integer, intent(in) :: lastDOY
        integer, intent(in) :: realyr
        real, intent(in) :: TFREZ !CLASS common block items,

        ! local variables
        integer :: i,m,j,k
        real, dimension(1) :: timeStamp
        real :: FSSTAR, FLSTAR
        real, allocatable, dimension(:) :: ALIRACC !<Diagnosed total near-infrared albedo of land surface [ ]
        real, allocatable, dimension(:) :: ALVSACC !<Diagnosed total visible albedo of land surface [ ]
        real, allocatable, dimension(:) :: EVAPACC !<Diagnosed total surface water vapour flux over modelled area \f$[kg m^{-2} ]\f$
        real, allocatable, dimension(:) :: FLINACC !<Downwelling longwave radiation above surface \f$[W m^{-2} ]\f$
        real, allocatable, dimension(:) :: FLUTACC !<Upwelling longwave radiation from surface \f$[W m^{-2} ]\f$
        real, allocatable, dimension(:) :: FSINACC !<Downwelling shortwave radiation above surface \f$[W m^{-2} ]\f$
        real, allocatable, dimension(:) :: GROACC  !<Vegetation growth index [ ]
        real, allocatable, dimension(:) :: GTACC   !<Diagnosed effective surface black-body temperature [K]
        real, allocatable, dimension(:) :: HFSACC  !<Diagnosed total surface sensible heat flux over modelled area \f$[W m^{-2} ]\f$
        real, allocatable, dimension(:) :: HMFNACC !<Diagnosed energy associated with phase change of water in snow pack \f$[W m^{-2} ]\f$
        real, allocatable, dimension(:) :: OVRACC  !<Overland flow from top of soil column \f$[kg m^{-2} ]\f$
        real, allocatable, dimension(:) :: PREACC  !<Surface precipitation rate \f$[kg m^{-2} ]\f$
        real, allocatable, dimension(:) :: PRESACC !<Surface air pressure [Pa]
        real, allocatable, dimension(:) :: QAACC   !<Specific humidity at reference height \f$[kg kg^{-1} ]\f$
        real, allocatable, dimension(:) :: QEVPACC !<Diagnosed total surface latent heat flux over modelled area \f$[W m^{-2} ]\f$
        real, allocatable, dimension(:) :: RCANACC !<Intercepted liquid water stored on canopy \f$[kg m^{-2} ]\f$
        real, allocatable, dimension(:) :: RHOSACC !<Density of snow \f$[kg m^{-3} ]\f$
        real, allocatable, dimension(:) :: ROFACC  !<Total runoff from soil \f$[kg m^{-2} ]\f$
        real, allocatable, dimension(:) :: SCANACC !<Intercepted frozen water stored on canopy \f$[kg m^{-2} ]\f$
        real, allocatable, dimension(:) :: SNOACC  !<Mass of snow pack \f$[kg m^{-2} ]\f$
        real, allocatable, dimension(:) :: TAACC   !<Air temperature at reference height [K]
        real, allocatable, dimension(:) :: TCANACC !<Vegetation canopy temperature [K]
        real, allocatable, dimension(:) :: TSNOACC !<Snowpack temperature [K]
        real, allocatable, dimension(:) :: UVACC   !<Wind speed \f$[m s^{-1} ]\f$
        real, allocatable, dimension(:) :: WSNOACC !<Liquid water content of snow pack \f$[kg m^{-2} ]\f$
        real, allocatable, dimension(:) :: WTBLACC !<Depth of water table in soil [m]
        real, allocatable, dimension(:) :: ALTOTACC!<Broadband albedo [-]
        real, allocatable, dimension(:,:) :: TBARACC  !< Temperature of soil layers [K] (accumulated)
        real, allocatable, dimension(:,:) :: THLQACC  !< Volumetric frozen water content of soil layers \f$[m^3 m^{-3} ]\f$ (accumulated)
        real, allocatable, dimension(:,:) :: THICACC  !< Volumetric liquid water content of soil layers \f$[m^3 m^{-3} ]\f$ (accumulated)

        real, allocatable, dimension(:,:) :: UVACC_M
        real, allocatable, dimension(:,:) :: PRESACC_M
        real, allocatable, dimension(:,:) :: QAACC_M

        ! pointers
        integer, pointer, dimension(:) :: altotcntr_d   !< Used to count the number of time steps with the sun above the horizon
        real, pointer, dimension(:,:) :: FAREROT        !< Fractional coverage of mosaic tile on modelled area
        real, pointer, dimension(:,:) :: FSGVROT        !< Diagnosed net shortwave radiation on vegetation canopy \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: FSGGROT        !< Diagnosed net shortwave radiation at soil surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: FSGSROT        !< Diagnosed net shortwave radiation at snow surface \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: GTROT          !< Diagnosed effective surface black-body temperature [K]
        real, pointer, dimension(:,:) :: QEVPROT        !< Diagnosed total surface latent heat flux over modelled area \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: QFSROT         !< Diagnosed total surface water vapour flux over modelled area \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: HFSROT         !< Diagnosed total surface sensible heat flux over modelled area \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: HMFNROT        !< Diagnosed energy associated with phase change of water in snow pack \f$[W m^{-2} ]\f$
        real, pointer, dimension(:,:) :: ROFROT         !< Total runoff from soil \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:) :: ROFOROT        !< Overland flow from top of soil column \f$[kg m^{-2} s^{-1} ]\f$
        real, pointer, dimension(:,:,:) :: TBARROT      !< Temperature of soil layers [K]
        real, pointer, dimension(:,:,:) :: THICROT      !< Volumetric frozen water content of soil layers \f$[m^3 m^{-3} ]\f$
        real, pointer, dimension(:,:,:) :: THLQROT      !< Volumetric liquid water content of soil layers \f$[m^3 m^{-3} ]\f$
        real, pointer, dimension(:,:) :: ALIRROT        !< Diagnosed total near-infrared albedo of land surface [ ]
        real, pointer, dimension(:,:) :: ALVSROT        !< Diagnosed total visible albedo of land surface [ ]
        real, pointer, dimension(:,:) :: WSNOROT        !< Liquid water content of snow pack \f$[kg m^{-2} ]\f$
        real, pointer, dimension(:,:) :: SNOROT         !< Mass of snow pack \f$[kg m^{-2}]\f$
        real, pointer, dimension(:,:) :: RHOSROT        !< Density of snow \f$[kg m^{-3}]\f$
        real, pointer, dimension(:,:) :: TSNOROT        !< Snowpack temperature [K]
        real, pointer, dimension(:,:) :: TCANROT        !< Vegetation canopy temperature [K]
        real, pointer, dimension(:,:) :: RCANROT        !< Intercepted liquid water stored on canopy \f$[kg m^{-2} ]\f$
        real, pointer, dimension(:,:) :: SCANROT        !< Intercepted frozen water stored on canopy \f$[kg m^{-2} ]\f$
        real, pointer, dimension(:,:) :: GROROT         !< Vegetation growth index [ ]

        real, pointer, dimension(:) :: FSSROW           !< Shortwave radiation \f$[W m^{-2} ]\f$
        real, pointer, dimension(:) :: FDLROW           !< Downwelling longwave sky radiation \f$[W m^{-2} ]\f$
        real, dimension(:), pointer :: PREROW           !< Surface precipitation rate \f$[kg m^{-2}  s^{-1} ]\f$
        real, dimension(:), pointer :: FSVHROW          !< Visible radiation incident on horizontal surface \f$[W m^{-2} ]\f$
        real, dimension(:), pointer :: FSIHROW          !< Near infrared shortwave radiation incident on a horizontal surface \f$[W m^{-2} ]\f$
        real, dimension(:), pointer :: TAROW            !< Air temperature at reference height [K]

        real, pointer, dimension(:,:) :: ALTOTACC_M     !< Broadband albedo [-] (accumulated)
        real, pointer, dimension(:,:) :: PREACC_M       !< Surface precipitation rate \f$[kg m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: GTACC_M        !< Diagnosed effective surface black-body temperature [K] (accumulated)
        real, pointer, dimension(:,:) :: QEVPACC_M      !< Diagnosed total surface latent heat flux over modelled area \f$[W m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: EVAPACC_M      !< Diagnosed total surface water vapour flux over modelled area \f$[kg m^{-2} s^{-1} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: HFSACC_M       !< Diagnosed total surface sensible heat flux over modelled area \f$[W m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: HMFNACC_M      !< Diagnosed energy associated with phase change of water in snow pack \f$[W m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: ROFACC_M       !< Total runoff from soil \f$[kg m^{-2} s^{-1} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: OVRACC_M       !< Overland flow from top of soil column \f$[kg m^{-2} s^{-1} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: WTBLACC_M
        real, pointer, dimension(:,:,:) :: TBARACC_M    !< Temperature of soil layers [K] (accumulated)
        real, pointer, dimension(:,:,:) :: THLQACC_M    !< Volumetric frozen water content of soil layers \f$[m^3 m^{-3} ]\f$ (accumulated)
        real, pointer, dimension(:,:,:) :: THICACC_M    !< Volumetric liquid water content of soil layers \f$[m^3 m^{-3} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: ALVSACC_M      !< Diagnosed total visible albedo of land surface [ ] (accumulated)
        real, pointer, dimension(:,:) :: ALIRACC_M      !< Diagnosed total near-infrared albedo of land surface [ ] (accumulated)
        real, pointer, dimension(:,:) :: WSNOACC_M      !< Liquid water content of snow pack \f$[kg m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: TCANACC_M      !< Vegetation canopy temperature [K] (accumulated)
        real, pointer, dimension(:,:) :: SNOACC_M       !< Mass of snow pack \f$[kg m^{-2}]\f$ (accumulated)
        real, pointer, dimension(:,:) :: RHOSACC_M      !< Density of snow \f$[kg m^{-3}]\f$ (accumulated)
        real, pointer, dimension(:,:) :: TSNOACC_M      !< Snowpack temperature [K] (accumulated)
        real, pointer, dimension(:,:) :: RCANACC_M      !< Intercepted liquid water stored on canopy \f$[kg m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: SCANACC_M      !< Intercepted frozen water stored on canopy \f$[kg m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: GROACC_M       !< Vegetation growth index [ ] (accumulated)
        real, pointer, dimension(:,:) :: FSINACC_M      !< Shortwave radiation \f$[W m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: FLINACC_M      !< Downwelling longwave sky radiation \f$[W m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: FLUTACC_M      !< Upwelling longwave radiation from surface \f$[W m^{-2} ]\f$ (accumulated)
        real, pointer, dimension(:,:) :: TAACC_M        !< Air temperature at reference height [K] (accumulated)

        FSSROW  => class_rot%FSSROW
        PREROW  => class_rot%PREROW
        FSVHROW => class_rot%FSVHROW
        FSIHROW => class_rot%FSIHROW
        FDLROW  => class_rot%FDLROW
        TAROW   => class_rot%TAROW
        TBARROT => class_rot%TBARROT
        THICROT => class_rot%THICROT
        THLQROT => class_rot%THLQROT
        SNOROT  => class_rot%SNOROT
        HFSROT  => class_rot%HFSROT
        QEVPROT => class_rot%QEVPROT
        QFSROT  => class_rot%QFSROT
        GTROT   => class_rot%GTROT
        ALIRROT => class_rot%ALIRROT
        ALVSROT => class_rot%ALVSROT
        FSGGROT => class_rot%FSGGROT
        FSGSROT => class_rot%FSGSROT
        FSGVROT => class_rot%FSGVROT
        HMFNROT => class_rot%HMFNROT
        ROFROT  => class_rot%ROFROT
        GROROT  => class_rot%GROROT
        ROFOROT => class_rot%ROFOROT
        RHOSROT => class_rot%RHOSROT
        TSNOROT => class_rot%TSNOROT
        WSNOROT => class_rot%WSNOROT
        TCANROT => class_rot%TCANROT
        RCANROT => class_rot%RCANROT
        SCANROT => class_rot%SCANROT
        FAREROT => class_rot%FAREROT
        PREACC_M  => class_rot%PREACC_M
        GTACC_M   => class_rot%GTACC_M
        QEVPACC_M => class_rot%QEVPACC_M
        HFSACC_M  => class_rot%HFSACC_M
        HMFNACC_M => class_rot%HMFNACC_M
        ROFACC_M  => class_rot%ROFACC_M
        SNOACC_M  => class_rot%SNOACC_M
        OVRACC_M  => class_rot%OVRACC_M
        WTBLACC_M => class_rot%WTBLACC_M
        TBARACC_M => class_rot%TBARACC_M
        THLQACC_M => class_rot%THLQACC_M
        THICACC_M => class_rot%THICACC_M
        ALVSACC_M => class_rot%ALVSACC_M
        ALIRACC_M => class_rot%ALIRACC_M
        RHOSACC_M => class_rot%RHOSACC_M
        TSNOACC_M => class_rot%TSNOACC_M
        WSNOACC_M => class_rot%WSNOACC_M
        TCANACC_M => class_rot%TCANACC_M
        RCANACC_M => class_rot%RCANACC_M
        SCANACC_M => class_rot%SCANACC_M
        GROACC_M  => class_rot%GROACC_M
        FSINACC_M => class_rot%FSINACC_M
        FLINACC_M => class_rot%FLINACC_M
        TAACC_M   => class_rot%TAACC_M
!       UVACC_M   => class_rot%UVACC_M
!       PRESACC_M => class_rot%PRESACC_M
!       QAACC_M   => class_rot%QAACC_M
        ALTOTACC_M=> class_rot%ALTOTACC_M
        EVAPACC_M => class_rot%EVAPACC_M
        FLUTACC_M => class_rot%FLUTACC_M
        altotcntr_d => class_rot%altotcntr_d

        ! Accumulate output data for diurnally averaged fields. Both grid mean and mosaic mean
        DO 75 I=1,NLTEST
            DO 50 M=1,NMTEST
                if (FSSROW(I) .gt. 0.) then
                    ALTOTACC_M(I,M) = ALTOTACC_M(I,M) + (FSSROW(I)-(FSGVROT(I,M)&
                                       +FSGSROT(I,M)+FSGGROT(I,M)))/FSSROW(I)
                    if (i == 1) altotcntr_d(i)=altotcntr_d(i) + 1 !only count once per gridcell, not per tile
                end if

                PREACC_M(I,M)=PREACC_M(I,M)+PREROW(I) !*DELT UNITFIX
                GTACC_M(I,M)=GTACC_M(I,M)+GTROT(I,M)
                QEVPACC_M(I,M)=QEVPACC_M(I,M)+QEVPROT(I,M)
                EVAPACC_M(I,M)=EVAPACC_M(I,M)+QFSROT(I,M)   !*DELT UNITFIX
                HFSACC_M(I,M)=HFSACC_M(I,M)+HFSROT(I,M)
                HMFNACC_M(I,M)=HMFNACC_M(I,M)+HMFNROT(I,M)
                ROFACC_M(I,M)=ROFACC_M(I,M)+ROFROT(I,M)   ! *DELT  UNITFIX
                OVRACC_M(I,M)=OVRACC_M(I,M)+ROFOROT(I,M) ! *DELT  UNITFIX
                !WTBLACC_M(I,M)=WTBLACC_M(I,M)+wtableROT(I,M)  !FLAG fix!
                do J=1,IGND
                    TBARACC_M(I,M,J)= TBARACC_M(I,M,J)+TBARROT(I,M,J)
                    THLQACC_M(I,M,J)= THLQACC_M(I,M,J)+THLQROT(I,M,J)
                    THICACC_M(I,M,J)= THICACC_M(I,M,J)+THICROT(I,M,J)
                end do
                ALVSACC_M(I,M)= ALVSACC_M(I,M)+ALVSROT(I,M)*FSVHROW(I)
                ALIRACC_M(I,M)= ALIRACC_M(I,M)+ALIRROT(I,M)*FSIHROW(I)
                IF(SNOROT(I,M).GT.0.0) THEN
                    RHOSACC_M(I,M)=RHOSACC_M(I,M)+RHOSROT(I,M)
                    TSNOACC_M(I,M)=TSNOACC_M(I,M)+TSNOROT(I,M)
                    WSNOACC_M(I,M)=WSNOACC_M(I,M)+WSNOROT(I,M)
                ENDIF
                IF(TCANROT(I,M).GT.0.5) THEN
                    TCANACC_M(I,M)=TCANACC_M(I,M)+TCANROT(I,M)
                ENDIF
                SNOACC_M(I,M) = SNOACC_M(I,M)+SNOROT(I,M)
                RCANACC_M(I,M)= RCANACC_M(I,M)+RCANROT(I,M)
                SCANACC_M(I,M)= SCANACC_M(I,M)+SCANROT(I,M)
                GROACC_M(I,M) = GROACC_M(I,M)+GROROT(I,M)
                FSINACC_M(I,M)= FSINACC_M(I,M)+FSSROW(I)  !not per tile
                FLINACC_M(I,M)= FLINACC_M(I,M)+FDLROW(I)  !not per tile
                FLUTACC_M(I,M)= FLUTACC_M(I,M)+SBC*GTROT(I,M)**4
                TAACC_M(I,M)  = TAACC_M(I,M)+TAROW(I)  !not per tile
!               UVACC_M(I,M)  = UVACC_M(I,M)+UVROW(I)  !not per tile
!               PRESACC_M(I,M)= PRESACC_M(I,M)+PRESROW(I)
!               QAACC_M(I,M)  = QAACC_M(I,M)+QAROW(I)
50                 CONTINUE
75             CONTINUE
!

        IF(NCOUNT.EQ.NDAY) THEN

            allocate(ALIRACC(nltest),ALVSACC(nltest),EVAPACC(nltest),FLINACC(nltest), &
                FLUTACC(nltest),FSINACC(nltest),GROACC(nltest),GTACC(nltest),         &
                HFSACC(nltest),HMFNACC(nltest),OVRACC(nltest),PREACC(nltest),         &
                PRESACC(nltest),QAACC(nltest),QEVPACC(nltest),RCANACC(nltest),        &
                RHOSACC(nltest),ROFACC(nltest),SCANACC(nltest),SNOACC(nltest),        &
                TAACC(nltest),TCANACC(nltest),TSNOACC(nltest),UVACC(nltest),          &
                WSNOACC(nltest),WTBLACC(nltest),ALTOTACC(nltest),TBARACC(nltest,ignd),&
                THLQACC(nltest,ignd),THICACC(nltest,ignd))
                ! UVACC_M,PRESACC_M,QAACC_M

            ALIRACC(:)=0.0 ; ALVSACC(:)=0.0 ; EVAPACC(:)=0.0 ;   FLINACC(:)=0.0
            FLUTACC(:)=0.0 ; FSINACC(:)=0.0 ; GROACC(:)=0.0 ;    GTACC(:)=0.0
            HFSACC(:)=0.0 ;  HMFNACC(:)=0.0 ; OVRACC(:)=0.0 ;    PREACC(:)=0.0
            PRESACC(:)=0.0 ;   QAACC(:)=0.0 ; QEVPACC(:)=0.0 ;   RCANACC(:)=0.0
            RHOSACC(:)=0.0 ;  ROFACC(:)=0.0 ; SCANACC(:)=0.0 ;   SNOACC(:)=0.0
            TAACC(:)=0.0   ; TCANACC(:)=0.0 ; TSNOACC(:)=0.0 ;   UVACC(:)=0.0
            WSNOACC(:)=0.0 ; WTBLACC(:)=0.0 ; ALTOTACC(:)=0.0 ; THLQACC(:,:)=0.0
            THICACC(:,:)=0.0 ; TBARACC(:,:)=0.0


            DO I=1,NLTEST
                DO M=1,NMTEST
                    PREACC(I)  = PREACC(I)+PREACC_M(I,M)*FAREROT(I,M)
                    GTACC(I)   = GTACC(I)+GTACC_M(I,M)*FAREROT(I,M)
                    QEVPACC(I) = QEVPACC(I)+QEVPACC_M(I,M)*FAREROT(I,M)
                    EVAPACC(I) = EVAPACC(I)+EVAPACC_M(I,M)*FAREROT(I,M)
                    HFSACC(I)  = HFSACC(I)+HFSACC_M(I,M)*FAREROT(I,M)
                    HMFNACC(I) = HMFNACC(I)+HMFNACC_M(I,M)*FAREROT(I,M)
                    ROFACC(I)  = ROFACC(I)+ROFACC_M(I,M)*FAREROT(I,M)
                    OVRACC(I)  = OVRACC(I)+OVRACC_M(I,M)*FAREROT(I,M)
                    WTBLACC(I) = WTBLACC(I)+WTBLACC_M(I,M)*FAREROT(I,M)
                    ALTOTACC(I)= ALTOTACC(I) + ALTOTACC_M(I,M)*FAREROT(I,M)
                    DO J=1,IGND
                        TBARACC(I,J)= TBARACC(I,J)+TBARACC_M(I,M,J)*FAREROT(I,M)
                        THLQACC(I,J)= THLQACC(I,J)+THLQACC_M(I,M,J)*FAREROT(I,M)
                        THICACC(I,J)= THICACC(I,J)+THICACC_M(I,M,J)*FAREROT(I,M)
                    end do
                    ALVSACC(I)=ALVSACC(I)+ALVSACC_M(I,M)*FAREROT(I,M)
                    ALIRACC(I)=ALIRACC(I)+ALIRACC_M(I,M)*FAREROT(I,M)
                    RHOSACC(I)=RHOSACC(I)+RHOSACC_M(I,M)*FAREROT(I,M)
                    TSNOACC(I)=TSNOACC(I)+TSNOACC_M(I,M)*FAREROT(I,M)
                    WSNOACC(I)=WSNOACC(I)+WSNOACC_M(I,M)*FAREROT(I,M)
                    TCANACC(I)=TCANACC(I)+TCANACC_M(I,M)*FAREROT(I,M)
                    SNOACC(I)=SNOACC(I)+SNOACC_M(I,M)*FAREROT(I,M)
                    RCANACC(I)=RCANACC(I)+RCANACC_M(I,M)*FAREROT(I,M)
                    SCANACC(I)=SCANACC(I)+SCANACC_M(I,M)*FAREROT(I,M)
                    GROACC(I)=GROACC(I)+GROACC_M(I,M)*FAREROT(I,M)
                    FSINACC(I)=FSINACC(I)+FSINACC_M(I,M)*FAREROT(I,M)
                    FLINACC(I)=FLINACC(I)+FLINACC_M(I,M)*FAREROT(I,M)
                    FLUTACC(I)=FLUTACC(I)+FLUTACC_M(I,M)*FAREROT(I,M)
                    TAACC(I)=TAACC(I)+TAACC_M(I,M)*FAREROT(I,M)
                    !UVACC(I)=UVACC(I)+UVACC_M(I)*FAREROT(I,M)
                    !PRESACC(I)=PRESACC(I)+PRESROW(I)*FAREROT(I,M)
                    !QAACC(I)=QAACC(I)+QAROW(I)*FAREROT(I,M)
                end do
            end do

            ! Now write to file the grid average values

            ! Prepare the timestamp for this month. Take one day off since it referenced to 01-01 of the refyr.
            timeStamp = (realyr - refyr) * lastDOY + iday - 1 !FLAG this won't quite work with LEAP years since it doesn't know how many in past.

            do i = 1,nltest
                if (altotcntr_d(i) > 0) then
                    ALTOTACC(I)=ALTOTACC(I)/REAL(altotcntr_d(i))
                else
                    ALTOTACC(I)=0.
                end if
                FSSTAR=FSINACC(I)/real(nday)*(1.-ALTOTACC(I))
                call writeOutput1D(lonLocalIndex,latLocalIndex,'fsstar_d' ,timeStamp,'rss', [FSSTAR])

                FLSTAR=(FLINACC(I)-FLUTACC(I))/REAL(NDAY)
                call writeOutput1D(lonLocalIndex,latLocalIndex,'flstar_d' ,timeStamp,'rls', [FLSTAR])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'qh_d'     ,timeStamp,'hfss', [HFSACC(I)/REAL(NDAY)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'qe_d'     ,timeStamp,'hfls', [QEVPACC(I)/REAL(NDAY)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'snm_d'    ,timeStamp,'snm', [HMFNACC(I)/REAL(NDAY)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'tbaracc_d',timeStamp,'tsl', [(TBARACC(I,:)/REAL(NDAY))-TFREZ])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'thlqacc_d',timeStamp,'mrsll', [THLQACC(I,:)/REAL(NDAY)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'thicacc_d',timeStamp,'mrsfl', [THICACC(I,:)/REAL(NDAY)])

!                 !                 BEG=FSSTAR+FLSTAR-QH-QE

! Below are obviously not daily ones but I copy in as a reminder of what likely will be put out daily.
! after these writeOutput1D statements is the listed daily file variables. It would be good to do those again
!                 call writeOutput1D(lonLocalIndex,latLocalIndex,'gflx_hh',timeStamp,'gflx', [GFLXROW(I,:)])  !name
! call writeOutput1D(lonLocalIndex,latLocalIndex,'snoacc_mo' ,timeStamp,'snw', [HMFNACC(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'wsnoacc_mo',timeStamp,'wsnw', [WSNOACC_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'taacc_mo'  ,timeStamp,'tas', [TAACC_MO(I)-TFREZ])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'groundevap',timeStamp,'evspsblsoi', [GROUNDEVAP(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'canopyevap',timeStamp,'evspsblveg', [CANOPYEVAP(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'rofacc_mo' ,timeStamp,'mrro', [ROFACC_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'preacc_mo' ,timeStamp,'pr', [PREACC_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'evapacc_mo',timeStamp,'evspsbl', [EVAPACC_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'transpacc_mo',timeStamp,'tran', [TRANSPACC_MO(I)])
!
! call writeOutput1D(lonLocalIndex,latLocalIndex,'altotacc_mo',timeStamp,'albs', [ALTOTACC_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'actlyr_mo',timeStamp,'actlyr', [ACTLYR_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'actlyr_max_mo',timeStamp,'actlyrmax', [ACTLYR_MAX_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'actlyr_min_mo',timeStamp,'actlyrmin', [ACTLYR_MIN_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'ftable_mo',timeStamp,'ftable', [FTABLE_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'ftable_max_mo',timeStamp,'ftablemax', [FTABLE_MAX_MO(I)])
! call writeOutput1D(lonLocalIndex,latLocalIndex,'ftable_min_mo',timeStamp,'ftablemin', [FTABLE_MIN_MO(I)])
!
! !                             &                       BEG,GTOUT,SNOACC(I),RHOSACC(I),&
! !                             &                       WSNOACC(I),ALTOTACC(I),ROFACC(I),CUMSNO
! !                             WRITE(62,6200) IDAY,realyr,(TBARACC(I,J)-TFREZ,&
! !                                 &                       THLQACC(I,J),THICACC(I,J),J=1,3),&
! !                                 &                       TCN,RCANACC(I),SCANACC(I),TSN,ZSN,&
! !                                 &                       ACTLYR_G(I),FTABLE_g(I)
! !                         WRITE(63,6300) IDAY,realyr,FSINACC(I),FLINACC(I),&
! !                             &                       TAACC(I)-TFREZ,UVACC(I),PRESACC(I),&
! !                             &                       QAACC(I),PREACC(I),EVAPACC(I)
! !                                 &                    BEG,GTOUT,SNOACC_M(I,M),RHOSACC_M(I,M),&
! !                                 &                    WSNOACC_M(I,M),ALTOTACC_M(I,M),ROFACC_M(I,M),&
! !                                 &                    CUMSNO,' TILE ',M
! !                                     &                  TCN,RCANACC_M(I,M),SCANACC_M(I,M),TSN,ZSN,&
! !                                     &                  ' TILE ',M
! !                             ENDIF
! !                             WRITE(631,6300) IDAY,realyr,FSINACC_M(I,M),FLINACC_M(I,M),&
! !                                 &                  TAACC_M(I,M)-TFREZ,UVACC_M(I,M),PRESACC_M(I,M),&
! !                                 &                  QAACC_M(I,M),PREACC_M(I,M),EVAPACC_M(I,M),&
! !                                 &                  ' TILE ',M
!
! !
            end do
! !             DO 800 I=1,NLTEST
! !                 PREACC(I)=PREACC(I)
! !                 GTACC(I)=GTACC(I)/REAL(NDAY)
! !                 EVAPACC(I)=EVAPACC(I)
! !                 HMFNACC(I)=HMFNACC(I)/REAL(NDAY)
! !                 ROFACC(I)=ROFACC(I)
! !                 OVRACC(I)=OVRACC(I)
! !                 WTBLACC(I)=WTBLACC(I)/REAL(NDAY)
! !                 DO 725 J=1,IGND
! !                     TBARACC(I,J)=TBARACC(I,J)/REAL(NDAY)
! !                     THLQACC(I,J)=THLQACC(I,J)/REAL(NDAY)
! !                     THICACC(I,J)=THICACC(I,J)/REAL(NDAY)
! !                     THALACC(I,J)=THALACC(I,J)/REAL(NDAY)
! ! 725                     CONTINUE
! !                 IF(FSINACC(I).GT.0.0) THEN
! !                     ALVSACC(I)=ALVSACC(I)/(FSINACC(I)*0.5)
! !                     ALIRACC(I)=ALIRACC(I)/(FSINACC(I)*0.5)
! !                 ELSE
! !                     ALVSACC(I)=0.0
! !                     ALIRACC(I)=0.0
! !                 ENDIF
! !                 IF(SNOARE(I).GT.0.0) THEN
! !                     RHOSACC(I)=RHOSACC(I)/SNOARE(I)
! !                     TSNOACC(I)=TSNOACC(I)/SNOARE(I)
! !                     WSNOACC(I)=WSNOACC(I)/SNOARE(I)
! !                 ENDIF
! !                 IF(CANARE(I).GT.0.0) THEN
! !                     TCANACC(I)=TCANACC(I)/CANARE(I)
! !                 ENDIF
! !                 SNOACC(I)=SNOACC(I)/REAL(NDAY)
! !                 RCANACC(I)=RCANACC(I)/REAL(NDAY)
! !                 SCANACC(I)=SCANACC(I)/REAL(NDAY)
! !                 GROACC(I)=GROACC(I)/REAL(NDAY)
! !                 FSINACC(I)=FSINACC(I)/REAL(NDAY)
! !                 FLINACC(I)=FLINACC(I)/REAL(NDAY)
! !                 FLUTACC(I)=FLUTACC(I)/REAL(NDAY)
! !                 TAACC(I)=TAACC(I)/REAL(NDAY)
! !                 UVACC(I)=UVACC(I)/REAL(NDAY)
! !                 PRESACC(I)=PRESACC(I)/REAL(NDAY)
! !                 QAACC(I)=QAACC(I)/REAL(NDAY)
! !                 IF(RHOSACC(I).GT.0.0) THEN
! !                     ZSN=SNOACC(I)/RHOSACC(I)
! !                 ELSE
! !                     ZSN=0.0
! !                 ENDIF
! !                 IF(TCANACC(I).GT.0.01) THEN
! !                     TCN=TCANACC(I)-TFREZ
! !                 ELSE
! !                     TCN=0.0
! !                 ENDIF
! !                 IF(TSNOACC(I).GT.0.01) THEN
! !                     TSN=TSNOACC(I)-TFREZ
! !                 ELSE
! !                     TSN=0.0
! !                 ENDIF
! !                 GTOUT=GTACC(I)-TFREZ
! !!
! !
! !                     endif
! !                 ENDIF
! !
! !             DO 808 I=1,NLTEST
! !                 DO 809 M=1,NMTEST
! !                     PREACC_M(I,M)=PREACC_M(I,M)     !became [kg m-2 day-1] instead of [kg m-2 s-1]
! !                     GTACC_M(I,M)=GTACC_M(I,M)/REAL(NDAY)
! !                     QEVPACC_M(I,M)=QEVPACC_M(I,M)/REAL(NDAY)
! !                     EVAPACC_M(I,M)=EVAPACC_M(I,M)   !became [kg m-2 day-1] instead of [kg m-2 s-1]
! !                     HFSACC_M(I,M)=HFSACC_M(I,M)/REAL(NDAY)
! !                     HMFNACC_M(I,M)=HMFNACC_M(I,M)/REAL(NDAY)
! !                     ROFACC_M(I,M)=ROFACC_M(I,M)   !became [kg m-2 day-1] instead of [kg m-2 s-1
! !                     OVRACC_M(I,M)=OVRACC_M(I,M)   !became [kg m-2 day-1] instead of [kg m-2 s-1]
! !                     WTBLACC_M(I,M)=WTBLACC_M(I,M)/REAL(NDAY)
! !                     DO 726 J=1,IGND
! !                         TBARACC_M(I,M,J)=TBARACC_M(I,M,J)/REAL(NDAY)
! !                         THLQACC_M(I,M,J)=THLQACC_M(I,M,J)/REAL(NDAY)
! !                         THICACC_M(I,M,J)=THICACC_M(I,M,J)/REAL(NDAY)
! !                         THALACC_M(I,M,J)=THALACC_M(I,M,J)/REAL(NDAY)
! ! 726                         CONTINUE
! !
! !                     IF(FSINACC_M(I,M).GT.0.0) THEN
! !                         ALVSACC_M(I,M)=ALVSACC_M(I,M)/(FSINACC_M(I,M)*0.5)
! !                         ALIRACC_M(I,M)=ALIRACC_M(I,M)/(FSINACC_M(I,M)*0.5)
! !                     ELSE
! !                         ALVSACC_M(I,M)=0.0
! !                         ALIRACC_M(I,M)=0.0
! !                     ENDIF
! !
! !                     SNOACC_M(I,M)=SNOACC_M(I,M)/REAL(NDAY)
! !                     if (SNOARE_M(I,M) .GT. 0.) THEN
! !                         RHOSACC_M(I,M)=RHOSACC_M(I,M)/SNOARE_M(I,M)
! !                         TSNOACC_M(I,M)=TSNOACC_M(I,M)/SNOARE_M(I,M)
! !                         WSNOACC_M(I,M)=WSNOACC_M(I,M)/SNOARE_M(I,M)
! !                     END IF
! !                     TCANACC_M(I,M)=TCANACC_M(I,M)/REAL(NDAY)
! !                     RCANACC_M(I,M)=RCANACC_M(I,M)/REAL(NDAY)
! !                     SCANACC_M(I,M)=SCANACC_M(I,M)/REAL(NDAY)
! !                     GROACC_M(I,M)=GROACC_M(I,M)/REAL(NDAY)
! !                     FSINACC_M(I,M)=FSINACC_M(I,M)/REAL(NDAY)
! !                     FLINACC_M(I,M)=FLINACC_M(I,M)/REAL(NDAY)
! !                     FLUTACC_M(I,M)=FLUTACC_M(I,M)/REAL(NDAY)
! !                     TAACC_M(I,M)=TAACC_M(I,M)/REAL(NDAY)
! !                     UVACC_M(I,M)=UVACC_M(I,M)/REAL(NDAY)
! !                     PRESACC_M(I,M)=PRESACC_M(I,M)/REAL(NDAY)
! !                     QAACC_M(I,M)=QAACC_M(I,M)/REAL(NDAY)
! !                     if (altotcntr_d(i) > 0) then ! altotcntr_d(i) could be 0
! !                         ALTOTACC_M(I,M)=ALTOTACC_M(I,M)/REAL(altotcntr_d(i))
! !                     else
! !                         ALTOTACC_M(I,M)=0.
! !                     endif
! !                     FSSTAR=FSINACC_M(I,M)*(1.-ALTOTACC_M(I,M))
! !                     FLSTAR=FLINACC_M(I,M)-FLUTACC_M(I,M)
! !                     QH=HFSACC_M(I,M)
! !                     QE=QEVPACC_M(I,M)
! !                     QEVPACC_M_SAVE(I,M)=QEVPACC_M(I,M)   !FLAG! What is the point of this? JM Apr 12015
! !                     BEG=FSSTAR+FLSTAR-QH-QE
! !                     SNOMLT=HMFNACC_M(I,M)
! !
! !                     IF(RHOSACC_M(I,M).GT.0.0) THEN
! !                         ZSN=SNOACC_M(I,M)/RHOSACC_M(I,M)
! !                     ELSE
! !                         ZSN=0.0
! !                     ENDIF
! !
! !                     IF(TCANACC_M(I,M).GT.0.01) THEN
! !                         TCN=TCANACC_M(I,M)-TFREZ
! !                     ELSE
! !                         TCN=0.0
! !                     ENDIF
! !
! !                     IF(TSNOACC_M(I,M).GT.0.01) THEN
! !                         TSN=TSNOACC_M(I,M)-TFREZ
! !                     ELSE
! !                         TSN=0.0
! !                     ENDIF
! !
! !                     GTOUT=GTACC_M(I,M)-TFREZ
! !
! !                             !         WRITE TO OUTPUT FILES
! !                             !
! !                         endif
! !
! ! 809                     CONTINUE
! ! 808                 CONTINUE

            deallocate(ALIRACC,ALVSACC,EVAPACC,FLINACC,FLUTACC,FSINACC,GROACC,GTACC, &
                       HFSACC,HMFNACC,OVRACC,PREACC,PRESACC,QAACC,QEVPACC,RCANACC, &
                       RHOSACC,ROFACC,SCANACC,SNOACC,TAACC,TCANACC,TSNOACC,UVACC, &
                       WSNOACC,WTBLACC,ALTOTACC)
                ! UVACC_M,PRESACC_M,QAACC_M

            ! RESET ACCUMULATOR ARRAYS (*_M).
            call resetAccVars(nltest,nmtest)

        ENDIF ! IF(NCOUNT.EQ.NDAY)

     end subroutine class_daily_aw
    !>@}

    !==============================================================================================================

    !>\ingroup prepareOutputs_class_monthly_aw
    !>@{
    !>Accumulate and write out the monthly physics outputs. These are kept in pointer structures as
    !! this subroutine is called each physics timestep and we increment the timestep values to produce a monthly value.
    !! The pointer to the monthly data structures (in class_statevars) keeps the data between calls.

    subroutine class_monthly_aw(lonLocalIndex,latLocalIndex,IDAY,realyr,NCOUNT,NDAY,SBC,nltest,nmtest,TFREZ,&
                                lastDOY)

        use class_statevars, only : class_out,resetclassmon,class_rot
        use ctem_params,     only : nmon, monthend, nmos, ignd
        use outputManager,   only : writeOutput1D,refyr

        implicit none

        ! arguments
        integer, intent(in) :: lonLocalIndex,latLocalIndex
        integer, intent(in) :: IDAY
        integer, intent(in) :: realyr
        integer, intent(in) :: NCOUNT
        integer, intent(in) :: NDAY
        integer, intent(in) :: lastDOY
        integer, intent(in) :: nltest
        integer, intent(in) :: nmtest
        real, intent(in) :: SBC  !CLASS common block items,
        real, intent(in) :: TFREZ !CLASS common block items,

        ! pointers
        real, dimension(:,:,:), pointer :: TBARROT
        real, dimension(:,:,:), pointer :: THLQROT
        real, dimension(:,:,:), pointer :: THICROT
        real, dimension(:,:,:), pointer :: QFCROT
        real, dimension(:), pointer :: FSSROW
        real, dimension(:), pointer :: FDLROW
        real, dimension(:), pointer :: FSVHROW
        real, dimension(:), pointer :: FSIHROW
        real, dimension(:), pointer :: TAROW
        real, dimension(:), pointer :: PREROW
        real, dimension(:,:), pointer :: ALVSROT
        real, dimension(:,:), pointer :: FAREROT
        real, dimension(:,:), pointer :: ALIRROT
        real, dimension(:,:), pointer :: GTROT
        real, dimension(:,:), pointer :: HFSROT
        real, dimension(:,:), pointer :: QEVPROT
        real, dimension(:,:), pointer :: SNOROT
        real, dimension(:,:), pointer :: WSNOROT
        real, dimension(:,:), pointer :: ROFROT
        real, dimension(:,:), pointer :: QFSROT
        real, dimension(:,:), pointer :: QFGROT
        real, dimension(:,:), pointer :: QFNROT
        real, dimension(:,:), pointer :: QFCLROT
        real, dimension(:,:), pointer :: QFCFROT
        real, dimension(:,:), pointer :: FSGVROT           !< Diagnosed net shortwave radiation on vegetation canopy
        real, dimension(:,:), pointer :: FSGSROT           !< Diagnosed net shortwave radiation on ground snow surface
        real, dimension(:,:), pointer :: FSGGROT           !< Diagnosed net shortwave radiation on ground surface
        real, pointer, dimension(:,:)  :: ftable      !<Depth to frozen water table (m)
        real, pointer, dimension(:,:)  :: actlyr      !<Active layer depth (m)
        real, pointer, dimension(:,:,:) :: dlzwrot    !<Permeable thickness of soil layer [m]
        real, pointer, dimension(:) :: ALVSACC_MO
        real, pointer, dimension(:) :: ALIRACC_MO
        real, pointer, dimension(:) :: FLUTACC_MO
        real, pointer, dimension(:) :: FSINACC_MO     !<Surface Downwelling Shortwave Radiative flux in air [$W m^{-2}$]
        real, pointer, dimension(:) :: FLINACC_MO
        real, pointer, dimension(:) :: HFSACC_MO
        real, pointer, dimension(:) :: QEVPACC_MO
        real, pointer, dimension(:) :: SNOACC_MO
        real, pointer, dimension(:) :: WSNOACC_MO
        real, pointer, dimension(:) :: ROFACC_MO
        real, pointer, dimension(:) :: PREACC_MO
        real, pointer, dimension(:) :: EVAPACC_MO
        real, pointer, dimension(:) :: TRANSPACC_MO
        real, pointer, dimension(:) :: TAACC_MO
        real, pointer, dimension(:) :: ACTLYR_MO
        real, pointer, dimension(:) :: FTABLE_MO
        real, pointer, dimension(:) :: ACTLYR_MIN_MO
        real, pointer, dimension(:) :: FTABLE_MIN_MO
        real, pointer, dimension(:) :: ACTLYR_MAX_MO
        real, pointer, dimension(:) :: FTABLE_MAX_MO
        real, pointer, dimension(:) :: ALTOTACC_MO
        real, pointer, dimension(:) :: GROUNDEVAP
        real, pointer, dimension(:) :: CANOPYEVAP
        real, pointer, dimension(:,:) :: TBARACC_MO
        real, pointer, dimension(:,:) :: THLQACC_MO
        real, pointer, dimension(:,:) :: THICACC_MO
        real, pointer, dimension(:) :: MRSO_MO
        real, pointer, dimension(:,:) :: MRSOL_MO
        integer, pointer, dimension(:) :: altotcntr_m

        ! local

        real :: ALTOT_MO
        integer :: NT
        integer :: NDMONTH
        integer :: i,m,j
        integer :: IMONTH
        real :: tovere
        real :: ACTLYR_tmp
        real :: FTABLE_tmp
        real :: FSSTAR_MO
        real :: FLSTAR_MO
        real :: QH_MO
        real :: QE_MO
        real, dimension(1) :: timeStamp

        ! point pointers
        TBARROT         => class_rot%TBARROT
        THLQROT         => class_rot%THLQROT
        THICROT         => class_rot%THICROT
        QFCROT          => class_rot%QFCROT
        ALVSROT         => class_rot%ALVSROT
        FAREROT         => class_rot%FAREROT
        ALIRROT         => class_rot%ALIRROT
        GTROT           => class_rot%GTROT
        HFSROT          => class_rot%HFSROT
        QEVPROT         => class_rot%QEVPROT
        SNOROT          => class_rot%SNOROT
        WSNOROT         => class_rot%WSNOROT
        ROFROT          => class_rot%ROFROT
        QFSROT          => class_rot%QFSROT
        QFGROT          => class_rot%QFGROT
        QFNROT          => class_rot%QFNROT
        QFCLROT         => class_rot%QFCLROT
        QFCFROT         => class_rot%QFCFROT
        FSGVROT         => class_rot%FSGVROT
        FSGSROT         => class_rot%FSGSROT
        FSGGROT         => class_rot%FSGGROT
        FSSROW          => class_rot%FSSROW
        FDLROW          => class_rot%FDLROW
        FSVHROW         => class_rot%FSVHROW
        FSIHROW         => class_rot%FSIHROW
        TAROW           => class_rot%TAROW
        PREROW          => class_rot%PREROW
        ftable          => class_rot%ftable
        actlyr          => class_rot%actlyr
        dlzwrot         => class_rot%dlzwrot
        ALVSACC_MO        => class_out%ALVSACC_MO
        ALIRACC_MO        => class_out%ALIRACC_MO
        FLUTACC_MO        => class_out%FLUTACC_MO
        FSINACC_MO        => class_out%FSINACC_MO
        FLINACC_MO        => class_out%FLINACC_MO
        HFSACC_MO         => class_out%HFSACC_MO
        QEVPACC_MO        => class_out%QEVPACC_MO
        SNOACC_MO         => class_out%SNOACC_MO
        WSNOACC_MO        => class_out%WSNOACC_MO
        ROFACC_MO         => class_out%ROFACC_MO
        PREACC_MO         => class_out%PREACC_MO
        EVAPACC_MO        => class_out%EVAPACC_MO
        TRANSPACC_MO      => class_out%TRANSPACC_MO
        TAACC_MO          => class_out%TAACC_MO
        TBARACC_MO        => class_out%TBARACC_MO
        THLQACC_MO        => class_out%THLQACC_MO
        THICACC_MO        => class_out%THICACC_MO
        ACTLYR_MO         => class_out%ACTLYR_MO
        FTABLE_MO         => class_out%FTABLE_MO
        ACTLYR_MIN_MO     => class_out%ACTLYR_MIN_MO
        FTABLE_MIN_MO     => class_out%FTABLE_MIN_MO
        ACTLYR_MAX_MO     => class_out%ACTLYR_MAX_MO
        FTABLE_MAX_MO     => class_out%FTABLE_MAX_MO
        GROUNDEVAP        => class_out%GROUNDEVAP
        CANOPYEVAP        => class_out%CANOPYEVAP
        ALTOTACC_MO       => class_out%ALTOTACC_MO
        altotcntr_m       => class_out%altotcntr_m
        MRSO_MO           => class_out%MRSO_MO
        MRSOL_MO          => class_out%MRSOL_MO

        ! ------------

        !> Accumulate output data for monthly averaged fields for class grid-mean.
        !> for both parallel mode and stand alone mode

        FSSTAR_MO   =0.0
        FLSTAR_MO   =0.0
        QH_MO       =0.0
        QE_MO       =0.0
        ACTLYR_tmp  =0.0
        FTABLE_tmp  =0.0

        i = 1 ! offline nlat is always 1 so this array position is always 1.
        DO 821 M=1,NMTEST

            ! These are presently not being outputted but the code is kept in place if the need arises.
            !     ALVSACC_MO(I)=ALVSACC_MO(I)+ALVSROT(I,M)*FAREROT(I,M)*FSVHROW(I)
            !     ALIRACC_MO(I)=ALIRACC_MO(I)+ALIRROT(I,M)*FAREROT(I,M)*FSIHROW(I)
            FLUTACC_MO(I)= FLUTACC_MO(I) + SBC*GTROT(I,M)**4*FAREROT(I,M)
            FSINACC_MO(I)= FSINACC_MO(I) + FSSROW(I)*FAREROT(I,M)
            FLINACC_MO(I)= FLINACC_MO(I) + FDLROW(I)*FAREROT(I,M)
            HFSACC_MO(I) = HFSACC_MO(I)  + HFSROT(I,M)*FAREROT(I,M)
            QEVPACC_MO(I)= QEVPACC_MO(I) + QEVPROT(I,M)*FAREROT(I,M)
            SNOACC_MO(I) = SNOACC_MO(I)  + SNOROT(I,M)*FAREROT(I,M)
            TAACC_MO(I)  = TAACC_MO(I)   + TAROW(I)*FAREROT(I,M)
            ACTLYR_MO(I) = ACTLYR_MO(I)  + ACTLYR(I,M)*FAREROT(I,M)
            FTABLE_MO(I) = FTABLE_MO(I)  + FTABLE(I,M)*FAREROT(I,M)
            ACTLYR_tmp   = ACTLYR_tmp + ACTLYR(I,M)*FAREROT(I,M)
            FTABLE_tmp   = FTABLE_tmp + FTABLE(I,M)*FAREROT(I,M)
            GROUNDEVAP(I)=GROUNDEVAP(I)+(QFGROT(I,M)+QFNROT(I,M))*FAREROT(I,M) !*DELT UNITFIX !ground evap includes both evap and sublimation from snow
            CANOPYEVAP(I)=CANOPYEVAP(I)+(QFCLROT(I,M)+QFCFROT(I,M))*FAREROT(I,M) ! *DELT UNITFIX !canopy evap includes both evap and sublimation

            IF(SNOROT(I,M).GT.0.0) THEN
                WSNOACC_MO(I)=WSNOACC_MO(I)+WSNOROT(I,M)*FAREROT(I,M)
            ENDIF

            ROFACC_MO(I) =ROFACC_MO(I)+ROFROT(I,M)*FAREROT(I,M)!*DELT UNITFIX
            PREACC_MO(I) =PREACC_MO(I)+PREROW(I)*FAREROT(I,M)!*DELT UNITFIX
            EVAPACC_MO(I)=EVAPACC_MO(I)+QFSROT(I,M)*FAREROT(I,M)!*DELT UNITFIX

            IF(FSSROW(I).GT.0.0) THEN
                ALTOTACC_MO(I)=ALTOTACC_MO(I) + ( (FSSROW(I)-(FSGVROT(I,M)+FSGSROT(I,M)+FSGGROT(I,M))) &
                /FSSROW(I) )*FAREROT(I,M)
                altotcntr_m(i) = altotcntr_m(i) + 1
            ENDIF

            DO 823 J=1,IGND
                TBARACC_MO(I,J)=TBARACC_MO(I,J)+TBARROT(I,M,J)*FAREROT(I,M)
                ! Convert from m3/m3 to kg/m2
                THLQACC_MO(I,J)=THLQACC_MO(I,J)+THLQROT(I,M,J)*FAREROT(I,M)* 1000. * DLZWROT(I,M,J)
                THICACC_MO(I,J)=THICACC_MO(I,J)+THICROT(I,M,J)*FAREROT(I,M)* 1000. * DLZWROT(I,M,J)
                ! Find the total soil moisture content
                ! Add up each soil layers moisture and convert from m3/m3 to kg/m2
                MRSO_MO(I) = MRSO_MO(I) + (THLQROT(I,M,J)*FAREROT(I,M) + THICROT(I,M,J)*FAREROT(I,M)) * 1000. * DLZWROT(I,M,J)
                MRSOL_MO(I,J) = MRSOL_MO(I,J) + (THLQROT(I,M,J)*FAREROT(I,M) + THICROT(I,M,J)*FAREROT(I,M)) * 1000. * DLZWROT(I,M,J)
                TRANSPACC_MO(I)=TRANSPACC_MO(I)+QFCROT(I,M,J)*FAREROT(I,M)!*DELT UNITFIX
823          CONTINUE

821     CONTINUE

        ! Check if the active layer has become more shallow or deepened.
        ACTLYR_MAX_MO(I) = max(ACTLYR_MAX_MO(I), ACTLYR_tmp)
        ACTLYR_MIN_MO(I) = min(ACTLYR_MIN_MO(I), ACTLYR_tmp)
        FTABLE_MAX_MO(I) = max(FTABLE_MAX_MO(I), FTABLE_tmp)
        FTABLE_MIN_MO(I) = min(FTABLE_MIN_MO(I), FTABLE_tmp)

        DO NT=1,NMON
            IF(IDAY.EQ.monthend(NT+1).AND.NCOUNT.EQ.NDAY)THEN

                IMONTH=NT
                NDMONTH=(monthend(NT+1)-monthend(NT))*NDAY

                    ! These are presently not being outputted but the code is kept in place if the need arises.
                !             IF(FSINACC_MO(I).GT.0.0) THEN
                !                 ALVSACC_MO(I)=ALVSACC_MO(I)/(FSINACC_MO(I)*0.5)
                !                 ALIRACC_MO(I)=ALIRACC_MO(I)/(FSINACC_MO(I)*0.5)
                !             ELSE
                !                 ALVSACC_MO(I)=0.0
                !                 ALIRACC_MO(I)=0.0
                !             ENDIF

                ! Albedo is only counted when sun is above horizon so it uses its own counter.\

                if (altotcntr_m(i) > 0) then
                    ALTOTACC_MO(I) = ALTOTACC_MO(I)/REAL(altotcntr_m(i))
                else
                    ALTOTACC_MO(I) = 0.
                end if

                FLUTACC_MO(I)=FLUTACC_MO(I)/REAL(NDMONTH)
                FSINACC_MO(I)=FSINACC_MO(I)/REAL(NDMONTH)
                FLINACC_MO(I)=FLINACC_MO(I)/REAL(NDMONTH)
                HFSACC_MO(I) =HFSACC_MO(I)/REAL(NDMONTH)
                QEVPACC_MO(I)=QEVPACC_MO(I)/REAL(NDMONTH)
                SNOACC_MO(I) =SNOACC_MO(I)/REAL(NDMONTH)
                WSNOACC_MO(I)=WSNOACC_MO(I)/REAL(NDMONTH)
                TAACC_MO(I)=TAACC_MO(I)/REAL(NDMONTH)
                ACTLYR_MO(I) = ACTLYR_MO(I)/REAL(NDMONTH)
                FTABLE_MO(I) = FTABLE_MO(I)/REAL(NDMONTH)
                MRSO_MO(I) = MRSO_MO(I)/REAL(NDMONTH)
                ROFACC_MO(I) = ROFACC_MO(I) /REAL(NDMONTH)
                PREACC_MO(I) = PREACC_MO(I) /REAL(NDMONTH)
                EVAPACC_MO(I)= EVAPACC_MO(I)/REAL(NDMONTH)
                TRANSPACC_MO(I) = TRANSPACC_MO(I)/REAL(NDMONTH)
                GROUNDEVAP(I) = GROUNDEVAP(I) /REAL(NDMONTH)
                CANOPYEVAP(I) = CANOPYEVAP(I) /REAL(NDMONTH)

                DO J=1,IGND
                    TBARACC_MO(I,J)=TBARACC_MO(I,J)/REAL(NDMONTH)
                    THLQACC_MO(I,J)=THLQACC_MO(I,J)/REAL(NDMONTH)
                    THICACC_MO(I,J)=THICACC_MO(I,J)/REAL(NDMONTH)
                    MRSOL_MO(I,J) = MRSOL_MO(I,J)/REAL(NDMONTH)
                ENDDO

                FSSTAR_MO=FSINACC_MO(I)*(1.-ALTOTACC_MO(I))
                FLSTAR_MO=FLINACC_MO(I)-FLUTACC_MO(I)
                QH_MO=HFSACC_MO(I)
                QE_MO=QEVPACC_MO(I)

                if (EVAPACC_MO(I) > 0.) then
                    tovere = TRANSPACC_MO(I)/EVAPACC_MO(I)
                else
                    tovere = 0.
                end if


                ! Prepare the timestamp for this month. Take one day off so it is the last day of the month
                ! rather than the first day of the next month.
                timeStamp = (realyr - refyr) * lastDOY + monthend(imonth+1) - 1

                call writeOutput1D(lonLocalIndex,latLocalIndex,'fsinacc_mo' ,timeStamp,'rsds', [FSINACC_MO(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'fsstar_mo' ,timeStamp,'rss', [FSSTAR_MO])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'flstar_mo' ,timeStamp,'rls', [FLSTAR_MO])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'qh_mo'     ,timeStamp,'hfss', [QH_MO])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'qe_mo'     ,timeStamp,'hfls', [QE_MO])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'snoacc_mo' ,timeStamp,'snw', [SNOACC_MO(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'wsnoacc_mo',timeStamp,'wsnw', [WSNOACC_MO(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'taacc_mo'  ,timeStamp,'tas', [TAACC_MO(I)-TFREZ])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'groundevap',timeStamp,'evspsblsoi', [GROUNDEVAP(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'canopyevap',timeStamp,'evspsblveg', [CANOPYEVAP(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rofacc_mo' ,timeStamp,'mrro', [ROFACC_MO(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'preacc_mo' ,timeStamp,'pr', [PREACC_MO(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'evapacc_mo',timeStamp,'evspsbl', [EVAPACC_MO(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'transpacc_mo',timeStamp,'tran', [TRANSPACC_MO(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'altotacc_mo',timeStamp,'albs', [ALTOTACC_MO(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'tbaracc_mo',timeStamp,'tsl', [TBARACC_MO(I,:)-TFREZ])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'thlqacc_mo',timeStamp,'mrsll', [THLQACC_MO(I,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'thicacc_mo',timeStamp,'mrsfl', [THICACC_MO(I,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'mrso_mo',timeStamp,'mrso', [MRSO_MO(I)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'mrsol_mo',timeStamp,'mrsol', [MRSOL_MO(I,:)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'actlyr_mo',timeStamp,'actlyr', [ACTLYR_MO(I)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'actlyr_max_mo',timeStamp,'actlyrmax', [ACTLYR_MAX_MO(I)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'actlyr_min_mo',timeStamp,'actlyrmin', [ACTLYR_MIN_MO(I)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'ftable_mo',timeStamp,'ftable', [FTABLE_MO(I)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'ftable_max_mo',timeStamp,'ftablemax', [FTABLE_MAX_MO(I)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'ftable_min_mo',timeStamp,'ftablemin', [FTABLE_MIN_MO(I)])
                !tovere

                call resetclassmon(nltest)

            END IF ! IF(IDAY.EQ.monthend(NT+1).AND.NCOUNT.EQ.NDAY)
        END DO ! NMON

    end subroutine class_monthly_aw
    !>@}

    !==============================================================================================================

    !>\ingroup prepareOutputs_class_annual_aw
    !>@{
    !>Accumulate and write out the annual physics outputs. These are kept in pointer structures as
    !! this subroutine is called each physics timestep and we increment the timestep values to produce annuals values.
    !! The pointer to the annual data structures (in class_statevars) keeps the data between calls.

    subroutine class_annual_aw(lonLocalIndex,latLocalIndex,IDAY,realyr,NCOUNT,NDAY,SBC, &
                                nltest,nmtest,lastDOY)

        use class_statevars,     only : class_out,resetclassyr,class_rot
        use ctem_params, only : nmon, monthend, nmos, ignd
        use outputManager, only : writeOutput1D,refyr

        implicit none

        ! arguments
        integer, intent(in) :: lonLocalIndex,latLocalIndex
        integer, intent(in) :: IDAY
        integer, intent(in) :: realyr
        integer, intent(in) :: NCOUNT
        integer, intent(in) :: NDAY
        integer, intent(in) :: nltest
        integer, intent(in) :: nmtest
        integer, intent(in) :: lastDOY
        real, intent(in) :: SBC

        ! pointers
        real, dimension(:), pointer :: FSSROW
        real, dimension(:), pointer :: FDLROW
        real, dimension(:), pointer :: FSVHROW
        real, dimension(:), pointer :: FSIHROW
        real, dimension(:), pointer :: TAROW
        real, dimension(:), pointer :: PREROW
        real, dimension(:,:), pointer :: ALVSROT
        real, dimension(:,:), pointer :: FAREROT
        real, dimension(:,:), pointer :: ALIRROT
        real, dimension(:,:), pointer :: GTROT
        real, dimension(:,:), pointer :: HFSROT
        real, dimension(:,:), pointer :: QEVPROT
        real, dimension(:,:), pointer :: ROFROT
        real, dimension(:,:), pointer :: QFSROT
        real, dimension(:,:,:), pointer :: QFCROT
        real, dimension(:,:), pointer :: FSGVROT           !< Diagnosed net shortwave radiation on vegetation canopy
        real, dimension(:,:), pointer :: FSGSROT           !< Diagnosed net shortwave radiation on ground snow surface
        real, dimension(:,:), pointer :: FSGGROT           !< Diagnosed net shortwave radiation on ground surface
        real, dimension(:,:), pointer :: ftable            !< Depth to frozen water table (m)
        real, dimension(:,:), pointer :: actlyr            !< Active layer depth (m)
        real, dimension(:,:), pointer :: THLQACC_YR        !< Volumetric liquid water content of soil layers \f$[m^3 m^{-3} ]\f$ (accumulated)
        real, dimension(:,:,:),pointer:: dlzwrot           !<Permeable thickness of soil layer [m]
        real, dimension(:,:,:),pointer:: THLQROT

        integer, pointer, dimension(:) :: altotcntr_yr
        real, pointer, dimension(:) :: ALVSACC_YR
        real, pointer, dimension(:) :: ALIRACC_YR
        real, pointer, dimension(:) :: FLUTACC_YR
        real, pointer, dimension(:) :: FSINACC_YR
        real, pointer, dimension(:) :: FLINACC_YR
        real, pointer, dimension(:) :: HFSACC_YR
        real, pointer, dimension(:) :: QEVPACC_YR
        real, pointer, dimension(:) :: ROFACC_YR
        real, pointer, dimension(:) :: PREACC_YR
        real, pointer, dimension(:) :: EVAPACC_YR
        real, pointer, dimension(:) :: TRANSPACC_YR
        real, pointer, dimension(:) :: TAACC_YR
        real, pointer, dimension(:) :: ACTLYR_YR
        real, pointer, dimension(:) :: ACTLYR_MIN_YR
        real, pointer, dimension(:) :: ACTLYR_MAX_YR
        real, pointer, dimension(:) :: FTABLE_YR
        real, pointer, dimension(:) :: FTABLE_MIN_YR
        real, pointer, dimension(:) :: FTABLE_MAX_YR
        real, pointer, dimension(:) :: ALTOTACC_YR

        !local
        integer :: i,m,j
        real :: tovere
        real :: FSSTAR_YR
        real :: FLSTAR_YR
        real :: QH_YR
        real :: QE_YR
        real :: ACTLYR_tmp
        real :: FTABLE_tmp
        real, dimension(1) :: timeStamp

        !point pointers
        ALVSROT         => class_rot%ALVSROT
        FAREROT         => class_rot%FAREROT
        ALIRROT         => class_rot%ALIRROT
        GTROT           => class_rot%GTROT
        HFSROT          => class_rot%HFSROT
        QEVPROT         => class_rot%QEVPROT
        ROFROT          => class_rot%ROFROT
        QFSROT          => class_rot%QFSROT
        QFCROT          => class_rot%QFCROT
        FSGVROT         => class_rot%FSGVROT
        FSGSROT         => class_rot%FSGSROT
        FSGGROT         => class_rot%FSGGROT
        FSSROW          => class_rot%FSSROW
        FDLROW          => class_rot%FDLROW
        FSVHROW         => class_rot%FSVHROW
        FSIHROW         => class_rot%FSIHROW
        TAROW           => class_rot%TAROW
        PREROW          => class_rot%PREROW
        ftable          => class_rot%ftable
        actlyr          => class_rot%actlyr
        dlzwrot         => class_rot%dlzwrot
        THLQROT         => class_rot%THLQROT
        ALVSACC_YR        => class_out%ALVSACC_YR
        ALIRACC_YR        => class_out%ALIRACC_YR
        FLUTACC_YR        => class_out%FLUTACC_YR
        FSINACC_YR        => class_out%FSINACC_YR
        FLINACC_YR        => class_out%FLINACC_YR
        HFSACC_YR         => class_out%HFSACC_YR
        QEVPACC_YR        => class_out%QEVPACC_YR
        ROFACC_YR         => class_out%ROFACC_YR
        PREACC_YR         => class_out%PREACC_YR
        EVAPACC_YR        => class_out%EVAPACC_YR
        TRANSPACC_YR      => class_out%TRANSPACC_YR
        TAACC_YR          => class_out%TAACC_YR
        ACTLYR_YR         => class_out%ACTLYR_YR
        ACTLYR_MIN_YR     => class_out%ACTLYR_MIN_YR
        ACTLYR_MAX_YR     => class_out%ACTLYR_MAX_YR
        FTABLE_YR         => class_out%FTABLE_YR
        FTABLE_MIN_YR     => class_out%FTABLE_MIN_YR
        FTABLE_MAX_YR     => class_out%FTABLE_MAX_YR
        ALTOTACC_YR       => class_out%ALTOTACC_YR
        altotcntr_yr      => class_out%altotcntr_yr
        THLQACC_YR        => class_out%THLQACC_YR

        !> Accumulate output data for yearly averaged fields for class grid-mean.
        !> for both parallel mode and stand alone mode
        FSSTAR_YR   =0.0
        FLSTAR_YR   =0.0
        QH_YR       =0.0
        QE_YR       =0.0
        ACTLYR_tmp  =0.0
        FTABLE_tmp  =0.0

        i = 1 ! offline nlat is always 1 so this array position is always 1.
        DO 828 M=1,NMTEST

                ! These are presently not being outputted but the code is kept in place if the need arises.
            !         ALVSACC_YR(I)=ALVSACC_YR(I)+ALVSROT(I,M)*FAREROT(I,M)*FSVHROW(I)
            !         ALIRACC_YR(I)=ALIRACC_YR(I)+ALIRROT(I,M)*FAREROT(I,M)*FSIHROW(I)

            FLUTACC_YR(I)=FLUTACC_YR(I)+SBC*GTROT(I,M)**4*FAREROT(I,M)
            FSINACC_YR(I)=FSINACC_YR(I)+FSSROW(I)*FAREROT(I,M)
            FLINACC_YR(I)=FLINACC_YR(I)+FDLROW(I)*FAREROT(I,M)
            HFSACC_YR(I) =HFSACC_YR(I)+HFSROT(I,M)*FAREROT(I,M)
            QEVPACC_YR(I)=QEVPACC_YR(I)+QEVPROT(I,M)*FAREROT(I,M)
            TAACC_YR(I)=TAACC_YR(I)+TAROW(I)*FAREROT(I,M)
            ROFACC_YR(I) =ROFACC_YR(I)+ROFROT(I,M)*FAREROT(I,M) !*DELT UNITFIX
            PREACC_YR(I) =PREACC_YR(I)+PREROW(I)*FAREROT(I,M) !*DELT UNITFIX
            EVAPACC_YR(I)=EVAPACC_YR(I)+QFSROT(I,M)*FAREROT(I,M) !*DELT UNITFIX
            ACTLYR_YR(I) = ACTLYR_YR(I) + ACTLYR(I,M) * FAREROT(I,M)
            FTABLE_YR(I) = FTABLE_YR(I) + FTABLE(I,M) * FAREROT(I,M)
            ACTLYR_TMP = ACTLYR_TMP + ACTLYR(I,M) * FAREROT(I,M)
            FTABLE_TMP = FTABLE_TMP + FTABLE(I,M) * FAREROT(I,M)

            DO J = 1,IGND
                TRANSPACC_YR(I)=TRANSPACC_YR(I)+QFCROT(I,M,J)*FAREROT(I,M) !*DELT UNITFIX
                ! Convert from m3/m3 to kg/m2
                THLQACC_YR(I,J)=THLQACC_YR(I,J)+THLQROT(I,M,J)*FAREROT(I,M)* 1000. * DLZWROT(I,M,J)
            END DO

            IF(FSSROW(I).GT.0.0) THEN
                ALTOTACC_YR(I)=ALTOTACC_YR(I) + ((FSSROW(I)-(FSGVROT(I,M)+FSGSROT(I,M)+FSGGROT(I,M))) &
                /FSSROW(I) )*FAREROT(I,M)
                altotcntr_yr(i) = altotcntr_yr(i) + 1
            ENDIF

            ! Check if the active layer has become more shallow or deepened.
            ACTLYR_MAX_YR(I) = max(ACTLYR_MAX_YR(I), ACTLYR_tmp)
            ACTLYR_MIN_YR(I) = min(ACTLYR_MIN_YR(I), ACTLYR_tmp)
            FTABLE_MAX_YR(I) = max(FTABLE_MAX_YR(I), FTABLE_tmp)
            FTABLE_MIN_YR(I) = min(FTABLE_MIN_YR(I), FTABLE_tmp)


    828     CONTINUE

        IF (IDAY .EQ. lastDOY .AND. NCOUNT .EQ. NDAY)  THEN

            ! These are presently not being outputted but the code is kept in place if the need arises.
            !             IF(FSINACC_YR(I).GT.0.0) THEN
            !                 ALVSACC_YR(I)=ALVSACC_YR(I)/(FSINACC_YR(I)*0.5)
            !                 ALIRACC_YR(I)=ALIRACC_YR(I)/(FSINACC_YR(I)*0.5)
            !             ELSE
            !                 ALVSACC_YR(I)=0.0
            !                 ALIRACC_YR(I)=0.0
            !             ENDIF

            FLUTACC_YR(I)=FLUTACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            FSINACC_YR(I)=FSINACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            FLINACC_YR(I)=FLINACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            HFSACC_YR(I) =HFSACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            QEVPACC_YR(I)=QEVPACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            ROFACC_YR(I) =ROFACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            PREACC_YR(I) =PREACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            EVAPACC_YR(I)=EVAPACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            TRANSPACC_YR(I)=TRANSPACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            TAACC_YR(I)=TAACC_YR(I)/(REAL(NDAY)*real(lastDOY))
            ACTLYR_YR(I) = ACTLYR_YR(I)/(REAL(NDAY)*real(lastDOY))
            FTABLE_YR(I) = FTABLE_YR(I)/(REAL(NDAY)*real(lastDOY))
            DO J = 1,IGND
              THLQACC_YR(I,J)=THLQACC_YR(I,J)/(REAL(NDAY)*real(lastDOY))
            ENDDO
            ! Albedo is only counted when sun is above horizon so it uses its own counter.
            if (altotcntr_yr(i) > 0) then
                ALTOTACC_YR(I)=ALTOTACC_YR(I)/(REAL(altotcntr_yr(i)))
            else
                ALTOTACC_YR(I)= 0.
            end if

            FSSTAR_YR=FSINACC_YR(I)*(1.-ALTOTACC_YR(I))
            FLSTAR_YR=FLINACC_YR(I)-FLUTACC_YR(I)
            QH_YR=HFSACC_YR(I)
            QE_YR=QEVPACC_YR(I)

            if (EVAPACC_YR(I) > 0.) then
                tovere = TRANSPACC_YR(I)/EVAPACC_YR(I)
            else
                tovere = 0.
            end if

            ! Prepare the timestamp for this year
            timeStamp = (realyr - refyr) * lastDOY

            call writeOutput1D(lonLocalIndex,latLocalIndex,'fsstar_yr' ,timeStamp,'rss', [FSSTAR_YR])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'flstar_yr' ,timeStamp,'rls', [FLSTAR_YR])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'qh_yr'     ,timeStamp,'hfss', [QH_YR])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'qe_yr'     ,timeStamp,'hfls', [QE_YR])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'rofacc_yr' ,timeStamp,'mrro', [ROFACC_YR(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'preacc_yr' ,timeStamp,'pr', [PREACC_YR(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'evapacc_yr' ,timeStamp,'evspsbl', [EVAPACC_YR(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'transpacc_yr' ,timeStamp,'tran', [TRANSPACC_YR(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'altotacc_yr' ,timeStamp,'albs', [ALTOTACC_YR(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'actlyr_yr' ,timeStamp,'actlyr', [actlyr_yr(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'ftable_yr' ,timeStamp,'ftable', [ftable_yr(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'actlyr_max_yr' ,timeStamp,'actlyrmax', [actlyr_max_yr(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'ftable_max_yr' ,timeStamp,'ftablemax', [ftable_max_yr(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'actlyr_min_yr' ,timeStamp,'actlyrmin', [actlyr_min_yr(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'ftable_min_yr' ,timeStamp,'ftablemin', [ftable_min_yr(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'thlqacc_yr',timeStamp,'mrsll', [THLQACC_YR(I,:)])
            ! tovere

            !> ADD INITIALIZTION FOR YEARLY ACCUMULATED ARRAYS
            call resetclassyr(nltest)

        ENDIF !> IDAY.EQ.365/366 .AND. NDAY

    end subroutine class_annual_aw
    !>@}

    !==============================================================================================================

    !>\ingroup prepareOutputs_ctem_daily_aw
    !>@{
    !> Accumulate and write the daily biogeochemical outputs

    subroutine ctem_daily_aw(lonLocalIndex,latLocalIndex,nltest,nmtest,iday,ncount,nday,realyr,grclarea,ipeatlandrow)

        ! J. Melton Feb 2016.

        use class_statevars, only : class_rot
        use ctem_statevars,     only :  vrot, c_switch !,resetdaily, ctem_grd ctem_tile,
        use ctem_params, only : icc,ignd,nmos,iccp1,wtCH4,seed,convertkgC
        use outputManager, only : writeOutput1D,refyr

        implicit none

        ! arguments
        integer, intent(in) :: lonLocalIndex,latLocalIndex
        integer, intent(in) :: nltest
        integer, intent(in) :: nmtest
        integer, intent(in) :: iday
        integer, intent(in) :: ncount
        integer, intent(in) :: nday
        integer, intent(in) :: realyr
        real, intent(in), dimension(:) :: grclarea !use pointer FLAG
        integer, intent(in), dimension(:,:) :: ipeatlandrow !use pointer FLAG

        ! pointers

        logical, pointer :: dofire
        logical, pointer :: lnduseon
        logical, pointer :: PFTCompetition
        logical, pointer :: doperpftoutput
        logical, pointer :: dopertileoutput
        logical, pointer :: transientOBSWETF
        integer, pointer :: fixedYearOBSWETF
        logical, pointer :: Ncycle_on

        real, pointer, dimension(:,:)   :: FAREROT !<Fractional coverage of mosaic tile on modelled area

        real, pointer, dimension(:,:,:) :: fcancmxrow
        real, pointer, dimension(:,:,:) :: gppvegrow
        real, pointer, dimension(:,:,:) :: leafns2srow
        real, pointer, dimension(:,:,:) :: stemns2srow
        real, pointer, dimension(:,:,:) :: rootns2srow
        real, pointer, dimension(:,:,:) :: re_alloc_s2lrow
        real, pointer, dimension(:,:,:) :: re_alloc_r2lrow
        real, pointer, dimension(:,:,:) :: re_alloc_sr2lrow
        real, pointer, dimension(:,:,:) :: nepvegrow
        real, pointer, dimension(:,:,:) :: nbpvegrow
        real, pointer, dimension(:,:,:) :: nppvegrow
        real, pointer, dimension(:,:,:) :: hetroresvegrow
        real, pointer, dimension(:,:,:) :: autoresvegrow
        real, pointer, dimension(:,:,:) :: litresvegrow
        real, pointer, dimension(:,:,:) :: soilcresvegrow
        real, pointer, dimension(:,:,:) :: rmlvegaccrow
        real, pointer, dimension(:,:,:) :: rmsvegrow
        real, pointer, dimension(:,:,:) :: rmrvegrow
        real, pointer, dimension(:,:,:) :: rgvegrow
        real, pointer, dimension(:,:,:) :: ailcgrow
        real, pointer, dimension(:,:,:) :: emit_co2row
        real, pointer, dimension(:,:,:) :: emit_corow
        real, pointer, dimension(:,:,:) :: emit_ch4row
        real, pointer, dimension(:,:,:) :: emit_nmhcrow
        real, pointer, dimension(:,:,:) :: emit_h2row
        real, pointer, dimension(:,:,:) :: emit_noxrow
        real, pointer, dimension(:,:,:) :: emit_n2orow
        real, pointer, dimension(:,:,:) :: emit_pm25row
        real, pointer, dimension(:,:,:) :: emit_tpmrow
        real, pointer, dimension(:,:,:) :: emit_tcrow
        real, pointer, dimension(:,:,:) :: emit_ocrow
        real, pointer, dimension(:,:,:) :: emit_bcrow
        real, pointer, dimension(:,:)   :: burnfracrow
        real, pointer, dimension(:,:,:) :: burnvegfrow
        real, pointer, dimension(:,:,:) :: smfuncvegrow
        real, pointer, dimension(:,:,:) :: btermrow
        real, pointer, dimension(:,:)   :: ltermrow
        real, pointer, dimension(:,:,:) :: mtermrow
        real, pointer, dimension(:,:)   :: lucemcomrow
        real, pointer, dimension(:,:)   :: lucltrinrow
        real, pointer, dimension(:,:)   :: lucsocinrow
        real, pointer, dimension(:,:)   :: ch4WetSpecrow
        real, pointer, dimension(:,:)   :: wetfdynrow
        real, pointer, dimension(:,:)   :: ch4WetDynrow
        real, pointer, dimension(:,:)   :: ch4soillsrow
        real, pointer, dimension(:,:,:) :: litrmassrow
        real, pointer, dimension(:,:,:) :: soilcmasrow
        real, pointer, dimension(:,:,:) :: nh4_massrow
        real, pointer, dimension(:,:,:) :: no3_massrow
        real, pointer, dimension(:,:,:) :: nlitrmassrow
        real, pointer, dimension(:,:,:) :: soilnmasrow
        real, pointer, dimension(:,:,:) :: nvgbiomas_vegrow
        real, pointer, dimension(:,:,:) :: vgbiomas_vegrow
        real, pointer, dimension(:,:,:) :: vgbiomasns_vegrow
        real, pointer, dimension(:,:,:) :: vgbiomass_vegrow
        real, pointer, dimension(:,:,:) :: gleafmasrow
        real, pointer, dimension(:,:,:) :: gleafmasnsrow
        real, pointer, dimension(:,:,:) :: gleafmassrow
        real, pointer, dimension(:,:,:) :: bleafmasrow
        real, pointer, dimension(:,:,:) :: stemmassrow
        real, pointer, dimension(:,:,:) :: stemmassnsrow
        real, pointer, dimension(:,:,:) :: stemmasssrow
        real, pointer, dimension(:,:,:) :: rootmassrow
        real, pointer, dimension(:,:,:) :: rootmassnsrow
        real, pointer, dimension(:,:,:) :: rootmasssrow
        real, pointer, dimension(:,:,:) :: ngleafmasrow
        real, pointer, dimension(:,:,:) :: ngleafmasnsrow
        real, pointer, dimension(:,:,:) :: ngleafmassrow
        real, pointer, dimension(:,:,:) :: nbleafmasrow
        real, pointer, dimension(:,:,:) :: nstemmassrow
        real, pointer, dimension(:,:,:) :: nstemmassnsrow
        real, pointer, dimension(:,:,:) :: nstemmasssrow
        real, pointer, dimension(:,:,:) :: nrootmassrow
        real, pointer, dimension(:,:,:) :: nrootmassnsrow
        real, pointer, dimension(:,:,:) :: nrootmasssrow
        real, pointer, dimension(:,:)   :: nvgbiomasrow
        real, pointer, dimension(:,:,:) :: c2nveg_lrow
        real, pointer, dimension(:,:,:) :: c2nveg_srow
        real, pointer, dimension(:,:,:) :: c2nveg_rrow
        real, pointer, dimension(:,:,:) :: c2nveg_wprow
        real, pointer, dimension(:,:,:) :: c2nveg_litrrow
        real, pointer, dimension(:,:,:) :: c2nveg_humusrow
        real, pointer, dimension(:,:)   :: gavglairow
        real, pointer, dimension(:,:,:) :: slairow
        real, pointer, dimension(:,:,:) :: ailcbrow
        real, pointer, dimension(:,:,:) :: flhrlossrow
        real, pointer, dimension(:,:)   :: dstcemls3row
        integer, pointer, dimension(:,:,:) :: lfstatusrow
        real, pointer, dimension(:,:)   :: vgbiomasrow
        real, pointer, dimension(:,:)   :: vgbiomasnsrow
        real, pointer, dimension(:,:)   :: vgbiomassrow
        real, pointer, dimension(:,:)   :: gavgltmsrow
        real, pointer, dimension(:,:)   :: gavgscmsrow

        real, pointer, dimension(:,:)   :: npprow
        real, pointer, dimension(:,:)   :: neprow
        real, pointer, dimension(:,:)   :: nbprow
        real, pointer, dimension(:,:)   :: gpprow
        real, pointer, dimension(:,:)   :: hetroresrow
        real, pointer, dimension(:,:)   :: autoresrow
        real, pointer, dimension(:,:)   :: soilcresprow
        real, pointer, dimension(:,:)   :: rgrow
        real, pointer, dimension(:,:)   :: litresrow
        real, pointer, dimension(:,:)   :: socresrow

        real, pointer, dimension(:,:)   :: nppmossrow
        real, pointer, dimension(:,:)   :: armossrow
        real, pointer, dimension(:,:,:) :: bmasvegrow
        real, pointer, dimension(:,:,:) :: cmasvegcrow
        real, pointer, dimension(:,:,:) :: veghghtrow
        real, pointer, dimension(:,:,:) :: rootdpthrow
        real, pointer, dimension(:,:)   :: rmlrow
        real, pointer, dimension(:,:)   :: rmsrow
        real, pointer, dimension(:,:,:) :: tltrleafrow
        real, pointer, dimension(:,:,:) :: tltrstemrow
        real, pointer, dimension(:,:,:) :: tltrrootrow
        real, pointer, dimension(:,:,:) :: leaflitrrow
        real, pointer, dimension(:,:,:) :: roottemprow
        real, pointer, dimension(:,:,:) :: afrleafrow
        real, pointer, dimension(:,:,:) :: afrstemrow
        real, pointer, dimension(:,:,:) :: afrrootrow
        real, pointer, dimension(:,:,:) :: wtstatusrow
        real, pointer, dimension(:,:,:) :: ltstatusrow
        real, pointer, dimension(:,:)   :: rmrrow
        real, pointer, dimension(:,:,:,:) :: rmatctemrow
        real, pointer, dimension(:,:)   :: dstcemlsrow
        real, pointer, dimension(:,:)   :: litrfallrow
        real, pointer, dimension(:,:)   :: humiftrsrow

        real, pointer, dimension(:,:)   :: bnfrow
        real, pointer, dimension(:,:)   :: bnf_anthroprow
        real, pointer, dimension(:,:)   :: bnf_naturalrow
        real, pointer, dimension(:,:,:) :: bnfvegrow
        real, pointer, dimension(:,:)   :: nitrifrow
        real, pointer, dimension(:,:,:) :: nitrifvegrow
        real, pointer, dimension(:,:)   :: no_nitrow
        real, pointer, dimension(:,:,:) :: no_nitvegrow
        real, pointer, dimension(:,:)   :: no_denitrow
        real, pointer, dimension(:,:,:) :: no_denitvegrow
        real, pointer, dimension(:,:)   :: no_nitdenitrow
        real, pointer, dimension(:,:,:) :: no_nitdenitvegrow
        real, pointer, dimension(:,:)   :: n2o_nitrow
	      real, pointer, dimension(:,:,:) :: n2o_nitvegrow
        real, pointer, dimension(:,:)   :: n2o_denitrow
	      real, pointer, dimension(:,:,:) :: n2o_denitvegrow
        real, pointer, dimension(:,:)   :: n2o_nitdenitrow
	      real, pointer, dimension(:,:,:) :: n2o_nitdenitvegrow
        real, pointer, dimension(:,:)   :: n2_denitrow
        real, pointer, dimension(:,:,:) :: n2_denitvegrow
        real, pointer, dimension(:,:)   :: nvolrow
        real, pointer, dimension(:,:,:) :: nvolvegrow
        real, pointer, dimension(:,:)   :: nleachrow
        real, pointer, dimension(:,:,:) :: nleachvegrow
        real, pointer, dimension(:,:,:) :: appl_fertrow
        real, pointer, dimension(:,:,:) :: ndep_nh4row
        real, pointer, dimension(:,:,:) :: ndep_no3row
        real, pointer, dimension(:,:)   :: ndemand_wprow
        real, pointer, dimension(:,:)   :: ndemand_wp_npprow
        real, pointer, dimension(:,:,:) :: ndemandveg_wprow
        real, pointer, dimension(:,:,:) :: ndemandveg_wp_npprow
        real, pointer, dimension(:,:)   :: nuptake_p_nh4row
        real, pointer, dimension(:,:,:) :: nuptakeveg_p_nh4row
        real, pointer, dimension(:,:)   :: nuptake_p_no3row
        real, pointer, dimension(:,:,:) :: nuptakeveg_p_no3row
        real, pointer, dimension(:,:)   :: nuptake_a_actl_nh4row
        real, pointer, dimension(:,:,:) :: nuptakeveg_a_actl_nh4row
        real, pointer, dimension(:,:)   :: nuptake_a_actl_no3row
        real, pointer, dimension(:,:,:) :: nuptakeveg_a_actl_no3row
        real, pointer, dimension(:,:,:) :: nallocveg_lrow
        real, pointer, dimension(:,:)   :: nalloc_lrow
        real, pointer, dimension(:,:,:) :: nallocveg_srow
        real, pointer, dimension(:,:)   :: nalloc_srow
        real, pointer, dimension(:,:,:) :: nallocveg_rrow
        real, pointer, dimension(:,:)   :: nalloc_rrow
        real, pointer, dimension(:,:,:) :: nresorpedveg_srow
        real, pointer, dimension(:,:)   :: nresorped_srow
        real, pointer, dimension(:,:,:) :: nresorpedveg_rrow
        real, pointer, dimension(:,:)   :: nresorped_rrow
        real, pointer, dimension(:,:,:) :: nre_allocveg_s2lrow
        real, pointer, dimension(:,:)   :: nre_alloc_s2lrow
        real, pointer, dimension(:,:,:) :: nre_allocveg_r2lrow
        real, pointer, dimension(:,:)   :: nre_alloc_r2lrow
        real, pointer, dimension(:,:,:) :: nleafns2svegrow
        real, pointer, dimension(:,:)   :: nleafns2srow
        real, pointer, dimension(:,:,:) :: nstemns2svegrow
        real, pointer, dimension(:,:)   :: nstemns2srow
        real, pointer, dimension(:,:,:) :: nrootns2svegrow
        real, pointer, dimension(:,:)   :: nrootns2srow
        real, pointer, dimension(:,:,:) :: nlitrveg_lrow
        real, pointer, dimension(:,:)   :: nlitr_lrow
        real, pointer, dimension(:,:,:) :: nlitrveg_srow
        real, pointer, dimension(:,:)   :: nlitr_srow
        real, pointer, dimension(:,:,:) :: nlitrveg_rrow
        real, pointer, dimension(:,:)   :: nlitr_rrow
        real, pointer, dimension(:,:,:) :: gl2bl_grass_nfluxrow
        real, pointer, dimension(:,:)   :: gl2bl_grass_nflux_gavgrow
        real, pointer, dimension(:,:,:) :: nhumtrsvegrow
        real, pointer, dimension(:,:)   :: nhumtrsrow
        real, pointer, dimension(:,:,:) :: nmineralveg_litrrow
        real, pointer, dimension(:,:)   :: nmineral_litrrow
        real, pointer, dimension(:,:,:) :: nmineralveg_humusrow
        real, pointer, dimension(:,:)   :: nmineral_humusrow
        real, pointer, dimension(:,:,:) :: nimmobilveg_nh4row
        real, pointer, dimension(:,:)   :: nimmobil_nh4row
        real, pointer, dimension(:,:,:) :: nimmobilveg_no3row
        real, pointer, dimension(:,:)   :: nimmobil_no3row
        real, pointer, dimension(:,:,:) :: fNnetlandvegrow
        real, pointer, dimension(:,:)   :: fNnetlandrow

        ! local vars
        real, allocatable, dimension(:) :: gpp_g      !<
        real, allocatable, dimension(:) :: npp_g      !<
        real, allocatable, dimension(:) :: nbp_g      !<
        real, allocatable, dimension(:) :: socres_g   !<
        real, allocatable, dimension(:) :: autores_g  !<
        real, allocatable, dimension(:) :: litres_g   !<
        real, allocatable, dimension(:) :: dstcemls3_g!<
        real, allocatable, dimension(:) :: litrfall_g !<
        real, allocatable, dimension(:) :: rml_g      !<
        real, allocatable, dimension(:) :: rms_g      !<
        real, allocatable, dimension(:) :: rg_g       !<
        real, allocatable, dimension(:) :: leaflitr_g !<
        real, allocatable, dimension(:) :: tltrstem_g !<
        real, allocatable, dimension(:) :: tltrroot_g !<
        real, allocatable, dimension(:) :: nep_g      !<
        real, allocatable, dimension(:) :: hetrores_g !<
        real, allocatable, dimension(:) :: dstcemls_g !<
        real, allocatable, dimension(:) :: humiftrs_g !<
        real, allocatable, dimension(:) :: rmr_g      !<
        real, allocatable, dimension(:) :: tltrleaf_g !<
        real, allocatable, dimension(:) :: gavgltms_g !<
        real, allocatable, dimension(:) :: vgbiomas_g !<
        real, allocatable, dimension(:) :: vgbiomas_ns_g   !<
        real, allocatable, dimension(:) :: vgbiomas_s_g    !<
        real, allocatable, dimension(:) :: gavglai_g       !<
        real, allocatable, dimension(:) :: gavgscms_g      !<
        real, allocatable, dimension(:) :: leafns2s_g      !<
        real, allocatable, dimension(:) :: stemns2s_g      !<
        real, allocatable, dimension(:) :: rootns2s_g      !<
        real, allocatable, dimension(:) :: re_alloc_s2l_g  !<
        real, allocatable, dimension(:) :: re_alloc_r2l_g  !<
        real, allocatable, dimension(:) :: re_alloc_sr2l_g !<
        real, allocatable, dimension(:) :: gleafmas_g      !<
        real, allocatable, dimension(:) :: gleafmas_ns_g   !<
        real, allocatable, dimension(:) :: gleafmas_s_g    !<
        real, allocatable, dimension(:) :: bleafmas_g      !<
        real, allocatable, dimension(:) :: stemmass_g      !<
        real, allocatable, dimension(:) :: stemmass_ns_g   !<
        real, allocatable, dimension(:) :: stemmass_s_g    !<
        real, allocatable, dimension(:) :: rootmass_g      !<
        real, allocatable, dimension(:) :: rootmass_ns_g   !<
        real, allocatable, dimension(:) :: rootmass_s_g    !<
        real, allocatable, dimension(:) :: litrmass_g      !<
        real, allocatable, dimension(:) :: soilcmas_g      !<
        real, allocatable, dimension(:) :: nh4_mass_g      !<
        real, allocatable, dimension(:) :: no3_mass_g      !<
        real, allocatable, dimension(:) :: ngleafmas_g     !<
        real, allocatable, dimension(:) :: ngleafmas_ns_g  !<
        real, allocatable, dimension(:) :: ngleafmas_s_g   !<
        real, allocatable, dimension(:) :: nbleafmas_g     !<
        real, allocatable, dimension(:) :: nstemmass_g     !<
        real, allocatable, dimension(:) :: nstemmass_ns_g  !<
        real, allocatable, dimension(:) :: nstemmass_s_g   !<
        real, allocatable, dimension(:) :: nrootmass_g     !<
        real, allocatable, dimension(:) :: nrootmass_ns_g  !<
        real, allocatable, dimension(:) :: nrootmass_s_g   !<
        real, allocatable, dimension(:) :: c2n_l_g         !<
        real, allocatable, dimension(:) :: c2n_s_g         !<
        real, allocatable, dimension(:) :: c2n_r_g         !<
        real, allocatable, dimension(:) :: c2n_wp_g        !<
        real, allocatable, dimension(:) :: c2n_litr_g      !<
        real, allocatable, dimension(:) :: c2n_humus_g     !<
        real, allocatable, dimension(:) :: nlitrmass_g     !<
        real, allocatable, dimension(:) :: soilnmas_g      !<
        real, allocatable, dimension(:) :: nvgbiomas_g     !<
        real, allocatable, dimension(:) :: slai_g          !<
        real, allocatable, dimension(:) :: ailcg_g         !<
        real, allocatable, dimension(:) :: ailcb_g         !<
        real, allocatable, dimension(:) :: veghght_g       !<
        real, allocatable, dimension(:) :: rootdpth_g      !<
        real, allocatable, dimension(:) :: roottemp_g      !<
        real, allocatable, dimension(:) :: totcmass_g      !<
        real, allocatable, dimension(:) :: tcanoacc_out_g  !<
        real, allocatable, dimension(:) :: burnfrac_g      !<
        real, allocatable, dimension(:) :: smfuncveg_g     !<
        real, allocatable, dimension(:) :: lucemcom_g      !<
        real, allocatable, dimension(:) :: lucltrin_g      !<
        real, allocatable, dimension(:) :: lucsocin_g      !<
        real, allocatable, dimension(:) :: emit_co2_g      !<
        real, allocatable, dimension(:) :: emit_ch4_g      !<
        real, allocatable, dimension(:) :: ch4WetSpec_g    !<
        real, allocatable, dimension(:) :: wetfdyn_g       !<
        real, allocatable, dimension(:) :: ch4WetDyn_g     !<
        real, allocatable, dimension(:) :: ch4soills_g     !<
        real, allocatable, dimension(:,:) :: afrleaf_g     !<
        real, allocatable, dimension(:,:) :: afrstem_g     !<
        real, allocatable, dimension(:,:) :: afrroot_g     !<
        real, allocatable, dimension(:,:) :: lfstatus_g    !<
        real, allocatable, dimension(:,:) :: rmlvegrow_g   !<
        real, allocatable, dimension(:,:) :: anvegrow_g    !<
        real, allocatable, dimension(:,:) :: rmatctem_g    !<
        real, allocatable, dimension(:)   :: bnf_g         !<
        real, allocatable, dimension(:)   :: bnf_anthrop_g !<
        real, allocatable, dimension(:)   :: bnf_natural_g !<
        real, allocatable, dimension(:)   :: nitrif_g      !<
        real, allocatable, dimension(:)   :: no_nit_g      !<
        real, allocatable, dimension(:)   :: no_denit_g    !<
        real, allocatable, dimension(:)   :: no_nitdenit_g !<
        real, allocatable, dimension(:)   :: n2o_nit_g     !<
        real, allocatable, dimension(:)   :: n2o_denit_g   !<
        real, allocatable, dimension(:)   :: n2o_nitdenit_g!<
        real, allocatable, dimension(:)   :: n2_denit_g    !<
        real, allocatable, dimension(:)   :: nvol_g        !<
        real, allocatable, dimension(:)   :: nleach_g      !<
        real, allocatable, dimension(:)   :: appl_fert_g   !<
        real, allocatable, dimension(:)   :: ndep_nh4_g    !<
        real, allocatable, dimension(:)   :: ndep_no3_g    !<
        real, allocatable, dimension(:)   :: ndemand_wp_g  !<
        real, allocatable, dimension(:)   :: ndemand_wp_npp_g     !<
        real, allocatable, dimension(:)   :: nuptake_p_nh4_g      !<
        real, allocatable, dimension(:)   :: nuptake_p_no3_g      !<
        real, allocatable, dimension(:)   :: nuptake_a_actl_nh4_g !<
        real, allocatable, dimension(:)   :: nuptake_a_actl_no3_g !<
        real, allocatable, dimension(:)   :: nalloc_l_g      !<
        real, allocatable, dimension(:)   :: nalloc_s_g      !<
        real, allocatable, dimension(:)   :: nalloc_r_g      !<
        real, allocatable, dimension(:)   :: nresorped_s_g   !<
        real, allocatable, dimension(:)   :: nresorped_r_g   !<
        real, allocatable, dimension(:)   :: nre_alloc_s2l_g !<
        real, allocatable, dimension(:)   :: nre_alloc_r2l_g !<
        real, allocatable, dimension(:)   :: nleafns2s_g     !<
        real, allocatable, dimension(:)   :: nstemns2s_g     !<
        real, allocatable, dimension(:)   :: nrootns2s_g     !<
        real, allocatable, dimension(:)   :: nlitr_l_g       !<
        real, allocatable, dimension(:)   :: nlitr_s_g       !<
        real, allocatable, dimension(:)   :: nlitr_r_g       !<
        real, allocatable, dimension(:)   :: gl2bl_grass_nflux_g !<
        real, allocatable, dimension(:)   :: nhumtrs_g       !<
        real, allocatable, dimension(:)   :: nmineral_litr_g !<
        real, allocatable, dimension(:)   :: nmineral_humus_g!<
        real, allocatable, dimension(:)   :: nimmobil_nh4_g  !<
        real, allocatable, dimension(:)   :: nimmobil_no3_g  !<
        real, allocatable, dimension(:)   :: fNnetland_g     !<

        real, allocatable, dimension(:,:) :: leaflitr_t !<
        real, allocatable, dimension(:,:) :: tltrleaf_t !<
        real, allocatable, dimension(:,:) :: tltrstem_t !<
        real, allocatable, dimension(:,:) :: tltrroot_t !<
        real, allocatable, dimension(:,:) :: ailcg_t    !<
        real, allocatable, dimension(:,:) :: ailcb_t    !<
        real, allocatable, dimension(:,:,:) :: rmatctem_t !< nlat,nmos,ignd
        real, allocatable, dimension(:,:) :: veghght_t  !<
        real, allocatable, dimension(:,:) :: rootdpth_t !<
        real, allocatable, dimension(:,:) :: roottemp_t !<
        real, allocatable, dimension(:,:) :: slai_t     !<
        real, allocatable, dimension(:,:) :: afrroot_t  !<
        real, allocatable, dimension(:,:) :: afrleaf_t  !<
        real, allocatable, dimension(:,:) :: afrstem_t  !<
        real, allocatable, dimension(:,:) :: laimaxg_t  !<
        real, allocatable, dimension(:,:) :: gleafmas_t       !<
        real, allocatable, dimension(:,:) :: gleafmas_ns_t    !<
        real, allocatable, dimension(:,:) :: gleafmas_s_t     !<
        real, allocatable, dimension(:,:) :: bleafmas_t       !<
        real, allocatable, dimension(:,:) :: stemmass_t       !<
        real, allocatable, dimension(:,:) :: stemmass_ns_t    !<
        real, allocatable, dimension(:,:) :: stemmass_s_t     !<
        real, allocatable, dimension(:,:) :: rootmass_t       !<
        real, allocatable, dimension(:,:) :: rootmass_ns_t    !<
        real, allocatable, dimension(:,:) :: rootmass_s_t     !<
        real, allocatable, dimension(:,:) :: litrmass_t       !<
        real, allocatable, dimension(:,:) :: soilcmas_t       !<
        real, allocatable, dimension(:,:) :: nh4_mass_t       !<
        real, allocatable, dimension(:,:) :: no3_mass_t       !<
        real, allocatable, dimension(:,:) :: ngleafmas_t      !<
        real, allocatable, dimension(:,:) :: ngleafmas_ns_t   !<
        real, allocatable, dimension(:,:) :: ngleafmas_s_t    !<
        real, allocatable, dimension(:,:) :: nbleafmas_t      !<
        real, allocatable, dimension(:,:) :: nstemmass_t      !<
        real, allocatable, dimension(:,:) :: nstemmass_ns_t   !<
        real, allocatable, dimension(:,:) :: nstemmass_s_t    !<
        real, allocatable, dimension(:,:) :: nrootmass_t      !<
        real, allocatable, dimension(:,:) :: nrootmass_ns_t   !<
        real, allocatable, dimension(:,:) :: nrootmass_s_t    !<
        real, allocatable, dimension(:,:) :: nvgbiomas_t      !<
        real, allocatable, dimension(:,:) :: c2n_l_t          !<
        real, allocatable, dimension(:,:) :: c2n_s_t          !<
        real, allocatable, dimension(:,:) :: c2n_r_t          !<
        real, allocatable, dimension(:,:) :: c2n_wp_t         !<
        real, allocatable, dimension(:,:) :: c2n_litr_t       !<
        real, allocatable, dimension(:,:) :: c2n_humus_t      !<
        real, allocatable, dimension(:,:) :: nlitrmass_t      !<
        real, allocatable, dimension(:,:) :: soilnmas_t       !<
        real, allocatable, dimension(:,:) :: emit_co2_t       !<
        real, allocatable, dimension(:,:) :: emit_ch4_t       !<
        real, allocatable, dimension(:,:) :: smfuncveg_t      !<
        real, allocatable, dimension(:,:) :: vgbiomas_t       !<
        real, allocatable, dimension(:,:) :: vgbiomas_ns_t    !<
        real, allocatable, dimension(:,:) :: vgbiomas_s_t     !<
        real, allocatable, dimension(:,:) :: leafns2s_t       !<
        real, allocatable, dimension(:,:) :: stemns2s_t       !<
        real, allocatable, dimension(:,:) :: rootns2s_t       !<
        real, allocatable, dimension(:,:) :: re_alloc_s2l_t   !<
        real, allocatable, dimension(:,:) :: re_alloc_r2l_t   !<
        real, allocatable, dimension(:,:) :: re_alloc_sr2l_t  !<
        real, allocatable, dimension(:,:) :: bnf_t            !<
        real, allocatable, dimension(:,:) :: bnf_anthrop_t    !<
        real, allocatable, dimension(:,:) :: bnf_natural_t    !<
        real, allocatable, dimension(:,:) :: nitrif_t         !<
        real, allocatable, dimension(:,:) :: no_nit_t         !<
        real, allocatable, dimension(:,:) :: no_denit_t       !<
        real, allocatable, dimension(:,:) :: no_nitdenit_t    !<
        real, allocatable, dimension(:,:) :: n2o_nit_t        !<
        real, allocatable, dimension(:,:) :: n2o_denit_t      !<
        real, allocatable, dimension(:,:) :: n2o_nitdenit_t   !<
        real, allocatable, dimension(:,:) :: n2_denit_t       !<
        real, allocatable, dimension(:,:) :: nvol_t           !<
        real, allocatable, dimension(:,:) :: nleach_t         !<
        real, allocatable, dimension(:,:) :: appl_fert_t      !<
        real, allocatable, dimension(:,:) :: ndep_nh4_t       !<
        real, allocatable, dimension(:,:) :: ndep_no3_t       !<
        real, allocatable, dimension(:,:) :: ndemand_wp_t     !<
        real, allocatable, dimension(:,:) :: ndemand_wp_npp_t     !<
        real, allocatable, dimension(:,:) :: nuptake_p_nh4_t      !<
        real, allocatable, dimension(:,:) :: nuptake_p_no3_t      !<
        real, allocatable, dimension(:,:) :: nuptake_a_actl_nh4_t !<
        real, allocatable, dimension(:,:) :: nuptake_a_actl_no3_t !<
        real, allocatable, dimension(:,:) :: nalloc_l_t       !<
        real, allocatable, dimension(:,:) :: nalloc_s_t       !<
        real, allocatable, dimension(:,:) :: nalloc_r_t       !<
        real, allocatable, dimension(:,:) :: nresorped_s_t    !<
        real, allocatable, dimension(:,:) :: nresorped_r_t    !<
        real, allocatable, dimension(:,:) :: nre_alloc_s2l_t  !<
        real, allocatable, dimension(:,:) :: nre_alloc_r2l_t  !<
        real, allocatable, dimension(:,:) :: nleafns2s_t      !<
        real, allocatable, dimension(:,:) :: nstemns2s_t      !<
        real, allocatable, dimension(:,:) :: nrootns2s_t      !<
        real, allocatable, dimension(:,:) :: nlitr_l_t        !<
        real, allocatable, dimension(:,:) :: nlitr_s_t        !<
        real, allocatable, dimension(:,:) :: nlitr_r_t        !<
        real, allocatable, dimension(:,:) :: gl2bl_grass_nflux_t !<
        real, allocatable, dimension(:,:) :: nhumtrs_t        !<
        real, allocatable, dimension(:,:) :: nmineral_litr_t  !<
        real, allocatable, dimension(:,:) :: nmineral_humus_t !<
        real, allocatable, dimension(:,:) :: nimmobil_nh4_t   !<
        real, allocatable, dimension(:,:) :: nimmobil_no3_t   !<
        real, allocatable, dimension(:,:) :: fNnetland_t      !<

        integer :: i,m,j,nt,k
        real :: barefrac
        real :: sumfare
        real, dimension(1) :: timeStamp
        character(8) :: pftkind


        ! point pointers

        dofire                => c_switch%dofire
        lnduseon              => c_switch%lnduseon
        PFTCompetition        => c_switch%PFTCompetition
        doperpftoutput        => c_switch%doperpftoutput
        dopertileoutput       => c_switch%dopertileoutput
        transientOBSWETF      => c_switch%transientOBSWETF
        fixedYearOBSWETF      => c_switch%fixedYearOBSWETF
        Ncycle_on             => c_switch%Ncycle_on

        FAREROT => class_rot%FAREROT

        fcancmxrow        => vrot%fcancmx
        gppvegrow         => vrot%gppveg
        leafns2srow       => vrot%leafns2s
        stemns2srow       => vrot%stemns2s
        rootns2srow       => vrot%rootns2s
        re_alloc_s2lrow   => vrot%re_alloc_s2l
        re_alloc_r2lrow   => vrot%re_alloc_r2l
        re_alloc_sr2lrow  => vrot%re_alloc_sr2l
        nepvegrow         => vrot%nepveg
        nbpvegrow         => vrot%nbpveg
        nppvegrow         => vrot%nppveg
        hetroresvegrow    => vrot%hetroresveg
        autoresvegrow     => vrot%autoresveg
        litresvegrow      => vrot%litresveg
        soilcresvegrow    => vrot%soilcresveg
        rmlvegaccrow      => vrot%rmlvegacc
        rmsvegrow         => vrot%rmsveg
        rmrvegrow         => vrot%rmrveg
        rgvegrow          => vrot%rgveg
        ailcgrow          => vrot%ailcg
        emit_co2row       => vrot%emit_co2
        emit_corow        => vrot%emit_co
        emit_ch4row       => vrot%emit_ch4
        emit_nmhcrow      => vrot%emit_nmhc
        emit_h2row        => vrot%emit_h2
        emit_noxrow       => vrot%emit_nox
        emit_n2orow       => vrot%emit_n2o
        emit_pm25row      => vrot%emit_pm25
        emit_tpmrow       => vrot%emit_tpm
        emit_tcrow        => vrot%emit_tc
        emit_ocrow        => vrot%emit_oc
        emit_bcrow        => vrot%emit_bc
        burnfracrow       => vrot%burnfrac
        burnvegfrow       => vrot%burnvegf
        smfuncvegrow      => vrot%smfuncveg
        btermrow          => vrot%bterm
        ltermrow          => vrot%lterm
        mtermrow          => vrot%mterm
        lucemcomrow       => vrot%lucemcom
        lucltrinrow       => vrot%lucltrin
        lucsocinrow       => vrot%lucsocin
        ch4WetSpecrow     => vrot%ch4WetSpec
        wetfdynrow        => vrot%wetfdyn
        ch4WetDynrow      => vrot%ch4WetDyn
        ch4soillsrow      => vrot%ch4_soills
        litrmassrow       => vrot%litrmass
        soilcmasrow       => vrot%soilcmas
        nh4_massrow       => vrot%nh4_mass
        no3_massrow       => vrot%no3_mass
        nlitrmassrow      => vrot%nlitrmass
        soilnmasrow       => vrot%soilnmas
        ngleafmasrow      => vrot%ngleafmas
        ngleafmasnsrow    => vrot%ngleafmas_ns
        ngleafmassrow     => vrot%ngleafmas_s
        nbleafmasrow      => vrot%nbleafmas
        nstemmassrow      => vrot%nstemmass
        nstemmassnsrow    => vrot%nstemmass_ns
        nstemmasssrow     => vrot%nstemmass_s
        nrootmassrow      => vrot%nrootmass
        nrootmassnsrow    => vrot%nrootmass_ns
        nrootmasssrow     => vrot%nrootmass_s
        nvgbiomas_vegrow  => vrot%nvgbiomas_veg
        c2nveg_lrow       => vrot%c2nveg_l
        c2nveg_srow       => vrot%c2nveg_s
        c2nveg_rrow       => vrot%c2nveg_r
        c2nveg_wprow      => vrot%c2nveg_wp
        c2nveg_litrrow    => vrot%c2nveg_litr
        c2nveg_humusrow   => vrot%c2nveg_humus
        vgbiomas_vegrow   => vrot%vgbiomas_veg
        vgbiomasns_vegrow => vrot%vgbiomasns_veg
        vgbiomass_vegrow  => vrot%vgbiomass_veg
        gleafmasrow       => vrot%gleafmas
        gleafmasnsrow     => vrot%gleafmas_ns
        gleafmassrow      => vrot%gleafmas_s
        bleafmasrow       => vrot%bleafmas
        stemmassrow       => vrot%stemmass
        stemmassnsrow     => vrot%stemmass_ns
        stemmasssrow      => vrot%stemmass_s
        rootmassrow       => vrot%rootmass
        rootmassnsrow     => vrot%rootmass_ns
        rootmasssrow      => vrot%rootmass_s
        flhrlossrow       => vrot%flhrloss
        dstcemls3row      => vrot%dstcemls3
        lfstatusrow       => vrot%lfstatus
        npprow            => vrot%npp
        neprow            => vrot%nep
        nbprow            => vrot%nbp
        gpprow            => vrot%gpp
        hetroresrow       => vrot%hetrores
        autoresrow        => vrot%autores
        soilcresprow      => vrot%soilcresp
        rgrow             => vrot%rg
        litresrow         => vrot%litres
        socresrow         => vrot%socres
        vgbiomasrow       => vrot%vgbiomas
        vgbiomasnsrow     => vrot%vgbiomas_ns
        vgbiomassrow      => vrot%vgbiomas_s
        gavgltmsrow       => vrot%gavgltms
        gavgscmsrow       => vrot%gavgscms
        nppmossrow        => vrot%nppmoss
        armossrow         => vrot%armoss
        bmasvegrow        => vrot%bmasveg
        cmasvegcrow       => vrot%cmasvegc
        veghghtrow        => vrot%veghght
        rootdpthrow       => vrot%rootdpth
        rmlrow            => vrot%rml
        rmsrow            => vrot%rms
        tltrleafrow       => vrot%tltrleaf
        tltrstemrow       => vrot%tltrstem
        tltrrootrow       => vrot%tltrroot
        leaflitrrow       => vrot%leaflitr
        roottemprow       => vrot%roottemp
        afrleafrow        => vrot%afrleaf
        afrstemrow        => vrot%afrstem
        afrrootrow        => vrot%afrroot
        wtstatusrow       => vrot%wtstatus
        ltstatusrow       => vrot%ltstatus
        rmrrow            => vrot%rmr
        gavglairow        => vrot%gavglai
        slairow           => vrot%slai
        ailcbrow          => vrot%ailcb
        flhrlossrow       => vrot%flhrloss
        rmatctemrow       => vrot%rmatctem
        dstcemlsrow       => vrot%dstcemls
        litrfallrow       => vrot%litrfall
        humiftrsrow       => vrot%humiftrs
        bnfrow            => vrot%bnf
        bnf_anthroprow    => vrot%bnf_anthrop
        bnf_naturalrow    => vrot%bnf_natural
        bnfvegrow         => vrot%bnfveg
        nitrifrow         => vrot%nitrif
        nitrifvegrow      => vrot%nitrifveg
        no_nitrow         => vrot%no_nit
        no_nitvegrow      => vrot%no_nitveg
        no_denitrow       => vrot%no_denit
        no_denitvegrow    => vrot%no_denitveg
        no_nitdenitrow    => vrot%no_nitdenit
        no_nitdenitvegrow => vrot%no_nitdenitveg
        n2o_nitrow        => vrot%n2o_nit
        n2o_nitvegrow     => vrot%n2o_nitveg
        n2o_denitrow      => vrot%n2o_denit
        n2o_denitvegrow   => vrot%n2o_denitveg
        n2o_nitdenitrow   => vrot%n2o_nitdenit
        n2o_nitdenitvegrow=> vrot%n2o_nitdenitveg
        n2_denitrow       => vrot%n2_denit
        n2_denitvegrow    => vrot%n2_denitveg
        nvolrow           => vrot%nvol
        nvolvegrow        => vrot%nvolveg
        nleachrow         => vrot%nleach
        nleachvegrow      => vrot%nleachveg
        appl_fertrow      => vrot%appl_fert
        ndep_nh4row       => vrot%ndep_nh4
        ndep_no3row       => vrot%ndep_no3
        ndemandveg_wprow  => vrot%ndemandveg_wp
        ndemandveg_wp_npprow     => vrot%ndemandveg_wp_npp
        nuptake_p_nh4row         => vrot%nuptake_p_nh4
        nuptakeveg_p_nh4row      => vrot%nuptakeveg_p_nh4
        nuptake_p_no3row         => vrot%nuptake_p_no3
        nuptakeveg_p_no3row      => vrot%nuptakeveg_p_no3
        nuptake_a_actl_nh4row    => vrot%nuptake_a_actl_nh4
        nuptakeveg_a_actl_nh4row => vrot%nuptakeveg_a_actl_nh4
        nuptake_a_actl_no3row    => vrot%nuptake_a_actl_no3
        nuptakeveg_a_actl_no3row => vrot%nuptakeveg_a_actl_no3
        nallocveg_lrow       => vrot%nallocveg_l
        nalloc_lrow          => vrot%nalloc_l
        nallocveg_srow       => vrot%nallocveg_s
        nalloc_srow          => vrot%nalloc_s
        nallocveg_rrow       => vrot%nallocveg_r
        nalloc_rrow          => vrot%nalloc_r
        nresorpedveg_srow    => vrot%nresorpedveg_s
        nresorped_srow       => vrot%nresorped_s
        nresorpedveg_rrow    => vrot%nresorpedveg_r
        nresorped_rrow       => vrot%nresorped_r
        nre_allocveg_s2lrow  => vrot%nre_allocveg_s2l
        nre_alloc_s2lrow     => vrot%nre_alloc_s2l
        nre_allocveg_r2lrow  => vrot%nre_allocveg_r2l
        nre_alloc_r2lrow     => vrot%nre_alloc_r2l
        nleafns2svegrow      => vrot%nleafns2sveg
        nleafns2srow         => vrot%nleafns2s
        nstemns2svegrow      => vrot%nstemns2sveg
        nstemns2srow         => vrot%nstemns2s
        nrootns2svegrow      => vrot%nrootns2sveg
        nrootns2srow         => vrot%nrootns2s
        nlitrveg_lrow        => vrot%nlitrveg_l
        nlitr_lrow           => vrot%nlitr_l
        nlitrveg_srow        => vrot%nlitrveg_s
        nlitr_srow           => vrot%nlitr_s
        nlitrveg_rrow        => vrot%nlitrveg_r
        nlitr_rrow           => vrot%nlitr_r
        gl2bl_grass_nfluxrow => vrot%gl2bl_grass_nflux
        gl2bl_grass_nflux_gavgrow => vrot%gl2bl_grass_nflux_gavg
        nhumtrsvegrow        => vrot%nhumtrsveg
        nhumtrsrow           => vrot%nhumtrs
        nmineralveg_litrrow  => vrot%nmineralveg_litr
        nmineral_litrrow     => vrot%nmineral_litr
        nmineralveg_humusrow => vrot%nmineralveg_humus
        nmineral_humusrow    => vrot%nmineral_humus
        nimmobilveg_nh4row   => vrot%nimmobilveg_nh4
        nimmobil_nh4row      => vrot%nimmobil_nh4
        nimmobilveg_no3row   => vrot%nimmobilveg_no3
        nimmobil_no3row      => vrot%nimmobil_no3
        fNnetlandvegrow      => vrot%fNnetlandveg
        fNnetlandrow         => vrot%fNnetland
        nvgbiomasrow         => vrot%nvgbiomas

        ! Allocate the grid average and tile average structures
        allocate(gpp_g (nltest),npp_g (nltest),nbp_g (nltest),socres_g (nltest),&
                 autores_g (nltest),litres_g (nltest),dstcemls3_g (nltest),litrfall_g (nltest),&
                 rml_g (nltest),rms_g (nltest),rg_g (nltest),leaflitr_g (nltest),tltrstem_g (nltest),&
                 tltrroot_g (nltest),nep_g (nltest),hetrores_g (nltest),dstcemls_g (nltest),&
                 humiftrs_g (nltest),rmr_g (nltest),tltrleaf_g (nltest),gavgltms_g (nltest),&
                 vgbiomas_g (nltest),vgbiomas_ns_g (nltest),vgbiomas_s_g (nltest), gavglai_g (nltest),&
                 gavgscms_g (nltest),gleafmas_g (nltest),gleafmas_ns_g (nltest),gleafmas_s_g (nltest),&
                 bleafmas_g (nltest),stemmass_g (nltest),stemmass_ns_g (nltest),stemmass_s_g (nltest),&
                 rootmass_g (nltest),rootmass_ns_g (nltest),rootmass_s_g (nltest),litrmass_g (nltest),&
                 soilcmas_g (nltest),slai_g (nltest),ailcg_g (nltest),ailcb_g (nltest),veghght_g (nltest),&
                 rootdpth_g (nltest),roottemp_g (nltest),totcmass_g (nltest),tcanoacc_out_g (nltest),&
                 burnfrac_g (nltest),smfuncveg_g (nltest),lucemcom_g (nltest),lucltrin_g (nltest),lucsocin_g (nltest),&
                 emit_co2_g (nltest),emit_ch4_g (nltest),ch4WetSpec_g (nltest),wetfdyn_g (nltest),ch4WetDyn_g(nltest),&
                 ch4soills_g (nltest),afrleaf_g (nltest,icc),afrstem_g (nltest,icc),&
                 afrroot_g (nltest,icc),lfstatus_g (nltest,icc),rmlvegrow_g (nltest,icc),anvegrow_g(nltest,icc),&
                 rmatctem_g (nltest,ignd),leafns2s_g (nltest),stemns2s_g (nltest),rootns2s_g (nltest),&
                 re_alloc_s2l_g(nltest),re_alloc_r2l_g(nltest),re_alloc_sr2l_g(nltest),bnf_g (nltest),&
                 bnf_anthrop_g (nltest),bnf_natural_g (nltest), nh4_mass_g (nltest), no3_mass_g (nltest),&
                 nitrif_g(nltest), no_nit_g(nltest), no_denit_g(nltest), no_nitdenit_g(nltest), n2o_nit_g(nltest),&
                 n2o_denit_g(nltest), n2o_nitdenit_g(nltest), n2_denit_g(nltest), nvol_g(nltest), nleach_g(nltest),&
                 appl_fert_g(nltest), ndep_nh4_g(nltest), ndep_no3_g(nltest), ngleafmas_g (nltest),&
                 ngleafmas_ns_g (nltest), ngleafmas_s_g (nltest), nbleafmas_g (nltest), nstemmass_g (nltest),&
                 nstemmass_ns_g (nltest), nstemmass_s_g (nltest), nrootmass_g (nltest), nrootmass_ns_g (nltest),&
                 nrootmass_s_g (nltest),  nlitrmass_g (nltest), soilnmas_g (nltest), ndemand_wp_g(nltest),&
                 ndemand_wp_npp_g(nltest), nuptake_p_nh4_g(nltest), nuptake_p_no3_g(nltest), nuptake_a_actl_nh4_g(nltest),&
                 nuptake_a_actl_no3_g(nltest), nalloc_l_g(nltest), nalloc_s_g(nltest), nalloc_r_g(nltest),&
                 nresorped_s_g(nltest), nresorped_r_g(nltest), nre_alloc_s2l_g(nltest), nre_alloc_r2l_g(nltest),&
                 nleafns2s_g(nltest), nstemns2s_g(nltest), nrootns2s_g(nltest), nlitr_l_g(nltest), nlitr_s_g(nltest),&
                 nlitr_r_g(nltest), gl2bl_grass_nflux_g(nltest), c2n_l_g(nltest), c2n_s_g(nltest), c2n_r_g(nltest),&
                 c2n_wp_g(nltest), c2n_litr_g(nltest), c2n_humus_g(nltest), nhumtrs_g(nltest),nmineral_litr_g(nltest),&
                 nmineral_humus_g(nltest),nimmobil_nh4_g(nltest),nimmobil_no3_g(nltest), nvgbiomas_g(nltest),&
                 fNnetland_g(nltest))

        allocate(leaflitr_t (nltest,nmtest),tltrleaf_t(nltest,nmtest),tltrstem_t(nltest,nmtest),tltrroot_t(nltest,nmtest),&
                 ailcg_t (nltest,nmtest),ailcb_t (nltest,nmtest),rmatctem_t (nltest,nmtest,ignd),veghght_t(nltest,nmtest),&
                 rootdpth_t (nltest,nmtest),roottemp_t (nltest,nmtest),slai_t (nltest,nmtest),afrroot_t(nltest,nmtest),&
                 afrleaf_t (nltest,nmtest),afrstem_t (nltest,nmtest),laimaxg_t(nltest,nmtest),stemmass_t(nltest,nmtest),&
                 stemmass_ns_t(nltest,nmtest),stemmass_s_t(nltest,nmtest),vgbiomas_t(nltest,nmtest),&
                 vgbiomas_ns_t(nltest,nmtest),vgbiomas_s_t(nltest,nmtest),nvgbiomas_t(nltest,nmtest),&
                 rootmass_t(nltest,nmtest),rootmass_ns_t (nltest,nmtest),rootmass_s_t (nltest,nmtest),litrmass_t (nltest,nmtest),&
                 gleafmas_t(nltest,nmtest),gleafmas_ns_t (nltest,nmtest),gleafmas_s_t (nltest,nmtest),bleafmas_t(nltest,nmtest),&
                 soilcmas_t(nltest,nmtest),emit_co2_t (nltest,nmtest),emit_ch4_t (nltest,nmtest), smfuncveg_t (nltest,nmtest),&
                 leafns2s_t(nltest,nmtest),stemns2s_t(nltest,nmtest),rootns2s_t (nltest,nmtest),&
                 re_alloc_s2l_t(nltest,nmtest),re_alloc_r2l_t(nltest,nmtest),re_alloc_sr2l_t(nltest,nmtest),bnf_t(nltest,nmtest),&
                 bnf_anthrop_t(nltest,nmtest),bnf_natural_t(nltest,nmtest),nh4_mass_t(nltest,nmtest),no3_mass_t(nltest,nmtest),&
                 nitrif_t(nltest,nmtest), no_nit_t(nltest,nmtest), no_denit_t(nltest,nmtest), no_nitdenit_t(nltest,nmtest),&
                 n2o_nit_t(nltest,nmtest), n2o_denit_t(nltest,nmtest), n2o_nitdenit_t(nltest,nmtest), n2_denit_t(nltest,nmtest),&
                 nvol_t(nltest,nmtest), nleach_t(nltest,nmtest), appl_fert_t(nltest,nmtest), ndep_nh4_t(nltest,nmtest),&
                 ndep_no3_t(nltest,nmtest),ngleafmas_t(nltest,nmtest),ngleafmas_ns_t(nltest,nmtest),ngleafmas_s_t(nltest,nmtest),&
                 nbleafmas_t(nltest,nmtest),nstemmass_t(nltest,nmtest),nstemmass_ns_t(nltest,nmtest),nstemmass_s_t(nltest,nmtest),&
                 nrootmass_t(nltest,nmtest),nrootmass_ns_t(nltest,nmtest), nrootmass_s_t(nltest,nmtest),soilnmas_t(nltest,nmtest),&
                 nlitrmass_t(nltest,nmtest), ndemand_wp_t(nltest,nmtest), ndemand_wp_npp_t(nltest,nmtest), nuptake_p_nh4_t(nltest,nmtest),&
                 nuptake_p_no3_t(nltest,nmtest), nuptake_a_actl_nh4_t(nltest,nmtest), nuptake_a_actl_no3_t(nltest,nmtest),&
                 nalloc_l_t(nltest,nmtest), nalloc_s_t(nltest,nmtest), nalloc_r_t(nltest,nmtest), nresorped_s_t(nltest,nmtest),&
                 nresorped_r_t(nltest,nmtest), nre_alloc_s2l_t(nltest,nmtest), nre_alloc_r2l_t(nltest,nmtest),&
                 nleafns2s_t(nltest,nmtest), nstemns2s_t(nltest,nmtest), nrootns2s_t(nltest,nmtest), nlitr_l_t(nltest,nmtest),&
                 nlitr_s_t(nltest,nmtest), nlitr_r_t(nltest,nmtest), gl2bl_grass_nflux_t(nltest,nmtest), c2n_l_t(nltest,nmtest),&
                 c2n_s_t(nltest,nmtest), c2n_r_t(nltest,nmtest), c2n_wp_t(nltest,nmtest), c2n_litr_t(nltest,nmtest),&
                 c2n_humus_t(nltest,nmtest), nhumtrs_t(nltest,nmtest),nmineral_litr_t(nltest,nmtest), fNnetland_t(nltest,nmtest),&
                 nmineral_humus_t(nltest,nmtest),nimmobil_nh4_t(nltest,nmtest),nimmobil_no3_t(nltest,nmtest))


        ! First set the local variables to 0.
            gpp_g(:)         = 0.0 ; npp_g(:)          = 0.0 ; nep_g(:)          = 0.0
            nbp_g(:)         = 0.0 ; autores_g(:)      = 0.0 ; hetrores_g(:)     = 0.0
            litres_g(:)      = 0.0 ; socres_g(:)       = 0.0 ; dstcemls_g(:)     = 0.0
            dstcemls3_g(:)   = 0.0 ; litrfall_g(:)     = 0.0 ; humiftrs_g(:)     = 0.0
            rml_g(:)         = 0.0 ; rms_g(:)          = 0.0 ; rmr_g(:)          = 0.0
            rg_g(:)          = 0.0 ; vgbiomas_g(:)     = 0.0 ; totcmass_g(:)     = 0.0
            gavglai_g(:)     = 0.0 ; gavgltms_g(:)     = 0.0 ; gavgscms_g(:)     = 0.0
            ailcg_g(:)       = 0.0 ; ailcb_g(:)        = 0.0 ; tcanoacc_out_g(:) = 0.0
            burnfrac_g(:)    = 0.0 ; smfuncveg_g(:)    = 0.0 ; lucemcom_g(:)     = 0.0
            lucltrin_g(:)    = 0.0 ; lucsocin_g(:)     = 0.0 ; emit_co2_g(:)     = 0.0
            leaflitr_g(:)    = 0.0 ; tltrleaf_g(:)     = 0.0 ; tltrstem_g(:)     = 0.0
            tltrroot_g(:)    = 0.0 ; gleafmas_g(:)     = 0.0 ; bleafmas_g(:)     = 0.0
            stemmass_g(:)    = 0.0 ; rootmass_g(:)     = 0.0 ; litrmass_g(:)     = 0.0
            soilcmas_g(:)    = 0.0 ; veghght_g(:)      = 0.0 ; rootdpth_g(:)     = 0.0
            roottemp_g(:)    = 0.0 ; slai_g(:)         = 0.0 ; ch4WetSpec_G(:)   = 0.0
            WETFDYN_G(:)     = 0.0 ; ch4WetDyn_G(:)    = 0.0 ; ch4soills_g(:)    = 0.0
            rmatctem_g(:,:)  = 0.0 ; afrleaf_g(:,:)    = 0.0 ; afrstem_g(:,:)    = 0.0
            afrroot_g(:,:)   = 0.0 ; leaflitr_t(:,:)   = 0.0 ; tltrleaf_t(:,:)   = 0.0
            tltrstem_t(:,:)  = 0.0 ; tltrroot_t(:,:)   = 0.0 ; ailcg_t(:,:)      = 0.0
            ailcb_t(:,:)     = 0.0 ; afrleaf_t(:,:)    = 0.0 ; afrstem_t(:,:)    = 0.0
            afrroot_t(:,:)   = 0.0 ; veghght_t(:,:)    = 0.0 ; rootdpth_t(:,:)   = 0.0
            roottemp_t(:,:)  = 0.0 ; slai_t(:,:)       = 0.0 ; gleafmas_t(:,:)   = 0.0
            bleafmas_t(:,:)  = 0.0 ; stemmass_t(:,:)   = 0.0 ; rootmass_t(:,:)   = 0.0
            litrmass_t(:,:)  = 0.0 ; soilcmas_t(:,:)   = 0.0 ; emit_co2_t(:,:)   = 0.0
            rmatctem_t(:,:,:)= 0.0 ; vgbiomas_ns_g(:)  = 0.0 ; vgbiomas_s_g(:)   = 0.0
            bnf_g(:)         = 0.0 ; gleafmas_ns_g(:)  = 0.0 ; gleafmas_s_g(:)   = 0.0
            stemmass_ns_g(:) = 0.0 ; stemmass_s_g(:)   = 0.0 ; rootmass_ns_g(:)  = 0.0
            rootmass_s_g(:)  = 0.0 ; leafns2s_g(:)     = 0.0 ; stemns2s_g(:)     = 0.0
            rootns2s_g(:)    = 0.0 ; re_alloc_s2l_g(:) = 0.0 ; re_alloc_r2l_g(:) = 0.0
            re_alloc_sr2l_g(:)=0.0 ; bnf_anthrop_g(:)  = 0.0 ; bnf_natural_g(:)  = 0.0
            nh4_mass_g(:)    = 0.0 ; no3_mass_g(:)     = 0.0 ; nitrif_g(:)       = 0.0
            no_nit_g(:)      = 0.0 ; no_denit_g(:)     = 0.0 ; no_nitdenit_g(:)  = 0.0
            n2o_nit_g(:)     = 0.0 ; n2o_denit_g(:)    = 0.0 ; n2o_nitdenit_g(:) = 0.0
            n2_denit_g(:)    = 0.0 ; nvol_g(:)         = 0.0 ; nleach_g(:)       = 0.0
            appl_fert_g(:)   = 0.0 ; ndep_nh4_g(:)     = 0.0 ; ndep_no3_g(:)     = 0.0
            ngleafmas_g(:)   = 0.0 ; ngleafmas_ns_g(:) = 0.0 ; ngleafmas_s_g(:)  = 0.0
            nbleafmas_g(:)   = 0.0 ; nstemmass_g(:)    = 0.0 ; nstemmass_ns_g(:) = 0.0
            nstemmass_s_g(:) = 0.0 ; nrootmass_g(:)    = 0.0 ; nrootmass_ns_g(:) = 0.0
            nrootmass_s_g(:) = 0.0 ; nlitrmass_g(:)    = 0.0 ; soilnmas_g(:)     = 0.0
            ndemand_wp_g(:)  = 0.0 ; ndemand_wp_npp_g(:)= 0.0 ;nuptake_p_nh4_g(:)= 0.0
            nuptake_p_no3_g(:)=0.0 ; nuptake_a_actl_nh4_g(:) = 0.0 ; nuptake_a_actl_no3_g(:) = 0.0
            nalloc_l_g(:)    = 0.0 ; nalloc_s_g(:)     = 0.0 ; nalloc_r_g(:)     = 0.0
            nresorped_s_g(:) = 0.0 ; nresorped_r_g(:)  = 0.0 ; nre_alloc_s2l_g(:)= 0.0
            nre_alloc_r2l_g(:)= 0.0; nleafns2s_g(:)    = 0.0 ; nstemns2s_g(:)    = 0.0
            nrootns2s_g(:)   = 0.0 ; nlitr_l_g(:)      = 0.0 ; nlitr_s_g(:)      = 0.0
            nlitr_r_g(:)     = 0.0 ; gl2bl_grass_nflux_g(:) = 0.0
            c2n_l_g(:)       = 0.0 ; c2n_s_g(:)        = 0.0 ; c2n_r_g(:)        = 0.0
            c2n_wp_g(:)      = 0.0 ; c2n_litr_g(:)     = 0.0 ; c2n_humus_g(:)    = 0.0
            nhumtrs_g(:)     = 0.0 ; nmineral_litr_g(:)= 0.0 ; nmineral_humus_g(:)=0.0
            nimmobil_nh4_g(:)= 0.0 ; nimmobil_no3_g(:) = 0.0 ; nvgbiomas_g(:)    = 0.0
            fNnetland_g(:)   = 0.0


        !>Then some unit conversions:

        !! We want to go from umol CO2/m2/s to kg C/m2/s so:
        !! umolCO2/m2/s * mol/10^6umol * mol C/ molCO2 * 12.01 g C / mol C * 1 kg/ 1000g = kgC/m2/s
        !! umolCO2/m2/s * 1.201E-8 = kgC/m2/s
        !! convertkgC = 1.201E-8

        do 10 i = 1,nltest
            do 20 m = 1 , nmtest

                nppmossrow(i,m)=nppmossrow(i,m)*convertkgC
                armossrow(i,m)=armossrow(i,m)*convertkgC

                do 30 j=1,icc
                    if (fcancmxrow(i,m,j) .gt.0.0) then

                        gppvegrow(i,m,j)=gppvegrow(i,m,j)*convertkgC
                        nppvegrow(i,m,j)=nppvegrow(i,m,j)*convertkgC
                        nepvegrow(i,m,j)=nepvegrow(i,m,j)*convertkgC
                        nbpvegrow(i,m,j)=nbpvegrow(i,m,j)*convertkgC
                        hetroresvegrow(i,m,j)=hetroresvegrow(i,m,j)*convertkgC
                        autoresvegrow(i,m,j)=autoresvegrow(i,m,j)*convertkgC
                        litresvegrow(i,m,j)=litresvegrow(i,m,j)*convertkgC
                        soilcresvegrow(i,m,j)=soilcresvegrow(i,m,j)*convertkgC

                    end if

    30          continue ! icc

                !>Now for the bare fraction of the grid cell.
                hetroresvegrow(i,m,iccp1)= hetroresvegrow(i,m,iccp1)*convertkgC
                litresvegrow(i,m,iccp1)  = litresvegrow(i,m,iccp1)*convertkgC
                soilcresvegrow(i,m,iccp1)= soilcresvegrow(i,m,iccp1)*convertkgC
                nepvegrow(i,m,iccp1)     = nepvegrow(i,m,iccp1)*convertkgC
                nbpvegrow(i,m,iccp1)     = nbpvegrow(i,m,iccp1)*convertkgC

                npprow(i,m)       = npprow(i,m)*convertkgC
                gpprow(i,m)       = gpprow(i,m)*convertkgC
                neprow(i,m)       = neprow(i,m)*convertkgC
                nbprow(i,m)       = nbprow(i,m)*convertkgC
                lucemcomrow(i,m)  = lucemcomrow(i,m)*convertkgC
                lucltrinrow(i,m)  = lucltrinrow(i,m)*convertkgC
                lucsocinrow(i,m)  = lucsocinrow(i,m)*convertkgC
                hetroresrow(i,m)  = hetroresrow(i,m)*convertkgC
                autoresrow(i,m)   = autoresrow(i,m)*convertkgC
                litresrow(i,m)    = litresrow(i,m)*convertkgC
                socresrow(i,m)    = socresrow(i,m)*convertkgC
                ch4WetSpecrow(i,m)= ch4WetSpecrow(i,m)*convertkgC * wtCH4 / 12.01 ! convert from umolch4/m2/s to kg CH4/ m2 /s
                ch4WetDynrow(i,m) = ch4WetDynrow(i,m)*convertkgC * wtCH4 / 12.01 ! convert from umolch4/m2/s to kg CH4/ m2 /s
                ch4soillsrow(i,m) = ch4soillsrow(i,m)*convertkgC * wtCH4 / 12.01 ! convert from umolch4/m2/s to kg CH4/ m2 /s

    20      continue
    10  continue

        !>Aggregate to the tile avg vars:
        do 60 i=1,nltest
            do 70 m=1,nmtest
                barefrac = 1.0
                do j=1,icc
                    barefrac = barefrac - fcancmxrow(i,m,j)
                    leaflitr_t(i,m)= leaflitr_t(i,m)+leaflitrrow(i,m,j)*fcancmxrow(i,m,j)
                    tltrleaf_t(i,m)= tltrleaf_t(i,m)+tltrleafrow(i,m,j)*fcancmxrow(i,m,j)
                    tltrstem_t(i,m)= tltrstem_t(i,m)+tltrstemrow(i,m,j)*fcancmxrow(i,m,j)
                    tltrroot_t(i,m)= tltrroot_t(i,m)+tltrrootrow(i,m,j)*fcancmxrow(i,m,j)
                    veghght_t(i,m) = veghght_t(i,m)+veghghtrow(i,m,j)*fcancmxrow(i,m,j)
                    rootdpth_t(i,m)= rootdpth_t(i,m)+rootdpthrow(i,m,j)*fcancmxrow(i,m,j)
                    roottemp_t(i,m)= roottemp_t(i,m)+roottemprow(i,m,j)*fcancmxrow(i,m,j)
                    slai_t(i,m)    = slai_t(i,m)+slairow(i,m,j)*fcancmxrow(i,m,j)
                    afrleaf_t(i,m) = afrleaf_t(i,m)+afrleafrow(i,m,j)*fcancmxrow(i,m,j)
                    afrstem_t(i,m) = afrstem_t(i,m)+afrstemrow(i,m,j)*fcancmxrow(i,m,j)
                    afrroot_t(i,m) = afrroot_t(i,m)+afrrootrow(i,m,j)*fcancmxrow(i,m,j)
                    ailcg_t(i,m)   = ailcg_t(i,m)+ailcgrow(i,m,j)*fcancmxrow(i,m,j)
                    ailcb_t(i,m)   = ailcb_t(i,m)+ailcbrow(i,m,j)*fcancmxrow(i,m,j)
                    leafns2s_t(i,m)     = leafns2s_t(i,m)     + leafns2srow(i,m,j)      *fcancmxrow(i,m,j)
                    stemns2s_t(i,m)     = stemns2s_t(i,m)     + stemns2srow(i,m,j)      *fcancmxrow(i,m,j)
                    rootns2s_t(i,m)     = rootns2s_t(i,m)     + rootns2srow(i,m,j)      *fcancmxrow(i,m,j)
                    re_alloc_s2l_t(i,m) = re_alloc_s2l_t(i,m) + re_alloc_s2lrow(i,m,j)  *fcancmxrow(i,m,j)
                    re_alloc_r2l_t(i,m) = re_alloc_r2l_t(i,m) + re_alloc_r2lrow(i,m,j)  *fcancmxrow(i,m,j)
                    re_alloc_sr2l_t(i,m)= re_alloc_sr2l_t(i,m)+ re_alloc_sr2lrow(i,m,j) *fcancmxrow(i,m,j)
                    gleafmas_t(i,m)     = gleafmas_t(i,m)     + gleafmasrow(i,m,j)      *fcancmxrow(i,m,j)
                    gleafmas_ns_t(i,m)  = gleafmas_ns_t(i,m)  + gleafmasnsrow(i,m,j)    *fcancmxrow(i,m,j)
                    gleafmas_s_t(i,m)   = gleafmas_s_t(i,m)   + gleafmassrow(i,m,j)     *fcancmxrow(i,m,j)
                    vgbiomas_t(i,m)     = vgbiomas_t(i,m)     + vgbiomas_vegrow(i,m,j)  *fcancmxrow(i,m,j)
                    vgbiomas_ns_t(i,m)  = vgbiomas_ns_t(i,m)  + vgbiomasns_vegrow(i,m,j)*fcancmxrow(i,m,j)
                    vgbiomas_s_t(i,m)   = vgbiomas_s_t(i,m)   + vgbiomass_vegrow(i,m,j) *fcancmxrow(i,m,j)
                    bleafmas_t(i,m)     = bleafmas_t(i,m)     + bleafmasrow(i,m,j)      *fcancmxrow(i,m,j)
                    stemmass_t(i,m)     = stemmass_t(i,m)     + stemmassrow(i,m,j)      *fcancmxrow(i,m,j)
                    stemmass_ns_t(i,m)  = stemmass_ns_t(i,m)  + stemmassnsrow(i,m,j)    *fcancmxrow(i,m,j)
                    stemmass_s_t(i,m)   = stemmass_s_t(i,m)   + stemmasssrow(i,m,j)     *fcancmxrow(i,m,j)
                    rootmass_t(i,m)     = rootmass_t(i,m)     + rootmassrow(i,m,j)      *fcancmxrow(i,m,j)
                    rootmass_ns_t(i,m)  = rootmass_ns_t(i,m)  + rootmassnsrow(i,m,j)    *fcancmxrow(i,m,j)
                    rootmass_s_t(i,m)   = rootmass_s_t(i,m)   + rootmasssrow(i,m,j)     *fcancmxrow(i,m,j)
                    litrmass_t(i,m)     = litrmass_t(i,m)     + litrmassrow(i,m,j)      *fcancmxrow(i,m,j)
                    soilcmas_t(i,m)     = soilcmas_t(i,m)     + soilcmasrow(i,m,j)      *fcancmxrow(i,m,j)
                    emit_co2_t(i,m)     = emit_co2_t(i,m)     + emit_co2row(i,m,j)      *fcancmxrow(i,m,j)
                    emit_ch4_t(i,m)     = emit_ch4_t(i,m)     + emit_ch4row(i,m,j)      *fcancmxrow(i,m,j)
                    smfuncveg_t(i,m)    = smfuncveg_t(i,m)    + smfuncvegrow(i,m,j)     *fcancmxrow(i,m,j)
                    if (Ncycle_on) then
                       nh4_mass_t(i,m)     = nh4_mass_t(i,m)      + nh4_massrow(i,m,j)    *fcancmxrow(i,m,j)
                       no3_mass_t(i,m)     = no3_mass_t(i,m)      + no3_massrow(i,m,j)    *fcancmxrow(i,m,j)
                       appl_fert_t(i,m)    = appl_fert_t(i,m)     + appl_fertrow(i,m,j)   *fcancmxrow(i,m,j)
                       ndep_nh4_t(i,m)     = ndep_nh4_t(i,m)      + ndep_nh4row(i,m,j)    *fcancmxrow(i,m,j)
                       ndep_no3_t(i,m)     = ndep_no3_t(i,m)      + ndep_no3row(i,m,j)    *fcancmxrow(i,m,j)
                       ngleafmas_t(i,m)    = ngleafmas_t(i,m)     + ngleafmasrow(i,m,j)   *fcancmxrow(i,m,j)
                       ngleafmas_ns_t(i,m) = ngleafmas_ns_t(i,m)  + ngleafmasnsrow(i,m,j) *fcancmxrow(i,m,j)
                       ngleafmas_s_t(i,m)  = ngleafmas_s_t(i,m)   + ngleafmassrow(i,m,j)  *fcancmxrow(i,m,j)
                       nbleafmas_t(i,m)    = nbleafmas_t(i,m)     + nbleafmasrow(i,m,j)   *fcancmxrow(i,m,j)
                       nstemmass_t(i,m)    = nstemmass_t(i,m)     + nstemmassrow(i,m,j)   *fcancmxrow(i,m,j)
                       nstemmass_ns_t(i,m) = nstemmass_ns_t(i,m)  + nstemmassnsrow(i,m,j) *fcancmxrow(i,m,j)
                       nstemmass_s_t(i,m)  = nstemmass_s_t(i,m)   + nstemmasssrow(i,m,j)  *fcancmxrow(i,m,j)
                       nrootmass_t(i,m)    = nrootmass_t(i,m)     + nrootmassrow(i,m,j)   *fcancmxrow(i,m,j)
                       nrootmass_ns_t(i,m) = nrootmass_ns_t(i,m)  + nrootmassnsrow(i,m,j) *fcancmxrow(i,m,j)
                       nrootmass_s_t(i,m)  = nrootmass_s_t(i,m)   + nrootmasssrow(i,m,j)  *fcancmxrow(i,m,j)
                       if (c2nveg_lrow(i,m,j) .lt.1000.) c2n_l_t(i,m) = c2n_l_t(i,m) + c2nveg_lrow(i,m,j) *fcancmxrow(i,m,j)
                       if (c2nveg_srow(i,m,j) .lt.1000.) c2n_s_t(i,m) = c2n_s_t(i,m) + c2nveg_srow(i,m,j) *fcancmxrow(i,m,j)
                       if (c2nveg_rrow(i,m,j) .lt.1000.) c2n_r_t(i,m) = c2n_r_t(i,m) + c2nveg_rrow(i,m,j) *fcancmxrow(i,m,j)
                       if (c2nveg_wprow(i,m,j).lt.1000.) c2n_wp_t(i,m)= c2n_wp_t(i,m)+ c2nveg_wprow(i,m,j)*fcancmxrow(i,m,j)
                       if (c2nveg_litrrow(i,m,j) .lt.1000.) c2n_litr_t(i,m) = c2n_litr_t(i,m) + c2nveg_litrrow(i,m,j) *fcancmxrow(i,m,j)
                       if (c2nveg_humusrow(i,m,j).lt.1000.) c2n_humus_t(i,m)= c2n_humus_t(i,m)+ c2nveg_humusrow(i,m,j)*fcancmxrow(i,m,j)
                       nlitrmass_t(i,m)    = nlitrmass_t(i,m)     + nlitrmassrow(i,m,j)    *fcancmxrow(i,m,j)
                       soilnmas_t(i,m)     = soilnmas_t(i,m)      + soilnmasrow(i,m,j)     *fcancmxrow(i,m,j)
                       nvgbiomas_t(i,m)    = nvgbiomas_t(i,m)     + nvgbiomas_vegrow(i,m,j)*fcancmxrow(i,m,j)
                       ndemand_wp_t(i,m)   = ndemand_wp_t(i,m)    + ndemand_wprow(i,m)     *fcancmxrow(i,m,j)
                    endif !for Ncycle_on

                    do k=1,ignd
                       rmatctem_t(i,m,k)= rmatctem_t(i,m,k)+rmatctemrow(i,m,j,k)*fcancmxrow(i,m,j)
                    enddo

                enddo !icc

                if (Ncycle_on) then
                  bnf_t(i,m)         = bnfrow(i,m)
                  bnf_anthrop_t(i,m) = bnf_anthroprow(i,m)
                  bnf_natural_t(i,m) = bnf_naturalrow(i,m)
                  nitrif_t(i,m)      = nitrifrow(i,m)
                  no_nit_t(i,m)      = no_nitrow(i,m)
                  no_denit_t(i,m)    = no_denitrow(i,m)
                  no_nitdenit_t(i,m) = no_nitdenitrow(i,m)
                  n2o_nit_t(i,m)     = n2o_nitrow(i,m)
                  n2o_denit_t(i,m)   = n2o_denitrow(i,m)
                  n2o_nitdenit_t(i,m)= n2o_nitdenitrow(i,m)
                  n2_denit_t(i,m)    = n2_denitrow(i,m)
                  nvol_t(i,m)        = nvolrow(i,m)
                  nleach_t(i,m)      = nleachrow(i,m)
                  ndemand_wp_npp_t(i,m)     = ndemand_wp_npprow(i,m)
                  nuptake_p_nh4_t(i,m)      = nuptake_p_nh4row(i,m)
                  nuptake_p_no3_t(i,m)      = nuptake_p_no3row(i,m)
                  nuptake_a_actl_nh4_t(i,m) = nuptake_a_actl_nh4row(i,m)
                  nuptake_a_actl_no3_t(i,m) = nuptake_a_actl_no3row(i,m)
                  nalloc_l_t(i,m)     = nalloc_lrow(i,m)
                  nalloc_s_t(i,m)     = nalloc_srow(i,m)
                  nalloc_r_t(i,m)     = nalloc_rrow(i,m)
                  nresorped_s_t(i,m)  = nresorped_srow(i,m)
                  nresorped_r_t(i,m)  = nresorped_rrow(i,m)
                  nre_alloc_s2l_t(i,m)= nre_alloc_s2lrow(i,m)
                  nre_alloc_r2l_t(i,m)= nre_alloc_r2lrow(i,m)
                  nleafns2s_t(i,m)    = nleafns2srow(i,m)
                  nstemns2s_t(i,m)    = nstemns2srow(i,m)
                  nrootns2s_t(i,m)    = nrootns2srow(i,m)
                  nlitr_l_t(i,m)      = nlitr_lrow(i,m)
                  nlitr_s_t(i,m)      = nlitr_srow(i,m)
                  nlitr_r_t(i,m)      = nlitr_rrow(i,m)
                  gl2bl_grass_nflux_t(i,m) = gl2bl_grass_nflux_gavgrow(i,m)
                  nhumtrs_t(i,m)      = nhumtrsrow(i,m)
                  nmineral_litr_t(i,m)= nmineral_litrrow(i,m)
                  nmineral_humus_t(i,m)=nmineral_humusrow(i,m)
                  nimmobil_nh4_t(i,m) = nimmobil_nh4row(i,m)
                  nimmobil_no3_t(i,m) = nimmobil_no3row(i,m)
                  fNnetland_t(i,m)    = fNnetlandrow(i,m)
                endif !for Ncycle_on

                !>Do the bare ground also:
                litrmass_t(i,m)     = litrmass_t(i,m)    + litrmassrow(i,m,iccp1) *barefrac
                soilcmas_t(i,m)     = soilcmas_t(i,m)    + soilcmasrow(i,m,iccp1) *barefrac
                if (Ncycle_on) then
                  nh4_mass_t(i,m)     = nh4_mass_t(i,m)    + nh4_massrow(i,m,iccp1) *barefrac
                  no3_mass_t(i,m)     = no3_mass_t(i,m)    + no3_massrow(i,m,iccp1) *barefrac
                  nlitrmass_t(i,m)    = nlitrmass_t(i,m)   + nlitrmassrow(i,m,iccp1)*barefrac
                  soilnmas_t(i,m)     = soilnmas_t(i,m)    + soilnmasrow(i,m,iccp1) *barefrac
                  bnf_t(i,m)          = bnf_t(i,m)         + bnfvegrow(i,m,iccp1)   *barefrac
                  nitrif_t(i,m)       = nitrif_t(i,m)      + nitrifvegrow(i,m,iccp1)*barefrac
                  no_nit_t(i,m)       = no_nit_t(i,m)      + no_nitvegrow(i,m,iccp1)*barefrac
                  no_denit_t(i,m)     = no_denit_t(i,m)    + no_denitvegrow(i,m,iccp1)    *barefrac
                  no_nitdenit_t(i,m)  = no_nitdenit_t(i,m) + no_nitdenitvegrow(i,m,iccp1) *barefrac
                  n2o_nit_t(i,m)      = n2o_nit_t(i,m)     + n2o_nitvegrow(i,m,iccp1)     *barefrac
                  n2o_denit_t(i,m)    = n2o_denit_t(i,m)   + n2o_denitvegrow(i,m,iccp1)   *barefrac
		              n2o_nitdenit_t(i,m) = n2o_nitdenit_t(i,m)+ n2o_nitdenitvegrow(i,m,iccp1)*barefrac
                  n2_denit_t(i,m)     = n2_denit_t(i,m)    + n2_denitvegrow(i,m,iccp1)    *barefrac
                  nvol_t(i,m)         = nvol_t(i,m)        + nvolvegrow(i,m,iccp1)        *barefrac
                  nleach_t(i,m)       = nleach_t(i,m)      + nleachvegrow(i,m,iccp1)      *barefrac
                  appl_fert_t(i,m)    = appl_fert_t(i,m)   + appl_fertrow(i,m,iccp1)      *barefrac
                  ndep_nh4_t(i,m)     = ndep_nh4_t(i,m)    + ndep_nh4row(i,m,iccp1)       *barefrac
                  ndep_no3_t(i,m)     = ndep_no3_t(i,m)    + ndep_no3row(i,m,iccp1)       *barefrac
                  if (c2nveg_litrrow(i,m,iccp1) .lt. 1000.) c2n_litr_t(i,m) = &
                                              c2n_litr_t(i,m) + c2nveg_litrrow(i,m,iccp1) *barefrac
                  if (c2nveg_humusrow(i,m,iccp1).lt. 1000.) c2n_humus_t(i,m)= &
                                              c2n_humus_t(i,m)+ c2nveg_humusrow(i,m,iccp1)*barefrac
                  nhumtrs_t(i,m)      = nhumtrs_t(i,m)     + nhumtrsvegrow(i,m,iccp1)     *barefrac
                  nmineral_litr_t(i,m)= nmineral_litr_t(i,m)+ nmineralveg_litrrow(i,m,iccp1)   *barefrac
                  nmineral_humus_t(i,m)= nmineral_humus_t(i,m)+ nmineralveg_humusrow(i,m,iccp1)*barefrac
                  nimmobil_nh4_t(i,m) = nimmobil_nh4_t(i,m)+ nimmobilveg_nh4row(i,m,iccp1)*barefrac
                  nimmobil_no3_t(i,m) = nimmobil_no3_t(i,m)+ nimmobilveg_no3row(i,m,iccp1)*barefrac
                  fNnetland_t(i,m)    = fNnetland_t(i,m)   + fNnetlandvegrow(i,m,iccp1)   *barefrac
                endif !for Ncycle_on

                !>Calculation of grid averaged variables

                gpp_g(i)      = gpp_g(i)      + gpprow(i,m)*FAREROT(i,m)
                npp_g(i)      = npp_g(i)      + npprow(i,m)*FAREROT(i,m)
                nep_g(i)      = nep_g(i)      + neprow(i,m)*FAREROT(i,m)
                nbp_g(i)      = nbp_g(i)      + nbprow(i,m)*FAREROT(i,m)
                autores_g(i)  = autores_g(i)  + autoresrow(i,m)*FAREROT(i,m)
                hetrores_g(i) = hetrores_g(i) + hetroresrow(i,m)*FAREROT(i,m)
                litres_g(i)   = litres_g(i)   + litresrow(i,m)*FAREROT(i,m)
                socres_g(i)   = socres_g(i)   + socresrow(i,m)*FAREROT(i,m)
                dstcemls_g(i) = dstcemls_g(i) + dstcemlsrow(i,m)*FAREROT(i,m)
                dstcemls3_g(i)= dstcemls3_g(i)+ dstcemls3row(i,m)*FAREROT(i,m)
                litrfall_g(i) = litrfall_g(i) + litrfallrow(i,m)*FAREROT(i,m)
                humiftrs_g(i) = humiftrs_g(i) + humiftrsrow(i,m)*FAREROT(i,m)
                rml_g(i)      = rml_g(i)      + rmlrow(i,m)*FAREROT(i,m)
                rms_g(i)      = rms_g(i)      + rmsrow(i,m)*FAREROT(i,m)
                rmr_g(i)      = rmr_g(i)      + rmrrow(i,m)*FAREROT(i,m)
                rg_g(i)       = rg_g(i)       + rgrow(i,m) *FAREROT(i,m)
                leaflitr_g(i) = leaflitr_g(i) + leaflitr_t(i,m)*FAREROT(i,m)
                tltrleaf_g(i) = tltrleaf_g(i) + tltrleaf_t(i,m)*FAREROT(i,m)
                tltrstem_g(i) = tltrstem_g(i) + tltrstem_t(i,m)*FAREROT(i,m)
                tltrroot_g(i) = tltrroot_g(i) + tltrroot_t(i,m)*FAREROT(i,m)
                slai_g(i)     = slai_g(i)     + slai_t(i,m)*FAREROT(i,m)
                ailcg_g(i)    = ailcg_g(i)    + ailcg_t(i,m)*FAREROT(i,m)
                ailcb_g(i)    = ailcb_g(i)    + ailcb_t(i,m)*FAREROT(i,m)
                vgbiomas_g(i)     = vgbiomas_g(i)     + vgbiomasrow(i,m)*FAREROT(i,m)
                vgbiomas_ns_g(i)  = vgbiomas_ns_g(i)  + vgbiomasnsrow(i,m)*FAREROT(i,m)
                vgbiomas_s_g(i)   = vgbiomas_s_g(i)   + vgbiomassrow(i,m)*FAREROT(i,m)
                veghght_g(i)      = veghght_g(i)      + veghght_t(i,m)*FAREROT(i,m)
                gavglai_g(i)      = gavglai_g(i)      + gavglairow(i,m)*FAREROT(i,m)
                gavgltms_g(i)     = gavgltms_g(i)     + gavgltmsrow(i,m)*FAREROT(i,m)
                gavgscms_g(i)     = gavgscms_g(i)     + gavgscmsrow(i,m)*FAREROT(i,m)
                totcmass_g(i)     = vgbiomas_g(i)     + gavgltms_g(i) + gavgscms_g(i)
                leafns2s_g(i)     = leafns2s_g(i)     + leafns2s_t(i,m)*FAREROT(i,m)
                stemns2s_g(i)     = stemns2s_g(i)     + stemns2s_t(i,m)*FAREROT(i,m)
                rootns2s_g(i)     = rootns2s_g(i)     + rootns2s_t(i,m)*FAREROT(i,m)
                re_alloc_s2l_g(i) = re_alloc_s2l_g(i) + re_alloc_s2l_t(i,m)*FAREROT(i,m)
                re_alloc_r2l_g(i) = re_alloc_r2l_g(i) + re_alloc_r2l_t(i,m)*FAREROT(i,m)
                re_alloc_sr2l_g(i)= re_alloc_sr2l_g(i)+ re_alloc_sr2l_t(i,m)*FAREROT(i,m)
                gleafmas_g(i)     = gleafmas_g(i)     + gleafmas_t(i,m)*FAREROT(i,m)
                gleafmas_ns_g(i)  = gleafmas_ns_g(i)  + gleafmas_ns_t(i,m)*FAREROT(i,m)
                gleafmas_s_g(i)   = gleafmas_s_g(i)   + gleafmas_s_t(i,m)*FAREROT(i,m)
                bleafmas_g(i)     = bleafmas_g(i)     + bleafmas_t(i,m)*FAREROT(i,m)
                stemmass_g(i)     = stemmass_g(i)     + stemmass_t(i,m)*FAREROT(i,m)
                stemmass_ns_g(i)  = stemmass_ns_g(i)  + stemmass_ns_t(i,m)*FAREROT(i,m)
                stemmass_s_g(i)   = stemmass_s_g(i)   + stemmass_s_t(i,m)*FAREROT(i,m)
                rootmass_g(i)     = rootmass_g(i)     + rootmass_t(i,m)*FAREROT(i,m)
                rootmass_ns_g(i)  = rootmass_ns_g(i)  + rootmass_ns_t(i,m)*FAREROT(i,m)
                rootmass_s_g(i)   = rootmass_s_g(i)   + rootmass_s_t(i,m)*FAREROT(i,m)
                rootdpth_g(i)     = rootdpth_g(i)     + rootdpth_t(i,m)*FAREROT(i,m)
                roottemp_g(i)     = roottemp_g(i)     + roottemp_t(i,m)*FAREROT(i,m)
                litrmass_g(i)     = litrmass_g(i)     + litrmass_t(i,m)*FAREROT(i,m)
                soilcmas_g(i)     = soilcmas_g(i)     + soilcmas_t(i,m)*FAREROT(i,m)
                burnfrac_g(i)     = burnfrac_g(i)     + burnfracrow(i,m)*FAREROT(i,m)
                smfuncveg_g(i)    = smfuncveg_g(i)    + smfuncveg_t(i,m)*FAREROT(i,m)
                lucemcom_g(i)     = lucemcom_g(i)     + lucemcomrow(i,m)*FAREROT(i,m)
                lucltrin_g(i)     = lucltrin_g(i)     + lucltrinrow(i,m)*FAREROT(i,m)
                lucsocin_g(i)     = lucsocin_g(i)     + lucsocinrow(i,m)*FAREROT(i,m)
                ch4WetSpec_g(i)   = ch4WetSpec_g(i)   + ch4WetSpecrow(i,m)*farerot(i,m)
                wetfdyn_g(i)      = wetfdyn_g(i)      + wetfdynrow(i,m)*farerot(i,m)
                ch4WetDyn_g(i)    = ch4WetDyn_g(i)    + ch4WetDynrow(i,m)*farerot(i,m)
                ch4soills_g(i)    = ch4soills_g(i)    + ch4soillsrow(i,m)*farerot(i,m)
                emit_co2_g(i)     = emit_co2_g(i)     + emit_co2_t(i,m)*FAREROT(i,m)
                emit_ch4_g(i)     = emit_ch4_g(i)     + emit_ch4_t(i,m)*FAREROT(i,m)
                ! nppmoss_g(i)  = nppmoss_g(i) +nppmossrow(i,m)*FAREROT(i,m)
                ! armoss_g(i)   = armoss_g(i) + armossrow(i,m)*FAREROT(i,m)
                if (Ncycle_on) then
                    bnf_g(i)          = bnf_g(i)          + bnf_t(i,m)         *FAREROT(i,m)
                    bnf_anthrop_g(i)  = bnf_anthrop_g(i)  + bnf_anthrop_t(i,m) *FAREROT(i,m)
                    bnf_natural_g(i)  = bnf_natural_g(i)  + bnf_natural_t(i,m) *FAREROT(i,m)
                    nh4_mass_g(i)     = nh4_mass_g(i)     + nh4_mass_t(i,m)    *FAREROT(i,m)
                    no3_mass_g(i)     = no3_mass_g(i)     + no3_mass_t(i,m)    *FAREROT(i,m)
                    nlitrmass_g(i)    = nlitrmass_g(i)    + nlitrmass_t(i,m)   *FAREROT(i,m)
                    soilnmas_g(i)     = soilnmas_g(i)     + soilnmas_t(i,m)    *FAREROT(i,m)
                    ngleafmas_g(i)    = ngleafmas_g(i)    + ngleafmas_t(i,m)   *FAREROT(i,m)
                    ngleafmas_ns_g(i) = ngleafmas_ns_g(i) + ngleafmas_ns_t(i,m)*FAREROT(i,m)
                    ngleafmas_s_g(i)  = ngleafmas_s_g(i)  + ngleafmas_s_t(i,m) *FAREROT(i,m)
                    nbleafmas_g(i)    = nbleafmas_g(i)    + nbleafmas_t(i,m)   *FAREROT(i,m)
                    nstemmass_g(i)    = nstemmass_g(i)    + nstemmass_t(i,m)   *FAREROT(i,m)
                    nstemmass_ns_g(i) = nstemmass_ns_g(i) + nstemmass_ns_t(i,m)*FAREROT(i,m)
                    nstemmass_s_g(i)  = nstemmass_s_g(i)  + nstemmass_s_t(i,m) *FAREROT(i,m)
                    nrootmass_g(i)    = nrootmass_g(i)    + nrootmass_t(i,m)   *FAREROT(i,m)
                    nrootmass_ns_g(i) = nrootmass_ns_g(i) + nrootmass_ns_t(i,m)*FAREROT(i,m)
                    nrootmass_s_g(i)  = nrootmass_s_g(i)  + nrootmass_s_t(i,m) *FAREROT(i,m)
                    nvgbiomas_g(i)    = nvgbiomas_g(i)    + nvgbiomasrow(i,m)  *FAREROT(i,m)
                    c2n_l_g(i)        = c2n_l_g(i)        + c2n_l_t(i,m)       *FAREROT(i,m)
                    c2n_s_g(i)        = c2n_s_g(i)        + c2n_s_t(i,m)       *FAREROT(i,m)
                    c2n_r_g(i)        = c2n_r_g(i)        + c2n_r_t(i,m)       *FAREROT(i,m)
                    c2n_wp_g(i)       = c2n_wp_g(i)       + c2n_wp_t(i,m)      *FAREROT(i,m)
                    c2n_litr_g(i)     = c2n_litr_g(i)     + c2n_litr_t(i,m)    *FAREROT(i,m)
                    c2n_humus_g(i)    = c2n_humus_g(i)    + c2n_humus_t(i,m)   *FAREROT(i,m)
                    nitrif_g(i)       = nitrif_g(i)       + nitrif_t(i,m)      *FAREROT(i,m)
                    no_nit_g(i)       = no_nit_g(i)       + no_nit_t(i,m)      *FAREROT(i,m)
                    no_denit_g(i)     = no_denit_g(i)     + no_denit_t(i,m)    *FAREROT(i,m)
                    no_nitdenit_g(i)  = no_nitdenit_g(i)  + no_nitdenit_t(i,m) *FAREROT(i,m)
                    n2o_nit_g(i)      = n2o_nit_g(i)      + n2o_nit_t(i,m)     *FAREROT(i,m)
                    n2o_denit_g(i)    = n2o_denit_g(i)    + n2o_denit_t(i,m)   *FAREROT(i,m)
                    n2o_nitdenit_g(i) = n2o_nitdenit_g(i) + n2o_nitdenit_t(i,m)*FAREROT(i,m)
                    n2_denit_g(i)     = n2_denit_g(i)     + n2_denit_t(i,m)    *FAREROT(i,m)
                    nvol_g(i)         = nvol_g(i)         + nvol_t(i,m)        *FAREROT(i,m)
                    nleach_g(i)       = nleach_g(i)       + nleach_t(i,m)      *FAREROT(i,m)
                    appl_fert_g(i)    = appl_fert_g(i)    + appl_fert_t(i,m)   *FAREROT(i,m)
                    ndep_nh4_g(i)     = ndep_nh4_g(i)     + ndep_nh4_t(i,m)    *FAREROT(i,m)
                    ndep_no3_g(i)     = ndep_no3_g(i)     + ndep_no3_t(i,m)    *FAREROT(i,m)
                    ndemand_wp_g(i)   = ndemand_wp_g(i)   + ndemand_wp_t(i,m)  *FAREROT(i,m)
                    nuptake_p_nh4_g(i)= nuptake_p_nh4_g(i)+ nuptake_p_nh4_t(i,m)*FAREROT(i,m)
                    nuptake_p_no3_g(i)= nuptake_p_no3_g(i)+ nuptake_p_no3_t(i,m)*FAREROT(i,m)
                    nuptake_a_actl_nh4_g(i)= nuptake_a_actl_nh4_g(i) + nuptake_a_actl_nh4_t(i,m)*FAREROT(i,m)
                    nuptake_a_actl_no3_g(i)= nuptake_a_actl_no3_g(i) + nuptake_a_actl_no3_t(i,m)*FAREROT(i,m)
                    nalloc_l_g(i)     = nalloc_l_g(i)     + nalloc_l_t(i,m)    *FAREROT(i,m)
                    nalloc_s_g(i)     = nalloc_s_g(i)     + nalloc_s_t(i,m)    *FAREROT(i,m)
                    nalloc_r_g(i)     = nalloc_r_g(i)     + nalloc_r_t(i,m)    *FAREROT(i,m)
                    nresorped_s_g(i)  = nresorped_s_g(i)  + nresorped_s_t(i,m) *FAREROT(i,m)
                    nresorped_r_g(i)  = nresorped_r_g(i)  + nresorped_r_t(i,m) *FAREROT(i,m)
                    nre_alloc_s2l_g(i)= nre_alloc_s2l_g(i)+ nre_alloc_s2l_t(i,m)*FAREROT(i,m)
                    nre_alloc_r2l_g(i)= nre_alloc_r2l_g(i)+ nre_alloc_r2l_t(i,m)*FAREROT(i,m)
                    nlitr_l_g(i)      = nlitr_l_g(i)      + nlitr_l_t(i,m)     *FAREROT(i,m)
                    nlitr_s_g(i)      = nlitr_s_g(i)      + nlitr_s_t(i,m)     *FAREROT(i,m)
                    nlitr_r_g(i)      = nlitr_r_g(i)      + nlitr_r_t(i,m)     *FAREROT(i,m)
                    gl2bl_grass_nflux_g(i)= gl2bl_grass_nflux_g(i)+ &
                                            gl2bl_grass_nflux_t(i,m) *FAREROT(i,m)
                    nhumtrs_g(i)       = nhumtrs_g(i)       + nhumtrs_t(i,m)      *FAREROT(i,m)
                    nmineral_litr_g(i) = nmineral_litr_g(i) + nmineral_litr_t(i,m)*FAREROT(i,m)
                    nmineral_humus_g(i)= nmineral_humus_g(i)+ nmineral_humus_t(i,m)*FAREROT(i,m)
                    nimmobil_nh4_g(i)  = nimmobil_nh4_g(i)  + nimmobil_nh4_t(i,m) *FAREROT(i,m)
                    nimmobil_no3_g(i)  = nimmobil_no3_g(i)  + nimmobil_no3_t(i,m) *FAREROT(i,m)
                    fNnetland_g(i)     = fNnetland_g(i)     + fNnetland_t(i,m)    *FAREROT(i,m)
                endif !for Ncycle_on

                do k=1,ignd
                    rmatctem_g(i,k)=rmatctem_g(i,k)+rmatctem_t(i,m,k)*FAREROT(i,m)
                end do


    70              continue !nmtest
    60          continue !nltest

        i = 1 ! offline nltest is always 1.

        ! Prepare the timestamp for this timestep.
        timeStamp = (realyr - refyr) * 365. + real(iday) - 1.

        !>Write grid average values

        call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_d_g' ,timeStamp,'gpp', [gpp_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'leafns2s_d_g' ,timeStamp,'leafns2s', [leafns2s_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'stemns2s_d_g' ,timeStamp,'stemns2s', [stemns2s_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'rootns2s_d_g' ,timeStamp,'rootns2s', [rootns2s_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_s2l_d_g' ,timeStamp,'realloc_s2l', [re_alloc_s2l_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_r2l_d_g' ,timeStamp,'realloc_r2l', [re_alloc_r2l_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_sr2l_d_g' ,timeStamp,'realloc_sr2l', [re_alloc_sr2l_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'npp_d_g' ,timeStamp,'npp', [npp_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'nep_d_g' ,timeStamp,'nep', [nep_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'nbp_d_g' ,timeStamp,'nbp', [nbp_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'autores_d_g' ,timeStamp,'ra', [autores_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'hetrores_d_g' ,timeStamp,'rh', [hetrores_g(i)])
        if (transientOBSWETF .or. fixedYearOBSWETF .ne. -9999) then
          call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetSpec_d_g' ,timeStamp,'wetlandCH4spec',[ch4WetSpec_g(i)])
        end if
        call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetDyn_d_g' ,timeStamp,'wetlandCH4dyn',[ch4WetDyn_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4soills_d_g' ,timeStamp,'soilCH4cons',[ch4soills_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_ch4_d_g' ,timeStamp,'fFireCH4',[emit_ch4_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_d_g',timeStamp,'cLeaf',[gleafmas_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmasns_d_g',timeStamp,'cLeaf_ns',[gleafmas_ns_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmass_d_g',timeStamp,'cLeaf_s',[gleafmas_s_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_d_g',timeStamp,'cStem',[stemmass_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmassns_d_g',timeStamp,'cStem_ns',[stemmass_ns_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmasss_d_g',timeStamp,'cStem_s',[stemmass_s_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_d_g',timeStamp,'cRoot',[rootmass_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmassns_d_g',timeStamp,'cRoot_ns',[rootmass_ns_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmasss_d_g',timeStamp,'cRoot_s',[rootmass_s_g(i)])
        call writeOutput1D(lonLocalIndex,latLocalIndex,'ailcg_d_g',timeStamp,'lai',[ailcg_g(i)])
        if (Ncycle_on) then
           call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_d_g',timeStamp,'nLeaf',[ngleafmas_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmasns_d_g',timeStamp,'nLeaf_ns',[ngleafmas_ns_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmass_d_g',timeStamp,'nLeaf_s',[ngleafmas_s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nbleafmas_d_g',timeStamp,'nbLeaf',[nbleafmas_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_d_g',timeStamp,'nStem',[nstemmass_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmassns_d_g',timeStamp,'nStem_ns',[nstemmass_ns_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmasss_d_g',timeStamp,'nStem_s',[nstemmass_s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_d_g',timeStamp,'nRoot',[nrootmass_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmassns_d_g',timeStamp,'nRoot_ns',[nrootmass_ns_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmasss_d_g',timeStamp,'nRoot_s',[nrootmass_s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_d_g' ,timeStamp,'ndemand', [ndemand_wp_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_l_d_g' ,timeStamp,'c2n_l', [c2n_l_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_s_d_g' ,timeStamp,'c2n_s', [c2n_s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_r_d_g' ,timeStamp,'c2n_r', [c2n_r_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_wp_d_g' ,timeStamp,'c2n_wp', [c2n_wp_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_litr_d_g' ,timeStamp,'c2n_litr', [c2n_litr_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_humus_d_g' ,timeStamp,'c2n_humus', [c2n_humus_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nh4_mass_d_g',timeStamp,'nh4',[nh4_mass_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'no3_mass_d_g',timeStamp,'no3',[no3_mass_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitrmass_d_g',timeStamp,'nLitter',[nlitrmass_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'soilnmas_d_g',timeStamp,'nSoil',[soilnmas_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nvgbiomas_d_g',timeStamp,'nVeg',[nvgbiomas_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_d_g' ,timeStamp,'bnf', [bnf_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_anthrop_d_g' ,timeStamp,'bnf_anthrop', [bnf_anthrop_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_natural_d_g' ,timeStamp,'bnf_natural', [bnf_natural_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nitrif_d_g' ,timeStamp,'nitrif', [nitrif_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nit_d_g' ,timeStamp,'no_nit', [no_nit_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'no_denit_d_g' ,timeStamp,'no_denit', [no_denit_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nitdenit_d_g' ,timeStamp,'no', [no_nitdenit_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nit_d_g' ,timeStamp,'n2o_nit', [n2o_nit_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_denit_d_g' ,timeStamp,'n2o_denit', [n2o_denit_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nitdenit_d_g' ,timeStamp,'n2o', [n2o_nitdenit_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'n2_denit_d_g' ,timeStamp,'n2', [n2_denit_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nvol_d_g' ,timeStamp,'nvol', [nvol_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nleach_d_g' ,timeStamp,'nleach', [nleach_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'appl_fert_d_g' ,timeStamp,'nfer_nh4', [appl_fert_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_nh4_d_g' ,timeStamp,'ndep_nh4', [ndep_nh4_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_no3_d_g' ,timeStamp,'ndep_no3', [ndep_no3_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_nh4_d_g' ,timeStamp,'nuptake_p_nh4', [nuptake_p_nh4_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_no3_d_g' ,timeStamp,'nuptake_p_no3', [nuptake_p_no3_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_nh4_d_g' ,timeStamp,'nuptake_a_actl_nh4', [nuptake_a_actl_nh4_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_no3_d_g' ,timeStamp,'nuptake_a_actl_no3', [nuptake_a_actl_no3_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_l_d_g' ,timeStamp,'nalloc_l', [nalloc_l_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_s_d_g' ,timeStamp,'nalloc_s', [nalloc_s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_r_d_g' ,timeStamp,'nalloc_r', [nalloc_r_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_s_d_g' ,timeStamp,'nresorped_s', [nresorped_s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_r_d_g' ,timeStamp,'nresorped_r', [nresorped_r_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_s2l_d_g' ,timeStamp,'nre_alloc_s2l', [nre_alloc_s2l_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_r2l_d_g' ,timeStamp,'nre_alloc_r2l', [nre_alloc_r2l_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nleafns2s_d_g' ,timeStamp,'nleafns2s', [nleafns2s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemns2s_d_g' ,timeStamp,'nstemns2s', [nstemns2s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootns2s_d_g' ,timeStamp,'nrootns2s', [nrootns2s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_l_d_g' ,timeStamp,'nlitr_l', [nlitr_l_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_s_d_g' ,timeStamp,'nlitr_s', [nlitr_s_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_r_d_g' ,timeStamp,'nlitr_r', [nlitr_r_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'gl2bl_grass_nflux_d_g' ,timeStamp,'gl2bl_grass_nflux', [gl2bl_grass_nflux_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nhumtrs_d_g' ,timeStamp,'nhumtrs', [nhumtrs_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_litr_d_g' ,timeStamp,'nmineral_litr', [nmineral_litr_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_humus_d_g' ,timeStamp,'nmineral_humus', [nmineral_humus_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_nh4_d_g' ,timeStamp,'nimmobil_nh4', [nimmobil_nh4_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_no3_d_g' ,timeStamp,'nimmobil_no3', [nimmobil_no3_g(i)])
           call writeOutput1D(lonLocalIndex,latLocalIndex,'fNnetland_d_g' ,timeStamp,'fNnetland', [fNnetland_g(i)])
        endif

        if (doperpftoutput) then
!           do m=1,nmtest
            if (nmtest > 1) then
                print*,'Per PFT and per tile outputs together not implemented yet'
            else
                m = 1
                call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_d',timeStamp,'cLeaf',[gleafmasrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_ns_d',timeStamp,'cLeaf_ns',[gleafmasnsrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_s_d',timeStamp,'cLeaf_s',[gleafmassrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_d',timeStamp,'cStem',[stemmassrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_ns_d',timeStamp,'cStem_ns',[stemmassnsrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_s_d',timeStamp,'cStem_s',[stemmasssrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_d',timeStamp,'cRoot',[rootmassrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_ns_d',timeStamp,'cRoot_ns',[rootmassnsrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_s_d',timeStamp,'cRoot_s',[rootmasssrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'leafns2s_d',timeStamp,'leafns2s',[leafns2srow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'stemns2s_d',timeStamp,'stemns2s',[stemns2srow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rootns2s_d',timeStamp,'rootns2s',[rootns2srow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_s2l_d',timeStamp,'realloc_s2l',[re_alloc_s2lrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_r2l_d',timeStamp,'realloc_r2l',[re_alloc_r2lrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_sr2l_d',timeStamp,'realloc_sr2l',[re_alloc_sr2lrow(i,m,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'ailcg_d',timeStamp,'lai',[ailcgrow(i,m,:)])
                if (Ncycle_on) then
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_d',timeStamp,'nLeaf',[ngleafmasrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_ns_d',timeStamp,'nLeaf_ns',[ngleafmasnsrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_s_d',timeStamp,'nLeaf_s',[ngleafmassrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nbleafmas_d',timeStamp,'nbLeaf',[nbleafmasrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_d',timeStamp,'nStem',[nstemmassrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_ns_d',timeStamp,'nStem_ns',[nstemmassnsrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_s_d',timeStamp,'nStem_s',[nstemmasssrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_d',timeStamp,'nRoot',[nrootmassrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_ns_d',timeStamp,'nRoot_ns',[nrootmassnsrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_s_d',timeStamp,'nRoot_s',[nrootmasssrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nvgbiomas_d',timeStamp,'nVeg',[nvgbiomas_vegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_d',timeStamp,'ndemand',[ndemandveg_wprow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_npp_d',timeStamp,'ndemand_npp',[ndemandveg_wp_npprow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_l_d' ,timeStamp,'c2n_l', [c2nveg_lrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_s_d' ,timeStamp,'c2n_s', [c2nveg_srow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_r_d' ,timeStamp,'c2n_r', [c2nveg_rrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_wp_d' ,timeStamp,'c2n_wp', [c2nveg_wprow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_litr_d' ,timeStamp,'c2n_litr', [c2nveg_litrrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_humus_d' ,timeStamp,'c2n_humus', [c2nveg_humusrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nh4_mass_d',timeStamp,'nh4',[nh4_massrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitrmass_d',timeStamp,'nLitter',[nlitrmassrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'soilnmas_d',timeStamp,'nSoil',[soilnmasrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_d',timeStamp,'bnf',[bnfvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nitrif_d',timeStamp,'nitrif',[nitrifvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nit_d',timeStamp,'no_nit',[no_nitvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'no_denit_d',timeStamp,'no_denit',[no_denitvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nitdenit_d',timeStamp,'no',[no_nitdenitvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nit_d',timeStamp,'n2o_nit',[n2o_nitvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_denit_d',timeStamp,'n2o_denit',[n2o_denitvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nitdenit_d',timeStamp,'n2o',[n2o_nitdenitvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'n2_denit_d',timeStamp,'n2',[n2_denitvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nvol_d',timeStamp,'nvol',[nvolvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nleach_d',timeStamp,'nleach',[nleachvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'appl_fert_d',timeStamp,'nfer_nh4',[appl_fertrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_nh4_d',timeStamp,'ndep_nh4',[ndep_nh4row(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_no3_d',timeStamp,'ndep_no3',[ndep_no3row(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_nh4_d',timeStamp,'nuptake_p_nh4',[nuptakeveg_p_nh4row(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_no3_d',timeStamp,'nuptake_p_no3',[nuptakeveg_p_no3row(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_nh4_d',timeStamp,'nuptake_a_actl_nh4',[nuptakeveg_a_actl_nh4row(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_no3_d',timeStamp,'nuptake_a_actl_no3',[nuptakeveg_a_actl_no3row(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_l_d' ,timeStamp,'nalloc_l', [nallocveg_lrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_s_d' ,timeStamp,'nalloc_s', [nallocveg_srow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_r_d' ,timeStamp,'nalloc_r', [nallocveg_rrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_s_d' ,timeStamp,'nresorped_s', [nresorpedveg_srow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_r_d' ,timeStamp,'nresorped_r', [nresorpedveg_rrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_s2l_d' ,timeStamp,'nre_alloc_s2l', [nre_allocveg_s2lrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_r2l_d' ,timeStamp,'nre_alloc_r2l', [nre_allocveg_r2lrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nleafns2s_d' ,timeStamp,'nleafns2s', [nleafns2svegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemns2s_d' ,timeStamp,'nstemns2s', [nstemns2svegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootns2s_d' ,timeStamp,'nrootns2s', [nrootns2svegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_l_d' ,timeStamp,'nlitr_l', [nlitrveg_lrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_s_d' ,timeStamp,'nlitr_s', [nlitrveg_srow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_r_d' ,timeStamp,'nlitr_r', [nlitrveg_rrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'gl2bl_grass_nflux_d' ,timeStamp,'gl2bl_grass_nflux', [gl2bl_grass_nfluxrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nhumtrs_d' ,timeStamp,'nhumtrs', [nhumtrsvegrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_litr_d' ,timeStamp,'nmineral_litr', [nmineralveg_litrrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_humus_d' ,timeStamp,'nmineral_humus', [nmineralveg_humusrow(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_nh4_d' ,timeStamp,'nimmobil_nh4', [nimmobilveg_nh4row(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_no3_d' ,timeStamp,'nimmobil_no3', [nimmobilveg_no3row(i,m,:)])
                   call writeOutput1D(lonLocalIndex,latLocalIndex,'fNnetland_d' ,timeStamp,'fNnetland', [fNnetlandvegrow(i,m,:)])
                endif
            endif
!           enddo
        end if

        if (dopertileoutput) then
            if (nmtest > 1) then
                call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_d_t',timeStamp,'cLeaf',[gleafmas_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmasns_d_t',timeStamp,'cLeaf_ns',[gleafmas_ns_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmass_d_t',timeStamp,'cLeaf_s',[gleafmas_s_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_d_t',timeStamp,'cStem',[stemmass_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmassns_d_t',timeStamp,'cStem_ns',[stemmass_ns_T(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmasss_d_t',timeStamp,'cStem_s',[stemmass_s_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_d_t',timeStamp,'cRoot',[rootmass_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmassns_d_t',timeStamp,'cRoot_ns',[rootmass_ns_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmasss_d_t',timeStamp,'cRoot_s',[rootmass_s_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'leafns2s_t',timeStamp,'leafns2s',[leafns2s_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'stemns2s_t',timeStamp,'stemns2s',[stemns2s_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'rootns2s_t',timeStamp,'rootns2s',[rootns2s_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_s2l_t',timeStamp,'realloc_s2l',[re_alloc_s2l_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_r2l_t',timeStamp,'realloc_r2l',[re_alloc_r2l_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_sr2l_t',timeStamp,'realloc_sr2l',[re_alloc_sr2l_t(i,:)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'ailcg_d_t',timeStamp,'lai',[ailcg_t(i,:)])
                if (Ncycle_on) then
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_d_t',timeStamp,'nLeaf',[ngleafmas_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmasns_d_t',timeStamp,'nLeaf_ns',[ngleafmas_ns_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmass_d_t',timeStamp,'nLeaf_s',[ngleafmas_s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nbleafmas_d_t',timeStamp,'nbLeaf',[nbleafmas_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_d_t',timeStamp,'nStem',[nstemmass_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmassns_d_t',timeStamp,'nStem_ns',[nstemmass_ns_T(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmasss_d_t',timeStamp,'nStem_s',[nstemmass_s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_d_t',timeStamp,'nRoot',[nrootmass_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmassns_d_t',timeStamp,'nRoot_ns',[nrootmass_ns_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmasss_d_t',timeStamp,'nRoot_s',[nrootmass_s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nvgbiomas_d_t',timeStamp,'nVeg',[nvgbiomas_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_d_t',timeStamp,'ndemand',[ndemand_wp_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_l_d_t' ,timeStamp,'c2n_l', [c2n_l_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_s_d_t' ,timeStamp,'c2n_s', [c2n_s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_r_d_t' ,timeStamp,'c2n_r', [c2n_r_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_wp_d_t' ,timeStamp,'c2n_wp', [c2n_wp_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_litr_d_t' ,timeStamp,'c2n_litr', [c2n_litr_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_humus_d_t' ,timeStamp,'c2n_humus', [c2n_humus_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitrmass_d_t',timeStamp,'nLitter',[nlitrmass_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'soilnmas_d_t',timeStamp,'nSoil',[soilnmas_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nh4_mass_d_t',timeStamp,'nh4',[nh4_mass_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'no3_mass_d_t',timeStamp,'no3',[no3_mass_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_d_t',timeStamp,'bnf',[bnf_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_anthrop_d_t',timeStamp,'bnf_anthrop',[bnf_anthrop_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_natural_d_t',timeStamp,'bnf_natural',[bnf_natural_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nitrif_d_t',timeStamp,'nitrif',[nitrif_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nit_d_t',timeStamp,'no_nit',[no_nit_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'no_denit_d_t',timeStamp,'no_denit',[no_denit_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nitdenit_d_t',timeStamp,'no',[no_nitdenit_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nit_d_t',timeStamp,'n2o_nit',[n2o_nit_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_denit_d_t',timeStamp,'n2o_denit',[n2o_denit_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nitdenit_d_t',timeStamp,'n2o',[n2o_nitdenit_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'n2_denit_d_t',timeStamp,'n2',[n2_denit_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nvol_d_t',timeStamp,'nvol',[nvol_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nleach_d_t',timeStamp,'nleach',[nleach_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'appl_fert_d_t',timeStamp,'nfer_nh4',[appl_fert_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_nh4_d_t',timeStamp,'ndep_nh4',[ndep_nh4_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_no3_d_t',timeStamp,'ndep_no3',[ndep_no3_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_nh4_d_t',timeStamp,'nuptake_p_nh4',[nuptake_p_nh4_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_no3_d_t',timeStamp,'nuptake_p_no3',[nuptake_p_no3_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_nh4_d_t',timeStamp,'nuptake_a_actl_nh4',[nuptake_a_actl_nh4_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_no3_d_t',timeStamp,'nuptake_a_actl_no3',[nuptake_a_actl_no3_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_l_d_t' ,timeStamp,'nalloc_l', [nalloc_l_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_s_d_t' ,timeStamp,'nalloc_s', [nalloc_s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_r_d_t' ,timeStamp,'nalloc_r', [nalloc_r_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_s_d_t' ,timeStamp,'nresorped_s', [nresorped_s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_r_d_t' ,timeStamp,'nresorped_r', [nresorped_r_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_s2l_d_t' ,timeStamp,'nre_alloc_s2l', [nre_alloc_s2l_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_r2l_d_t' ,timeStamp,'nre_alloc_r2l', [nre_alloc_r2l_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nleafns2s_d_t' ,timeStamp,'nleafns2s', [nleafns2s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemns2s_d_t' ,timeStamp,'nstemns2s', [nstemns2s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootns2s_d_t' ,timeStamp,'nrootns2s', [nrootns2s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_l_d_t' ,timeStamp,'nlitr_l', [nlitr_l_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_s_d_t' ,timeStamp,'nlitr_s', [nlitr_s_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_r_d_t' ,timeStamp,'nlitr_r', [nlitr_r_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'gl2bl_grass_nflux_d_t' ,timeStamp,'gl2bl_grass_nflux', [gl2bl_grass_nflux_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nhumtrs_d_t' ,timeStamp,'nhumtrs', [nhumtrs_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_litr_d_t' ,timeStamp,'nmineral_litr', [nmineral_litr_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_humus_d_t' ,timeStamp,'nmineral_humus', [nmineral_humus_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_nh4_d_t' ,timeStamp,'nimmobil_nh4', [nimmobil_nh4_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_no3_d_t' ,timeStamp,'nimmobil_no3', [nimmobil_no3_t(i,:)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'fNnetland_d_t' ,timeStamp,'fNnetland', [fNnetland_t(i,:)])
                endif
            endif
        end if

        ! Deallocate the grid average and tile average structures
        deallocate(gpp_g, npp_g, nbp_g, socres_g, autores_g, litres_g, dstcemls3_g, litrfall_g,                           &
                   rml_g, rms_g, rg_g, leaflitr_g, tltrstem_g, tltrroot_g, nep_g, hetrores_g, dstcemls_g,                 &
                   humiftrs_g, rmr_g, tltrleaf_g, gavgltms_g, vgbiomas_g, gavgscms_g, gleafmas_g, nvgbiomas_g,            &
                   bleafmas_g, stemmass_g, rootmass_g, litrmass_g, soilcmas_g, slai_g, ailcg_g, ailcb_g, veghght_g,       &
                   rootdpth_g, roottemp_g, totcmass_g, tcanoacc_out_g, burnfrac_g, smfuncveg_g,                           &
                   lucemcom_g, lucltrin_g, lucsocin_g, emit_co2_g, emit_ch4_g, ch4WetSpec_g, wetfdyn_g, ch4WetDyn_g,      &
                   ch4soills_g, afrleaf_g, afrstem_g, afrroot_g, lfstatus_g, rmlvegrow_g, anvegrow_g, rmatctem_g,         &
                   vgbiomas_ns_g, vgbiomas_s_g, gleafmas_ns_g ,gleafmas_s_g, stemmass_ns_g ,stemmass_s_g,                 &
                   rootmass_ns_g, rootmass_s_g, leafns2s_g, stemns2s_g, rootns2s_g, re_alloc_s2l_g,re_alloc_r2l_g,        &
                   re_alloc_sr2l_g, bnf_g, bnf_anthrop_g, bnf_natural_g, nh4_mass_g, no3_mass_g, nitrif_g, no_nit_g,      &
                   no_denit_g, no_nitdenit_g, n2o_nit_g, n2o_denit_g, n2o_nitdenit_g, n2_denit_g, nvol_g, nleach_g,       &
                   appl_fert_g, ndep_nh4_g, ndep_no3_g, ngleafmas_g , ngleafmas_ns_g, ngleafmas_s_g, nbleafmas_g,         &
                   nstemmass_g, nstemmass_ns_g, nstemmass_s_g, nrootmass_g, nrootmass_ns_g, nrootmass_s_g, nlitrmass_g,   &
                   soilnmas_g, ndemand_wp_g, ndemand_wp_npp_g, nuptake_p_nh4_g, nuptake_p_no3_g, nuptake_a_actl_nh4_g,    &
                   nuptake_a_actl_no3_g,                                                                                  &
                   nalloc_l_g, nalloc_s_g, nalloc_r_g, nresorped_s_g, nresorped_r_g, nre_alloc_s2l_g, nre_alloc_r2l_g,    &
                   nlitr_l_g, nlitr_s_g, nlitr_r_g, gl2bl_grass_nflux_g, c2n_l_g, c2n_s_g, c2n_r_g, c2n_wp_g, c2n_litr_g, &
                   c2n_humus_g, nhumtrs_g, nmineral_litr_g, nmineral_humus_g, nimmobil_nh4_g, nimmobil_no3_g, fNnetland_g)

        deallocate(leaflitr_t ,tltrleaf_t ,tltrstem_t ,tltrroot_t ,ailcg_t   ,ailcb_t   ,rmatctem_t ,veghght_t ,   &
                   rootdpth_t ,roottemp_t ,slai_t     ,afrroot_t  ,afrleaf_t ,afrstem_t ,laimaxg_t  ,stemmass_t ,  &
                   rootmass_t ,litrmass_t ,gleafmas_t ,bleafmas_t ,soilcmas_t,emit_co2_t,emit_ch4_t ,smfuncveg_t,  &
                   vgbiomas_ns_t, vgbiomas_s_t, gleafmas_ns_t ,gleafmas_s_t, stemmass_ns_t ,stemmass_s_t,          &
                   rootmass_ns_t, rootmass_s_t, leafns2s_t, stemns2s_t, rootns2s_t, re_alloc_s2l_t,re_alloc_r2l_t, &
                   re_alloc_sr2l_t, bnf_t, bnf_anthrop_t, bnf_natural_t, nh4_mass_t, no3_mass_t, nitrif_t,         &
                   no_nit_t, no_denit_t, no_nitdenit_t, n2o_nit_t, n2o_denit_t, n2o_nitdenit_t, n2_denit_t,        &
                   nvol_t, nleach_t, appl_fert_t, ndep_nh4_t, ndep_no3_t, ngleafmas_t, ngleafmas_ns_t,             &
                   ngleafmas_s_t, nbleafmas_t , nstemmass_t, nstemmass_ns_t, nstemmass_s_t, nrootmass_t,           &
                   nrootmass_ns_t, nrootmass_s_t, nlitrmass_t, soilnmas_t, ndemand_wp_t, ndemand_wp_npp_t,         &
                   nuptake_p_nh4_t,                                                                                &
                   nuptake_p_no3_t, nuptake_a_actl_nh4_t, nuptake_a_actl_no3_t, nalloc_l_t, nalloc_s_t, nalloc_r_t,&
                   nresorped_s_t, nresorped_r_t, nre_alloc_s2l_t, nre_alloc_r2l_t, nlitr_l_t, nlitr_s_t, nlitr_r_t,&
                   gl2bl_grass_nflux_t, c2n_l_t, c2n_s_t, c2n_r_t, c2n_wp_t, c2n_litr_t, c2n_humus_t, nhumtrs_t,   &
                   nmineral_litr_t, nmineral_humus_t, nimmobil_nh4_t, nimmobil_no3_t, nvgbiomas_t, fNnetland_t)

    end subroutine ctem_daily_aw
    !>@}

    !==============================================================================================================

    !>\ingroup prepareOutputs_ctem_monthly_aw
    !>@{
    !> Accumulate and write out the monthly CTEM outputs. These are kept in pointer structures as
    !! this subroutine is called daily and we increment the daily values to produce a monthly value.
    !! The pointer to the monthly data structures (in ctem_statevars) keeps the data between calls.

    subroutine ctem_monthly_aw(lonLocalIndex,latLocalIndex,nltest,nmtest,iday,realyr,nday,lastDOY)

        ! J. Melton Feb 2016.

        use class_statevars, only : class_rot
        use ctem_statevars,  only : ctem_tile_mo, vrot, ctem_grd_mo, c_switch, &
                                    resetmonthend,ctem_mo
        use ctem_params,     only : icc,iccp1,nmon,mmday,monthend,monthdays,seed,pftlist
        use outputManager,   only : writeOutput1D,refyr

        implicit none

        ! arguments
        integer, intent(in) :: lonLocalIndex,latLocalIndex
        integer, intent(in) :: nltest
        integer, intent(in) :: nmtest
        integer, intent(in) :: iday
        integer, intent(in) :: realyr
        integer, intent(in) :: nday
        integer, intent(in) :: lastDOY

        ! pointers

        logical, pointer :: dofire
        logical, pointer :: lnduseon
        logical, pointer :: PFTCompetition
        logical, pointer :: doperpftoutput
        logical, pointer :: dopertileoutput
        logical, pointer :: transientOBSWETF
        integer, pointer :: fixedYearOBSWETF
        logical, pointer :: Ncycle_on

        real, pointer, dimension(:,:) :: FAREROT !<Fractional coverage of mosaic tile on modelled area

        real, pointer, dimension(:,:,:) :: fcancmxrow
        real, pointer, dimension(:,:,:) :: laimaxg_mo
        real, pointer, dimension(:,:,:) :: gleafmas_mo
        real, pointer, dimension(:,:,:) :: gleafmasns_mo
        real, pointer, dimension(:,:,:) :: gleafmass_mo
        real, pointer, dimension(:,:,:) :: stemmass_mo
        real, pointer, dimension(:,:,:) :: stemmassns_mo
        real, pointer, dimension(:,:,:) :: stemmasss_mo
        real, pointer, dimension(:,:,:) :: rootmass_mo
        real, pointer, dimension(:,:,:) :: rootmassns_mo
        real, pointer, dimension(:,:,:) :: rootmasss_mo
        real, pointer, dimension(:,:,:) :: litrfallveg_mo
        real, pointer, dimension(:,:,:) :: humiftrsveg_mo
        real, pointer, dimension(:,:,:) :: npp_mo
        real, pointer, dimension(:,:,:) :: gpp_mo
        real, pointer, dimension(:,:,:) :: vcmax0_mo
        real, pointer, dimension(:,:,:) :: leafns2s_mo
        real, pointer, dimension(:,:,:) :: stemns2s_mo
        real, pointer, dimension(:,:,:) :: rootns2s_mo
        real, pointer, dimension(:,:,:) :: re_alloc_s2l_mo
        real, pointer, dimension(:,:,:) :: re_alloc_r2l_mo
        real, pointer, dimension(:,:,:) :: re_alloc_sr2l_mo
        real, pointer, dimension(:,:,:) :: vgbiomas_mo
        real, pointer, dimension(:,:,:) :: vgbiomasns_mo
        real, pointer, dimension(:,:,:) :: vgbiomass_mo
        real, pointer, dimension(:,:,:) :: autores_mo
        real, pointer, dimension(:,:,:) :: totcmass_mo
        real, pointer, dimension(:,:,:) :: litrmass_mo
        real, pointer, dimension(:,:,:) :: soilcmas_mo
        real, pointer, dimension(:,:,:) :: nh4_mass_mo
        real, pointer, dimension(:,:,:) :: no3_mass_mo
        real, pointer, dimension(:,:,:) :: ngleafmas_mo
        real, pointer, dimension(:,:,:) :: ngleafmasns_mo
        real, pointer, dimension(:,:,:) :: ngleafmass_mo
        real, pointer, dimension(:,:,:) :: nbleafmas_mo
        real, pointer, dimension(:,:,:) :: nstemmass_mo
        real, pointer, dimension(:,:,:) :: nstemmassns_mo
        real, pointer, dimension(:,:,:) :: nstemmasss_mo
        real, pointer, dimension(:,:,:) :: nrootmass_mo
        real, pointer, dimension(:,:,:) :: nrootmassns_mo
        real, pointer, dimension(:,:,:) :: nrootmasss_mo
        real, pointer, dimension(:,:,:) :: c2n_l_mo
        real, pointer, dimension(:,:,:) :: c2n_s_mo
        real, pointer, dimension(:,:,:) :: c2n_r_mo
        real, pointer, dimension(:,:,:) :: c2n_wp_mo
        real, pointer, dimension(:,:,:) :: c2n_litr_mo
        real, pointer, dimension(:,:,:) :: c2n_humus_mo
        real, pointer, dimension(:,:,:) :: nlitrmass_mo
        real, pointer, dimension(:,:,:) :: soilnmas_mo
        real, pointer, dimension(:,:,:) :: nvgbiomas_mo
        real, pointer, dimension(:,:,:) :: nep_mo
        real, pointer, dimension(:,:,:) :: litres_mo
        real, pointer, dimension(:,:,:) :: soilcres_mo
        real, pointer, dimension(:,:,:) :: hetrores_mo
        real, pointer, dimension(:,:,:) :: nbp_mo
        real, pointer, dimension(:,:,:) :: emit_co2_mo
        real, pointer, dimension(:,:,:) :: emit_co_mo
        real, pointer, dimension(:,:,:) :: emit_ch4_mo
        real, pointer, dimension(:,:,:) :: emit_nmhc_mo
        real, pointer, dimension(:,:,:) :: emit_h2_mo
        real, pointer, dimension(:,:,:) :: emit_nox_mo
        real, pointer, dimension(:,:,:) :: emit_n2o_mo
        real, pointer, dimension(:,:,:) :: emit_pm25_mo
        real, pointer, dimension(:,:,:) :: emit_tpm_mo
        real, pointer, dimension(:,:,:) :: emit_tc_mo
        real, pointer, dimension(:,:,:) :: emit_oc_mo
        real, pointer, dimension(:,:,:) :: emit_bc_mo
        real, pointer, dimension(:,:,:) :: bterm_mo
        real, pointer, dimension(:,:,:) :: mterm_mo
        real, pointer, dimension(:,:,:) :: burnfrac_mo
        real, pointer, dimension(:,:,:) :: smfuncveg_mo
        real, pointer, dimension(:,:,:) :: bnf_mo
        real, pointer, dimension(:,:,:) :: bnf_anthrop_mo
        real, pointer, dimension(:,:,:) :: bnf_natural_mo
        real, pointer, dimension(:,:,:) :: nitrif_mo
        real, pointer, dimension(:,:,:) :: no_nit_mo
        real, pointer, dimension(:,:,:) :: no_denit_mo
        real, pointer, dimension(:,:,:) :: no_nitdenit_mo
        real, pointer, dimension(:,:,:) :: n2o_nit_mo
        real, pointer, dimension(:,:,:) :: n2o_denit_mo
        real, pointer, dimension(:,:,:) :: n2o_nitdenit_mo
        real, pointer, dimension(:,:,:) :: n2_denit_mo
        real, pointer, dimension(:,:,:) :: nvol_mo
        real, pointer, dimension(:,:,:) :: nleach_mo
	      real, pointer, dimension(:,:,:) :: appl_fert_mo
        real, pointer, dimension(:,:,:) :: ndep_nh4_mo
	      real, pointer, dimension(:,:,:) :: ndep_no3_mo
        real, pointer, dimension(:,:,:) :: ndemand_wp_mo
        real, pointer, dimension(:,:,:) :: ndemand_wp_npp_mo
        real, pointer, dimension(:,:,:) :: nuptake_p_nh4_mo
        real, pointer, dimension(:,:,:) :: nuptake_p_no3_mo
        real, pointer, dimension(:,:,:) :: nuptake_a_actl_nh4_mo
        real, pointer, dimension(:,:,:) :: nuptake_a_actl_no3_mo
        real, pointer, dimension(:,:,:) :: nalloc_l_mo
        real, pointer, dimension(:,:,:) :: nalloc_s_mo
        real, pointer, dimension(:,:,:) :: nalloc_r_mo
        real, pointer, dimension(:,:,:) :: nresorped_s_mo
        real, pointer, dimension(:,:,:) :: nresorped_r_mo
        real, pointer, dimension(:,:,:) :: nre_alloc_s2l_mo
        real, pointer, dimension(:,:,:) :: nre_alloc_r2l_mo
        real, pointer, dimension(:,:,:) :: nleafns2s_mo
        real, pointer, dimension(:,:,:) :: nstemns2s_mo
        real, pointer, dimension(:,:,:) :: nrootns2s_mo
        real, pointer, dimension(:,:,:) :: nlitr_l_mo
        real, pointer, dimension(:,:,:) :: nlitr_s_mo
        real, pointer, dimension(:,:,:) :: nlitr_r_mo
        real, pointer, dimension(:,:,:) :: gl2bl_grass_nflux_mo
        real, pointer, dimension(:,:,:) :: nhumtrs_mo
        real, pointer, dimension(:,:,:) :: nmineral_litr_mo
        real, pointer, dimension(:,:,:) :: nmineral_humus_mo
        real, pointer, dimension(:,:,:) :: nimmobil_nh4_mo
        real, pointer, dimension(:,:,:) :: nimmobil_no3_mo
        real, pointer, dimension(:,:,:) :: fNnetland_mo

        real, pointer, dimension(:,:) :: laimaxg_mo_t
        real, pointer, dimension(:,:) :: gleafmas_mo_t
        real, pointer, dimension(:,:) :: gleafmasns_mo_t
        real, pointer, dimension(:,:) :: gleafmass_mo_t
        real, pointer, dimension(:,:) :: stemmass_mo_t
        real, pointer, dimension(:,:) :: stemmassns_mo_t
        real, pointer, dimension(:,:) :: stemmasss_mo_t
        real, pointer, dimension(:,:) :: rootmass_mo_t
        real, pointer, dimension(:,:) :: rootmassns_mo_t
        real, pointer, dimension(:,:) :: rootmasss_mo_t
        real, pointer, dimension(:,:) :: litrfall_mo_t
        real, pointer, dimension(:,:) :: humiftrs_mo_t
        real, pointer, dimension(:,:) :: npp_mo_t
        real, pointer, dimension(:,:) :: gpp_mo_t
        real, pointer, dimension(:,:) :: vcmax0_mo_t
        real, pointer, dimension(:,:) :: leafns2s_mo_t
        real, pointer, dimension(:,:) :: stemns2s_mo_t
        real, pointer, dimension(:,:) :: rootns2s_mo_t
        real, pointer, dimension(:,:) :: re_alloc_s2l_mo_t
        real, pointer, dimension(:,:) :: re_alloc_r2l_mo_t
        real, pointer, dimension(:,:) :: re_alloc_sr2l_mo_t
        real, pointer, dimension(:,:) :: vgbiomas_mo_t
        real, pointer, dimension(:,:) :: vgbiomasns_mo_t
        real, pointer, dimension(:,:) :: vgbiomass_mo_t
        real, pointer, dimension(:,:) :: autores_mo_t
        real, pointer, dimension(:,:) :: totcmass_mo_t
        real, pointer, dimension(:,:) :: litrmass_mo_t
        real, pointer, dimension(:,:) :: soilcmas_mo_t
        real, pointer, dimension(:,:) :: nh4_mass_mo_t
        real, pointer, dimension(:,:) :: no3_mass_mo_t
        real, pointer, dimension(:,:) :: ngleafmas_mo_t
        real, pointer, dimension(:,:) :: ngleafmasns_mo_t
        real, pointer, dimension(:,:) :: ngleafmass_mo_t
        real, pointer, dimension(:,:) :: nbleafmas_mo_t
        real, pointer, dimension(:,:) :: nstemmass_mo_t
        real, pointer, dimension(:,:) :: nstemmassns_mo_t
        real, pointer, dimension(:,:) :: nstemmasss_mo_t
        real, pointer, dimension(:,:) :: nrootmass_mo_t
        real, pointer, dimension(:,:) :: nrootmassns_mo_t
        real, pointer, dimension(:,:) :: nrootmasss_mo_t
        real, pointer, dimension(:,:) :: c2n_l_mo_t
        real, pointer, dimension(:,:) :: c2n_s_mo_t
        real, pointer, dimension(:,:) :: c2n_r_mo_t
        real, pointer, dimension(:,:) :: c2n_wp_mo_t
        real, pointer, dimension(:,:) :: c2n_litr_mo_t
        real, pointer, dimension(:,:) :: c2n_humus_mo_t
        real, pointer, dimension(:,:) :: nlitrmass_mo_t
        real, pointer, dimension(:,:) :: soilnmas_mo_t
        real, pointer, dimension(:,:) :: nvgbiomas_mo_t
        real, pointer, dimension(:,:) :: nep_mo_t
        real, pointer, dimension(:,:) :: litres_mo_t
        real, pointer, dimension(:,:) :: soilcres_mo_t
        real, pointer, dimension(:,:) :: hetrores_mo_t
        real, pointer, dimension(:,:) :: nbp_mo_t
        real, pointer, dimension(:,:) :: emit_co2_mo_t
        real, pointer, dimension(:,:) :: emit_co_mo_t
        real, pointer, dimension(:,:) :: emit_ch4_mo_t
        real, pointer, dimension(:,:) :: emit_nmhc_mo_t
        real, pointer, dimension(:,:) :: emit_h2_mo_t
        real, pointer, dimension(:,:) :: emit_nox_mo_t
        real, pointer, dimension(:,:) :: emit_n2o_mo_t
        real, pointer, dimension(:,:) :: emit_pm25_mo_t
        real, pointer, dimension(:,:) :: emit_tpm_mo_t
        real, pointer, dimension(:,:) :: emit_tc_mo_t
        real, pointer, dimension(:,:) :: emit_oc_mo_t
        real, pointer, dimension(:,:) :: emit_bc_mo_t
        real, pointer, dimension(:,:) :: burnfrac_mo_t
        real, pointer, dimension(:,:) :: smfuncveg_mo_t
        real, pointer, dimension(:,:) :: bterm_mo_t
        real, pointer, dimension(:,:) :: luc_emc_mo_t
        real, pointer, dimension(:,:) :: lterm_mo_t
        real, pointer, dimension(:,:) :: lucsocin_mo_t
        real, pointer, dimension(:,:) :: mterm_mo_t
        real, pointer, dimension(:,:) :: lucltrin_mo_t
        real, pointer, dimension(:,:) :: ch4WetSpec_mo_t
        real, pointer, dimension(:,:) :: wetfdyn_mo_t
        real, pointer, dimension(:,:) :: wetfpres_mo_t
        real, pointer, dimension(:,:) :: ch4WetDyn_mo_t
        real, pointer, dimension(:,:) :: ch4soills_mo_t
        real, pointer, dimension(:,:) :: wind_mo_t
        real, pointer, dimension(:,:) :: bnf_mo_t
        real, pointer, dimension(:,:) :: bnf_anthrop_mo_t
        real, pointer, dimension(:,:) :: bnf_natural_mo_t
        real, pointer, dimension(:,:) :: nitrif_mo_t
        real, pointer, dimension(:,:) :: no_nit_mo_t
        real, pointer, dimension(:,:) :: no_denit_mo_t
        real, pointer, dimension(:,:) :: no_nitdenit_mo_t
        real, pointer, dimension(:,:) :: n2o_nit_mo_t
        real, pointer, dimension(:,:) :: n2o_denit_mo_t
        real, pointer, dimension(:,:) :: n2o_nitdenit_mo_t
        real, pointer, dimension(:,:) :: n2_denit_mo_t
        real, pointer, dimension(:,:) :: nvol_mo_t
        real, pointer, dimension(:,:) :: nleach_mo_t
	      real, pointer, dimension(:,:) :: appl_fert_mo_t
	      real, pointer, dimension(:,:) :: ndep_nh4_mo_t
	      real, pointer, dimension(:,:) :: ndep_no3_mo_t
        real, pointer, dimension(:,:) :: ndemand_wp_mo_t
        real, pointer, dimension(:,:) :: ndemand_wp_npp_mo_t
        real, pointer, dimension(:,:) :: nuptake_p_nh4_mo_t
        real, pointer, dimension(:,:) :: nuptake_p_no3_mo_t
        real, pointer, dimension(:,:) :: nuptake_a_actl_nh4_mo_t
        real, pointer, dimension(:,:) :: nuptake_a_actl_no3_mo_t
        real, pointer, dimension(:,:) :: nalloc_l_mo_t
        real, pointer, dimension(:,:) :: nalloc_s_mo_t
        real, pointer, dimension(:,:) :: nalloc_r_mo_t
        real, pointer, dimension(:,:) :: nresorped_s_mo_t
        real, pointer, dimension(:,:) :: nresorped_r_mo_t
        real, pointer, dimension(:,:) :: nre_alloc_s2l_mo_t
        real, pointer, dimension(:,:) :: nre_alloc_r2l_mo_t
        real, pointer, dimension(:,:) :: nleafns2s_mo_t
        real, pointer, dimension(:,:) :: nstemns2s_mo_t
        real, pointer, dimension(:,:) :: nrootns2s_mo_t
        real, pointer, dimension(:,:) :: nlitr_l_mo_t
        real, pointer, dimension(:,:) :: nlitr_s_mo_t
        real, pointer, dimension(:,:) :: nlitr_r_mo_t
        real, pointer, dimension(:,:) :: gl2bl_grass_nflux_mo_t
        real, pointer, dimension(:,:) :: nhumtrs_mo_t
        real, pointer, dimension(:,:) :: nmineral_litr_mo_t
        real, pointer, dimension(:,:) :: nmineral_humus_mo_t
        real, pointer, dimension(:,:) :: nimmobil_nh4_mo_t
        real, pointer, dimension(:,:) :: nimmobil_no3_mo_t
        real, pointer, dimension(:,:) :: fNnetland_mo_t

        logical, pointer, dimension(:,:,:) :: pftexistrow
        real, pointer, dimension(:,:,:) :: gppvegrow
        real, pointer, dimension(:,:,:) :: vcmax0row
        real, pointer, dimension(:,:,:) :: leafns2srow
        real, pointer, dimension(:,:,:) :: stemns2srow
        real, pointer, dimension(:,:,:) :: rootns2srow
        real, pointer, dimension(:,:,:) :: re_alloc_s2lrow
        real, pointer, dimension(:,:,:) :: re_alloc_r2lrow
        real, pointer, dimension(:,:,:) :: re_alloc_sr2lrow
        real, pointer, dimension(:,:,:) :: nepvegrow
        real, pointer, dimension(:,:,:) :: nbpvegrow
        real, pointer, dimension(:,:,:) :: nppvegrow
        real, pointer, dimension(:,:,:) :: hetroresvegrow
        real, pointer, dimension(:,:,:) :: autoresvegrow
        real, pointer, dimension(:,:,:) :: litresvegrow
        real, pointer, dimension(:,:,:) :: soilcresvegrow
        real, pointer, dimension(:,:,:) :: rmlvegaccrow
        real, pointer, dimension(:,:,:) :: rmsvegrow
        real, pointer, dimension(:,:,:) :: rmrvegrow
        real, pointer, dimension(:,:,:) :: rgvegrow
        real, pointer, dimension(:,:,:) :: ailcgrow
        real, pointer, dimension(:,:,:) :: emit_co2row
        real, pointer, dimension(:,:,:) :: emit_corow
        real, pointer, dimension(:,:,:) :: emit_ch4row
        real, pointer, dimension(:,:,:) :: emit_nmhcrow
        real, pointer, dimension(:,:,:) :: emit_h2row
        real, pointer, dimension(:,:,:) :: emit_noxrow
        real, pointer, dimension(:,:,:) :: emit_n2orow
        real, pointer, dimension(:,:,:) :: emit_pm25row
        real, pointer, dimension(:,:,:) :: emit_tpmrow
        real, pointer, dimension(:,:,:) :: emit_tcrow
        real, pointer, dimension(:,:,:) :: emit_ocrow
        real, pointer, dimension(:,:,:) :: emit_bcrow
        real, pointer, dimension(:,:)   :: burnfracrow
        real, pointer, dimension(:,:,:) :: burnvegfrow
        real, pointer, dimension(:,:,:) :: smfuncvegrow
        real, pointer, dimension(:,:,:) :: btermrow
        real, pointer, dimension(:,:)   :: ltermrow
        real, pointer, dimension(:,:,:) :: mtermrow
        real, pointer, dimension(:,:)   :: lucemcomrow
        real, pointer, dimension(:,:)   :: lucltrinrow
        real, pointer, dimension(:,:)   :: lucsocinrow
        real, pointer, dimension(:,:)   :: ch4WetSpecrow
        real, pointer, dimension(:,:)   :: wetfdynrow
        real, pointer, dimension(:,:)   :: wetfrac_presrow
        real, pointer, dimension(:,:)   :: ch4WetDynrow
        real, pointer, dimension(:,:)   :: ch4soillsrow
        real, pointer, dimension(:,:,:) :: litrmassrow
        real, pointer, dimension(:,:,:) :: soilcmasrow
        real, pointer, dimension(:,:,:) :: nh4_massrow
        real, pointer, dimension(:,:,:) :: no3_massrow
        real, pointer, dimension(:,:,:) :: nlitrmassrow
        real, pointer, dimension(:,:,:) :: soilnmasrow
        real, pointer, dimension(:,:,:) :: ngleafmasrow
        real, pointer, dimension(:,:,:) :: ngleafmasnsrow
        real, pointer, dimension(:,:,:) :: ngleafmassrow
        real, pointer, dimension(:,:,:) :: nbleafmasrow
        real, pointer, dimension(:,:,:) :: nstemmassrow
        real, pointer, dimension(:,:,:) :: nstemmassnsrow
        real, pointer, dimension(:,:,:) :: nstemmasssrow
        real, pointer, dimension(:,:,:) :: nrootmassrow
        real, pointer, dimension(:,:,:) :: nrootmassnsrow
        real, pointer, dimension(:,:,:) :: nrootmasssrow
        real, pointer, dimension(:,:,:) :: nvgbiomas_vegrow
        real, pointer, dimension(:,:,:) :: c2nveg_lrow
        real, pointer, dimension(:,:,:) :: c2nveg_srow
        real, pointer, dimension(:,:,:) :: c2nveg_rrow
        real, pointer, dimension(:,:,:) :: c2nveg_wprow
        real, pointer, dimension(:,:,:) :: c2nveg_litrrow
        real, pointer, dimension(:,:,:) :: c2nveg_humusrow
        real, pointer, dimension(:,:,:) :: vgbiomas_vegrow
        real, pointer, dimension(:,:,:) :: vgbiomasns_vegrow
        real, pointer, dimension(:,:,:) :: vgbiomass_vegrow
        real, pointer, dimension(:,:,:) :: gleafmasrow
        real, pointer, dimension(:,:,:) :: gleafmasnsrow
        real, pointer, dimension(:,:,:) :: gleafmassrow
        real, pointer, dimension(:,:,:) :: stemmassrow
        real, pointer, dimension(:,:,:) :: stemmassnsrow
        real, pointer, dimension(:,:,:) :: stemmasssrow
        real, pointer, dimension(:,:,:) :: rootmassrow
        real, pointer, dimension(:,:,:) :: rootmassnsrow
        real, pointer, dimension(:,:,:) :: rootmasssrow
        real, pointer, dimension(:,:,:) :: litrfallvegrow
        real, pointer, dimension(:,:,:) :: humiftrsvegrow
        real, pointer, dimension(:,:)   :: uvaccrow_m
        real, pointer, dimension(:,:)   :: vvaccrow_m
        real, pointer, dimension(:)     :: wetfrac_presgat
        real, pointer, dimension(:,:)   :: bnfrow
        real, pointer, dimension(:,:)   :: bnf_anthroprow
        real, pointer, dimension(:,:)   :: bnf_naturalrow
        real, pointer, dimension(:,:,:) :: bnfvegrow
        real, pointer, dimension(:,:)   :: nitrifrow
        real, pointer, dimension(:,:,:) :: nitrifvegrow
        real, pointer, dimension(:,:)   :: no_nitrow
        real, pointer, dimension(:,:,:) :: no_nitvegrow
        real, pointer, dimension(:,:)   :: no_denitrow
        real, pointer, dimension(:,:,:) :: no_denitvegrow
        real, pointer, dimension(:,:)   :: no_nitdenitrow
        real, pointer, dimension(:,:,:) :: no_nitdenitvegrow
        real, pointer, dimension(:,:)   :: n2o_nitrow
	      real, pointer, dimension(:,:,:) :: n2o_nitvegrow
        real, pointer, dimension(:,:)   :: n2o_denitrow
	      real, pointer, dimension(:,:,:) :: n2o_denitvegrow
        real, pointer, dimension(:,:)   :: n2o_nitdenitrow
	      real, pointer, dimension(:,:,:) :: n2o_nitdenitvegrow
        real, pointer, dimension(:,:)   :: n2_denitrow
        real, pointer, dimension(:,:,:) :: n2_denitvegrow
        real, pointer, dimension(:,:)   :: nvolrow
        real, pointer, dimension(:,:,:) :: nvolvegrow
        real, pointer, dimension(:,:)   :: nleachrow
	      real, pointer, dimension(:,:,:) :: nleachvegrow
        real, pointer, dimension(:,:,:) :: appl_fertrow
        real, pointer, dimension(:,:,:) :: ndep_nh4row
        real, pointer, dimension(:,:,:) :: ndep_no3row
        real, pointer, dimension(:,:,:) :: ndemandveg_wprow
        real, pointer, dimension(:,:,:) :: ndemandveg_wp_npprow
        real, pointer, dimension(:,:)   :: nuptake_p_nh4row
        real, pointer, dimension(:,:,:) :: nuptakeveg_p_nh4row
        real, pointer, dimension(:,:)   :: nuptake_p_no3row
        real, pointer, dimension(:,:,:) :: nuptakeveg_p_no3row
        real, pointer, dimension(:,:)   :: nuptake_a_actl_nh4row
        real, pointer, dimension(:,:,:) :: nuptakeveg_a_actl_nh4row
        real, pointer, dimension(:,:)   :: nuptake_a_actl_no3row
        real, pointer, dimension(:,:,:) :: nuptakeveg_a_actl_no3row
        real, pointer, dimension(:,:,:) :: nallocveg_lrow
        real, pointer, dimension(:,:)   :: nalloc_lrow
        real, pointer, dimension(:,:,:) :: nallocveg_srow
        real, pointer, dimension(:,:)   :: nalloc_srow
        real, pointer, dimension(:,:,:) :: nallocveg_rrow
        real, pointer, dimension(:,:)   :: nalloc_rrow
        real, pointer, dimension(:,:,:) :: nresorpedveg_srow
        real, pointer, dimension(:,:)   :: nresorped_srow
        real, pointer, dimension(:,:,:) :: nresorpedveg_rrow
        real, pointer, dimension(:,:)   :: nresorped_rrow
        real, pointer, dimension(:,:,:) :: nre_allocveg_s2lrow
        real, pointer, dimension(:,:)   :: nre_alloc_s2lrow
        real, pointer, dimension(:,:,:) :: nre_allocveg_r2lrow
        real, pointer, dimension(:,:)   :: nre_alloc_r2lrow
        real, pointer, dimension(:,:,:) :: nleafns2svegrow
        real, pointer, dimension(:,:)   :: nleafns2srow
        real, pointer, dimension(:,:,:) :: nstemns2svegrow
        real, pointer, dimension(:,:)   :: nstemns2srow
        real, pointer, dimension(:,:,:) :: nrootns2svegrow
        real, pointer, dimension(:,:)   :: nrootns2srow
        real, pointer, dimension(:,:,:) :: nlitrveg_lrow
        real, pointer, dimension(:,:)   :: nlitr_lrow
        real, pointer, dimension(:,:,:) :: nlitrveg_srow
        real, pointer, dimension(:,:)   :: nlitr_srow
        real, pointer, dimension(:,:,:) :: nlitrveg_rrow
        real, pointer, dimension(:,:)   :: nlitr_rrow
        real, pointer, dimension(:,:,:) :: gl2bl_grass_nfluxrow
        real, pointer, dimension(:,:,:) :: nhumtrsvegrow
        real, pointer, dimension(:,:)   :: nhumtrsrow
        real, pointer, dimension(:,:,:) :: nmineralveg_litrrow
        real, pointer, dimension(:,:)   :: nmineral_litrrow
        real, pointer, dimension(:,:,:) :: nmineralveg_humusrow
        real, pointer, dimension(:,:)   :: nmineral_humusrow
        real, pointer, dimension(:,:,:) :: nimmobilveg_nh4row
        real, pointer, dimension(:,:)   :: nimmobil_nh4row
        real, pointer, dimension(:,:,:) :: nimmobilveg_no3row
        real, pointer, dimension(:,:)   :: nimmobil_no3row
        real, pointer, dimension(:,:,:) :: fNnetlandvegrow
        real, pointer, dimension(:,:)   :: fNnetlandrow

        real, pointer, dimension(:) :: laimaxg_mo_g
        real, pointer, dimension(:) :: gleafmas_mo_g
        real, pointer, dimension(:) :: gleafmasns_mo_g
        real, pointer, dimension(:) :: gleafmass_mo_g
        real, pointer, dimension(:) :: stemmass_mo_g
        real, pointer, dimension(:) :: stemmassns_mo_g
        real, pointer, dimension(:) :: stemmasss_mo_g
        real, pointer, dimension(:) :: rootmass_mo_g
        real, pointer, dimension(:) :: rootmassns_mo_g
        real, pointer, dimension(:) :: rootmasss_mo_g
        real, pointer, dimension(:) :: litrmass_mo_g
        real, pointer, dimension(:) :: soilcmas_mo_g
        real, pointer, dimension(:) :: nh4_mass_mo_g
        real, pointer, dimension(:) :: no3_mass_mo_g
        real, pointer, dimension(:) :: ngleafmas_mo_g
        real, pointer, dimension(:) :: ngleafmasns_mo_g
        real, pointer, dimension(:) :: ngleafmass_mo_g
        real, pointer, dimension(:) :: nbleafmas_mo_g
        real, pointer, dimension(:) :: nstemmass_mo_g
        real, pointer, dimension(:) :: nstemmassns_mo_g
        real, pointer, dimension(:) :: nstemmasss_mo_g
        real, pointer, dimension(:) :: nrootmass_mo_g
        real, pointer, dimension(:) :: nrootmassns_mo_g
        real, pointer, dimension(:) :: nrootmasss_mo_g
        real, pointer, dimension(:) :: c2n_l_mo_g
        real, pointer, dimension(:) :: c2n_s_mo_g
        real, pointer, dimension(:) :: c2n_r_mo_g
        real, pointer, dimension(:) :: c2n_wp_mo_g
        real, pointer, dimension(:) :: c2n_litr_mo_g
        real, pointer, dimension(:) :: c2n_humus_mo_g
        real, pointer, dimension(:) :: nlitrmass_mo_g
        real, pointer, dimension(:) :: soilnmas_mo_g
        real, pointer, dimension(:) :: litrfall_mo_g
        real, pointer, dimension(:) :: humiftrs_mo_g
        real, pointer, dimension(:) :: npp_mo_g
        real, pointer, dimension(:) :: gpp_mo_g
        real, pointer, dimension(:) :: vcmax0_mo_g
        real, pointer, dimension(:) :: leafns2s_mo_g
        real, pointer, dimension(:) :: stemns2s_mo_g
        real, pointer, dimension(:) :: rootns2s_mo_g
        real, pointer, dimension(:) :: re_alloc_s2l_mo_g
        real, pointer, dimension(:) :: re_alloc_r2l_mo_g
        real, pointer, dimension(:) :: re_alloc_sr2l_mo_g
        real, pointer, dimension(:) :: nep_mo_g
        real, pointer, dimension(:) :: nbp_mo_g
        real, pointer, dimension(:) :: hetrores_mo_g
        real, pointer, dimension(:) :: autores_mo_g
        real, pointer, dimension(:) :: litres_mo_g
        real, pointer, dimension(:) :: soilcres_mo_g
        real, pointer, dimension(:) :: vgbiomas_mo_g
        real, pointer, dimension(:) :: vgbiomasns_mo_g
        real, pointer, dimension(:) :: vgbiomass_mo_g
        real, pointer, dimension(:) :: totcmass_mo_g
        real, pointer, dimension(:) :: emit_co2_mo_g
        real, pointer, dimension(:) :: emit_co_mo_g
        real, pointer, dimension(:) :: emit_ch4_mo_g
        real, pointer, dimension(:) :: emit_nmhc_mo_g
        real, pointer, dimension(:) :: emit_h2_mo_g
        real, pointer, dimension(:) :: emit_nox_mo_g
        real, pointer, dimension(:) :: emit_n2o_mo_g
        real, pointer, dimension(:) :: emit_pm25_mo_g
        real, pointer, dimension(:) :: emit_tpm_mo_g
        real, pointer, dimension(:) :: emit_tc_mo_g
        real, pointer, dimension(:) :: emit_oc_mo_g
        real, pointer, dimension(:) :: emit_bc_mo_g
        real, pointer, dimension(:) :: smfuncveg_mo_g
        real, pointer, dimension(:) :: luc_emc_mo_g
        real, pointer, dimension(:) :: lucltrin_mo_g
        real, pointer, dimension(:) :: lucsocin_mo_g
        real, pointer, dimension(:) :: burnfrac_mo_g
        real, pointer, dimension(:) :: bterm_mo_g
        real, pointer, dimension(:) :: lterm_mo_g
        real, pointer, dimension(:) :: mterm_mo_g
        real, pointer, dimension(:) :: ch4WetSpec_mo_g
        real, pointer, dimension(:) :: wetfdyn_mo_g
        real, pointer, dimension(:) :: wetfpres_mo_g
        real, pointer, dimension(:) :: ch4WetDyn_mo_g
        real, pointer, dimension(:) :: ch4soills_mo_g
        real, pointer, dimension(:) :: bnf_mo_g
        real, pointer, dimension(:) :: bnf_anthrop_mo_g
        real, pointer, dimension(:) :: bnf_natural_mo_g
        real, pointer, dimension(:) :: nitrif_mo_g
        real, pointer, dimension(:) :: no_nit_mo_g
        real, pointer, dimension(:) :: no_denit_mo_g
        real, pointer, dimension(:) :: no_nitdenit_mo_g
        real, pointer, dimension(:) :: n2o_nit_mo_g
        real, pointer, dimension(:) :: n2o_denit_mo_g
        real, pointer, dimension(:) :: n2o_nitdenit_mo_g
        real, pointer, dimension(:) :: n2_denit_mo_g
        real, pointer, dimension(:) :: nvol_mo_g
        real, pointer, dimension(:) :: nleach_mo_g
	      real, pointer, dimension(:) :: appl_fert_mo_g
	      real, pointer, dimension(:) :: ndep_nh4_mo_g
	      real, pointer, dimension(:) :: ndep_no3_mo_g
        real, pointer, dimension(:) :: ndemand_wp_mo_g
        real, pointer, dimension(:) :: ndemand_wp_npp_mo_g
        real, pointer, dimension(:) :: nuptake_p_nh4_mo_g
        real, pointer, dimension(:) :: nuptake_p_no3_mo_g
        real, pointer, dimension(:) :: nuptake_a_actl_nh4_mo_g
        real, pointer, dimension(:) :: nuptake_a_actl_no3_mo_g
        real, pointer, dimension(:) :: nalloc_l_mo_g
        real, pointer, dimension(:) :: nalloc_s_mo_g
        real, pointer, dimension(:) :: nalloc_r_mo_g
        real, pointer, dimension(:) :: nresorped_s_mo_g
        real, pointer, dimension(:) :: nresorped_r_mo_g
        real, pointer, dimension(:) :: nre_alloc_s2l_mo_g
        real, pointer, dimension(:) :: nre_alloc_r2l_mo_g
        real, pointer, dimension(:) :: nleafns2s_mo_g
        real, pointer, dimension(:) :: nstemns2s_mo_g
        real, pointer, dimension(:) :: nrootns2s_mo_g
        real, pointer, dimension(:) :: nlitr_l_mo_g
        real, pointer, dimension(:) :: nlitr_s_mo_g
        real, pointer, dimension(:) :: nlitr_r_mo_g
        real, pointer, dimension(:) :: gl2bl_grass_nflux_mo_g
        real, pointer, dimension(:) :: nhumtrs_mo_g
        real, pointer, dimension(:) :: nmineral_litr_mo_g
        real, pointer, dimension(:) :: nmineral_humus_mo_g
        real, pointer, dimension(:) :: nimmobil_nh4_mo_g
        real, pointer, dimension(:) :: nimmobil_no3_mo_g
        real, pointer, dimension(:) :: nvgbiomas_mo_g
        real, pointer, dimension(:) :: fNnetland_mo_g

        ! local
        integer :: i,m,j,nt
        real    :: barefrac
        real    :: sumfare
        integer :: NDMONTH
        integer :: imonth
        real, dimension(1) :: timeStamp
        real, dimension(icc) :: pftExist

        ! point pointers

        dofire                => c_switch%dofire
        lnduseon              => c_switch%lnduseon
        PFTCompetition        => c_switch%PFTCompetition
        doperpftoutput        => c_switch%doperpftoutput
        dopertileoutput       => c_switch%dopertileoutput
        transientOBSWETF      => c_switch%transientOBSWETF
        fixedYearOBSWETF      => c_switch%fixedYearOBSWETF
        Ncycle_on             => c_switch%Ncycle_on

        FAREROT => class_rot%FAREROT

        pftexistrow           => vrot%pftexist
        fcancmxrow            => vrot%fcancmx
        laimaxg_mo            => ctem_mo%laimaxg_mo
        gleafmas_mo           => ctem_mo%gleafmas_mo
        gleafmasns_mo         => ctem_mo%gleafmasns_mo
        gleafmass_mo          => ctem_mo%gleafmass_mo
        stemmass_mo           => ctem_mo%stemmass_mo
        stemmassns_mo         => ctem_mo%stemmassns_mo
        stemmasss_mo          => ctem_mo%stemmasss_mo
        rootmass_mo           => ctem_mo%rootmass_mo
        rootmassns_mo         => ctem_mo%rootmassns_mo
        rootmasss_mo          => ctem_mo%rootmasss_mo
        litrfallveg_mo        => ctem_mo%litrfallveg_mo
        humiftrsveg_mo        => ctem_mo%humiftrsveg_mo
        npp_mo                => ctem_mo%npp_mo
        gpp_mo                => ctem_mo%gpp_mo
        vcmax0_mo             => ctem_mo%vcmax0_mo
        leafns2s_mo           => ctem_mo%leafns2s_mo
        stemns2s_mo           => ctem_mo%stemns2s_mo
        rootns2s_mo           => ctem_mo%rootns2s_mo
        re_alloc_s2l_mo       => ctem_mo%re_alloc_s2l_mo
        re_alloc_r2l_mo       => ctem_mo%re_alloc_r2l_mo
        re_alloc_sr2l_mo      => ctem_mo%re_alloc_sr2l_mo
        vgbiomas_mo           => ctem_mo%vgbiomas_mo
        vgbiomasns_mo         => ctem_mo%vgbiomasns_mo
        vgbiomass_mo          => ctem_mo%vgbiomass_mo
        autores_mo            => ctem_mo%autores_mo
        totcmass_mo           => ctem_mo%totcmass_mo
        litrmass_mo           => ctem_mo%litrmass_mo
        soilcmas_mo           => ctem_mo%soilcmas_mo
        nh4_mass_mo           => ctem_mo%nh4_mass_mo
        no3_mass_mo           => ctem_mo%no3_mass_mo
        nlitrmass_mo          => ctem_mo%nlitrmass_mo
        soilnmas_mo           => ctem_mo%soilnmas_mo
        ngleafmas_mo          => ctem_mo%ngleafmas_mo
        ngleafmasns_mo        => ctem_mo%ngleafmasns_mo
        ngleafmass_mo         => ctem_mo%ngleafmass_mo
        nbleafmas_mo          => ctem_mo%nbleafmas_mo
        nstemmass_mo          => ctem_mo%nstemmass_mo
        nstemmassns_mo        => ctem_mo%nstemmassns_mo
        nstemmasss_mo         => ctem_mo%nstemmasss_mo
        nrootmass_mo          => ctem_mo%nrootmass_mo
        nrootmassns_mo        => ctem_mo%nrootmassns_mo
        nrootmasss_mo         => ctem_mo%nrootmasss_mo
        c2n_l_mo              => ctem_mo%c2n_l_mo
        c2n_s_mo              => ctem_mo%c2n_s_mo
        c2n_r_mo              => ctem_mo%c2n_r_mo
        c2n_wp_mo             => ctem_mo%c2n_wp_mo
        c2n_litr_mo           => ctem_mo%c2n_litr_mo
        c2n_humus_mo          => ctem_mo%c2n_humus_mo
        nep_mo                => ctem_mo%nep_mo
        litres_mo             => ctem_mo%litres_mo
        soilcres_mo           => ctem_mo%soilcres_mo
        hetrores_mo           => ctem_mo%hetrores_mo
        nbp_mo                => ctem_mo%nbp_mo
        emit_co2_mo           => ctem_mo%emit_co2_mo
        emit_co_mo            => ctem_mo%emit_co_mo
        emit_ch4_mo           => ctem_mo%emit_ch4_mo
        emit_nmhc_mo          => ctem_mo%emit_nmhc_mo
        emit_h2_mo            => ctem_mo%emit_h2_mo
        emit_nox_mo           => ctem_mo%emit_nox_mo
        emit_n2o_mo           => ctem_mo%emit_n2o_mo
        emit_pm25_mo          => ctem_mo%emit_pm25_mo
        emit_tpm_mo           => ctem_mo%emit_tpm_mo
        emit_tc_mo            => ctem_mo%emit_tc_mo
        emit_oc_mo            => ctem_mo%emit_oc_mo
        emit_bc_mo            => ctem_mo%emit_bc_mo
        bterm_mo              => ctem_mo%bterm_mo
        mterm_mo              => ctem_mo%mterm_mo
        burnfrac_mo           => ctem_mo%burnfrac_mo
        smfuncveg_mo          => ctem_mo%smfuncveg_mo
        bnf_mo                => ctem_mo%bnf_mo
        bnf_anthrop_mo        => ctem_mo%bnf_anthrop_mo
        bnf_natural_mo        => ctem_mo%bnf_natural_mo
        nitrif_mo             => ctem_mo%nitrif_mo
        no_nit_mo             => ctem_mo%no_nit_mo
        no_denit_mo           => ctem_mo%no_denit_mo
        no_nitdenit_mo        => ctem_mo%no_nitdenit_mo
        n2o_nit_mo            => ctem_mo%n2o_nit_mo
        n2o_denit_mo          => ctem_mo%n2o_denit_mo
        n2o_nitdenit_mo       => ctem_mo%n2o_nitdenit_mo
        n2_denit_mo           => ctem_mo%n2_denit_mo
        nvol_mo               => ctem_mo%nvol_mo
        nleach_mo             => ctem_mo%nleach_mo
        appl_fert_mo          => ctem_mo%appl_fert_mo
        ndep_nh4_mo           => ctem_mo%ndep_nh4_mo
        ndep_no3_mo           => ctem_mo%ndep_no3_mo
        ndemand_wp_mo         => ctem_mo%ndemand_wp_mo
        ndemand_wp_npp_mo     => ctem_mo%ndemand_wp_npp_mo
        nuptake_p_nh4_mo      => ctem_mo%nuptake_p_nh4_mo
        nuptake_p_no3_mo      => ctem_mo%nuptake_p_no3_mo
        nuptake_a_actl_nh4_mo => ctem_mo%nuptake_a_actl_nh4_mo
        nuptake_a_actl_no3_mo => ctem_mo%nuptake_a_actl_no3_mo
        nalloc_l_mo           => ctem_mo%nalloc_l_mo
        nalloc_s_mo           => ctem_mo%nalloc_s_mo
        nalloc_r_mo           => ctem_mo%nalloc_r_mo
        nresorped_s_mo        => ctem_mo%nresorped_s_mo
        nresorped_r_mo        => ctem_mo%nresorped_r_mo
        nre_alloc_s2l_mo      => ctem_mo%nre_alloc_s2l_mo
        nre_alloc_r2l_mo      => ctem_mo%nre_alloc_r2l_mo
        nleafns2s_mo          => ctem_mo%nleafns2s_mo
        nstemns2s_mo          => ctem_mo%nstemns2s_mo
        nrootns2s_mo          => ctem_mo%nrootns2s_mo
        nlitr_l_mo            => ctem_mo%nlitr_l_mo
        nlitr_s_mo            => ctem_mo%nlitr_s_mo
        nlitr_r_mo            => ctem_mo%nlitr_r_mo
        gl2bl_grass_nflux_mo  => ctem_mo%gl2bl_grass_nflux_mo
        nhumtrs_mo            => ctem_mo%nhumtrs_mo
        nmineral_litr_mo      => ctem_mo%nmineral_litr_mo
        nmineral_humus_mo     => ctem_mo%nmineral_humus_mo
        nimmobil_nh4_mo       => ctem_mo%nimmobil_nh4_mo
        nimmobil_no3_mo       => ctem_mo%nimmobil_no3_mo
        nvgbiomas_mo          => ctem_mo%nvgbiomas_mo
        fNnetland_mo          => ctem_mo%fNnetland_mo

        laimaxg_mo_t          =>ctem_tile_mo%laimaxg_mo_t
        gleafmas_mo_t         =>ctem_tile_mo%gleafmas_mo_t
        gleafmasns_mo_t       =>ctem_tile_mo%gleafmasns_mo_t
        gleafmass_mo_t        =>ctem_tile_mo%gleafmass_mo_t
        stemmass_mo_t         =>ctem_tile_mo%stemmass_mo_t
        stemmassns_mo_t       =>ctem_tile_mo%stemmassns_mo_t
        stemmasss_mo_t        =>ctem_tile_mo%stemmasss_mo_t
        rootmass_mo_t         =>ctem_tile_mo%rootmass_mo_t
        rootmassns_mo_t       =>ctem_tile_mo%rootmassns_mo_t
        rootmasss_mo_t        =>ctem_tile_mo%rootmasss_mo_t
        litrfall_mo_t         =>ctem_tile_mo%litrfall_mo_t
        humiftrs_mo_t         =>ctem_tile_mo%humiftrs_mo_t
        npp_mo_t              =>ctem_tile_mo%npp_mo_t
        gpp_mo_t              =>ctem_tile_mo%gpp_mo_t
        vcmax0_mo_t           =>ctem_tile_mo%vcmax0_mo_t
        leafns2s_mo_t         =>ctem_tile_mo%leafns2s_mo_t
        stemns2s_mo_t         =>ctem_tile_mo%stemns2s_mo_t
        rootns2s_mo_t         =>ctem_tile_mo%rootns2s_mo_t
        re_alloc_s2l_mo_t     =>ctem_tile_mo%re_alloc_s2l_mo_t
        re_alloc_r2l_mo_t     =>ctem_tile_mo%re_alloc_r2l_mo_t
        re_alloc_sr2l_mo_t    =>ctem_tile_mo%re_alloc_sr2l_mo_t
        vgbiomas_mo_t         =>ctem_tile_mo%vgbiomas_mo_t
        vgbiomasns_mo_t       =>ctem_tile_mo%vgbiomasns_mo_t
        vgbiomass_mo_t        =>ctem_tile_mo%vgbiomass_mo_t
        autores_mo_t          =>ctem_tile_mo%autores_mo_t
        totcmass_mo_t         =>ctem_tile_mo%totcmass_mo_t
        litrmass_mo_t         =>ctem_tile_mo%litrmass_mo_t
        soilcmas_mo_t         =>ctem_tile_mo%soilcmas_mo_t
        nh4_mass_mo_t         =>ctem_tile_mo%nh4_mass_mo_t
        no3_mass_mo_t         =>ctem_tile_mo%no3_mass_mo_t
        ngleafmas_mo_t        =>ctem_tile_mo%ngleafmas_mo_t
        ngleafmasns_mo_t      =>ctem_tile_mo%ngleafmasns_mo_t
        ngleafmass_mo_t       =>ctem_tile_mo%ngleafmass_mo_t
        nbleafmas_mo_t        =>ctem_tile_mo%nbleafmas_mo_t
        nstemmass_mo_t        =>ctem_tile_mo%nstemmass_mo_t
        nstemmassns_mo_t      =>ctem_tile_mo%nstemmassns_mo_t
        nstemmasss_mo_t       =>ctem_tile_mo%nstemmasss_mo_t
        nrootmass_mo_t        =>ctem_tile_mo%nrootmass_mo_t
        nrootmassns_mo_t      =>ctem_tile_mo%nrootmassns_mo_t
        nrootmasss_mo_t       =>ctem_tile_mo%nrootmasss_mo_t
        c2n_l_mo_t            =>ctem_tile_mo%c2n_l_mo_t
        c2n_s_mo_t            =>ctem_tile_mo%c2n_s_mo_t
        c2n_r_mo_t            =>ctem_tile_mo%c2n_r_mo_t
        c2n_wp_mo_t           =>ctem_tile_mo%c2n_wp_mo_t
        c2n_litr_mo_t         =>ctem_tile_mo%c2n_litr_mo_t
        c2n_humus_mo_t        =>ctem_tile_mo%c2n_humus_mo_t
        nlitrmass_mo_t        =>ctem_tile_mo%nlitrmass_mo_t
        soilnmas_mo_t         =>ctem_tile_mo%soilnmas_mo_t
        nep_mo_t              =>ctem_tile_mo%nep_mo_t
        litres_mo_t           =>ctem_tile_mo%litres_mo_t
        soilcres_mo_t         =>ctem_tile_mo%soilcres_mo_t
        hetrores_mo_t         =>ctem_tile_mo%hetrores_mo_t
        nbp_mo_t              =>ctem_tile_mo%nbp_mo_t
        emit_co2_mo_t         =>ctem_tile_mo%emit_co2_mo_t
        emit_co_mo_t          =>ctem_tile_mo%emit_co_mo_t
        emit_ch4_mo_t         =>ctem_tile_mo%emit_ch4_mo_t
        emit_nmhc_mo_t        =>ctem_tile_mo%emit_nmhc_mo_t
        emit_h2_mo_t          =>ctem_tile_mo%emit_h2_mo_t
        emit_nox_mo_t         =>ctem_tile_mo%emit_nox_mo_t
        emit_n2o_mo_t         =>ctem_tile_mo%emit_n2o_mo_t
        emit_pm25_mo_t        =>ctem_tile_mo%emit_pm25_mo_t
        emit_tpm_mo_t         =>ctem_tile_mo%emit_tpm_mo_t
        emit_tc_mo_t          =>ctem_tile_mo%emit_tc_mo_t
        emit_oc_mo_t          =>ctem_tile_mo%emit_oc_mo_t
        emit_bc_mo_t          =>ctem_tile_mo%emit_bc_mo_t
        burnfrac_mo_t         =>ctem_tile_mo%burnfrac_mo_t
        smfuncveg_mo_t        =>ctem_tile_mo%smfuncveg_mo_t
        bterm_mo_t            =>ctem_tile_mo%bterm_mo_t
        luc_emc_mo_t          =>ctem_tile_mo%luc_emc_mo_t
        lterm_mo_t            =>ctem_tile_mo%lterm_mo_t
        lucsocin_mo_t         =>ctem_tile_mo%lucsocin_mo_t
        mterm_mo_t            =>ctem_tile_mo%mterm_mo_t
        lucltrin_mo_t         =>ctem_tile_mo%lucltrin_mo_t
        ch4WetSpec_mo_t       =>ctem_tile_mo%ch4WetSpec_mo_t
        wetfdyn_mo_t          =>ctem_tile_mo%wetfdyn_mo_t
        wetfpres_mo_t         =>ctem_tile_mo%wetfpres_mo_t
        ch4WetDyn_mo_t        =>ctem_tile_mo%ch4WetDyn_mo_t
        ch4soills_mo_t        =>ctem_tile_mo%ch4soills_mo_t
        wind_mo_t             =>ctem_tile_mo%wind_mo_t
        bnf_mo_t              =>ctem_tile_mo%bnf_mo_t
        bnf_anthrop_mo_t      =>ctem_tile_mo%bnf_anthrop_mo_t
        bnf_natural_mo_t      =>ctem_tile_mo%bnf_natural_mo_t
        nitrif_mo_t           =>ctem_tile_mo%nitrif_mo_t
        no_nit_mo_t           =>ctem_tile_mo%no_nit_mo_t
        no_denit_mo_t         =>ctem_tile_mo%no_denit_mo_t
        no_nitdenit_mo_t      =>ctem_tile_mo%no_nitdenit_mo_t
        n2o_nit_mo_t          =>ctem_tile_mo%n2o_nit_mo_t
        n2o_denit_mo_t        =>ctem_tile_mo%n2o_denit_mo_t
        n2o_nitdenit_mo_t     =>ctem_tile_mo%n2o_nitdenit_mo_t
        n2_denit_mo_t         =>ctem_tile_mo%n2_denit_mo_t
        nvol_mo_t             =>ctem_tile_mo%nvol_mo_t
        nleach_mo_t           =>ctem_tile_mo%nleach_mo_t
        appl_fert_mo_t        =>ctem_tile_mo%appl_fert_mo_t
        ndep_nh4_mo_t         =>ctem_tile_mo%ndep_nh4_mo_t
        ndep_no3_mo_t         =>ctem_tile_mo%ndep_no3_mo_t
        ndemand_wp_mo_t       =>ctem_tile_mo%ndemand_wp_mo_t
        ndemand_wp_npp_mo_t   =>ctem_tile_mo%ndemand_wp_npp_mo_t
        nuptake_p_nh4_mo_t    =>ctem_tile_mo%nuptake_p_nh4_mo_t
        nuptake_p_no3_mo_t    =>ctem_tile_mo%nuptake_p_no3_mo_t
        nuptake_a_actl_nh4_mo_t=>ctem_tile_mo%nuptake_a_actl_nh4_mo_t
        nuptake_a_actl_no3_mo_t=>ctem_tile_mo%nuptake_a_actl_no3_mo_t
        nalloc_l_mo_t         =>ctem_tile_mo%nalloc_l_mo_t
        nalloc_s_mo_t         =>ctem_tile_mo%nalloc_s_mo_t
        nalloc_r_mo_t         =>ctem_tile_mo%nalloc_r_mo_t
        nresorped_s_mo_t      =>ctem_tile_mo%nresorped_s_mo_t
        nresorped_r_mo_t      =>ctem_tile_mo%nresorped_r_mo_t
        nre_alloc_s2l_mo_t    =>ctem_tile_mo%nre_alloc_s2l_mo_t
        nre_alloc_r2l_mo_t    =>ctem_tile_mo%nre_alloc_r2l_mo_t
        nleafns2s_mo_t        =>ctem_tile_mo%nleafns2s_mo_t
        nstemns2s_mo_t        =>ctem_tile_mo%nstemns2s_mo_t
        nrootns2s_mo_t        =>ctem_tile_mo%nrootns2s_mo_t
        nlitr_l_mo_t          =>ctem_tile_mo%nlitr_l_mo_t
        nlitr_s_mo_t          =>ctem_tile_mo%nlitr_s_mo_t
        nlitr_r_mo_t          =>ctem_tile_mo%nlitr_r_mo_t
        gl2bl_grass_nflux_mo_t=>ctem_tile_mo%gl2bl_grass_nflux_mo_t
        nhumtrs_mo_t          =>ctem_tile_mo%nhumtrs_mo_t
        nmineral_litr_mo_t    =>ctem_tile_mo%nmineral_litr_mo_t
        nmineral_humus_mo_t   =>ctem_tile_mo%nmineral_humus_mo_t
        nimmobil_nh4_mo_t     =>ctem_tile_mo%nimmobil_nh4_mo_t
        nimmobil_no3_mo_t     =>ctem_tile_mo%nimmobil_no3_mo_t
        fNnetland_mo_t        =>ctem_tile_mo%fNnetland_mo_t
        nvgbiomas_mo_t        =>ctem_tile_mo%nvgbiomas_mo_t

        gppvegrow         => vrot%gppveg
        vcmax0row         => vrot%vcmax0
        leafns2srow       => vrot%leafns2s
        stemns2srow       => vrot%stemns2s
        rootns2srow       => vrot%rootns2s
        re_alloc_s2lrow   => vrot%re_alloc_s2l
        re_alloc_r2lrow   => vrot%re_alloc_r2l
        re_alloc_sr2lrow  => vrot%re_alloc_sr2l
        nepvegrow         => vrot%nepveg
        nbpvegrow         => vrot%nbpveg
        nppvegrow         => vrot%nppveg
        hetroresvegrow    => vrot%hetroresveg
        autoresvegrow     => vrot%autoresveg
        litresvegrow      => vrot%litresveg
        soilcresvegrow    => vrot%soilcresveg
        rmlvegaccrow      => vrot%rmlvegacc
        rmsvegrow         => vrot%rmsveg
        rmrvegrow         => vrot%rmrveg
        rgvegrow          => vrot%rgveg
        ailcgrow          => vrot%ailcg
        emit_co2row       => vrot%emit_co2
        emit_corow        => vrot%emit_co
        emit_ch4row       => vrot%emit_ch4
        emit_nmhcrow      => vrot%emit_nmhc
        emit_h2row        => vrot%emit_h2
        emit_noxrow       => vrot%emit_nox
        emit_n2orow       => vrot%emit_n2o
        emit_pm25row      => vrot%emit_pm25
        emit_tpmrow       => vrot%emit_tpm
        emit_tcrow        => vrot%emit_tc
        emit_ocrow        => vrot%emit_oc
        emit_bcrow        => vrot%emit_bc
        burnfracrow       => vrot%burnfrac
        burnvegfrow       => vrot%burnvegf
        smfuncvegrow      => vrot%smfuncveg
        btermrow          => vrot%bterm
        ltermrow          => vrot%lterm
        mtermrow          => vrot%mterm
        lucemcomrow       => vrot%lucemcom
        lucltrinrow       => vrot%lucltrin
        lucsocinrow       => vrot%lucsocin
        ch4WetSpecrow     => vrot%ch4WetSpec
        wetfdynrow        => vrot%wetfdyn
        wetfrac_presrow   => vrot%wetfrac_pres

        ch4WetDynrow      => vrot%ch4WetDyn
        ch4soillsrow      => vrot%ch4_soills
        litrmassrow       => vrot%litrmass
        soilcmasrow       => vrot%soilcmas
        nh4_massrow       => vrot%nh4_mass
        no3_massrow       => vrot%no3_mass
        nlitrmassrow      => vrot%nlitrmass
        soilnmasrow       => vrot%soilnmas
        ngleafmasrow      => vrot%ngleafmas
        ngleafmasnsrow    => vrot%ngleafmas_ns
        ngleafmassrow     => vrot%ngleafmas_s
        nbleafmasrow      => vrot%nbleafmas
        nstemmassrow      => vrot%nstemmass
        nstemmassnsrow    => vrot%nstemmass_ns
        nstemmasssrow     => vrot%nstemmass_s
        nrootmassrow      => vrot%nrootmass
        nrootmassnsrow    => vrot%nrootmass_ns
        nrootmasssrow     => vrot%nrootmass_s
        c2nveg_lrow       => vrot%c2nveg_l
        c2nveg_srow       => vrot%c2nveg_s
        c2nveg_rrow       => vrot%c2nveg_r
        c2nveg_wprow      => vrot%c2nveg_wp
        c2nveg_litrrow    => vrot%c2nveg_litr
        c2nveg_humusrow   => vrot%c2nveg_humus
        vgbiomas_vegrow   => vrot%vgbiomas_veg
        vgbiomasns_vegrow => vrot%vgbiomasns_veg
        vgbiomass_vegrow  => vrot%vgbiomass_veg
        gleafmasrow       => vrot%gleafmas
        gleafmasnsrow     => vrot%gleafmas_ns
        gleafmassrow      => vrot%gleafmas_s
        stemmassrow       => vrot%stemmass
        stemmassnsrow     => vrot%stemmass_ns
        stemmasssrow      => vrot%stemmass_s
        rootmassrow       => vrot%rootmass
        rootmassnsrow     => vrot%rootmass_ns
        rootmasssrow      => vrot%rootmass_s
        uvaccrow_m        => vrot%uvaccrow_m
        vvaccrow_m        => vrot%vvaccrow_m
        litrfallvegrow    => vrot%litrfallveg
        humiftrsvegrow    => vrot%humiftrsveg
        bnfrow            => vrot%bnf
        bnf_anthroprow    => vrot%bnf_anthrop
        bnf_naturalrow    => vrot%bnf_natural
        bnfvegrow         => vrot%bnfveg
        nitrifrow         => vrot%nitrif
        nitrifvegrow      => vrot%nitrifveg
        no_nitrow         => vrot%no_nit
        no_nitvegrow      => vrot%no_nitveg
        no_denitrow       => vrot%no_denit
        no_denitvegrow    => vrot%no_denitveg
        no_nitdenitrow    => vrot%no_nitdenit
        no_nitdenitvegrow => vrot%no_nitdenitveg
        n2o_nitrow        => vrot%n2o_nit
	      n2o_nitvegrow     => vrot%n2o_nitveg
        n2o_denitrow      => vrot%n2o_denit
	      n2o_denitvegrow   => vrot%n2o_denitveg
        n2o_nitdenitrow   => vrot%n2o_nitdenit
	      n2o_nitdenitvegrow=> vrot%n2o_nitdenitveg
        n2_denitrow       => vrot%n2_denit
        n2_denitvegrow    => vrot%n2_denitveg
        nvolrow           => vrot%nvol
        nvolvegrow        => vrot%nvolveg
        nleachrow         => vrot%nleach
	      nleachvegrow      => vrot%nleachveg
        appl_fertrow      => vrot%appl_fert
        ndep_nh4row       => vrot%ndep_nh4
        ndep_no3row       => vrot%ndep_no3
        ndemandveg_wprow  => vrot%ndemandveg_wp
        ndemandveg_wp_npprow     => vrot%ndemandveg_wp_npp
        nuptake_p_nh4row         => vrot%nuptake_p_nh4
        nuptakeveg_p_nh4row      => vrot%nuptakeveg_p_nh4
        nuptake_p_no3row         => vrot%nuptake_p_no3
        nuptakeveg_p_no3row      => vrot%nuptakeveg_p_no3
        nuptake_a_actl_nh4row    => vrot%nuptake_a_actl_nh4
        nuptakeveg_a_actl_nh4row => vrot%nuptakeveg_a_actl_nh4
        nuptake_a_actl_no3row    => vrot%nuptake_a_actl_no3
        nuptakeveg_a_actl_no3row => vrot%nuptakeveg_a_actl_no3
        nalloc_lrow              => vrot%nalloc_l
        nallocveg_lrow           => vrot%nallocveg_l
        nalloc_srow              => vrot%nalloc_s
        nallocveg_srow           => vrot%nallocveg_s
        nalloc_rrow              => vrot%nalloc_r
        nallocveg_rrow           => vrot%nallocveg_r
        nresorped_srow           => vrot%nresorped_s
        nresorpedveg_srow        => vrot%nresorpedveg_s
        nresorped_rrow           => vrot%nresorped_r
        nresorpedveg_rrow        => vrot%nresorpedveg_r
        nre_alloc_s2lrow         => vrot%nre_alloc_s2l
        nre_allocveg_s2lrow      => vrot%nre_allocveg_s2l
        nre_alloc_r2lrow         => vrot%nre_alloc_r2l
        nre_allocveg_r2lrow      => vrot%nre_allocveg_r2l
        nleafns2srow             => vrot%nleafns2s
        nleafns2svegrow          => vrot%nleafns2sveg
        nstemns2srow             => vrot%nstemns2s
        nstemns2svegrow          => vrot%nstemns2sveg
        nrootns2srow             => vrot%nrootns2s
        nrootns2svegrow          => vrot%nrootns2sveg
        nlitr_lrow               => vrot%nlitr_l
        nlitrveg_lrow            => vrot%nlitrveg_l
        nlitr_srow               => vrot%nlitr_s
        nlitrveg_srow            => vrot%nlitrveg_s
        nlitr_rrow               => vrot%nlitr_r
        nlitrveg_rrow            => vrot%nlitrveg_r
        gl2bl_grass_nfluxrow     => vrot%gl2bl_grass_nflux
        nhumtrsrow               => vrot%nhumtrs
        nhumtrsvegrow            => vrot%nhumtrsveg
        nmineral_litrrow         => vrot%nmineral_litr
        nmineralveg_litrrow      => vrot%nmineralveg_litr
        nmineral_humusrow        => vrot%nmineral_humus
        nmineralveg_humusrow     => vrot%nmineralveg_humus
        nimmobil_nh4row          => vrot%nimmobil_nh4
        nimmobilveg_nh4row       => vrot%nimmobilveg_nh4
        nimmobil_no3row          => vrot%nimmobil_no3
        nimmobilveg_no3row       => vrot%nimmobilveg_no3
        fNnetlandrow             => vrot%fNnetland
        fNnetlandvegrow          => vrot%fNnetlandveg
        nvgbiomas_vegrow         => vrot%nvgbiomas_veg

        laimaxg_mo_g        =>ctem_grd_mo%laimaxg_mo_g
        gleafmas_mo_g       =>ctem_grd_mo%gleafmas_mo_g
        gleafmasns_mo_g     =>ctem_grd_mo%gleafmasns_mo_g
        gleafmass_mo_g      =>ctem_grd_mo%gleafmass_mo_g
        stemmass_mo_g       =>ctem_grd_mo%stemmass_mo_g
        stemmassns_mo_g     =>ctem_grd_mo%stemmassns_mo_g
        stemmasss_mo_g      =>ctem_grd_mo%stemmasss_mo_g
        rootmass_mo_g       =>ctem_grd_mo%rootmass_mo_g
        rootmassns_mo_g     =>ctem_grd_mo%rootmassns_mo_g
        rootmasss_mo_g      =>ctem_grd_mo%rootmasss_mo_g
        litrmass_mo_g       =>ctem_grd_mo%litrmass_mo_g
        soilcmas_mo_g       =>ctem_grd_mo%soilcmas_mo_g
        nh4_mass_mo_g       =>ctem_grd_mo%nh4_mass_mo_g
        no3_mass_mo_g       =>ctem_grd_mo%no3_mass_mo_g
        ngleafmas_mo_g      =>ctem_grd_mo%ngleafmas_mo_g
        ngleafmasns_mo_g    =>ctem_grd_mo%ngleafmasns_mo_g
        ngleafmass_mo_g     =>ctem_grd_mo%ngleafmass_mo_g
        nbleafmas_mo_g      =>ctem_grd_mo%nbleafmas_mo_g
        nstemmass_mo_g      =>ctem_grd_mo%nstemmass_mo_g
        nstemmassns_mo_g    =>ctem_grd_mo%nstemmassns_mo_g
        nstemmasss_mo_g     =>ctem_grd_mo%nstemmasss_mo_g
        nrootmass_mo_g      =>ctem_grd_mo%nrootmass_mo_g
        nrootmassns_mo_g    =>ctem_grd_mo%nrootmassns_mo_g
        nrootmasss_mo_g     =>ctem_grd_mo%nrootmasss_mo_g
        c2n_l_mo_g          =>ctem_grd_mo%c2n_l_mo_g
        c2n_s_mo_g          =>ctem_grd_mo%c2n_s_mo_g
        c2n_r_mo_g          =>ctem_grd_mo%c2n_r_mo_g
        c2n_wp_mo_g         =>ctem_grd_mo%c2n_wp_mo_g
        c2n_litr_mo_g       =>ctem_grd_mo%c2n_litr_mo_g
        c2n_humus_mo_g      =>ctem_grd_mo%c2n_humus_mo_g
        nlitrmass_mo_g      =>ctem_grd_mo%nlitrmass_mo_g
        soilnmas_mo_g       =>ctem_grd_mo%soilnmas_mo_g
        litrfall_mo_g       =>ctem_grd_mo%litrfall_mo_g
        humiftrs_mo_g       =>ctem_grd_mo%humiftrs_mo_g
        npp_mo_g            =>ctem_grd_mo%npp_mo_g
        gpp_mo_g            =>ctem_grd_mo%gpp_mo_g
        vcmax0_mo_g         =>ctem_grd_mo%vcmax0_mo_g
        leafns2s_mo_g       =>ctem_grd_mo%leafns2s_mo_g
        stemns2s_mo_g       =>ctem_grd_mo%stemns2s_mo_g
        rootns2s_mo_g       =>ctem_grd_mo%rootns2s_mo_g
        re_alloc_s2l_mo_g   =>ctem_grd_mo%re_alloc_s2l_mo_g
        re_alloc_r2l_mo_g   =>ctem_grd_mo%re_alloc_r2l_mo_g
        re_alloc_sr2l_mo_g  =>ctem_grd_mo%re_alloc_sr2l_mo_g
        nep_mo_g            =>ctem_grd_mo%nep_mo_g
        nbp_mo_g            =>ctem_grd_mo%nbp_mo_g
        hetrores_mo_g       =>ctem_grd_mo%hetrores_mo_g
        autores_mo_g        =>ctem_grd_mo%autores_mo_g
        litres_mo_g         =>ctem_grd_mo%litres_mo_g
        soilcres_mo_g       =>ctem_grd_mo%soilcres_mo_g
        vgbiomas_mo_g       =>ctem_grd_mo%vgbiomas_mo_g
        vgbiomasns_mo_g     =>ctem_grd_mo%vgbiomasns_mo_g
        vgbiomass_mo_g      =>ctem_grd_mo%vgbiomass_mo_g
        totcmass_mo_g       =>ctem_grd_mo%totcmass_mo_g
        emit_co2_mo_g       =>ctem_grd_mo%emit_co2_mo_g
        emit_co_mo_g        =>ctem_grd_mo%emit_co_mo_g
        emit_ch4_mo_g       =>ctem_grd_mo%emit_ch4_mo_g
        emit_nmhc_mo_g      =>ctem_grd_mo%emit_nmhc_mo_g
        emit_h2_mo_g        =>ctem_grd_mo%emit_h2_mo_g
        emit_nox_mo_g       =>ctem_grd_mo%emit_nox_mo_g
        emit_n2o_mo_g       =>ctem_grd_mo%emit_n2o_mo_g
        emit_pm25_mo_g      =>ctem_grd_mo%emit_pm25_mo_g
        emit_tpm_mo_g       =>ctem_grd_mo%emit_tpm_mo_g
        emit_tc_mo_g        =>ctem_grd_mo%emit_tc_mo_g
        emit_oc_mo_g        =>ctem_grd_mo%emit_oc_mo_g
        emit_bc_mo_g        =>ctem_grd_mo%emit_bc_mo_g
        smfuncveg_mo_g      =>ctem_grd_mo%smfuncveg_mo_g
        luc_emc_mo_g        =>ctem_grd_mo%luc_emc_mo_g
        lucltrin_mo_g       =>ctem_grd_mo%lucltrin_mo_g
        lucsocin_mo_g       =>ctem_grd_mo%lucsocin_mo_g
        burnfrac_mo_g       =>ctem_grd_mo%burnfrac_mo_g
        bterm_mo_g          =>ctem_grd_mo%bterm_mo_g
        lterm_mo_g          =>ctem_grd_mo%lterm_mo_g
        mterm_mo_g          =>ctem_grd_mo%mterm_mo_g
        ch4WetSpec_mo_g     =>ctem_grd_mo%ch4WetSpec_mo_g
        wetfdyn_mo_g        =>ctem_grd_mo%wetfdyn_mo_g
        wetfpres_mo_g       =>ctem_grd_mo%wetfpres_mo_g
        ch4WetDyn_mo_g      =>ctem_grd_mo%ch4WetDyn_mo_g
        ch4soills_mo_g      =>ctem_grd_mo%ch4soills_mo_g
        bnf_mo_g            =>ctem_grd_mo%bnf_mo_g
        bnf_anthrop_mo_g    =>ctem_grd_mo%bnf_anthrop_mo_g
        bnf_natural_mo_g    =>ctem_grd_mo%bnf_natural_mo_g
        nitrif_mo_g         =>ctem_grd_mo%nitrif_mo_g
        no_nit_mo_g         =>ctem_grd_mo%no_nit_mo_g
        no_denit_mo_g       =>ctem_grd_mo%no_denit_mo_g
        no_nitdenit_mo_g    =>ctem_grd_mo%no_nitdenit_mo_g
        n2o_nit_mo_g        =>ctem_grd_mo%n2o_nit_mo_g
        n2o_denit_mo_g      =>ctem_grd_mo%n2o_denit_mo_g
        n2o_nitdenit_mo_g   =>ctem_grd_mo%n2o_nitdenit_mo_g
        n2_denit_mo_g       =>ctem_grd_mo%n2_denit_mo_g
        nvol_mo_g           =>ctem_grd_mo%nvol_mo_g
        nleach_mo_g         =>ctem_grd_mo%nleach_mo_g
        appl_fert_mo_g      =>ctem_grd_mo%appl_fert_mo_g
        ndep_nh4_mo_g       =>ctem_grd_mo%ndep_nh4_mo_g
        ndep_no3_mo_g       =>ctem_grd_mo%ndep_no3_mo_g
        ndemand_wp_mo_g     =>ctem_grd_mo%ndemand_wp_mo_g
        ndemand_wp_npp_mo_g =>ctem_grd_mo%ndemand_wp_npp_mo_g
        nuptake_p_nh4_mo_g  =>ctem_grd_mo%nuptake_p_nh4_mo_g
        nuptake_p_no3_mo_g  =>ctem_grd_mo%nuptake_p_no3_mo_g
        nuptake_a_actl_nh4_mo_g=>ctem_grd_mo%nuptake_a_actl_nh4_mo_g
        nuptake_a_actl_no3_mo_g=>ctem_grd_mo%nuptake_a_actl_no3_mo_g
        nalloc_l_mo_g       => ctem_grd_mo%nalloc_l_mo_g
        nalloc_s_mo_g       => ctem_grd_mo%nalloc_s_mo_g
        nalloc_r_mo_g       => ctem_grd_mo%nalloc_r_mo_g
        nresorped_s_mo_g    => ctem_grd_mo%nresorped_s_mo_g
        nresorped_r_mo_g    => ctem_grd_mo%nresorped_r_mo_g
        nre_alloc_s2l_mo_g  => ctem_grd_mo%nre_alloc_s2l_mo_g
        nre_alloc_r2l_mo_g  => ctem_grd_mo%nre_alloc_r2l_mo_g
        nleafns2s_mo_g      => ctem_grd_mo%nleafns2s_mo_g
        nstemns2s_mo_g      => ctem_grd_mo%nstemns2s_mo_g
        nrootns2s_mo_g      => ctem_grd_mo%nrootns2s_mo_g
        nlitr_l_mo_g        => ctem_grd_mo%nlitr_l_mo_g
        nlitr_s_mo_g        => ctem_grd_mo%nlitr_s_mo_g
        nlitr_r_mo_g        => ctem_grd_mo%nlitr_r_mo_g
        gl2bl_grass_nflux_mo_g=> ctem_grd_mo%gl2bl_grass_nflux_mo_g
        nhumtrs_mo_g        => ctem_grd_mo%nhumtrs_mo_g
        nmineral_litr_mo_g  => ctem_grd_mo%nmineral_litr_mo_g
        nmineral_humus_mo_g => ctem_grd_mo%nmineral_humus_mo_g
        nimmobil_nh4_mo_g   => ctem_grd_mo%nimmobil_nh4_mo_g
        nimmobil_no3_mo_g   => ctem_grd_mo%nimmobil_no3_mo_g
        fNnetland_mo_g      => ctem_grd_mo%fNnetland_mo_g
        nvgbiomas_mo_g      =>ctem_grd_mo%nvgbiomas_mo_g

        !> ------------

        !> Accumulate monthly outputs

        i = 1 ! offline nlat is always 1 so this array position is always 1.
        do 863 m = 1,nmtest
            do j=1,icc

                !> Accumulate monthly outputs at the per PFT level.
                if (ailcgrow(i,m,j) .gt. laimaxg_mo(i,m,j)) then
                    laimaxg_mo(i,m,j)=ailcgrow(i,m,j)
                end if

                npp_mo(i,m,j)          = npp_mo(i,m,j)          + nppvegrow(i,m,j)
                gpp_mo(i,m,j)          = gpp_mo(i,m,j)          + gppvegrow(i,m,j)
                leafns2s_mo(i,m,j)     = leafns2s_mo(i,m,j)     + leafns2srow(i,m,j)
                stemns2s_mo(i,m,j)     = stemns2s_mo(i,m,j)     + stemns2srow(i,m,j)
                rootns2s_mo(i,m,j)     = rootns2s_mo(i,m,j)     + rootns2srow(i,m,j)
                re_alloc_s2l_mo(i,m,j) = re_alloc_s2l_mo(i,m,j) + re_alloc_s2lrow(i,m,j)
                re_alloc_r2l_mo(i,m,j) = re_alloc_r2l_mo(i,m,j) + re_alloc_r2lrow(i,m,j)
                re_alloc_sr2l_mo(i,m,j)= re_alloc_sr2l_mo(i,m,j)+ re_alloc_sr2lrow(i,m,j)
                nep_mo(i,m,j)      = nep_mo(i,m,j)      + nepvegrow(i,m,j)
                nbp_mo(i,m,j)      = nbp_mo(i,m,j)      + nbpvegrow(i,m,j)
                hetrores_mo(i,m,j) = hetrores_mo(i,m,j) + hetroresvegrow(i,m,j)
                autores_mo(i,m,j)  = autores_mo(i,m,j)  + autoresvegrow(i,m,j)
                litres_mo(i,m,j)   = litres_mo(i,m,j)   + litresvegrow(i,m,j)
                soilcres_mo(i,m,j) = soilcres_mo(i,m,j) + soilcresvegrow(i,m,j)
                emit_co2_mo(i,m,j) = emit_co2_mo(i,m,j) + emit_co2row(i,m,j)
                emit_co_mo(i,m,j)  = emit_co_mo(i,m,j)  + emit_corow(i,m,j)
                emit_ch4_mo(i,m,j) = emit_ch4_mo(i,m,j) + emit_ch4row(i,m,j)
                emit_nmhc_mo(i,m,j)= emit_nmhc_mo(i,m,j)+ emit_nmhcrow(i,m,j)
                emit_h2_mo(i,m,j)  = emit_h2_mo(i,m,j)  + emit_h2row(i,m,j)
                emit_nox_mo(i,m,j) = emit_nox_mo(i,m,j) + emit_noxrow(i,m,j)
                emit_n2o_mo(i,m,j) = emit_n2o_mo(i,m,j) + emit_n2orow(i,m,j)
                emit_pm25_mo(i,m,j)= emit_pm25_mo(i,m,j)+ emit_pm25row(i,m,j)
                emit_tpm_mo(i,m,j) = emit_tpm_mo(i,m,j) + emit_tpmrow(i,m,j)
                emit_tc_mo(i,m,j)  = emit_tc_mo(i,m,j)  + emit_tcrow(i,m,j)
                emit_oc_mo(i,m,j)  = emit_oc_mo(i,m,j)  + emit_ocrow(i,m,j)
                emit_bc_mo(i,m,j)  = emit_bc_mo(i,m,j)  + emit_bcrow(i,m,j)
                bterm_mo(i,m,j)    = bterm_mo(i,m,j)    + btermrow(i,m,j)
                mterm_mo(i,m,j)    = mterm_mo(i,m,j)    + mtermrow(i,m,j)
                burnfrac_mo(i,m,j) = burnfrac_mo(i,m,j) + burnvegfrow(i,m,j)
                smfuncveg_mo(i,m,j)= smfuncveg_mo(i,m,j)+ smfuncvegrow(i,m,j)
                litrfallveg_mo(i,m,j)= litrfallveg_mo(i,m,j) + litrfallvegrow(i,m,j)
                humiftrsveg_mo(i,m,j)= humiftrsveg_mo(i,m,j) + humiftrsvegrow(i,m,j)
                vcmax0_mo(i,m,j)   = vcmax0_mo(i,m,j)   + vcmax0row(i,m,j)
                if (Ncycle_on) then
                  bnf_mo(i,m,j)          = bnf_mo(i,m,j)         + bnfvegrow(i,m,j)
                  nitrif_mo(i,m,j)       = nitrif_mo(i,m,j)      + nitrifvegrow(i,m,j)
                  no_nit_mo(i,m,j)       = no_nit_mo(i,m,j)      + no_nitvegrow(i,m,j)
                  no_denit_mo(i,m,j)     = no_denit_mo(i,m,j)    + no_denitvegrow(i,m,j)
                  no_nitdenit_mo(i,m,j)  = no_nitdenit_mo(i,m,j) + no_nitdenitvegrow(i,m,j)
                  n2o_nit_mo(i,m,j)      = n2o_nit_mo(i,m,j)     + n2o_nitvegrow(i,m,j)
                  n2o_denit_mo(i,m,j)    = n2o_denit_mo(i,m,j)   + n2o_denitvegrow(i,m,j)
                  n2o_nitdenit_mo(i,m,j) = n2o_nitdenit_mo(i,m,j)+ n2o_nitdenitvegrow(i,m,j)
                  n2_denit_mo(i,m,j)     = n2_denit_mo(i,m,j)    + n2_denitvegrow(i,m,j)
                  nvol_mo(i,m,j)         = nvol_mo(i,m,j)        + nvolvegrow(i,m,j)
                  nleach_mo(i,m,j)       = nleach_mo(i,m,j)      + nleachvegrow(i,m,j)
                  appl_fert_mo(i,m,j)    = appl_fert_mo(i,m,j)   + appl_fertrow(i,m,j)
                  ndep_nh4_mo(i,m,j)     = ndep_nh4_mo(i,m,j)    + ndep_nh4row(i,m,j)
                  ndep_no3_mo(i,m,j)     = ndep_no3_mo(i,m,j)    + ndep_no3row(i,m,j)
                  ndemand_wp_npp_mo(i,m,j)     = ndemand_wp_npp_mo(i,m,j)    + ndemandveg_wp_npprow(i,m,j)
                  nuptake_p_nh4_mo(i,m,j)      = nuptake_p_nh4_mo(i,m,j)     + nuptakeveg_p_nh4row(i,m,j)
                  nuptake_p_no3_mo(i,m,j)      = nuptake_p_no3_mo(i,m,j)     + nuptakeveg_p_no3row(i,m,j)
                  nuptake_a_actl_nh4_mo(i,m,j) = nuptake_a_actl_nh4_mo(i,m,j)+ nuptakeveg_a_actl_nh4row(i,m,j)
                  nuptake_a_actl_no3_mo(i,m,j) = nuptake_a_actl_no3_mo(i,m,j)+ nuptakeveg_a_actl_no3row(i,m,j)
                  nalloc_l_mo(i,m,j)     = nalloc_l_mo(i,m,j)     + nallocveg_lrow(i,m,j)
                  nalloc_s_mo(i,m,j)     = nalloc_s_mo(i,m,j)     + nallocveg_srow(i,m,j)
                  nalloc_r_mo(i,m,j)     = nalloc_r_mo(i,m,j)     + nallocveg_rrow(i,m,j)
                  nresorped_s_mo(i,m,j)  = nresorped_s_mo(i,m,j)  + nresorpedveg_srow(i,m,j)
                  nresorped_r_mo(i,m,j)  = nresorped_r_mo(i,m,j)  + nresorpedveg_rrow(i,m,j)
                  nre_alloc_s2l_mo(i,m,j)= nre_alloc_s2l_mo(i,m,j)+ nre_allocveg_s2lrow(i,m,j)
                  nre_alloc_r2l_mo(i,m,j)= nre_alloc_r2l_mo(i,m,j)+ nre_allocveg_r2lrow(i,m,j)
                  nleafns2s_mo(i,m,j)    = nleafns2s_mo(i,m,j)    + nleafns2svegrow(i,m,j)
                  nstemns2s_mo(i,m,j)    = nstemns2s_mo(i,m,j)    + nstemns2svegrow(i,m,j)
                  nrootns2s_mo(i,m,j)    = nrootns2s_mo(i,m,j)    + nrootns2svegrow(i,m,j)
                  nlitr_l_mo(i,m,j)      = nlitr_l_mo(i,m,j)      + nlitrveg_lrow(i,m,j)
                  nlitr_s_mo(i,m,j)      = nlitr_s_mo(i,m,j)      + nlitrveg_srow(i,m,j)
                  nlitr_r_mo(i,m,j)      = nlitr_r_mo(i,m,j)      + nlitrveg_rrow(i,m,j)
                  gl2bl_grass_nflux_mo(i,m,j)= gl2bl_grass_nflux_mo(i,m,j)+ gl2bl_grass_nfluxrow(i,m,j)
                  nhumtrs_mo(i,m,j)       = nhumtrs_mo(i,m,j)       + nhumtrsvegrow(i,m,j)
                  nmineral_litr_mo(i,m,j) = nmineral_litr_mo(i,m,j) + nmineralveg_litrrow(i,m,j)
                  nmineral_humus_mo(i,m,j)= nmineral_humus_mo(i,m,j)+ nmineralveg_humusrow(i,m,j)
                  nimmobil_nh4_mo(i,m,j)  = nimmobil_nh4_mo(i,m,j)  + nimmobilveg_nh4row(i,m,j)
                  nimmobil_no3_mo(i,m,j)  = nimmobil_no3_mo(i,m,j)  + nimmobilveg_no3row(i,m,j)
                  fNnetland_mo(i,m,j)     = fNnetland_mo(i,m,j)     + fNnetlandvegrow(i,m,j)
                  if (c2nveg_lrow(i,m,j).lt.1000.)  c2n_l_mo(i,m,j) = c2n_l_mo(i,m,j) + c2nveg_lrow(i,m,j)
                  if (c2nveg_srow(i,m,j).lt.1000.)  c2n_s_mo(i,m,j) = c2n_s_mo(i,m,j) + c2nveg_srow(i,m,j)
                  if (c2nveg_rrow(i,m,j).lt.1000.)  c2n_r_mo(i,m,j) = c2n_r_mo(i,m,j) + c2nveg_rrow(i,m,j)
                  if (c2nveg_wprow(i,m,j).lt.1000.) c2n_wp_mo(i,m,j)= c2n_wp_mo(i,m,j)+ c2nveg_wprow(i,m,j)
                  if (c2nveg_litrrow(i,m,j).lt.1000.)  c2n_litr_mo(i,m,j) = c2n_litr_mo(i,m,j) + c2nveg_litrrow(i,m,j)
                  if (c2nveg_humusrow(i,m,j).lt.1000.) c2n_humus_mo(i,m,j)= c2n_humus_mo(i,m,j)+ c2nveg_humusrow(i,m,j)
                endif
            end do !j

            !> Also do the bare ground
            nep_mo(i,m,iccp1)     = nep_mo(i,m,iccp1)      + nepvegrow(i,m,iccp1)
            nbp_mo(i,m,iccp1)     = nbp_mo(i,m,iccp1)      + nbpvegrow(i,m,iccp1)
            hetrores_mo(i,m,iccp1)= hetrores_mo(i,m,iccp1) + hetroresvegrow(i,m,iccp1)
            litres_mo(i,m,iccp1)  = litres_mo(i,m,iccp1)   + litresvegrow(i,m,iccp1)
            soilcres_mo(i,m,iccp1)= soilcres_mo(i,m,iccp1) + soilcresvegrow(i,m,iccp1)
            if (Ncycle_on) then
              bnf_mo(i,m,iccp1)         = bnf_mo(i,m,iccp1)         + bnfvegrow(i,m,iccp1)
              nitrif_mo(i,m,iccp1)      = nitrif_mo(i,m,iccp1)      + nitrifvegrow(i,m,iccp1)
              no_nit_mo(i,m,iccp1)      = no_nit_mo(i,m,iccp1)      + no_nitvegrow(i,m,iccp1)
              no_denit_mo(i,m,iccp1)    = no_denit_mo(i,m,iccp1)    + no_denitvegrow(i,m,iccp1)
              no_nitdenit_mo(i,m,iccp1) = no_nitdenit_mo(i,m,iccp1) + no_nitdenitvegrow(i,m,iccp1)
              n2o_nit_mo(i,m,iccp1)     = n2o_nit_mo(i,m,iccp1)     + n2o_nitvegrow(i,m,iccp1)
              n2o_denit_mo(i,m,iccp1)   = n2o_denit_mo(i,m,iccp1)   + n2o_denitvegrow(i,m,iccp1)
              n2o_nitdenit_mo(i,m,iccp1)= n2o_nitdenit_mo(i,m,iccp1)+ n2o_nitdenitvegrow(i,m,iccp1)
              n2_denit_mo(i,m,iccp1)    = n2_denit_mo(i,m,iccp1)    + n2_denitvegrow(i,m,iccp1)
              nvol_mo(i,m,iccp1)        = nvol_mo(i,m,iccp1)        + nvolvegrow(i,m,iccp1)
              nleach_mo(i,m,iccp1)      = nleach_mo(i,m,iccp1)      + nleachvegrow(i,m,iccp1)
              appl_fert_mo(i,m,iccp1)   = appl_fert_mo(i,m,iccp1)   + appl_fertrow(i,m,iccp1)
              ndep_nh4_mo(i,m,iccp1)    = ndep_nh4_mo(i,m,iccp1)    + ndep_nh4row(i,m,iccp1)
              ndep_no3_mo(i,m,iccp1)    = ndep_no3_mo(i,m,iccp1)    + ndep_no3row(i,m,iccp1)
              nhumtrs_mo(i,m,iccp1)     = nhumtrs_mo(i,m,iccp1)     + nhumtrsvegrow(i,m,iccp1)
              nmineral_litr_mo(i,m,iccp1) = nmineral_litr_mo(i,m,iccp1) + nmineralveg_litrrow(i,m,iccp1)
              nmineral_humus_mo(i,m,iccp1)= nmineral_humus_mo(i,m,iccp1)+ nmineralveg_humusrow(i,m,iccp1)
              nimmobil_nh4_mo(i,m,iccp1)= nimmobil_nh4_mo(i,m,iccp1)+ nimmobilveg_nh4row(i,m,iccp1)
              nimmobil_no3_mo(i,m,iccp1)= nimmobil_no3_mo(i,m,iccp1)+ nimmobilveg_no3row(i,m,iccp1)
              fNnetland_mo(i,m,iccp1)   = fNnetland_mo(i,m,iccp1)   + fNnetlandvegrow(i,m,iccp1)
              bnf_anthrop_mo_t(i,m)     = bnf_anthrop_mo_t(i,m)     + bnf_anthroprow(i,m)
              bnf_natural_mo_t(i,m)     = bnf_natural_mo_t(i,m)     + bnf_naturalrow(i,m)
              if (c2nveg_litrrow(i,m,iccp1).lt.1000.)  c2n_litr_mo(i,m,iccp1) = &
                                                       c2n_litr_mo(i,m,iccp1) + c2nveg_litrrow(i,m,iccp1)
              if (c2nveg_humusrow(i,m,iccp1).lt.1000.) c2n_humus_mo(i,m,iccp1)= &
                                                       c2n_humus_mo(i,m,iccp1)+ c2nveg_humusrow(i,m,iccp1)
            endif

            !> Accumulate monthly outputs at the per tile level.
            luc_emc_mo_t(i,m)    = luc_emc_mo_t(i,m)   + lucemcomrow(i,m)
            lucsocin_mo_t(i,m)   = lucsocin_mo_t(i,m)  + lucsocinrow(i,m)
            lucltrin_mo_t(i,m)   = lucltrin_mo_t(i,m)  + lucltrinrow(i,m)
            ch4WetSpec_mo_t(i,m) = ch4WetSpec_mo_t(i,m)+ ch4WetSpecrow(i,m)
            wetfdyn_mo_t(i,m)    = wetfdyn_mo_t(i,m)   + wetfdynrow(i,m)
            wetfpres_mo_t(i,m)   = wetfpres_mo_t(i,m)  + wetfrac_presrow(i,m)
            ch4WetDyn_mo_t(i,m)  = ch4WetDyn_mo_t(i,m) + ch4WetDynrow(i,m)
            ch4soills_mo_t(i,m)  = ch4soills_mo_t(i,m) + ch4soillsrow(i,m)
            lterm_mo_t(i,m)      = lterm_mo_t(i,m)     + ltermrow(i,m)
            !wind_mo_t(i,m)      = wind_mo_t(i,m) + (sqrt(uvaccrow_m(i,m)**2.0 + vvaccrow_m(i,m)**2.0))*3.6 !>take mean wind speed and convert to km/h

    863     continue ! m

        do 865 nt=1,nmon

            if(iday.eq.mmday(nt))then

                !> Do the mid-month variables (these are not accumulated, we just keep the mid month value for printing in the monthly file)

                do 866 m=1,nmtest

                    do 867 j=1,icc

                        vgbiomas_mo(i,m,j)   = vgbiomas_vegrow(i,m,j)
                        vgbiomasns_mo(i,m,j) = vgbiomasns_vegrow(i,m,j)
                        vgbiomass_mo(i,m,j)  = vgbiomass_vegrow(i,m,j)
			                  litrmass_mo(i,m,j)   = litrmassrow(i,m,j)
                        soilcmas_mo(i,m,j)   = soilcmasrow(i,m,j)
                        gleafmas_mo(i,m,j)   = gleafmasrow(i,m,j)
                        gleafmasns_mo(i,m,j) = gleafmasnsrow(i,m,j)
                        gleafmass_mo(i,m,j)  = gleafmassrow(i,m,j)
                        stemmass_mo(i,m,j)   = stemmassrow(i,m,j)
                        stemmassns_mo(i,m,j) = stemmassnsrow(i,m,j)
                        stemmasss_mo(i,m,j)  = stemmasssrow(i,m,j)
                        rootmass_mo(i,m,j)   = rootmassrow(i,m,j)
                        rootmassns_mo(i,m,j) = rootmassnsrow(i,m,j)
                        rootmasss_mo(i,m,j)  = rootmasssrow(i,m,j)
                        totcmass_mo(i,m,j)   = vgbiomas_vegrow(i,m,j) + litrmassrow(i,m,j) + soilcmasrow(i,m,j)
                        if (Ncycle_on) then
                          nh4_mass_mo(i,m,j)   = nh4_massrow(i,m,j)
                          no3_mass_mo(i,m,j)   = no3_massrow(i,m,j)
                          ngleafmas_mo(i,m,j)  = ngleafmasrow(i,m,j)
                          ngleafmasns_mo(i,m,j)= ngleafmasnsrow(i,m,j)
                          ngleafmass_mo(i,m,j) = ngleafmassrow(i,m,j)
                          nbleafmas_mo(i,m,j)  = nbleafmasrow(i,m,j)
                          nstemmass_mo(i,m,j)  = nstemmassrow(i,m,j)
                          nstemmassns_mo(i,m,j)= nstemmassnsrow(i,m,j)
                          nstemmasss_mo(i,m,j) = nstemmasssrow(i,m,j)
                          nrootmass_mo(i,m,j)  = nrootmassrow(i,m,j)
                          nrootmassns_mo(i,m,j)= nrootmassnsrow(i,m,j)
                          nrootmasss_mo(i,m,j) = nrootmasssrow(i,m,j)
                          nlitrmass_mo(i,m,j)  = nlitrmassrow(i,m,j)
                          soilnmas_mo(i,m,j)   = soilnmasrow(i,m,j)
                          nvgbiomas_mo(i,m,j)  = nvgbiomas_vegrow(i,m,j)
                          ndemand_wp_mo(i,m,j) = ndemandveg_wprow(i,m,j)
                        endif

    867                 continue

                    !> Do the bare fraction too
                    litrmass_mo(i,m,iccp1) = litrmassrow(i,m,iccp1)
                    soilcmas_mo(i,m,iccp1) = soilcmasrow(i,m,iccp1)
                    totcmass_mo(i,m,iccp1) = soilcmasrow(i,m,iccp1) + litrmassrow(i,m,iccp1)
                    if (Ncycle_on) then
                      nh4_mass_mo(i,m,iccp1) = nh4_massrow(i,m,iccp1)
                      no3_mass_mo(i,m,iccp1) = no3_massrow(i,m,iccp1)
                      nlitrmass_mo(i,m,iccp1)= nlitrmassrow(i,m,iccp1)
                      soilnmas_mo(i,m,iccp1) = soilnmasrow(i,m,iccp1)
                    endif

                    barefrac=1.0

                    !> Now find the per tile values:
                    do j=1,icc
                        vgbiomas_mo_t(i,m)   = vgbiomas_mo_t(i,m)    + vgbiomas_mo(i,m,j)   *fcancmxrow(i,m,j)
                        vgbiomasns_mo_t(i,m) = vgbiomasns_mo_t(i,m)  + vgbiomasns_mo(i,m,j) *fcancmxrow(i,m,j)
                        vgbiomass_mo_t(i,m)  = vgbiomass_mo_t(i,m)   + vgbiomass_mo(i,m,j)  *fcancmxrow(i,m,j)
                        litrmass_mo_t(i,m)   = litrmass_mo_t(i,m)    + litrmass_mo(i,m,j)   *fcancmxrow(i,m,j)
                        soilcmas_mo_t(i,m)   = soilcmas_mo_t(i,m)    + soilcmas_mo(i,m,j)   *fcancmxrow(i,m,j)
                        gleafmas_mo_t(i,m)   = gleafmas_mo_t(i,m)    + gleafmas_mo(i,m,j)   *fcancmxrow(i,m,j)
                        gleafmasns_mo_t(i,m) = gleafmasns_mo_t(i,m)  + gleafmasns_mo(i,m,j) *fcancmxrow(i,m,j)
                        gleafmass_mo_t(i,m)  = gleafmass_mo_t(i,m)   + gleafmass_mo(i,m,j)  *fcancmxrow(i,m,j)
                        stemmass_mo_t(i,m)   = stemmass_mo_t(i,m)    + stemmass_mo(i,m,j)   *fcancmxrow(i,m,j)
                        stemmassns_mo_t(i,m) = stemmassns_mo_t(i,m)  + stemmassns_mo(i,m,j) *fcancmxrow(i,m,j)
                        stemmasss_mo_t(i,m)  = stemmasss_mo_t(i,m)   + stemmasss_mo(i,m,j)  *fcancmxrow(i,m,j)
                        rootmass_mo_t(i,m)   = rootmass_mo_t(i,m)    + rootmass_mo(i,m,j)   *fcancmxrow(i,m,j)
                        rootmassns_mo_t(i,m) = rootmassns_mo_t(i,m)  + rootmassns_mo(i,m,j) *fcancmxrow(i,m,j)
                        rootmasss_mo_t(i,m)  = rootmasss_mo_t(i,m)   + rootmasss_mo(i,m,j)  *fcancmxrow(i,m,j)
                        totcmass_mo_t(i,m)   = totcmass_mo_t(i,m)    + totcmass_mo(i,m,j)   *fcancmxrow(i,m,j)
                        if (Ncycle_on) then
                          nh4_mass_mo_t(i,m)   = nh4_mass_mo_t(i,m)    + nh4_mass_mo(i,m,j)   *fcancmxrow(i,m,j)
                          no3_mass_mo_t(i,m)   = no3_mass_mo_t(i,m)    + no3_mass_mo(i,m,j)   *fcancmxrow(i,m,j)
                          nlitrmass_mo_t(i,m)  = nlitrmass_mo_t(i,m)   + nlitrmass_mo(i,m,j)  *fcancmxrow(i,m,j)
                          soilnmas_mo_t(i,m)   = soilnmas_mo_t(i,m)    + soilnmas_mo(i,m,j)   *fcancmxrow(i,m,j)
                          ngleafmas_mo_t(i,m)  = ngleafmas_mo_t(i,m)   + ngleafmas_mo(i,m,j)  *fcancmxrow(i,m,j)
                          ngleafmasns_mo_t(i,m)= ngleafmasns_mo_t(i,m) + ngleafmasns_mo(i,m,j)*fcancmxrow(i,m,j)
                          ngleafmass_mo_t(i,m) = ngleafmass_mo_t(i,m)  + ngleafmass_mo(i,m,j) *fcancmxrow(i,m,j)
                          nbleafmas_mo_t(i,m)  = nbleafmas_mo_t(i,m)   + nbleafmas_mo(i,m,j)  *fcancmxrow(i,m,j)
                          nstemmass_mo_t(i,m)  = nstemmass_mo_t(i,m)   + nstemmass_mo(i,m,j)  *fcancmxrow(i,m,j)
                          nstemmassns_mo_t(i,m)= nstemmassns_mo_t(i,m) + nstemmassns_mo(i,m,j)*fcancmxrow(i,m,j)
                          nstemmasss_mo_t(i,m) = nstemmasss_mo_t(i,m)  + nstemmasss_mo(i,m,j) *fcancmxrow(i,m,j)
                          nrootmass_mo_t(i,m)  = nrootmass_mo_t(i,m)   + nrootmass_mo(i,m,j)  *fcancmxrow(i,m,j)
                          nrootmassns_mo_t(i,m)= nrootmassns_mo_t(i,m) + nrootmassns_mo(i,m,j)*fcancmxrow(i,m,j)
                          nrootmasss_mo_t(i,m) = nrootmasss_mo_t(i,m)  + nrootmasss_mo(i,m,j) *fcancmxrow(i,m,j)
                          nvgbiomas_mo_t(i,m)  = nvgbiomas_mo_t(i,m)   + nvgbiomas_mo(i,m,j)  *fcancmxrow(i,m,j)
                          ndemand_wp_mo_t(i,m) = ndemand_wp_mo_t(i,m)  + ndemand_wp_mo(i,m,j) *fcancmxrow(i,m,j)
                        endif !for Ncycle_on
                        barefrac = barefrac-fcancmxrow(i,m,j)
                    end do

                    !>Also add in the bare fraction contributions.
                    litrmass_mo_t(i,m) = litrmass_mo_t(i,m) + litrmass_mo(i,m,iccp1)*barefrac
                    soilcmas_mo_t(i,m) = soilcmas_mo_t(i,m) + soilcmas_mo(i,m,iccp1)*barefrac
                    totcmass_mo_t(i,m) = totcmass_mo_t(i,m) + (litrmass_mo(i,m,iccp1)+soilcmas_mo(i,m,iccp1))*barefrac
                    if (Ncycle_on) then
                      nh4_mass_mo_t(i,m) = nh4_mass_mo_t(i,m) + nh4_mass_mo(i,m,iccp1)*barefrac
                      no3_mass_mo_t(i,m) = no3_mass_mo_t(i,m) + no3_mass_mo(i,m,iccp1)*barefrac
                      nlitrmass_mo_t(i,m)= nlitrmass_mo_t(i,m)+ nlitrmass_mo(i,m,iccp1)*barefrac
                      soilnmas_mo_t(i,m) = soilnmas_mo_t(i,m) + soilnmas_mo(i,m,iccp1)*barefrac
                    endif

                    !> Now find the gridcell level values:
                    vgbiomas_mo_g(i)   = vgbiomas_mo_g(i)   + vgbiomas_mo_t(i,m)   *FAREROT(i,m)
                    vgbiomasns_mo_g(i) = vgbiomasns_mo_g(i) + vgbiomasns_mo_t(i,m) *FAREROT(i,m)
                    vgbiomass_mo_g(i)  = vgbiomass_mo_g(i)  + vgbiomass_mo_t(i,m)  *FAREROT(i,m)
                    litrmass_mo_g(i)   = litrmass_mo_g(i)   + litrmass_mo_t(i,m)   *FAREROT(i,m)
                    soilcmas_mo_g(i)   = soilcmas_mo_g(i)   + soilcmas_mo_t(i,m)   *FAREROT(i,m)
                    gleafmas_mo_g(i)   = gleafmas_mo_g(i)   + gleafmas_mo_t(i,m)   *FAREROT(i,m)
                    gleafmasns_mo_g(i) = gleafmasns_mo_g(i) + gleafmasns_mo_t(i,m) *FAREROT(i,m)
                    gleafmass_mo_g(i)  = gleafmass_mo_g(i)  + gleafmass_mo_t(i,m)  *FAREROT(i,m)
                    stemmass_mo_g(i)   = stemmass_mo_g(i)   + stemmass_mo_t(i,m)   *FAREROT(i,m)
                    stemmassns_mo_g(i) = stemmassns_mo_g(i) + stemmassns_mo_t(i,m) *FAREROT(i,m)
                    stemmasss_mo_g(i)  = stemmasss_mo_g(i)  + stemmasss_mo_t(i,m)  *FAREROT(i,m)
                    rootmass_mo_g(i)   = rootmass_mo_g(i)   + rootmass_mo_t(i,m)   *FAREROT(i,m)
                    rootmassns_mo_g(i) = rootmassns_mo_g(i) + rootmassns_mo_t(i,m) *FAREROT(i,m)
                    rootmasss_mo_g(i)  = rootmasss_mo_g(i)  + rootmasss_mo_t(i,m)  *FAREROT(i,m)
                    totcmass_mo_g(i)   = totcmass_mo_g(i)   + totcmass_mo_t(i,m)   *FAREROT(i,m)
                    if (Ncycle_on) then
                      nh4_mass_mo_g(i)   = nh4_mass_mo_g(i)   + nh4_mass_mo_t(i,m)   *FAREROT(i,m)
                      no3_mass_mo_g(i)   = no3_mass_mo_g(i)   + no3_mass_mo_t(i,m)   *FAREROT(i,m)
                      nlitrmass_mo_g(i)  = nlitrmass_mo_g(i)  + nlitrmass_mo_t(i,m)  *FAREROT(i,m)
                      soilnmas_mo_g(i)   = soilnmas_mo_g(i)   + soilnmas_mo_t(i,m)   *FAREROT(i,m)
                      ngleafmas_mo_g(i)  = ngleafmas_mo_g(i)  + ngleafmas_mo_t(i,m)  *FAREROT(i,m)
                      ngleafmasns_mo_g(i)= ngleafmasns_mo_g(i)+ ngleafmasns_mo_t(i,m)*FAREROT(i,m)
                      ngleafmass_mo_g(i) = ngleafmass_mo_g(i) + ngleafmass_mo_t(i,m) *FAREROT(i,m)
                      nbleafmas_mo_g(i)  = nbleafmas_mo_g(i)  + nbleafmas_mo_t(i,m)  *FAREROT(i,m)
                      nstemmass_mo_g(i)  = nstemmass_mo_g(i)  + nstemmass_mo_t(i,m)  *FAREROT(i,m)
                      nstemmassns_mo_g(i)= nstemmassns_mo_g(i)+ nstemmassns_mo_t(i,m)*FAREROT(i,m)
                      nstemmasss_mo_g(i) = nstemmasss_mo_g(i) + nstemmasss_mo_t(i,m) *FAREROT(i,m)
                      nrootmass_mo_g(i)  = nrootmass_mo_g(i)  + nrootmass_mo_t(i,m)  *FAREROT(i,m)
                      nrootmassns_mo_g(i)= nrootmassns_mo_g(i)+ nrootmassns_mo_t(i,m)*FAREROT(i,m)
                      nrootmasss_mo_g(i) = nrootmasss_mo_g(i) + nrootmasss_mo_t(i,m) *FAREROT(i,m)
                      nvgbiomas_mo_g(i)  = nvgbiomas_mo_g(i)  + nvgbiomas_mo_t(i,m)  *FAREROT(i,m)
                      ndemand_wp_mo_g(i) = ndemand_wp_mo_g(i) + ndemand_wp_mo_t(i,m) *FAREROT(i,m)
                    endif !for Ncycle_on
    866             continue  !nmtest loop

            endif ! mmday (mid-month instantaneous value)

            if(iday.eq.monthend(nt+1))then

                !> Do the end of month variables
                ndmonth=(monthend(nt+1)-monthend(nt))*nday

                do 900 m = 1,nmtest


                    !> Convert some quantities into per day values
                    wetfdyn_mo_t(i,m)=wetfdyn_mo_t(i,m)*(1./real(monthdays(nt)))
                    wetfpres_mo_t(i,m)=wetfpres_mo_t(i,m)*(1./real(monthdays(nt)))
                    lterm_mo_t(i,m)=lterm_mo_t(i,m)*(1./real(monthdays(nt)))
                    !wind_mo_t(i,m) = wind_mo_t(i,m)*(1./real(monthdays(nt)))
                    do j = 1, icc
                        bterm_mo(i,m,j)    = bterm_mo(i,m,j)*(1./real(monthdays(nt)))
                        mterm_mo(i,m,j)    = mterm_mo(i,m,j)*(1./real(monthdays(nt)))
                        smfuncveg_mo(i,m,j)= smfuncveg_mo(i,m,j) *(1./real(monthdays(nt)))
                        c2n_l_mo(i,m,j) = c2n_l_mo(i,m,j)*(1./real(monthdays(nt)))
                        c2n_s_mo(i,m,j) = c2n_s_mo(i,m,j)*(1./real(monthdays(nt)))
                        c2n_r_mo(i,m,j) = c2n_r_mo(i,m,j)*(1./real(monthdays(nt)))
                        c2n_wp_mo(i,m,j)= c2n_wp_mo(i,m,j)*(1./real(monthdays(nt)))
                        c2n_litr_mo(i,m,j) = c2n_litr_mo(i,m,j)*(1./real(monthdays(nt)))
                        c2n_humus_mo(i,m,j)= c2n_humus_mo(i,m,j)*(1./real(monthdays(nt)))
                    end do

                    barefrac=1.0

                    do j=1,icc

                        !> Find the monthly outputs at the per tile level from the outputs at the per PFT level
                        npp_mo_t(i,m)          = npp_mo_t(i,m)          + npp_mo(i,m,j)*fcancmxrow(i,m,j)
                        gpp_mo_t(i,m)          = gpp_mo_t(i,m)          + gpp_mo(i,m,j)*fcancmxrow(i,m,j)
                        leafns2s_mo_t(i,m)     = leafns2s_mo_t(i,m)     + leafns2s_mo(i,m,j)*fcancmxrow(i,m,j)
                        stemns2s_mo_t(i,m)     = stemns2s_mo_t(i,m)     + stemns2s_mo(i,m,j)*fcancmxrow(i,m,j)
                        rootns2s_mo_t(i,m)     = rootns2s_mo_t(i,m)     + rootns2s_mo(i,m,j)*fcancmxrow(i,m,j)
                        re_alloc_s2l_mo_t(i,m) = re_alloc_s2l_mo_t(i,m) + re_alloc_s2l_mo(i,m,j)*fcancmxrow(i,m,j)
                        re_alloc_r2l_mo_t(i,m) = re_alloc_r2l_mo_t(i,m) + re_alloc_r2l_mo(i,m,j)*fcancmxrow(i,m,j)
                        re_alloc_sr2l_mo_t(i,m)= re_alloc_sr2l_mo_t(i,m)+ re_alloc_sr2l_mo(i,m,j)*fcancmxrow(i,m,j)
                        nep_mo_t(i,m)          = nep_mo_t(i,m)      + nep_mo(i,m,j)        *fcancmxrow(i,m,j)
                        nbp_mo_t(i,m)          = nbp_mo_t(i,m)      + nbp_mo(i,m,j)        *fcancmxrow(i,m,j)
                        hetrores_mo_t(i,m)     = hetrores_mo_t(i,m) + hetrores_mo(i,m,j)   *fcancmxrow(i,m,j)
                        autores_mo_t(i,m)      = autores_mo_t(i,m)  + autores_mo(i,m,j)    *fcancmxrow(i,m,j)
                        litres_mo_t(i,m)       = litres_mo_t(i,m)   + litres_mo(i,m,j)     *fcancmxrow(i,m,j)
                        soilcres_mo_t(i,m)     = soilcres_mo_t(i,m) + soilcres_mo(i,m,j)   *fcancmxrow(i,m,j)
                        emit_co2_mo_t(i,m)     = emit_co2_mo_t(i,m) + emit_co2_mo(i,m,j)   *fcancmxrow(i,m,j)
                        emit_co_mo_t(i,m)      = emit_co_mo_t(i,m)  + emit_co_mo(i,m,j)    *fcancmxrow(i,m,j)
                        emit_ch4_mo_t(i,m)     = emit_ch4_mo_t(i,m) + emit_ch4_mo(i,m,j)   *fcancmxrow(i,m,j)
                        emit_nmhc_mo_t(i,m)    = emit_nmhc_mo_t(i,m)+ emit_nmhc_mo(i,m,j)  *fcancmxrow(i,m,j)
                        emit_h2_mo_t(i,m)      = emit_h2_mo_t(i,m)  + emit_h2_mo(i,m,j)    *fcancmxrow(i,m,j)
                        emit_nox_mo_t(i,m)     = emit_nox_mo_t(i,m) + emit_nox_mo(i,m,j)   *fcancmxrow(i,m,j)
                        emit_n2o_mo_t(i,m)     = emit_n2o_mo_t(i,m) + emit_n2o_mo(i,m,j)   *fcancmxrow(i,m,j)
                        emit_pm25_mo_t(i,m)    = emit_pm25_mo_t(i,m)+ emit_pm25_mo(i,m,j)  *fcancmxrow(i,m,j)
                        emit_tpm_mo_t(i,m)     = emit_tpm_mo_t(i,m) + emit_tpm_mo(i,m,j)   *fcancmxrow(i,m,j)
                        emit_tc_mo_t(i,m)      = emit_tc_mo_t(i,m)  + emit_tc_mo(i,m,j)    *fcancmxrow(i,m,j)
                        emit_oc_mo_t(i,m)      = emit_oc_mo_t(i,m)  + emit_oc_mo(i,m,j)    *fcancmxrow(i,m,j)
                        emit_bc_mo_t(i,m)      = emit_bc_mo_t(i,m)  + emit_bc_mo(i,m,j)    *fcancmxrow(i,m,j)
                        bterm_mo_t(i,m)        = bterm_mo_t(i,m)    + bterm_mo(i,m,j)      *fcancmxrow(i,m,j)
                        mterm_mo_t(i,m)        = mterm_mo_t(i,m)    + mterm_mo(i,m,j)      *fcancmxrow(i,m,j)
                        smfuncveg_mo_t(i,m)    = smfuncveg_mo_t(i,m)+ smfuncveg_mo(i,m,j)  *fcancmxrow(i,m,j)
                        burnfrac_mo_t(i,m)     = burnfrac_mo_t(i,m) + burnfrac_mo(i,m,j)   *fcancmxrow(i,m,j)
                        laimaxg_mo_t(i,m)      = laimaxg_mo_t(i,m)  + laimaxg_mo(i,m,j)    *fcancmxrow(i,m,j)
                        litrfall_mo_t(i,m)     = litrfall_mo_t(i,m) + litrfallveg_mo(i,m,j)*fcancmxrow(i,m,j)
                        humiftrs_mo_t(i,m)     = humiftrs_mo_t(i,m) + humiftrsveg_mo(i,m,j)*fcancmxrow(i,m,j)
                        vcmax0_mo_t(i,m)       = vcmax0_mo_t(i,m)   + vcmax0_mo(i,m,j)     *fcancmxrow(i,m,j)
                        if (Ncycle_on) then
                          bnf_mo_t(i,m)          = bnf_mo_t(i,m)         + bnf_mo(i,m,j)          *fcancmxrow(i,m,j)
                          nitrif_mo_t(i,m)       = nitrif_mo_t(i,m)      + nitrif_mo(i,m,j)       *fcancmxrow(i,m,j)
                          no_nit_mo_t(i,m)       = no_nit_mo_t(i,m)      + no_nit_mo(i,m,j)       *fcancmxrow(i,m,j)
                          no_denit_mo_t(i,m)     = no_denit_mo_t(i,m)    + no_denit_mo(i,m,j)     *fcancmxrow(i,m,j)
                          no_nitdenit_mo_t(i,m)  = no_nitdenit_mo_t(i,m) + no_nitdenit_mo(i,m,j)  *fcancmxrow(i,m,j)
                          n2o_nit_mo_t(i,m)      = n2o_nit_mo_t(i,m)     + n2o_nit_mo(i,m,j)      *fcancmxrow(i,m,j)
                          n2o_denit_mo_t(i,m)    = n2o_denit_mo_t(i,m)   + n2o_denit_mo(i,m,j)    *fcancmxrow(i,m,j)
                          n2o_nitdenit_mo_t(i,m) = n2o_nitdenit_mo_t(i,m)+ n2o_nitdenit_mo(i,m,j) *fcancmxrow(i,m,j)
                          n2_denit_mo_t(i,m)     = n2_denit_mo_t(i,m)    + n2_denit_mo(i,m,j)     *fcancmxrow(i,m,j)
                          nvol_mo_t(i,m)         = nvol_mo_t(i,m)        + nvol_mo(i,m,j)         *fcancmxrow(i,m,j)
                          nleach_mo_t(i,m)       = nleach_mo_t(i,m)      + nleach_mo(i,m,j)       *fcancmxrow(i,m,j)
                          appl_fert_mo_t(i,m)    = appl_fert_mo_t(i,m)   + appl_fert_mo(i,m,j)    *fcancmxrow(i,m,j)
                          ndep_nh4_mo_t(i,m)     = ndep_nh4_mo_t(i,m)    + ndep_nh4_mo(i,m,j)     *fcancmxrow(i,m,j)
                          ndep_no3_mo_t(i,m)     = ndep_no3_mo_t(i,m)    + ndep_no3_mo(i,m,j)     *fcancmxrow(i,m,j)
                          ndemand_wp_npp_mo_t(i,m)     = ndemand_wp_npp_mo_t(i,m)    + ndemand_wp_npp_mo(i,m,j)     *fcancmxrow(i,m,j)
                          nuptake_p_nh4_mo_t(i,m)      = nuptake_p_nh4_mo_t(i,m)     + nuptake_p_nh4_mo(i,m,j)      *fcancmxrow(i,m,j)
                          nuptake_p_no3_mo_t(i,m)      = nuptake_p_no3_mo_t(i,m)     + nuptake_p_no3_mo(i,m,j)      *fcancmxrow(i,m,j)
                          nuptake_a_actl_nh4_mo_t(i,m) = nuptake_a_actl_nh4_mo_t(i,m)+ nuptake_a_actl_nh4_mo(i,m,j) *fcancmxrow(i,m,j)
                          nuptake_a_actl_no3_mo_t(i,m) = nuptake_a_actl_no3_mo_t(i,m)+ nuptake_a_actl_no3_mo(i,m,j) *fcancmxrow(i,m,j)
                          nalloc_l_mo_t(i,m)     = nalloc_l_mo_t(i,m)     + nalloc_l_mo(i,m,j)     *fcancmxrow(i,m,j)
                          nalloc_s_mo_t(i,m)     = nalloc_s_mo_t(i,m)     + nalloc_s_mo(i,m,j)     *fcancmxrow(i,m,j)
                          nalloc_r_mo_t(i,m)     = nalloc_r_mo_t(i,m)     + nalloc_r_mo(i,m,j)     *fcancmxrow(i,m,j)
                          nresorped_s_mo_t(i,m)  = nresorped_s_mo_t(i,m)  + nresorped_s_mo(i,m,j)  *fcancmxrow(i,m,j)
                          nresorped_r_mo_t(i,m)  = nresorped_r_mo_t(i,m)  + nresorped_r_mo(i,m,j)  *fcancmxrow(i,m,j)
                          nre_alloc_s2l_mo_t(i,m)= nre_alloc_s2l_mo_t(i,m)+ nre_alloc_s2l_mo(i,m,j)*fcancmxrow(i,m,j)
                          nre_alloc_r2l_mo_t(i,m)= nre_alloc_r2l_mo_t(i,m)+ nre_alloc_r2l_mo(i,m,j)*fcancmxrow(i,m,j)
                          nleafns2s_mo_t(i,m)    = nleafns2s_mo_t(i,m)    + nleafns2s_mo(i,m,j)    *fcancmxrow(i,m,j)
                          nstemns2s_mo_t(i,m)    = nstemns2s_mo_t(i,m)    + nstemns2s_mo(i,m,j)    *fcancmxrow(i,m,j)
                          nrootns2s_mo_t(i,m)    = nrootns2s_mo_t(i,m)    + nrootns2s_mo(i,m,j)    *fcancmxrow(i,m,j)
                          nlitr_l_mo_t(i,m)      = nlitr_l_mo_t(i,m)      + nlitr_l_mo(i,m,j)      *fcancmxrow(i,m,j)
                          nlitr_s_mo_t(i,m)      = nlitr_s_mo_t(i,m)      + nlitr_s_mo(i,m,j)      *fcancmxrow(i,m,j)
                          nlitr_r_mo_t(i,m)      = nlitr_r_mo_t(i,m)      + nlitr_r_mo(i,m,j)      *fcancmxrow(i,m,j)
                          gl2bl_grass_nflux_mo_t(i,m)= gl2bl_grass_nflux_mo_t(i,m) &
                                                                          + gl2bl_grass_nflux_mo(i,m,j)*fcancmxrow(i,m,j)
                          nhumtrs_mo_t(i,m)       = nhumtrs_mo_t(i,m)     + nhumtrs_mo(i,m,j)          *fcancmxrow(i,m,j)
                          nmineral_litr_mo_t(i,m) = nmineral_litr_mo_t(i,m) + nmineral_litr_mo(i,m,j)  *fcancmxrow(i,m,j)
                          nmineral_humus_mo_t(i,m)= nmineral_humus_mo_t(i,m)+ nmineral_humus_mo(i,m,j) *fcancmxrow(i,m,j)
                          nimmobil_nh4_mo_t(i,m)  = nimmobil_nh4_mo_t(i,m)+ nimmobil_nh4_mo(i,m,j) *fcancmxrow(i,m,j)
                          nimmobil_no3_mo_t(i,m)  = nimmobil_no3_mo_t(i,m)+ nimmobil_no3_mo(i,m,j) *fcancmxrow(i,m,j)
                          fNnetland_mo_t(i,m)     = fNnetland_mo_t(i,m)   + fNnetland_mo(i,m,j)    *fcancmxrow(i,m,j)
                          if (c2n_l_mo(i,m,j).lt.1000.) c2n_l_mo_t(i,m) = c2n_l_mo_t(i,m) + c2n_l_mo(i,m,j) *fcancmxrow(i,m,j)
                          if (c2n_s_mo(i,m,j).lt.1000.) c2n_s_mo_t(i,m) = c2n_s_mo_t(i,m) + c2n_s_mo(i,m,j) *fcancmxrow(i,m,j)
                          if (c2n_r_mo(i,m,j).lt.1000.) c2n_r_mo_t(i,m) = c2n_r_mo_t(i,m) + c2n_r_mo(i,m,j) *fcancmxrow(i,m,j)
                          if (c2n_wp_mo(i,m,j).lt.1000.)c2n_wp_mo_t(i,m)= c2n_wp_mo_t(i,m)+ c2n_wp_mo(i,m,j)*fcancmxrow(i,m,j)
                          if (c2n_litr_mo(i,m,j).lt. 1000.) c2n_litr_mo_t(i,m) = c2n_litr_mo_t(i,m) + c2n_litr_mo(i,m,j) *fcancmxrow(i,m,j)
                          if (c2n_humus_mo(i,m,j).lt.1000.) c2n_humus_mo_t(i,m)= c2n_humus_mo_t(i,m)+ c2n_humus_mo(i,m,j)*fcancmxrow(i,m,j)
                        endif !for Ncycle_on
                        barefrac = barefrac - fcancmxrow(i,m,j)

                    end do !j

                    nep_mo_t(i,m)         = nep_mo_t(i,m)         + nep_mo(i,m,iccp1)          *barefrac
                    nbp_mo_t(i,m)         = nbp_mo_t(i,m)         + nbp_mo(i,m,iccp1)          *barefrac
                    hetrores_mo_t(i,m)    = hetrores_mo_t(i,m)    + hetrores_mo(i,m,iccp1)     *barefrac
                    litres_mo_t(i,m)      = litres_mo_t(i,m)      + litres_mo(i,m,iccp1)       *barefrac
                    soilcres_mo_t(i,m)    = soilcres_mo_t(i,m)    + soilcres_mo(i,m,iccp1)     *barefrac
                    humiftrs_mo_t(i,m)    = humiftrs_mo_t(i,m)    + humiftrsveg_mo(i,m,iccp1)  *barefrac
                    if (Ncycle_on) then
                      bnf_mo_t(i,m)         = bnf_mo_t(i,m)         + bnf_mo(i,m,iccp1)          *barefrac
                      nitrif_mo_t(i,m)      = nitrif_mo_t(i,m)      + nitrif_mo(i,m,iccp1)       *barefrac
                      no_nit_mo_t(i,m)      = no_nit_mo_t(i,m)      + no_nit_mo(i,m,iccp1)       *barefrac
                      no_denit_mo_t(i,m)    = no_denit_mo_t(i,m)    + no_denit_mo(i,m,iccp1)     *barefrac
                      no_nitdenit_mo_t(i,m) = no_nitdenit_mo_t(i,m) + no_nitdenit_mo(i,m,iccp1)  *barefrac
                      n2o_nit_mo_t(i,m)     = n2o_nit_mo_t(i,m)     + n2o_nit_mo(i,m,iccp1)      *barefrac
                      n2o_denit_mo_t(i,m)   = n2o_denit_mo_t(i,m)   + n2o_denit_mo(i,m,iccp1)    *barefrac
                      n2o_nitdenit_mo_t(i,m)= n2o_nitdenit_mo_t(i,m)+ n2o_nitdenit_mo(i,m,iccp1) *barefrac
                      n2_denit_mo_t(i,m)    = n2_denit_mo_t(i,m)    + n2_denit_mo(i,m,iccp1)     *barefrac
                      nvol_mo_t(i,m)        = nvol_mo_t(i,m)        + nvol_mo(i,m,iccp1)         *barefrac
                      nleach_mo_t(i,m)      = nleach_mo_t(i,m)      + nleach_mo(i,m,iccp1)       *barefrac
                      appl_fert_mo_t(i,m)   = appl_fert_mo_t(i,m)   + appl_fert_mo(i,m,iccp1)    *barefrac
                      ndep_nh4_mo_t(i,m)    = ndep_nh4_mo_t(i,m)    + ndep_nh4_mo(i,m,iccp1)     *barefrac
                      ndep_no3_mo_t(i,m)    = ndep_no3_mo_t(i,m)    + ndep_no3_mo(i,m,iccp1)     *barefrac
                      nhumtrs_mo_t(i,m)     = nhumtrs_mo_t(i,m)     + nhumtrs_mo(i,m,iccp1)      *barefrac
                      nmineral_litr_mo_t(i,m) = nmineral_litr_mo_t(i,m) + nmineral_litr_mo(i,m,iccp1) *barefrac
                      nmineral_humus_mo_t(i,m)= nmineral_humus_mo_t(i,m)+ nmineral_humus_mo(i,m,iccp1)*barefrac
                      nimmobil_nh4_mo_t(i,m)= nimmobil_nh4_mo_t(i,m)+ nimmobil_nh4_mo(i,m,iccp1) *barefrac
                      nimmobil_no3_mo_t(i,m)= nimmobil_no3_mo_t(i,m)+ nimmobil_no3_mo(i,m,iccp1) *barefrac
                      fNnetland_mo_t(i,m)   = fNnetland_mo_t(i,m)   + fNnetland_mo(i,m,iccp1)    *barefrac
                      if (c2n_litr_mo(i,m,iccp1).lt. 1000.) c2n_litr_mo_t(i,m) = &
                                                     c2n_litr_mo_t(i,m) + c2n_litr_mo(i,m,iccp1) *barefrac
                      if (c2n_humus_mo(i,m,iccp1).lt.1000.) c2n_humus_mo_t(i,m)= &
                                                     c2n_humus_mo_t(i,m)+ c2n_humus_mo(i,m,iccp1)*barefrac
                    endif

                    !> Find the monthly outputs at the per grid cell level from the outputs at the per tile level
                    npp_mo_g(i)          = npp_mo_g(i)          + npp_mo_t(i,m)          *FAREROT(i,m)
                    gpp_mo_g(i)          = gpp_mo_g(i)          + gpp_mo_t(i,m)          *FAREROT(i,m)
                    leafns2s_mo_g(i)     = leafns2s_mo_g(i)     + leafns2s_mo_t(i,m)     *FAREROT(i,m)
                    stemns2s_mo_g(i)     = stemns2s_mo_g(i)     + stemns2s_mo_t(i,m)     *FAREROT(i,m)
                    rootns2s_mo_g(i)     = rootns2s_mo_g(i)     + rootns2s_mo_t(i,m)     *FAREROT(i,m)
                    re_alloc_s2l_mo_g(i) = re_alloc_s2l_mo_g(i) + re_alloc_s2l_mo_t(i,m) *FAREROT(i,m)
                    re_alloc_r2l_mo_g(i) = re_alloc_r2l_mo_g(i) + re_alloc_r2l_mo_t(i,m) *FAREROT(i,m)
                    re_alloc_sr2l_mo_g(i)= re_alloc_sr2l_mo_g(i)+ re_alloc_sr2l_mo_t(i,m)*FAREROT(i,m)
                    nep_mo_g(i)          = nep_mo_g(i)       + nep_mo_t(i,m)       *FAREROT(i,m)
                    nbp_mo_g(i)          = nbp_mo_g(i)       + nbp_mo_t(i,m)       *FAREROT(i,m)
                    hetrores_mo_g(i)     = hetrores_mo_g(i)  + hetrores_mo_t(i,m)  *FAREROT(i,m)
                    autores_mo_g(i)      = autores_mo_g(i)   + autores_mo_t(i,m)   *FAREROT(i,m)
                    litres_mo_g(i)       = litres_mo_g(i)    + litres_mo_t(i,m)    *FAREROT(i,m)
                    soilcres_mo_g(i)     = soilcres_mo_g(i)  + soilcres_mo_t(i,m)  *FAREROT(i,m)
                    laimaxg_mo_g(i)      = laimaxg_mo_g(i)   + laimaxg_mo_t(i,m)   *FAREROT(i,m)
                    emit_co2_mo_g(i)     = emit_co2_mo_g(i)  + emit_co2_mo_t(i,m)  *FAREROT(i,m)
                    emit_co_mo_g(i)      = emit_co_mo_g(i)   + emit_co_mo_t(i,m)   *FAREROT(i,m)
                    emit_ch4_mo_g(i)     = emit_ch4_mo_g(i)  + emit_ch4_mo_t(i,m)  *FAREROT(i,m)
                    emit_nmhc_mo_g(i)    = emit_nmhc_mo_g(i) + emit_nmhc_mo_t(i,m) *FAREROT(i,m)
                    emit_h2_mo_g(i)      = emit_h2_mo_g(i)   + emit_h2_mo_t(i,m)   *FAREROT(i,m)
                    emit_nox_mo_g(i)     = emit_nox_mo_g(i)  + emit_nox_mo_t(i,m)  *FAREROT(i,m)
                    emit_n2o_mo_g(i)     = emit_n2o_mo_g(i)  + emit_n2o_mo_t(i,m)  *FAREROT(i,m)
                    emit_pm25_mo_g(i)    = emit_pm25_mo_g(i) + emit_pm25_mo_t(i,m) *FAREROT(i,m)
                    emit_tpm_mo_g(i)     = emit_tpm_mo_g(i)  + emit_tpm_mo_t(i,m)  *FAREROT(i,m)
                    emit_tc_mo_g(i)      = emit_tc_mo_g(i)   + emit_tc_mo_t(i,m)   *FAREROT(i,m)
                    emit_oc_mo_g(i)      = emit_oc_mo_g(i)   + emit_oc_mo_t(i,m)   *FAREROT(i,m)
                    emit_bc_mo_g(i)      = emit_bc_mo_g(i)   + emit_bc_mo_t(i,m)   *FAREROT(i,m)
                    burnfrac_mo_g(i)     = burnfrac_mo_g(i)  + burnfrac_mo_t(i,m)  *FAREROT(i,m)
                    luc_emc_mo_g(i)      = luc_emc_mo_g(i)   + luc_emc_mo_t(i,m)   *FAREROT(i,m)
                    lucsocin_mo_g(i)     = lucsocin_mo_g(i)  + lucsocin_mo_t(i,m)  *FAREROT(i,m)
                    lucltrin_mo_g(i)     = lucltrin_mo_g(i)  + lucltrin_mo_t(i,m)  *FAREROT(i,m)
                    ch4WetSpec_mo_g(i)   = ch4WetSpec_mo_g(i)+ ch4WetSpec_mo_t(i,m)*FAREROT(i,m)
                    wetfdyn_mo_g(i)      = wetfdyn_mo_g(i)   + wetfdyn_mo_t(i,m)   *FAREROT(i,m)
                    wetfpres_mo_g(i)     = wetfpres_mo_g(i)  + wetfpres_mo_t(i,m)  *FAREROT(i,m)
                    ch4WetDyn_mo_g(i)    = ch4WetDyn_mo_g(i) + ch4WetDyn_mo_t(i,m) *FAREROT(i,m)
                    ch4soills_mo_g(i)    = ch4soills_mo_g(i) + ch4soills_mo_t(i,m) *FAREROT(i,m)
                    smfuncveg_mo_g(i)    = smfuncveg_mo_g(i) + smfuncveg_mo_t(i,m) *FAREROT(i,m)
                    bterm_mo_g(i)        = bterm_mo_g(i)     + bterm_mo_t(i,m)     *FAREROT(i,m)
                    lterm_mo_g(i)        = lterm_mo_g(i)     + lterm_mo_t(i,m)     *FAREROT(i,m)
                    mterm_mo_g(i)        = mterm_mo_g(i)     + mterm_mo_t(i,m)     *FAREROT(i,m)
                    litrfall_mo_g(i)     = litrfall_mo_g(i)  + litrfall_mo_t(i,m)  *FAREROT(i,m)
                    humiftrs_mo_g(i)     = humiftrs_mo_g(i)  + humiftrs_mo_t(i,m)  *FAREROT(i,m)
                    vcmax0_mo_g(i)       = vcmax0_mo_g(i)    + vcmax0_mo_t(i,m)    *FAREROT(i,m)
                    if (Ncycle_on) then
                      bnf_mo_g(i)          = bnf_mo_g(i)         + bnf_mo_t(i,m)         *FAREROT(i,m)
                      bnf_anthrop_mo_g(i)  = bnf_anthrop_mo_g(i) + bnf_anthrop_mo_t(i,m) *FAREROT(i,m)
                      bnf_natural_mo_g(i)  = bnf_natural_mo_g(i) + bnf_natural_mo_t(i,m) *FAREROT(i,m)
                      nitrif_mo_g(i)       = nitrif_mo_g(i)      + nitrif_mo_t(i,m)      *FAREROT(i,m)
                      no_nit_mo_g(i)       = no_nit_mo_g(i)      + no_nit_mo_t(i,m)      *FAREROT(i,m)
                      no_denit_mo_g(i)     = no_denit_mo_g(i)    + no_denit_mo_t(i,m)    *FAREROT(i,m)
                      no_nitdenit_mo_g(i)  = no_nitdenit_mo_g(i) + no_nitdenit_mo_t(i,m) *FAREROT(i,m)
                      n2o_nit_mo_g(i)      = n2o_nit_mo_g(i)     + n2o_nit_mo_t(i,m)     *FAREROT(i,m)
                      n2o_denit_mo_g(i)    = n2o_denit_mo_g(i)   + n2o_denit_mo_t(i,m)   *FAREROT(i,m)
                      n2o_nitdenit_mo_g(i) = n2o_nitdenit_mo_g(i)+ n2o_nitdenit_mo_t(i,m)*FAREROT(i,m)
                      n2_denit_mo_g(i)     = n2_denit_mo_g(i)    + n2_denit_mo_t(i,m)    *FAREROT(i,m)
                      nvol_mo_g(i)         = nvol_mo_g(i)        + nvol_mo_t(i,m)        *FAREROT(i,m)
                      nleach_mo_g(i)       = nleach_mo_g(i)      + nleach_mo_t(i,m)      *FAREROT(i,m)
                      appl_fert_mo_g(i)    = appl_fert_mo_g(i)   + appl_fert_mo_t(i,m)   *FAREROT(i,m)
                      ndep_nh4_mo_g(i)     = ndep_nh4_mo_g(i)    + ndep_nh4_mo_t(i,m)    *FAREROT(i,m)
                      ndep_no3_mo_g(i)     = ndep_no3_mo_g(i)    + ndep_no3_mo_t(i,m)    *FAREROT(i,m)
                      ndemand_wp_npp_mo_g(i)    = ndemand_wp_npp_mo_g(i)    + ndemand_wp_npp_mo_t(i,m)    *FAREROT(i,m)
                      nuptake_p_nh4_mo_g(i)     = nuptake_p_nh4_mo_g(i)     + nuptake_p_nh4_mo_t(i,m)     *FAREROT(i,m)
                      nuptake_p_no3_mo_g(i)     = nuptake_p_no3_mo_g(i)     + nuptake_p_no3_mo_t(i,m)     *FAREROT(i,m)
                      nuptake_a_actl_nh4_mo_g(i)= nuptake_a_actl_nh4_mo_g(i)+ nuptake_a_actl_nh4_mo_t(i,m)*FAREROT(i,m)
                      nuptake_a_actl_no3_mo_g(i)= nuptake_a_actl_no3_mo_g(i)+ nuptake_a_actl_no3_mo_t(i,m)*FAREROT(i,m)
                      nalloc_l_mo_g(i)     = nalloc_l_mo_g(i)     + nalloc_l_mo_t(i,m)     *FAREROT(i,m)
                      nalloc_s_mo_g(i)     = nalloc_s_mo_g(i)     + nalloc_s_mo_t(i,m)     *FAREROT(i,m)
                      nalloc_r_mo_g(i)     = nalloc_r_mo_g(i)     + nalloc_r_mo_t(i,m)     *FAREROT(i,m)
                      nresorped_s_mo_g(i)  = nresorped_s_mo_g(i)  + nresorped_s_mo_t(i,m)  *FAREROT(i,m)
                      nresorped_r_mo_g(i)  = nresorped_r_mo_g(i)  + nresorped_r_mo_t(i,m)  *FAREROT(i,m)
                      nre_alloc_s2l_mo_g(i)= nre_alloc_s2l_mo_g(i)+ nre_alloc_s2l_mo_t(i,m)*FAREROT(i,m)
                      nre_alloc_r2l_mo_g(i)= nre_alloc_r2l_mo_g(i)+ nre_alloc_r2l_mo_t(i,m)*FAREROT(i,m)
                      nleafns2s_mo_g(i)    = nleafns2s_mo_g(i)    + nleafns2s_mo_t(i,m)    *FAREROT(i,m)
                      nstemns2s_mo_g(i)    = nstemns2s_mo_g(i)    + nstemns2s_mo_t(i,m)    *FAREROT(i,m)
                      nrootns2s_mo_g(i)    = nrootns2s_mo_g(i)    + nrootns2s_mo_t(i,m)    *FAREROT(i,m)
                      nlitr_l_mo_g(i)      = nlitr_l_mo_g(i)      + nlitr_l_mo_t(i,m)      *FAREROT(i,m)
                      nlitr_s_mo_g(i)      = nlitr_s_mo_g(i)      + nlitr_s_mo_t(i,m)      *FAREROT(i,m)
                      nlitr_r_mo_g(i)      = nlitr_r_mo_g(i)      + nlitr_r_mo_t(i,m)      *FAREROT(i,m)
                      gl2bl_grass_nflux_mo_g(i)= gl2bl_grass_nflux_mo_g(i) &
                                                                  + gl2bl_grass_nflux_mo_t(i,m)*FAREROT(i,m)
                      nhumtrs_mo_g(i)      = nhumtrs_mo_g(i)      + nhumtrs_mo_t(i,m)      *FAREROT(i,m)
                      nmineral_litr_mo_g(i)= nmineral_litr_mo_g(i)+ nmineral_litr_mo_t(i,m)*FAREROT(i,m)
                      nmineral_humus_mo_g(i)=nmineral_humus_mo_g(i)+nmineral_humus_mo_t(i,m)*FAREROT(i,m)
                      nimmobil_nh4_mo_g(i) = nimmobil_nh4_mo_g(i) + nimmobil_nh4_mo_t(i,m) *FAREROT(i,m)
                      nimmobil_no3_mo_g(i) = nimmobil_no3_mo_g(i) + nimmobil_no3_mo_t(i,m) *FAREROT(i,m)
                      fNnetland_mo_g(i)    = fNnetland_mo_g(i)    + fNnetland_mo_t(i,m)    *FAREROT(i,m)
                      c2n_l_mo_g(i)        = c2n_l_mo_g(i)        + c2n_l_mo_t(i,m)        *FAREROT(i,m)
                      c2n_s_mo_g(i)        = c2n_s_mo_g(i)        + c2n_s_mo_t(i,m)        *FAREROT(i,m)
                      c2n_r_mo_g(i)        = c2n_r_mo_g(i)        + c2n_r_mo_t(i,m)        *FAREROT(i,m)
                      c2n_wp_mo_g(i)       = c2n_wp_mo_g(i)       + c2n_wp_mo_t(i,m)       *FAREROT(i,m)
                      c2n_litr_mo_g(i)     = c2n_litr_mo_g(i)     + c2n_litr_mo_t(i,m)     *FAREROT(i,m)
                      c2n_humus_mo_g(i)    = c2n_humus_mo_g(i)    + c2n_humus_mo_t(i,m)    *FAREROT(i,m)
                    endif !for Ncycle_on
    900             continue

                imonth=nt

                ! Prepare the timestamp for this month !FLAG this isn't correct for leap yet. Need to look at yrs before realyr too!
                !Take one day off so it is the last day of the month rather than the first day of the next month.
                timeStamp(1) = (realyr - refyr) * lastDOY + monthend(imonth+1) - 1

                call writeOutput1D(lonLocalIndex,latLocalIndex,'laimaxg_mo_g' ,timeStamp,'lai', [laimaxg_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'vgbiomas_mo_g',timeStamp,'cVeg',[vgbiomas_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_mo_g',timeStamp,'cLeaf',[gleafmas_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmasns_mo_g',timeStamp,'cLeaf_ns',[gleafmasns_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmass_mo_g',timeStamp,'cLeaf_s',[gleafmass_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_mo_g',timeStamp,'cStem',[stemmass_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmassns_mo_g',timeStamp,'cStem_ns',[stemmassns_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmasss_mo_g',timeStamp,'cStem_s',[stemmasss_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_mo_g',timeStamp,'cRoot',[rootmass_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmassns_mo_g',timeStamp,'cRoot_ns',[rootmassns_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmasss_mo_g',timeStamp,'cRoot_s',[rootmasss_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'litrmass_mo_g',timeStamp,'cLitter',[litrmass_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcmas_mo_g',timeStamp,'cSoil',[soilcmas_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'npp_mo_g'     ,timeStamp,'npp',[npp_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_mo_g'     ,timeStamp,'gpp',[gpp_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'leafns2s_mo_g',timeStamp,'leafns2s',[leafns2s_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemns2s_mo_g',timeStamp,'stemns2s',[stemns2s_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootns2s_mo_g',timeStamp,'rootns2s',[rootns2s_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_s2l_mo_g',timeStamp,'realloc_s2l',[re_alloc_s2l_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_r2l_mo_g',timeStamp,'realloc_r2l',[re_alloc_r2l_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_sr2l_mo_g',timeStamp,'realloc_sr2l',[re_alloc_sr2l_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'nep_mo_g'     ,timeStamp,'nep',[nep_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'nbp_mo_g'     ,timeStamp,'nbp',[nbp_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'hetrores_mo_g',timeStamp,'rh',[hetrores_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'autores_mo_g' ,timeStamp,'ra',[autores_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'litres_mo_g'  ,timeStamp,'rhLitter',[litres_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcres_mo_g',timeStamp,'rhSoil',[soilcres_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'litrfall_mo_g' ,timeStamp,'fVegLitter',[litrfall_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'humiftrs_mo_g' ,timeStamp,'fLitterSoil',[humiftrs_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetDyn_mo_g' ,timeStamp,'wetlandCH4dyn',[ch4WetDyn_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'wetfdyn_mo_g' ,timeStamp,'wetlandFrac',[wetfdyn_mo_g(i)])
                !call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4soills_mo_g' ,timeStamp,'soilCH4cons',[ch4soills_mo_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'vcmax0_mo_g',timeStamp,'vcmax0',[vcmax0_mo_g(i)])
                if (transientOBSWETF .or. fixedYearOBSWETF .ne. -9999) then
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetSpec_mo_g' ,timeStamp,'wetlandCH4spec',[ch4WetSpec_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'wetfpres_mo_g' ,timeStamp,'wetlandFracPresc',[wetfpres_mo_g(i)])
                end if
                if (Ncycle_on) then
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_mo_g',timeStamp,'bnf',[bnf_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_anthrop_mo_g',timeStamp,'bnf_anthrop',[bnf_anthrop_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_natural_mo_g',timeStamp,'bnf_natural',[bnf_natural_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nh4_mass_mo_g',timeStamp,'nh4',[nh4_mass_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'no3_mass_mo_g',timeStamp,'no3',[no3_mass_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_mo_g',timeStamp,'nLeaf',[ngleafmas_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmasns_mo_g',timeStamp,'nLeaf_ns',[ngleafmasns_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmass_mo_g',timeStamp,'nLeaf_s',[ngleafmass_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nbleafmas_mo_g',timeStamp,'nbLeaf',[nbleafmas_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_mo_g',timeStamp,'nStem',[nstemmass_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmassns_mo_g',timeStamp,'nStem_ns',[nstemmassns_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmasss_mo_g',timeStamp,'nStem_s',[nstemmasss_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_mo_g',timeStamp,'nRoot',[nrootmass_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmassns_mo_g',timeStamp,'nRoot_ns',[nrootmassns_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmasss_mo_g',timeStamp,'nRoot_s',[nrootmasss_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_mo_g',timeStamp,'ndemand',[ndemand_wp_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_npp_mo_g',timeStamp,'ndemand_npp',[ndemand_wp_npp_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitrmass_mo_g',timeStamp,'nLitter',[nlitrmass_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'soilnmas_mo_g',timeStamp,'nSoil',[soilnmas_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nitrif_mo_g',timeStamp,'nitrif',[nitrif_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nit_mo_g',timeStamp,'no_nit',[no_nit_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_denit_mo_g',timeStamp,'no_denit',[no_denit_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nitdenit_mo_g',timeStamp,'no',[no_nitdenit_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nit_mo_g',timeStamp,'n2o_nit',[n2o_nit_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_denit_mo_g',timeStamp,'n2o_denit',[n2o_denit_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nitdenit_mo_g',timeStamp,'n2o',[n2o_nitdenit_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'n2_denit_mo_g',timeStamp,'n2',[n2_denit_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nvol_mo_g',timeStamp,'nvol',[nvol_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nleach_mo_g',timeStamp,'nleach',[nleach_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'appl_fert_mo_g',timeStamp,'nfer_nh4',[appl_fert_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_nh4_mo_g',timeStamp,'ndep_nh4',[ndep_nh4_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_no3_mo_g',timeStamp,'ndep_no3',[ndep_no3_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_nh4_mo_g',timeStamp,'nuptake_p_nh4',[nuptake_p_nh4_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_no3_mo_g',timeStamp,'nuptake_p_no3',[nuptake_p_no3_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_nh4_mo_g',timeStamp,'nuptake_a_actl_nh4',[nuptake_a_actl_nh4_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_no3_mo_g',timeStamp,'nuptake_a_actl_no3',[nuptake_a_actl_no3_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_l_mo_g' ,timeStamp,'nalloc_l', [nalloc_l_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_s_mo_g' ,timeStamp,'nalloc_s', [nalloc_s_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_r_mo_g' ,timeStamp,'nalloc_r', [nalloc_r_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_s_mo_g' ,timeStamp,'nresorped_s', [nresorped_s_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_r_mo_g' ,timeStamp,'nresorped_r', [nresorped_r_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_s2l_mo_g' ,timeStamp,'nre_alloc_s2l', [nre_alloc_s2l_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_r2l_mo_g' ,timeStamp,'nre_alloc_r2l', [nre_alloc_r2l_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nleafns2s_mo_g' ,timeStamp,'nleafns2s', [nleafns2s_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemns2s_mo_g' ,timeStamp,'nstemns2s', [nstemns2s_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootns2s_mo_g' ,timeStamp,'nrootns2s', [nrootns2s_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_l_mo_g' ,timeStamp,'nlitr_l', [nlitr_l_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_s_mo_g' ,timeStamp,'nlitr_s', [nlitr_s_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_r_mo_g' ,timeStamp,'nlitr_r', [nlitr_r_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'gl2bl_grass_nflux_mo_g' ,timeStamp,'gl2bl_grass_nflux', [gl2bl_grass_nflux_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_l_mo_g' ,timeStamp,'c2n_l', [c2n_l_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_s_mo_g' ,timeStamp,'c2n_s', [c2n_s_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_r_mo_g' ,timeStamp,'c2n_r', [c2n_r_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_wp_mo_g' ,timeStamp,'c2n_wp', [c2n_wp_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_litr_mo_g' ,timeStamp,'c2n_litr', [c2n_litr_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_humus_mo_g' ,timeStamp,'c2n_humus', [c2n_humus_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nhumtrs_mo_g',timeStamp,'nhumtrs',[nhumtrs_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_litr_mo_g',timeStamp,'nmineral_litr',[nmineral_litr_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_humus_mo_g',timeStamp,'nmineral_humus',[nmineral_humus_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_nh4_mo_g',timeStamp,'nimmobil_nh4',[nimmobil_nh4_mo_g(i)])
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_no3_mo_g',timeStamp,'nimmobil_no3',[nimmobil_no3_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'nvgbiomas_mo_g',timeStamp,'nVeg',[nvgbiomas_mo_g(i)])
                  call writeOutput1D(lonLocalIndex,latLocalIndex,'fNnetland_mo_g',timeStamp,'fNnetland',[fNnetland_mo_g(i)])
                endif

                do m=1,nmtest
                    sumfare = 0.0
                    do j=1,icc
                        sumfare=sumfare+fcancmxrow(i,m,j)
                    end do !j
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'fcancmxrow_mo_g' ,timeStamp,'landCoverFrac',[fcancmxrow(i,m,1:icc),1.-sumfare])
                end do !m

                ! if (dofire) then
                !     call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_ch4_mo_g' ,timeStamp,'fFireCH4',[emit_ch4_mo_g(i)])
                !     call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_co2_mo_g' ,timeStamp,'fFire',[emit_co2_mo_g(i)])
                !     call writeOutput1D(lonLocalIndex,latLocalIndex,'burnfrac_mo_g' ,timeStamp,'burntFractionAll',[burnfrac_mo_g(i)])
                ! end if
                ! if (lnduseon) then
                !     call writeOutput1D(lonLocalIndex,latLocalIndex,'luc_emc_mo_g' ,timeStamp,'fDeforestToAtmos',[luc_emc_mo_g(i)])
                !     call writeOutput1D(lonLocalIndex,latLocalIndex,'lucltrin_mo_g' ,timeStamp,'fDeforestToLitter',[lucltrin_mo_g(i)])
                !     call writeOutput1D(lonLocalIndex,latLocalIndex,'lucsocin_mo_g' ,timeStamp,'fDeforestToSoil',[lucsocin_mo_g(i)])
                !     call writeOutput1D(lonLocalIndex,latLocalIndex,'luctot_mo_g' ,timeStamp,'fDeforestTotal',&
                !                       [lucsocin_mo_g(i)+lucltrin_mo_g(i)+luc_emc_mo_g(i)])
                ! end if

                if (PFTCompetition) then
                    pftExist = 0.0
                    do j=1,icc
                        if (pftexistrow(i,1,j)) then
                            pftExist(j) = 1.0
                        end if
                    end do
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'pftexistrow_mo_g' ,timeStamp,'landCoverExist',[pftExist]) !flag only set up for one tile!
                end if

                if (doperpftoutput) then
                    if (nmtest > 1) then
                        print*,'Per PFT and per tile outputs together not implemented yet'
                    else
                        m = 1
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'laimaxg_mo' ,timeStamp,'lai', [laimaxg_mo(i,m,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'vgbiomas_mo',timeStamp,'cVeg',[vgbiomas_mo(i,m,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_mo',timeStamp,'cLeaf',[gleafmas_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmasns_mo',timeStamp,'cLeaf_ns',[gleafmasns_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmass_mo',timeStamp,'cLeaf_s',[gleafmass_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_mo',timeStamp,'cStem',[stemmass_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmassns_mo',timeStamp,'cStem_ns',[stemmassns_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmasss_mo',timeStamp,'cStem_s',[stemmasss_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_mo',timeStamp,'cRoot',[rootmass_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmassns_mo',timeStamp,'cRoot_ns',[rootmassns_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmasss_mo',timeStamp,'cRoot_s',[rootmasss_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'litrmass_mo',timeStamp,'cLitter',[litrmass_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcmas_mo',timeStamp,'cSoil',[soilcmas_mo(i,m,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'npp_mo'     ,timeStamp,'npp',[npp_mo(i,m,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_mo'     ,timeStamp,'gpp',[gpp_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'leafns2s_mo',timeStamp,'leafns2s',[leafns2s_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemns2s_mo',timeStamp,'stemns2s',[stemns2s_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootns2s_mo',timeStamp,'rootns2s',[rootns2s_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_s2l_mo' ,timeStamp,'realloc_s2l',[re_alloc_s2l_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_r2l_mo' ,timeStamp,'realloc_r2l',[re_alloc_r2l_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_sr2l_mo',timeStamp,'realloc_sr2l',[re_alloc_sr2l_mo(i,m,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'nep_mo'     ,timeStamp,'nep',[nep_mo(i,m,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'nbp_mo'     ,timeStamp,'nbp',[nbp_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'hetrores_mo',timeStamp,'rh',[hetrores_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'autores_mo' ,timeStamp,'ra',[autores_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'litres_mo'  ,timeStamp,'rhLitter',[litres_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcres_mo',timeStamp,'rhSoil',[soilcres_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'litrfallveg_mo' ,timeStamp,'fVegLitter',[litrfallveg_mo(i,m,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'humiftrsveg_mo' ,timeStamp,'fLitterSoil',[humiftrsveg_mo(i,m,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'vcmax0_mo',timeStamp,'vcmax0',[vcmax0_mo(i,m,:)])
                        if (Ncycle_on) then
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_mo',timeStamp,'nLeaf',[ngleafmas_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmasns_mo',timeStamp,'nLeaf_ns',[ngleafmasns_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmass_mo',timeStamp,'nLeaf_s',[ngleafmass_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nbleafmas_mo',timeStamp,'nbLeaf',[nbleafmas_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_mo',timeStamp,'nStem',[nstemmass_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmassns_mo',timeStamp,'nStem_ns',[nstemmassns_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmasss_mo',timeStamp,'nStem_s',[nstemmasss_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_mo',timeStamp,'nRoot',[nrootmass_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmassns_mo',timeStamp,'nRoot_ns',[nrootmassns_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmasss_mo',timeStamp,'nRoot_s',[nrootmasss_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_mo',timeStamp,'ndemand',[ndemand_wp_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_npp_mo',timeStamp,'ndemand_npp',[ndemand_wp_npp_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitrmass_mo',timeStamp,'nLitter',[nlitrmass_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'soilnmas_mo',timeStamp,'nSoil',[soilnmas_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_mo',timeStamp,'bnf',[bnf_mo(i,m,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nh4_mass_mo',timeStamp,'nh4',[nh4_mass_mo(i,m,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'no3_mass_mo',timeStamp,'no3',[no3_mass_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nitrif_mo',timeStamp,'nitrif',[nitrif_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nit_mo',timeStamp,'no_nit',[no_nit_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_denit_mo',timeStamp,'no_denit',[no_denit_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nitdenit_mo',timeStamp,'no',[no_nitdenit_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nit_mo',timeStamp,'n2o_nit',[n2o_nit_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_denit_mo',timeStamp,'n2o_denit',[n2o_denit_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nitdenit_mo',timeStamp,'n2o',[n2o_nitdenit_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2_denit_mo',timeStamp,'n2',[n2_denit_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nvol_mo',timeStamp,'nvol',[nvol_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nleach_mo',timeStamp,'nleach',[nleach_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'appl_fert_mo',timeStamp,'nfer_nh4',[appl_fert_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_nh4_mo',timeStamp,'ndep_nh4',[ndep_nh4_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_no3_mo',timeStamp,'ndep_no3',[ndep_no3_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_nh4_mo',timeStamp,'nuptake_p_nh4',[nuptake_p_nh4_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_no3_mo',timeStamp,'nuptake_p_no3',[nuptake_p_no3_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_nh4_mo',timeStamp,'nuptake_a_actl_nh4',[nuptake_a_actl_nh4_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_no3_mo',timeStamp,'nuptake_a_actl_no3',[nuptake_a_actl_no3_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_l_mo' ,timeStamp,'nalloc_l', [nalloc_l_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_s_mo' ,timeStamp,'nalloc_s', [nalloc_s_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_r_mo' ,timeStamp,'nalloc_r', [nalloc_r_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_s_mo' ,timeStamp,'nresorped_s', [nresorped_s_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_r_mo' ,timeStamp,'nresorped_r', [nresorped_r_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_s2l_mo' ,timeStamp,'nre_alloc_s2l', [nre_alloc_s2l_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_r2l_mo' ,timeStamp,'nre_alloc_r2l', [nre_alloc_r2l_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nleafns2s_mo' ,timeStamp,'nleafns2s', [nleafns2s_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemns2s_mo' ,timeStamp,'nstemns2s', [nstemns2s_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootns2s_mo' ,timeStamp,'nrootns2s', [nrootns2s_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_l_mo' ,timeStamp,'nlitr_l', [nlitr_l_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_s_mo' ,timeStamp,'nlitr_s', [nlitr_s_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_r_mo' ,timeStamp,'nlitr_r', [nlitr_r_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'gl2bl_grass_nflux_mo' ,timeStamp,'gl2bl_grass_nflux', [gl2bl_grass_nflux_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_l_mo' ,timeStamp,'c2n_l', [c2n_l_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_s_mo' ,timeStamp,'c2n_s', [c2n_s_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_r_mo' ,timeStamp,'c2n_r', [c2n_r_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_wp_mo' ,timeStamp,'c2n_wp', [c2n_wp_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_litr_mo' ,timeStamp,'c2n_litr', [c2n_litr_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_humus_mo' ,timeStamp,'c2n_humus', [c2n_humus_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nhumtrs_mo' ,timeStamp,'nhumtrs', [nhumtrs_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_litr_mo',timeStamp,'nmineral_litr',[nmineral_litr_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_humus_mo',timeStamp,'nmineral_humus',[nmineral_humus_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_nh4_mo',timeStamp,'nimmobil_nh4',[nimmobil_nh4_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_no3_mo',timeStamp,'nimmobil_no3',[nimmobil_no3_mo(i,m,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nvgbiomas_mo',timeStamp,'nVeg',[nvgbiomas_mo(i,m,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'fNnetland_mo',timeStamp,'fNnetland',[fNnetland_mo(i,m,:)])
                        endif

    !                     if (dofire .or. lnduseon) then
    !                         call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_ch4_mo' ,timeStamp,'fFireCH4',[emit_ch4_mo(i,m,:)])
    !                         call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_co2_mo' ,timeStamp,'fFire',[emit_co2_mo(i,m,:)])
    !                         call writeOutput1D(lonLocalIndex,latLocalIndex,'burnfrac_mo' ,timeStamp,'burntFractionAll',[burnfrac_mo(i,m,:)])
    ! !                            smfuncveg_mo(i,m,j), &
    ! !                            bterm_mo(i,m,j),lterm_mo_t(i,m),mterm_mo(i,m,j),wind_mo_t &
    !                     end if
                    end if
                end if

                if (dopertileoutput) then

                    if (nmtest > 1) then
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'laimaxg_mo_t' ,timeStamp,'lai', [laimaxg_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'vgbiomas_mo_t',timeStamp,'cVeg',[vgbiomas_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_mo_t',timeStamp,'cLeaf',[gleafmas_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmasns_mo_t',timeStamp,'cLeaf_ns',[gleafmasns_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmass_mo_t',timeStamp,'cLeaf_s',[gleafmass_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_mo_t',timeStamp,'cStem',[stemmass_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmassns_mo_t',timeStamp,'cStem_ns',[stemmassns_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmasss_mo_t',timeStamp,'cStem_s',[stemmasss_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_mo_t',timeStamp,'cRoot',[rootmass_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmassns_mo_t',timeStamp,'cRoot_ns',[rootmassns_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmasss_mo_t',timeStamp,'cRoot_s',[rootmasss_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'litrmass_mo_t',timeStamp,'cLitter',[litrmass_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcmas_mo_t',timeStamp,'cSoil',[soilcmas_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'npp_mo_t'     ,timeStamp,'npp',[npp_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_mo_t'     ,timeStamp,'gpp',[gpp_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'leafns2s_mo_t',timeStamp,'leafns2s',[leafns2s_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemns2s_mo_t',timeStamp,'stemns2s',[stemns2s_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootns2s_mo_t',timeStamp,'rootns2s',[rootns2s_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_s2l_mo_t' ,timeStamp,'realloc_s2l',[re_alloc_s2l_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_r2l_mo_t' ,timeStamp,'realloc_r2l',[re_alloc_r2l_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_sr2l_mo_t',timeStamp,'realloc_sr2l',[re_alloc_sr2l_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'nep_mo_t'     ,timeStamp,'nep',[nep_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'nbp_mo_t'     ,timeStamp,'nbp',[nbp_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'hetrores_mo_t',timeStamp,'rh',[hetrores_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'autores_mo_t' ,timeStamp,'ra',[autores_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'litres_mo_t'  ,timeStamp,'rhLitter',[litres_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcres_mo_t',timeStamp,'rhSoil',[soilcres_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'litrfall_mo_t' ,timeStamp,'fVegLitter',[litrfall_mo_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'humiftrs_mo_t' ,timeStamp,'fLitterSoil',[humiftrs_mo_t(i,:)])

                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetDyn_mo_t' ,timeStamp,'wetlandCH4dyn',[ch4WetDyn_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'wetfdyn_mo_t' ,timeStamp,'wetlandFrac',[wetfdyn_mo_t(i,:)])
                        !call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4soills_mo_t' ,timeStamp,'soilCH4cons',[ch4soills_mo_t(i,:)])

                        ! if (transientOBSWETF .or. fixedYearOBSWETF .ne. -9999) then
                        !   call writeOutput1D(lonLocalIndex,latLocalIndex,'wetfpres_mo_t' ,timeStamp,'wetlandFracPresc',[wetfpres_mo_t(i,:)])
                        !   call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetSpec_mo_t' ,timeStamp,'wetlandCH4spec',[ch4WetSpec_mo_t(i,:)])
                        !
                        ! end if
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'vcmax0_mo_t',timeStamp,'vcmax0',[vcmax0_mo_t(i,:)])
                        if (Ncycle_on) then
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_mo_t',timeStamp,'nLeaf',[ngleafmas_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmasns_mo_t',timeStamp,'nLeaf_ns',[ngleafmasns_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmass_mo_t',timeStamp,'nLeaf_s',[ngleafmass_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nbleafmas_mo_t',timeStamp,'nbLeaf',[nbleafmas_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_mo_t',timeStamp,'nStem',[nstemmass_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmassns_mo_t',timeStamp,'nStem_ns',[nstemmassns_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmasss_mo_t',timeStamp,'nStem_s',[nstemmasss_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_mo_t',timeStamp,'nRoot',[nrootmass_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmassns_mo_t',timeStamp,'nRoot_ns',[nrootmassns_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmasss_mo_t',timeStamp,'nRoot_s',[nrootmasss_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_mo_t',timeStamp,'ndemand',[ndemand_wp_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_npp_mo_t',timeStamp,'ndemand_npp',[ndemand_wp_npp_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_l_mo_t' ,timeStamp,'c2n_l', [c2n_l_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_s_mo_t' ,timeStamp,'c2n_s', [c2n_s_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_r_mo_t' ,timeStamp,'c2n_r', [c2n_r_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_wp_mo_t' ,timeStamp,'c2n_wp', [c2n_wp_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_litr_mo_t' ,timeStamp,'c2n_litr', [c2n_litr_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_humus_mo_t' ,timeStamp,'c2n_humus', [c2n_humus_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitrmass_mo_t',timeStamp,'nLitter',[nlitrmass_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'soilnmas_mo_t',timeStamp,'nSoil',[soilnmas_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_mo_t',timeStamp,'bnf',[bnf_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_anthrop_mo_t',timeStamp,'bnf_anthrop',[bnf_anthrop_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_natural_mo_t',timeStamp,'bnf_natural',[bnf_natural_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nh4_mass_mo_t',timeStamp,'nh4',[nh4_mass_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'no3_mass_mo_t',timeStamp,'no3',[no3_mass_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nitrif_mo_t',timeStamp,'nitrif',[nitrif_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nit_mo_t',timeStamp,'no_nit',[no_nit_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_denit_mo_t',timeStamp,'no_denit',[no_denit_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nitdenit_mo_t',timeStamp,'no',[no_nitdenit_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nit_mo_t',timeStamp,'n2o_nit',[n2o_nit_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_denit_mo_t',timeStamp,'n2o_denit',[n2o_denit_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nitdenit_mo_t',timeStamp,'n2o',[n2o_nitdenit_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'n2_denit_mo_t',timeStamp,'n2',[n2_denit_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nvol_mo_t',timeStamp,'nvol',[nvol_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nleach_mo_t',timeStamp,'nleach',[nleach_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'appl_fert_mo_t',timeStamp,'nfer_nh4',[appl_fert_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_nh4_mo_t',timeStamp,'ndep_nh4',[ndep_nh4_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_no3_mo_t',timeStamp,'ndep_no3',[ndep_no3_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_nh4_mo_t',timeStamp,'nuptake_p_nh4',[nuptake_p_nh4_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_no3_mo_t',timeStamp,'nuptake_p_no3',[nuptake_p_no3_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_nh4_mo_t',timeStamp,'nuptake_a_actl_nh4',[nuptake_a_actl_nh4_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_no3_mo_t',timeStamp,'nuptake_a_actl_no3',[nuptake_a_actl_no3_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_l_mo_t' ,timeStamp,'nalloc_l', [nalloc_l_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_s_mo_t' ,timeStamp,'nalloc_s', [nalloc_s_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_r_mo_t' ,timeStamp,'nalloc_r', [nalloc_r_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_s_mo_t' ,timeStamp,'nresorped_s', [nresorped_s_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_r_mo_t' ,timeStamp,'nresorped_r', [nresorped_r_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_s2l_mo_t' ,timeStamp,'nre_alloc_s2l', [nre_alloc_s2l_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_r2l_mo_t' ,timeStamp,'nre_alloc_r2l', [nre_alloc_r2l_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nleafns2s_mo_t' ,timeStamp,'nleafns2s', [nleafns2s_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemns2s_mo_t' ,timeStamp,'nstemns2s', [nstemns2s_mo_t(i,:)])
                          !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootns2s_mo_t' ,timeStamp,'nrootns2s', [nrootns2s_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_l_mo_t' ,timeStamp,'nlitr_l', [nlitr_l_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_s_mo_t' ,timeStamp,'nlitr_s', [nlitr_s_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_r_mo_t' ,timeStamp,'nlitr_r', [nlitr_r_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'gl2bl_grass_nflux_mo_t' ,timeStamp,'gl2bl_grass_nflux', [gl2bl_grass_nflux_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nhumtrs_mo_t' ,timeStamp,'nhumtrs', [nhumtrs_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_litr_mo_t',timeStamp,'nmineral_litr',[nmineral_litr_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_humus_mo_t',timeStamp,'nmineral_humus',[nmineral_humus_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_nh4_mo_t',timeStamp,'nimmobil_nh4',[nimmobil_nh4_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_no3_mo_t',timeStamp,'nimmobil_no3',[nimmobil_no3_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'fNnetland_mo_t',timeStamp,'fNnetland',[fNnetland_mo_t(i,:)])
                          call writeOutput1D(lonLocalIndex,latLocalIndex,'nvgbiomas_mo_t',timeStamp,'nVeg',[nvgbiomas_mo_t(i,:)])
                        endif

                        ! if (dofire) then
                        !     call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_ch4_mo_t' ,timeStamp,'fFireCH4',[emit_ch4_mo_t(i,:)])
                        !     call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_co2_mo_t' ,timeStamp,'fFire',[emit_co2_mo_t(i,:)])
                        !     call writeOutput1D(lonLocalIndex,latLocalIndex,'burnfrac_mo_t' ,timeStamp,'burntFractionAll',[burnfrac_mo_t(i,:)])
                        ! end if
                        ! if (lnduseon) then
                        !     call writeOutput1D(lonLocalIndex,latLocalIndex,'luc_emc_mo_t' ,timeStamp,'fDeforestToAtmos',[luc_emc_mo_t(i,:)])
                        !     call writeOutput1D(lonLocalIndex,latLocalIndex,'lucltrin_mo_t' ,timeStamp,'fDeforestToLitter',[lucltrin_mo_t(i,:)])
                        !     call writeOutput1D(lonLocalIndex,latLocalIndex,'lucsocin_mo_t' ,timeStamp,'fDeforestToSoil',[lucsocin_mo_t(i,:)])
                        !     call writeOutput1D(lonLocalIndex,latLocalIndex,'luctot_mo_t' ,timeStamp,'fDeforestTotal',&
                        !                       [lucsocin_mo_t(i,:)+lucltrin_mo_t(i,:)+luc_emc_mo_t(i,:)])
                        ! end if
                    end if
                end if

                !> Reset all end of month accumulated arrays
                call resetmonthend(nltest,nmtest)

            end if ! end of month

    865     continue ! nmon

    end subroutine ctem_monthly_aw
    !>@}

    !==============================================================================================================

    !>\ingroup prepareOutputs_ctem_annual_aw
    !>@{
    !> Accumulate and write out the annual biogeochemical (CTEM) outputs. These are kept in pointer structures as
    !! this subroutine is called daily and we increment the daily values to produce annual values.
    !! The pointer to the annual data structures (in ctem_statevars) keeps the data between calls.

    subroutine ctem_annual_aw(lonLocalIndex,latLocalIndex,iday,realyr,nltest,nmtest,lastDOY)

        use class_statevars, only : class_rot
        use ctem_statevars,  only : ctem_tile_yr, vrot, ctem_grd_yr, c_switch, ctem_yr, &
                                    resetyearend
        use ctem_params, only     : icc,iccp1,seed,pftlist
        use outputManager, only   : writeOutput1D,refyr

        implicit none

        ! arguments
        integer, intent(in) :: lonLocalIndex,latLocalIndex
        integer, intent(in) :: nltest
        integer, intent(in) :: nmtest
        integer, intent(in) :: iday
        integer, intent(in) :: realyr
        integer, intent(in) :: lastDOY

        ! pointers

        logical, pointer :: dofire
        logical, pointer :: lnduseon
        logical, pointer :: PFTCompetition
        logical, pointer :: doperpftoutput
        logical, pointer :: dopertileoutput
        logical, pointer :: transientOBSWETF
        integer, pointer :: fixedYearOBSWETF
        logical, pointer :: Ncycle_on

        real, pointer, dimension(:,:) :: FAREROT !<Fractional coverage of mosaic tile on modelled area

        real, pointer, dimension(:,:,:) :: laimaxg_yr
        real, pointer, dimension(:,:,:) :: c2n_l_yr
        real, pointer, dimension(:,:,:) :: c2n_s_yr
        real, pointer, dimension(:,:,:) :: c2n_r_yr
        real, pointer, dimension(:,:,:) :: c2n_wp_yr
        real, pointer, dimension(:,:,:) :: c2n_litr_yr
        real, pointer, dimension(:,:,:) :: c2n_humus_yr
        real, pointer, dimension(:,:,:) :: gleafmas_yr
        real, pointer, dimension(:,:,:) :: gleafmasns_yr
        real, pointer, dimension(:,:,:) :: gleafmass_yr
        real, pointer, dimension(:,:,:) :: bleafmas_yr
        real, pointer, dimension(:,:,:) :: stemmass_yr
        real, pointer, dimension(:,:,:) :: stemmassns_yr
        real, pointer, dimension(:,:,:) :: stemmasss_yr
        real, pointer, dimension(:,:,:) :: rootmass_yr
        real, pointer, dimension(:,:,:) :: rootmassns_yr
        real, pointer, dimension(:,:,:) :: rootmasss_yr
        real, pointer, dimension(:,:,:) :: npp_yr
        real, pointer, dimension(:,:,:) :: gpp_yr
        real, pointer, dimension(:,:,:) :: vcmax0_yr
        real, pointer, dimension(:,:,:) :: leafns2s_yr
        real, pointer, dimension(:,:,:) :: stemns2s_yr
        real, pointer, dimension(:,:,:) :: rootns2s_yr
        real, pointer, dimension(:,:,:) :: re_alloc_s2l_yr
        real, pointer, dimension(:,:,:) :: re_alloc_r2l_yr
        real, pointer, dimension(:,:,:) :: re_alloc_sr2l_yr
        real, pointer, dimension(:,:,:) :: vgbiomas_yr
        real, pointer, dimension(:,:,:) :: vgbiomasns_yr
        real, pointer, dimension(:,:,:) :: vgbiomass_yr
        real, pointer, dimension(:,:,:) :: autores_yr
        real, pointer, dimension(:,:,:) :: totcmass_yr
        real, pointer, dimension(:,:,:) :: litrmass_yr
        real, pointer, dimension(:,:,:) :: soilcmas_yr
        real, pointer, dimension(:,:,:) :: nh4_mass_yr
        real, pointer, dimension(:,:,:) :: no3_mass_yr
        real, pointer, dimension(:,:,:) :: ngleafmas_yr
        real, pointer, dimension(:,:,:) :: ngleafmasns_yr
        real, pointer, dimension(:,:,:) :: ngleafmass_yr
        real, pointer, dimension(:,:,:) :: nbleafmas_yr
        real, pointer, dimension(:,:,:) :: nstemmass_yr
        real, pointer, dimension(:,:,:) :: nstemmassns_yr
        real, pointer, dimension(:,:,:) :: nstemmasss_yr
        real, pointer, dimension(:,:,:) :: nrootmass_yr
        real, pointer, dimension(:,:,:) :: nrootmassns_yr
        real, pointer, dimension(:,:,:) :: nrootmasss_yr
        real, pointer, dimension(:,:,:) :: nlitrmass_yr
        real, pointer, dimension(:,:,:) :: soilnmas_yr
        real, pointer, dimension(:,:,:) :: nvgbiomas_yr
        real, pointer, dimension(:,:,:) :: nep_yr
        real, pointer, dimension(:,:,:) :: litres_yr
        real, pointer, dimension(:,:,:) :: soilcres_yr
        real, pointer, dimension(:,:,:) :: litrfall_yr
        real, pointer, dimension(:,:,:) :: hetrores_yr
        real, pointer, dimension(:,:,:) :: nbp_yr
        real, pointer, dimension(:,:,:) :: emit_co2_yr
        real, pointer, dimension(:,:,:) :: emit_co_yr
        real, pointer, dimension(:,:,:) :: emit_ch4_yr
        real, pointer, dimension(:,:,:) :: emit_nmhc_yr
        real, pointer, dimension(:,:,:) :: emit_h2_yr
        real, pointer, dimension(:,:,:) :: emit_nox_yr
        real, pointer, dimension(:,:,:) :: emit_n2o_yr
        real, pointer, dimension(:,:,:) :: emit_pm25_yr
        real, pointer, dimension(:,:,:) :: emit_tpm_yr
        real, pointer, dimension(:,:,:) :: emit_tc_yr
        real, pointer, dimension(:,:,:) :: emit_oc_yr
        real, pointer, dimension(:,:,:) :: emit_bc_yr
        real, pointer, dimension(:,:,:) :: bterm_yr
        real, pointer, dimension(:,:,:) :: mterm_yr
        real, pointer, dimension(:,:,:) :: smfuncveg_yr
        real, pointer, dimension(:,:,:) :: burnfrac_yr
        real, pointer, dimension(:,:,:) :: veghght_yr
        real, pointer, dimension(:,:,:) :: bnf_yr
        real, pointer, dimension(:,:,:) :: bnf_anthrop_yr
        real, pointer, dimension(:,:,:) :: bnf_natural_yr
        real, pointer, dimension(:,:,:) :: nitrif_yr
        real, pointer, dimension(:,:,:) :: no_nit_yr
        real, pointer, dimension(:,:,:) :: no_denit_yr
        real, pointer, dimension(:,:,:) :: no_nitdenit_yr
        real, pointer, dimension(:,:,:) :: n2o_nit_yr
        real, pointer, dimension(:,:,:) :: n2o_denit_yr
	      real, pointer, dimension(:,:,:) :: n2o_nitdenit_yr
        real, pointer, dimension(:,:,:) :: n2_denit_yr
        real, pointer, dimension(:,:,:) :: nvol_yr
        real, pointer, dimension(:,:,:) :: nleach_yr
        real, pointer, dimension(:,:,:) :: appl_fert_yr
        real, pointer, dimension(:,:,:) :: ndep_nh4_yr
        real, pointer, dimension(:,:,:) :: ndep_no3_yr
        real, pointer, dimension(:,:,:) :: ndemand_wp_yr
        real, pointer, dimension(:,:,:) :: ndemand_wp_npp_yr
        real, pointer, dimension(:,:,:) :: nuptake_p_nh4_yr
        real, pointer, dimension(:,:,:) :: nuptake_p_no3_yr
        real, pointer, dimension(:,:,:) :: nuptake_a_actl_nh4_yr
        real, pointer, dimension(:,:,:) :: nuptake_a_actl_no3_yr
        real, pointer, dimension(:,:,:) :: nalloc_l_yr
        real, pointer, dimension(:,:,:) :: nalloc_s_yr
        real, pointer, dimension(:,:,:) :: nalloc_r_yr
        real, pointer, dimension(:,:,:) :: nresorped_s_yr
        real, pointer, dimension(:,:,:) :: nresorped_r_yr
        real, pointer, dimension(:,:,:) :: nre_alloc_s2l_yr
        real, pointer, dimension(:,:,:) :: nre_alloc_r2l_yr
        real, pointer, dimension(:,:,:) :: nleafns2s_yr
        real, pointer, dimension(:,:,:) :: nstemns2s_yr
        real, pointer, dimension(:,:,:) :: nrootns2s_yr
        real, pointer, dimension(:,:,:) :: nlitr_l_yr
        real, pointer, dimension(:,:,:) :: nlitr_s_yr
        real, pointer, dimension(:,:,:) :: nlitr_r_yr
        real, pointer, dimension(:,:,:) :: gl2bl_grass_nflux_yr
        real, pointer, dimension(:,:,:) :: nhumtrs_yr
        real, pointer, dimension(:,:,:) :: nmineral_litr_yr
        real, pointer, dimension(:,:,:) :: nmineral_humus_yr
        real, pointer, dimension(:,:,:) :: nimmobil_nh4_yr
        real, pointer, dimension(:,:,:) :: nimmobil_no3_yr
        real, pointer, dimension(:,:,:) :: fNnetland_yr
        integer, pointer, dimension(:,:,:) :: countc2n_l
        integer, pointer, dimension(:,:,:) :: countc2n_s
        integer, pointer, dimension(:,:,:) :: countc2n_r
        integer, pointer, dimension(:,:,:) :: countc2n_wp
        integer, pointer, dimension(:,:,:) :: countc2n_litr
        integer, pointer, dimension(:,:,:) :: countc2n_humus

        real, pointer, dimension(:,:) :: laimaxg_yr_t
        real, pointer, dimension(:,:) :: c2n_l_yr_t
        real, pointer, dimension(:,:) :: c2n_s_yr_t
        real, pointer, dimension(:,:) :: c2n_r_yr_t
        real, pointer, dimension(:,:) :: c2n_wp_yr_t
        real, pointer, dimension(:,:) :: c2n_litr_yr_t
        real, pointer, dimension(:,:) :: c2n_humus_yr_t
        real, pointer, dimension(:,:) :: gleafmas_yr_t
        real, pointer, dimension(:,:) :: gleafmasns_yr_t
        real, pointer, dimension(:,:) :: gleafmass_yr_t
        real, pointer, dimension(:,:) :: bleafmas_yr_t
        real, pointer, dimension(:,:) :: stemmass_yr_t
        real, pointer, dimension(:,:) :: stemmassns_yr_t
        real, pointer, dimension(:,:) :: stemmasss_yr_t
        real, pointer, dimension(:,:) :: rootmass_yr_t
        real, pointer, dimension(:,:) :: rootmassns_yr_t
        real, pointer, dimension(:,:) :: rootmasss_yr_t
        real, pointer, dimension(:,:) :: npp_yr_t
        real, pointer, dimension(:,:) :: gpp_yr_t
        real, pointer, dimension(:,:) :: vcmax0_yr_t
        real, pointer, dimension(:,:) :: leafns2s_yr_t
        real, pointer, dimension(:,:) :: stemns2s_yr_t
        real, pointer, dimension(:,:) :: rootns2s_yr_t
        real, pointer, dimension(:,:) :: re_alloc_s2l_yr_t
        real, pointer, dimension(:,:) :: re_alloc_r2l_yr_t
        real, pointer, dimension(:,:) :: re_alloc_sr2l_yr_t
        real, pointer, dimension(:,:) :: vgbiomas_yr_t
        real, pointer, dimension(:,:) :: vgbiomasns_yr_t
        real, pointer, dimension(:,:) :: vgbiomass_yr_t
        real, pointer, dimension(:,:) :: autores_yr_t
        real, pointer, dimension(:,:) :: totcmass_yr_t
        real, pointer, dimension(:,:) :: litrmass_yr_t
        real, pointer, dimension(:,:) :: soilcmas_yr_t
        real, pointer, dimension(:,:) :: nh4_mass_yr_t
        real, pointer, dimension(:,:) :: no3_mass_yr_t
        real, pointer, dimension(:,:) :: ngleafmas_yr_t
        real, pointer, dimension(:,:) :: ngleafmasns_yr_t
        real, pointer, dimension(:,:) :: ngleafmass_yr_t
        real, pointer, dimension(:,:) :: nbleafmas_yr_t
        real, pointer, dimension(:,:) :: nstemmass_yr_t
        real, pointer, dimension(:,:) :: nstemmassns_yr_t
        real, pointer, dimension(:,:) :: nstemmasss_yr_t
        real, pointer, dimension(:,:) :: nrootmass_yr_t
        real, pointer, dimension(:,:) :: nrootmassns_yr_t
        real, pointer, dimension(:,:) :: nrootmasss_yr_t
        real, pointer, dimension(:,:) :: nlitrmass_yr_t
        real, pointer, dimension(:,:) :: soilnmas_yr_t
        real, pointer, dimension(:,:) :: nvgbiomas_yr_t
        real, pointer, dimension(:,:) :: nep_yr_t
        real, pointer, dimension(:,:) :: litres_yr_t
        real, pointer, dimension(:,:) :: soilcres_yr_t
        real, pointer, dimension(:,:) :: litrfall_yr_t
        real, pointer, dimension(:,:) :: hetrores_yr_t
        real, pointer, dimension(:,:) :: nbp_yr_t
        real, pointer, dimension(:,:) :: emit_co2_yr_t
        real, pointer, dimension(:,:) :: emit_co_yr_t
        real, pointer, dimension(:,:) :: emit_ch4_yr_t
        real, pointer, dimension(:,:) :: emit_nmhc_yr_t
        real, pointer, dimension(:,:) :: emit_h2_yr_t
        real, pointer, dimension(:,:) :: emit_nox_yr_t
        real, pointer, dimension(:,:) :: emit_n2o_yr_t
        real, pointer, dimension(:,:) :: emit_pm25_yr_t
        real, pointer, dimension(:,:) :: emit_tpm_yr_t
        real, pointer, dimension(:,:) :: emit_tc_yr_t
        real, pointer, dimension(:,:) :: emit_oc_yr_t
        real, pointer, dimension(:,:) :: emit_bc_yr_t
        real, pointer, dimension(:,:) :: burnfrac_yr_t
        real, pointer, dimension(:,:) :: smfuncveg_yr_t
        real, pointer, dimension(:,:) :: bterm_yr_t
        real, pointer, dimension(:,:) :: luc_emc_yr_t
        real, pointer, dimension(:,:) :: lterm_yr_t
        real, pointer, dimension(:,:) :: lucsocin_yr_t
        real, pointer, dimension(:,:) :: mterm_yr_t
        real, pointer, dimension(:,:) :: lucltrin_yr_t
        real, pointer, dimension(:,:) :: ch4WetSpec_yr_t
        real, pointer, dimension(:,:) :: wetfdyn_yr_t
        real, pointer, dimension(:,:) :: ch4WetDyn_yr_t
        real, pointer, dimension(:,:) :: ch4soills_yr_t
        real, pointer, dimension(:,:) :: veghght_yr_t
        real, pointer, dimension(:,:) :: peatdep_yr_t

        real, pointer, dimension(:,:) :: bnf_yr_t
        real, pointer, dimension(:,:) :: bnf_anthrop_yr_t
        real, pointer, dimension(:,:) :: bnf_natural_yr_t
        real, pointer, dimension(:,:) :: nitrif_yr_t
        real, pointer, dimension(:,:) :: no_nit_yr_t
        real, pointer, dimension(:,:) :: no_denit_yr_t
        real, pointer, dimension(:,:) :: no_nitdenit_yr_t
        real, pointer, dimension(:,:) :: n2o_nit_yr_t
        real, pointer, dimension(:,:) :: n2o_denit_yr_t
        real, pointer, dimension(:,:) :: n2o_nitdenit_yr_t
        real, pointer, dimension(:,:) :: n2_denit_yr_t
        real, pointer, dimension(:,:) :: nvol_yr_t
        real, pointer, dimension(:,:) :: nleach_yr_t
        real, pointer, dimension(:,:) :: appl_fert_yr_t
        real, pointer, dimension(:,:) :: ndep_nh4_yr_t
        real, pointer, dimension(:,:) :: ndep_no3_yr_t
        real, pointer, dimension(:,:) :: ndemand_wp_yr_t
        real, pointer, dimension(:,:) :: ndemand_wp_npp_yr_t
        real, pointer, dimension(:,:) :: nuptake_p_nh4_yr_t
        real, pointer, dimension(:,:) :: nuptake_p_no3_yr_t
        real, pointer, dimension(:,:) :: nuptake_a_actl_nh4_yr_t
        real, pointer, dimension(:,:) :: nuptake_a_actl_no3_yr_t
        real, pointer, dimension(:,:) :: nalloc_l_yr_t
        real, pointer, dimension(:,:) :: nalloc_s_yr_t
        real, pointer, dimension(:,:) :: nalloc_r_yr_t
        real, pointer, dimension(:,:) :: nresorped_s_yr_t
        real, pointer, dimension(:,:) :: nresorped_r_yr_t
        real, pointer, dimension(:,:) :: nre_alloc_s2l_yr_t
        real, pointer, dimension(:,:) :: nre_alloc_r2l_yr_t
        real, pointer, dimension(:,:) :: nleafns2s_yr_t
        real, pointer, dimension(:,:) :: nstemns2s_yr_t
        real, pointer, dimension(:,:) :: nrootns2s_yr_t
        real, pointer, dimension(:,:) :: nlitr_l_yr_t
        real, pointer, dimension(:,:) :: nlitr_s_yr_t
        real, pointer, dimension(:,:) :: nlitr_r_yr_t
        real, pointer, dimension(:,:) :: gl2bl_grass_nflux_yr_t
        real, pointer, dimension(:,:) :: nhumtrs_yr_t
        real, pointer, dimension(:,:) :: nmineral_litr_yr_t
        real, pointer, dimension(:,:) :: nmineral_humus_yr_t
        real, pointer, dimension(:,:) :: nimmobil_nh4_yr_t
        real, pointer, dimension(:,:) :: nimmobil_no3_yr_t
        real, pointer, dimension(:,:) :: fNnetland_yr_t

        logical, pointer, dimension(:,:,:) :: pftexistrow
        real, pointer, dimension(:,:,:) :: gppvegrow
        real, pointer, dimension(:,:,:) :: vcmax0row
        real, pointer, dimension(:,:,:) :: leafns2srow
        real, pointer, dimension(:,:,:) :: stemns2srow
        real, pointer, dimension(:,:,:) :: rootns2srow
        real, pointer, dimension(:,:,:) :: re_alloc_s2lrow
        real, pointer, dimension(:,:,:) :: re_alloc_r2lrow
        real, pointer, dimension(:,:,:) :: re_alloc_sr2lrow
        real, pointer, dimension(:,:,:) :: nepvegrow
        real, pointer, dimension(:,:,:) :: nbpvegrow
        real, pointer, dimension(:,:,:) :: nppvegrow
        real, pointer, dimension(:,:,:) :: hetroresvegrow
        real, pointer, dimension(:,:,:) :: autoresvegrow
        real, pointer, dimension(:,:,:) :: litresvegrow
        real, pointer, dimension(:,:,:) :: soilcresvegrow
        real, pointer, dimension(:,:,:) :: litrfallvegrow
        real, pointer, dimension(:,:)   :: litrfallrow
        real, pointer, dimension(:,:,:) :: rmlvegaccrow
        real, pointer, dimension(:,:,:) :: rmsvegrow
        real, pointer, dimension(:,:,:) :: rmrvegrow
        real, pointer, dimension(:,:,:) :: rgvegrow
        real, pointer, dimension(:,:,:) :: ailcgrow
        real, pointer, dimension(:,:,:) :: emit_co2row
        real, pointer, dimension(:,:,:) :: emit_corow
        real, pointer, dimension(:,:,:) :: emit_ch4row
        real, pointer, dimension(:,:,:) :: emit_nmhcrow
        real, pointer, dimension(:,:,:) :: emit_h2row
        real, pointer, dimension(:,:,:) :: emit_noxrow
        real, pointer, dimension(:,:,:) :: emit_n2orow
        real, pointer, dimension(:,:,:) :: emit_pm25row
        real, pointer, dimension(:,:,:) :: emit_tpmrow
        real, pointer, dimension(:,:,:) :: emit_tcrow
        real, pointer, dimension(:,:,:) :: emit_ocrow
        real, pointer, dimension(:,:,:) :: emit_bcrow
        real, pointer, dimension(:,:)   :: burnfracrow
        real, pointer, dimension(:,:,:) :: burnvegfrow
        real, pointer, dimension(:,:,:) :: smfuncvegrow
        real, pointer, dimension(:,:,:) :: btermrow
        real, pointer, dimension(:,:)   :: ltermrow
        real, pointer, dimension(:,:,:) :: mtermrow
        real, pointer, dimension(:,:)   :: lucemcomrow
        real, pointer, dimension(:,:)   :: lucltrinrow
        real, pointer, dimension(:,:)   :: lucsocinrow
        real, pointer, dimension(:,:)   :: ch4WetSpecrow
        real, pointer, dimension(:,:)   :: wetfdynrow
        real, pointer, dimension(:,:)   :: ch4WetDynrow
        real, pointer, dimension(:,:)   :: ch4soillsrow
        real, pointer, dimension(:,:,:) :: litrmassrow
        real, pointer, dimension(:,:,:) :: soilcmasrow
        real, pointer, dimension(:,:,:) :: ngleafmasrow
        real, pointer, dimension(:,:,:) :: ngleafmasnsrow
        real, pointer, dimension(:,:,:) :: ngleafmassrow
        real, pointer, dimension(:,:,:) :: nbleafmasrow
        real, pointer, dimension(:,:,:) :: nstemmassrow
        real, pointer, dimension(:,:,:) :: nstemmassnsrow
        real, pointer, dimension(:,:,:) :: nstemmasssrow
        real, pointer, dimension(:,:,:) :: nrootmassrow
        real, pointer, dimension(:,:,:) :: nrootmassnsrow
        real, pointer, dimension(:,:,:) :: nrootmasssrow
        real, pointer, dimension(:,:,:) :: nh4_massrow
        real, pointer, dimension(:,:,:) :: no3_massrow
        real, pointer, dimension(:,:,:) :: nlitrmassrow
        real, pointer, dimension(:,:,:) :: soilnmasrow
        real, pointer, dimension(:,:,:) :: nvgbiomas_vegrow
        real, pointer, dimension(:,:,:) :: vgbiomas_vegrow
        real, pointer, dimension(:,:,:) :: vgbiomasns_vegrow
        real, pointer, dimension(:,:,:) :: vgbiomass_vegrow
        real, pointer, dimension(:,:,:) :: gleafmasrow
        real, pointer, dimension(:,:,:) :: gleafmasnsrow
        real, pointer, dimension(:,:,:) :: gleafmassrow
        real, pointer, dimension(:,:,:) :: bleafmasrow
        real, pointer, dimension(:,:,:) :: stemmassrow
        real, pointer, dimension(:,:,:) :: stemmassnsrow
        real, pointer, dimension(:,:,:) :: stemmasssrow
        real, pointer, dimension(:,:,:) :: rootmassrow
        real, pointer, dimension(:,:,:) :: rootmassnsrow
        real, pointer, dimension(:,:,:) :: rootmasssrow
        real, pointer, dimension(:,:,:) :: fcancmxrow
        real, pointer, dimension(:,:,:) :: veghghtrow
        real, pointer, dimension(:,:)   :: peatdeprow

        real, pointer, dimension(:,:)   :: bnfrow
        real, pointer, dimension(:,:)   :: bnf_anthroprow
        real, pointer, dimension(:,:)   :: bnf_naturalrow
        real, pointer, dimension(:,:,:) :: bnfvegrow
        real, pointer, dimension(:,:)   :: nitrifrow
	      real, pointer, dimension(:,:,:) :: nitrifvegrow
        real, pointer, dimension(:,:)   :: no_nitrow
        real, pointer, dimension(:,:,:) :: no_nitvegrow
        real, pointer, dimension(:,:)   :: no_denitrow
        real, pointer, dimension(:,:,:) :: no_denitvegrow
        real, pointer, dimension(:,:)   :: no_nitdenitrow
        real, pointer, dimension(:,:,:) :: no_nitdenitvegrow
        real, pointer, dimension(:,:)   :: n2o_nitrow
        real, pointer, dimension(:,:,:) :: n2o_nitvegrow
        real, pointer, dimension(:,:)   :: n2o_denitrow
        real, pointer, dimension(:,:,:) :: n2o_denitvegrow
        real, pointer, dimension(:,:)   :: n2o_nitdenitrow
        real, pointer, dimension(:,:,:) :: n2o_nitdenitvegrow
        real, pointer, dimension(:,:)   :: n2_denitrow
        real, pointer, dimension(:,:,:) :: n2_denitvegrow
        real, pointer, dimension(:,:)   :: nvolrow
        real, pointer, dimension(:,:,:) :: nvolvegrow
        real, pointer, dimension(:,:)   :: nleachrow
        real, pointer, dimension(:,:,:) :: nleachvegrow
        real, pointer, dimension(:,:,:) :: appl_fertrow
        real, pointer, dimension(:,:,:) :: ndep_nh4row
        real, pointer, dimension(:,:,:) :: ndep_no3row
        real, pointer, dimension(:,:,:) :: ndemandveg_wprow
        real, pointer, dimension(:,:,:) :: ndemandveg_wp_npprow
        real, pointer, dimension(:,:)   :: nuptake_p_nh4row
	      real, pointer, dimension(:,:,:) :: nuptakeveg_p_nh4row
        real, pointer, dimension(:,:)   :: nuptake_p_no3row
	      real, pointer, dimension(:,:,:) :: nuptakeveg_p_no3row
        real, pointer, dimension(:,:)   :: nuptake_a_actl_nh4row
	      real, pointer, dimension(:,:,:) :: nuptakeveg_a_actl_nh4row
        real, pointer, dimension(:,:)   :: nuptake_a_actl_no3row
	      real, pointer, dimension(:,:,:) :: nuptakeveg_a_actl_no3row
        real, pointer, dimension(:,:,:) :: nallocveg_lrow
        real, pointer, dimension(:,:)   :: nalloc_lrow
        real, pointer, dimension(:,:,:) :: nallocveg_srow
        real, pointer, dimension(:,:)   :: nalloc_srow
        real, pointer, dimension(:,:,:) :: nallocveg_rrow
        real, pointer, dimension(:,:)   :: nalloc_rrow
        real, pointer, dimension(:,:,:) :: nresorpedveg_srow
        real, pointer, dimension(:,:)   :: nresorped_srow
        real, pointer, dimension(:,:,:) :: nresorpedveg_rrow
        real, pointer, dimension(:,:)   :: nresorped_rrow
        real, pointer, dimension(:,:,:) :: nre_allocveg_s2lrow
        real, pointer, dimension(:,:)   :: nre_alloc_s2lrow
        real, pointer, dimension(:,:,:) :: nre_allocveg_r2lrow
        real, pointer, dimension(:,:)   :: nre_alloc_r2lrow
        real, pointer, dimension(:,:,:) :: nleafns2svegrow
        real, pointer, dimension(:,:)   :: nleafns2srow
        real, pointer, dimension(:,:,:) :: nstemns2svegrow
        real, pointer, dimension(:,:)   :: nstemns2srow
        real, pointer, dimension(:,:,:) :: nrootns2svegrow
        real, pointer, dimension(:,:)   :: nrootns2srow
        real, pointer, dimension(:,:,:) :: nlitrveg_lrow
        real, pointer, dimension(:,:)   :: nlitr_lrow
        real, pointer, dimension(:,:,:) :: nlitrveg_srow
        real, pointer, dimension(:,:)   :: nlitr_srow
        real, pointer, dimension(:,:,:) :: nlitrveg_rrow
        real, pointer, dimension(:,:)   :: nlitr_rrow
        real, pointer, dimension(:,:,:) :: gl2bl_grass_nfluxrow
        real, pointer, dimension(:,:,:) :: nhumtrsvegrow
        real, pointer, dimension(:,:)   :: nhumtrsrow
        real, pointer, dimension(:,:,:) :: nmineralveg_litrrow
        real, pointer, dimension(:,:)   :: nmineral_litrrow
        real, pointer, dimension(:,:,:) :: nmineralveg_humusrow
        real, pointer, dimension(:,:)   :: nmineral_humusrow
        real, pointer, dimension(:,:,:) :: nimmobilveg_nh4row
        real, pointer, dimension(:,:)   :: nimmobil_nh4row
        real, pointer, dimension(:,:,:) :: nimmobilveg_no3row
        real, pointer, dimension(:,:)   :: nimmobil_no3row
        real, pointer, dimension(:,:,:) :: fNnetlandvegrow
        real, pointer, dimension(:,:)   :: fNnetlandrow
        real, pointer, dimension(:,:,:) :: c2nveg_lrow
        real, pointer, dimension(:,:,:) :: c2nveg_srow
        real, pointer, dimension(:,:,:) :: c2nveg_rrow
        real, pointer, dimension(:,:,:) :: c2nveg_wprow
        real, pointer, dimension(:,:,:) :: c2nveg_litrrow
        real, pointer, dimension(:,:,:) :: c2nveg_humusrow

        real, pointer, dimension(:) :: laimaxg_yr_g
        real, pointer, dimension(:) :: c2n_l_yr_g
        real, pointer, dimension(:) :: c2n_s_yr_g
        real, pointer, dimension(:) :: c2n_r_yr_g
        real, pointer, dimension(:) :: c2n_wp_yr_g
        real, pointer, dimension(:) :: c2n_litr_yr_g
        real, pointer, dimension(:) :: c2n_humus_yr_g
        real, pointer, dimension(:) :: gleafmas_yr_g
        real, pointer, dimension(:) :: gleafmasns_yr_g
        real, pointer, dimension(:) :: gleafmass_yr_g
        real, pointer, dimension(:) :: bleafmas_yr_g
        real, pointer, dimension(:) :: stemmass_yr_g
        real, pointer, dimension(:) :: stemmassns_yr_g
        real, pointer, dimension(:) :: stemmasss_yr_g
        real, pointer, dimension(:) :: rootmass_yr_g
        real, pointer, dimension(:) :: rootmassns_yr_g
        real, pointer, dimension(:) :: rootmasss_yr_g
        real, pointer, dimension(:) :: litrmass_yr_g
        real, pointer, dimension(:) :: soilcmas_yr_g
        real, pointer, dimension(:) :: nh4_mass_yr_g
        real, pointer, dimension(:) :: no3_mass_yr_g
        real, pointer, dimension(:) :: ngleafmas_yr_g
        real, pointer, dimension(:) :: ngleafmasns_yr_g
        real, pointer, dimension(:) :: ngleafmass_yr_g
        real, pointer, dimension(:) :: nbleafmas_yr_g
        real, pointer, dimension(:) :: nstemmass_yr_g
        real, pointer, dimension(:) :: nstemmassns_yr_g
        real, pointer, dimension(:) :: nstemmasss_yr_g
        real, pointer, dimension(:) :: nrootmass_yr_g
        real, pointer, dimension(:) :: nrootmassns_yr_g
        real, pointer, dimension(:) :: nrootmasss_yr_g
        real, pointer, dimension(:) :: nlitrmass_yr_g
        real, pointer, dimension(:) :: soilnmas_yr_g
        real, pointer, dimension(:) :: npp_yr_g
        real, pointer, dimension(:) :: gpp_yr_g
        real, pointer, dimension(:) :: vcmax0_yr_g
        real, pointer, dimension(:) :: leafns2s_yr_g
        real, pointer, dimension(:) :: stemns2s_yr_g
        real, pointer, dimension(:) :: rootns2s_yr_g
        real, pointer, dimension(:) :: re_alloc_s2l_yr_g
        real, pointer, dimension(:) :: re_alloc_r2l_yr_g
        real, pointer, dimension(:) :: re_alloc_sr2l_yr_g
        real, pointer, dimension(:) :: nep_yr_g
        real, pointer, dimension(:) :: nbp_yr_g
        real, pointer, dimension(:) :: hetrores_yr_g
        real, pointer, dimension(:) :: autores_yr_g
        real, pointer, dimension(:) :: litres_yr_g
        real, pointer, dimension(:) :: soilcres_yr_g
        real, pointer, dimension(:) :: litrfall_yr_g
        real, pointer, dimension(:) :: vgbiomas_yr_g
        real, pointer, dimension(:) :: vgbiomasns_yr_g
        real, pointer, dimension(:) :: vgbiomass_yr_g
        real, pointer, dimension(:) :: totcmass_yr_g
        real, pointer, dimension(:) :: emit_co2_yr_g
        real, pointer, dimension(:) :: emit_co_yr_g
        real, pointer, dimension(:) :: emit_ch4_yr_g
        real, pointer, dimension(:) :: emit_nmhc_yr_g
        real, pointer, dimension(:) :: emit_h2_yr_g
        real, pointer, dimension(:) :: emit_nox_yr_g
        real, pointer, dimension(:) :: emit_n2o_yr_g
        real, pointer, dimension(:) :: emit_pm25_yr_g
        real, pointer, dimension(:) :: emit_tpm_yr_g
        real, pointer, dimension(:) :: emit_tc_yr_g
        real, pointer, dimension(:) :: emit_oc_yr_g
        real, pointer, dimension(:) :: emit_bc_yr_g
        real, pointer, dimension(:) :: smfuncveg_yr_g
        real, pointer, dimension(:) :: luc_emc_yr_g
        real, pointer, dimension(:) :: lucltrin_yr_g
        real, pointer, dimension(:) :: lucsocin_yr_g
        real, pointer, dimension(:) :: burnfrac_yr_g
        real, pointer, dimension(:) :: bterm_yr_g
        real, pointer, dimension(:) :: lterm_yr_g
        real, pointer, dimension(:) :: mterm_yr_g
        real, pointer, dimension(:) :: ch4WetSpec_yr_g
        real, pointer, dimension(:) :: wetfdyn_yr_g
        real, pointer, dimension(:) :: ch4WetDyn_yr_g
        real, pointer, dimension(:) :: ch4soills_yr_g
        real, pointer, dimension(:) :: veghght_yr_g
        real, pointer, dimension(:) :: peatdep_yr_g
        real, pointer, dimension(:) :: bnf_yr_g
        real, pointer, dimension(:) :: bnf_anthrop_yr_g
        real, pointer, dimension(:) :: bnf_natural_yr_g
        real, pointer, dimension(:) :: nitrif_yr_g
        real, pointer, dimension(:) :: no_nit_yr_g
        real, pointer, dimension(:) :: no_denit_yr_g
        real, pointer, dimension(:) :: no_nitdenit_yr_g
        real, pointer, dimension(:) :: n2o_nit_yr_g
        real, pointer, dimension(:) :: n2o_denit_yr_g
        real, pointer, dimension(:) :: n2o_nitdenit_yr_g
        real, pointer, dimension(:) :: n2_denit_yr_g
        real, pointer, dimension(:) :: nvol_yr_g
        real, pointer, dimension(:) :: nleach_yr_g
        real, pointer, dimension(:) :: appl_fert_yr_g
        real, pointer, dimension(:) :: ndep_nh4_yr_g
        real, pointer, dimension(:) :: ndep_no3_yr_g
        real, pointer, dimension(:) :: ndemand_wp_yr_g
        real, pointer, dimension(:) :: ndemand_wp_npp_yr_g
        real, pointer, dimension(:) :: nuptake_p_nh4_yr_g
        real, pointer, dimension(:) :: nuptake_p_no3_yr_g
        real, pointer, dimension(:) :: nuptake_a_actl_nh4_yr_g
        real, pointer, dimension(:) :: nuptake_a_actl_no3_yr_g
        real, pointer, dimension(:) :: nalloc_l_yr_g
        real, pointer, dimension(:) :: nalloc_s_yr_g
        real, pointer, dimension(:) :: nalloc_r_yr_g
        real, pointer, dimension(:) :: nresorped_s_yr_g
        real, pointer, dimension(:) :: nresorped_r_yr_g
        real, pointer, dimension(:) :: nre_alloc_s2l_yr_g
        real, pointer, dimension(:) :: nre_alloc_r2l_yr_g
        real, pointer, dimension(:) :: nleafns2s_yr_g
        real, pointer, dimension(:) :: nstemns2s_yr_g
        real, pointer, dimension(:) :: nrootns2s_yr_g
        real, pointer, dimension(:) :: nlitr_l_yr_g
        real, pointer, dimension(:) :: nlitr_s_yr_g
        real, pointer, dimension(:) :: nlitr_r_yr_g
        real, pointer, dimension(:) :: gl2bl_grass_nflux_yr_g
        real, pointer, dimension(:) :: nhumtrs_yr_g
        real, pointer, dimension(:) :: nmineral_litr_yr_g
        real, pointer, dimension(:) :: nmineral_humus_yr_g
        real, pointer, dimension(:) :: nimmobil_nh4_yr_g
        real, pointer, dimension(:) :: nimmobil_no3_yr_g
        real, pointer, dimension(:) :: nvgbiomas_yr_g
        real, pointer, dimension(:) :: fNnetland_yr_g

        ! local
        integer :: i,m,j,nt
        real    :: barefrac
        real    :: sumfare
        real, dimension(1)   :: timeStamp
        real, dimension(icc) :: pftExist
        real, dimension(icc) :: fcancmxNoSeed

        ! point pointers

        dofire                => c_switch%dofire
        lnduseon              => c_switch%lnduseon
        PFTCompetition        => c_switch%PFTCompetition
        doperpftoutput        => c_switch%doperpftoutput
        dopertileoutput       => c_switch%dopertileoutput
        transientOBSWETF      => c_switch%transientOBSWETF
        fixedYearOBSWETF      => c_switch%fixedYearOBSWETF
        Ncycle_on             => c_switch%Ncycle_on

        FAREROT => class_rot%FAREROT

        laimaxg_yr          =>ctem_yr%laimaxg_yr
        c2n_l_yr            =>ctem_yr%c2n_l_yr
        c2n_s_yr            =>ctem_yr%c2n_s_yr
        c2n_r_yr            =>ctem_yr%c2n_r_yr
        c2n_wp_yr           =>ctem_yr%c2n_wp_yr
        c2n_litr_yr         =>ctem_yr%c2n_litr_yr
        c2n_humus_yr        =>ctem_yr%c2n_humus_yr
        gleafmas_yr         =>ctem_yr%gleafmas_yr
        gleafmasns_yr       =>ctem_yr%gleafmasns_yr
        gleafmass_yr        =>ctem_yr%gleafmass_yr
        bleafmas_yr         =>ctem_yr%bleafmas_yr
        stemmass_yr         =>ctem_yr%stemmass_yr
        stemmassns_yr       =>ctem_yr%stemmassns_yr
        stemmasss_yr        =>ctem_yr%stemmasss_yr
        rootmass_yr         =>ctem_yr%rootmass_yr
        rootmassns_yr       =>ctem_yr%rootmassns_yr
        rootmasss_yr        =>ctem_yr%rootmasss_yr
        npp_yr              =>ctem_yr%npp_yr
        gpp_yr              =>ctem_yr%gpp_yr
        vcmax0_yr           =>ctem_yr%vcmax0_yr
        leafns2s_yr         =>ctem_yr%leafns2s_yr
        stemns2s_yr         =>ctem_yr%stemns2s_yr
        rootns2s_yr         =>ctem_yr%rootns2s_yr
        re_alloc_s2l_yr     =>ctem_yr%re_alloc_s2l_yr
        re_alloc_r2l_yr     =>ctem_yr%re_alloc_r2l_yr
        re_alloc_sr2l_yr    =>ctem_yr%re_alloc_sr2l_yr
        vgbiomas_yr         =>ctem_yr%vgbiomas_yr
        vgbiomasns_yr       =>ctem_yr%vgbiomasns_yr
        vgbiomass_yr        =>ctem_yr%vgbiomass_yr
        autores_yr          =>ctem_yr%autores_yr
        totcmass_yr         =>ctem_yr%totcmass_yr
        litrmass_yr         =>ctem_yr%litrmass_yr
        soilcmas_yr         =>ctem_yr%soilcmas_yr
        nh4_mass_yr         =>ctem_yr%nh4_mass_yr
        no3_mass_yr         =>ctem_yr%no3_mass_yr
        ngleafmas_yr        =>ctem_yr%ngleafmas_yr
        ngleafmasns_yr      =>ctem_yr%ngleafmasns_yr
        ngleafmass_yr       =>ctem_yr%ngleafmass_yr
        nbleafmas_yr        =>ctem_yr%nbleafmas_yr
        nstemmass_yr        =>ctem_yr%nstemmass_yr
        nstemmassns_yr      =>ctem_yr%nstemmassns_yr
        nstemmasss_yr       =>ctem_yr%nstemmasss_yr
        nrootmass_yr        =>ctem_yr%nrootmass_yr
        nrootmassns_yr      =>ctem_yr%nrootmassns_yr
        nrootmasss_yr       =>ctem_yr%nrootmasss_yr
        nlitrmass_yr        =>ctem_yr%nlitrmass_yr
        soilnmas_yr         =>ctem_yr%soilnmas_yr
        nvgbiomas_yr        =>ctem_yr%nvgbiomas_yr
        nep_yr              =>ctem_yr%nep_yr
        litres_yr           =>ctem_yr%litres_yr
        soilcres_yr         =>ctem_yr%soilcres_yr
        litrfall_yr         =>ctem_yr%litrfall_yr
        hetrores_yr         =>ctem_yr%hetrores_yr
        nbp_yr              =>ctem_yr%nbp_yr
        emit_co2_yr         =>ctem_yr%emit_co2_yr
        emit_co_yr          =>ctem_yr%emit_co_yr
        emit_ch4_yr         =>ctem_yr%emit_ch4_yr
        emit_nmhc_yr        =>ctem_yr%emit_nmhc_yr
        emit_h2_yr          =>ctem_yr%emit_h2_yr
        emit_nox_yr         =>ctem_yr%emit_nox_yr
        emit_n2o_yr         =>ctem_yr%emit_n2o_yr
        emit_pm25_yr        =>ctem_yr%emit_pm25_yr
        emit_tpm_yr         =>ctem_yr%emit_tpm_yr
        emit_tc_yr          =>ctem_yr%emit_tc_yr
        emit_oc_yr          =>ctem_yr%emit_oc_yr
        emit_bc_yr          =>ctem_yr%emit_bc_yr
        bterm_yr            =>ctem_yr%bterm_yr
        mterm_yr            =>ctem_yr%mterm_yr
        burnfrac_yr         =>ctem_yr%burnfrac_yr
        smfuncveg_yr        =>ctem_yr%smfuncveg_yr
        veghght_yr          =>ctem_yr%veghght_yr
        bnf_yr              =>ctem_yr%bnf_yr
        bnf_anthrop_yr      =>ctem_yr%bnf_anthrop_yr
        bnf_natural_yr      =>ctem_yr%bnf_natural_yr
        nitrif_yr           =>ctem_yr%nitrif_yr
        no_nit_yr           =>ctem_yr%no_nit_yr
        no_denit_yr         =>ctem_yr%no_denit_yr
        no_nitdenit_yr      =>ctem_yr%no_nitdenit_yr
        n2o_nit_yr          =>ctem_yr%n2o_nit_yr
        n2o_denit_yr        =>ctem_yr%n2o_denit_yr
        n2o_nitdenit_yr     =>ctem_yr%n2o_nitdenit_yr
        n2_denit_yr         =>ctem_yr%n2_denit_yr
        nvol_yr             =>ctem_yr%nvol_yr
        nleach_yr           =>ctem_yr%nleach_yr
        appl_fert_yr        =>ctem_yr%appl_fert_yr
        ndep_nh4_yr         =>ctem_yr%ndep_nh4_yr
        ndep_no3_yr         =>ctem_yr%ndep_no3_yr
        ndemand_wp_yr       =>ctem_yr%ndemand_wp_yr
        ndemand_wp_npp_yr   =>ctem_yr%ndemand_wp_npp_yr
        nuptake_p_nh4_yr    =>ctem_yr%nuptake_p_nh4_yr
        nuptake_p_no3_yr    =>ctem_yr%nuptake_p_no3_yr
        nuptake_a_actl_nh4_yr=>ctem_yr%nuptake_a_actl_nh4_yr
        nuptake_a_actl_no3_yr=>ctem_yr%nuptake_a_actl_no3_yr
        nalloc_l_yr         =>ctem_yr%nalloc_l_yr
        nalloc_s_yr         =>ctem_yr%nalloc_s_yr
        nalloc_r_yr         =>ctem_yr%nalloc_r_yr
        nresorped_s_yr      =>ctem_yr%nresorped_s_yr
        nresorped_r_yr      =>ctem_yr%nresorped_r_yr
        nre_alloc_s2l_yr    =>ctem_yr%nre_alloc_s2l_yr
        nre_alloc_r2l_yr    =>ctem_yr%nre_alloc_r2l_yr
        nleafns2s_yr        =>ctem_yr%nleafns2s_yr
        nstemns2s_yr        =>ctem_yr%nstemns2s_yr
        nrootns2s_yr        =>ctem_yr%nrootns2s_yr
        nlitr_l_yr          =>ctem_yr%nlitr_l_yr
        nlitr_s_yr          =>ctem_yr%nlitr_s_yr
        nlitr_r_yr          =>ctem_yr%nlitr_r_yr
        gl2bl_grass_nflux_yr=>ctem_yr%gl2bl_grass_nflux_yr
        nhumtrs_yr          =>ctem_yr%nhumtrs_yr
        nmineral_litr_yr    =>ctem_yr%nmineral_litr_yr
        nmineral_humus_yr   =>ctem_yr%nmineral_humus_yr
        nimmobil_nh4_yr     =>ctem_yr%nimmobil_nh4_yr
        nimmobil_no3_yr     =>ctem_yr%nimmobil_no3_yr
        fNnetland_yr        =>ctem_yr%fNnetland_yr
        countc2n_l          =>ctem_yr%countc2n_l
        countc2n_s          =>ctem_yr%countc2n_s
        countc2n_r          =>ctem_yr%countc2n_r
        countc2n_wp         =>ctem_yr%countc2n_wp
        countc2n_litr       =>ctem_yr%countc2n_litr
        countc2n_humus      =>ctem_yr%countc2n_humus

        laimaxg_yr_t        =>ctem_tile_yr%laimaxg_yr_t
        c2n_l_yr_t          =>ctem_tile_yr%c2n_l_yr_t
        c2n_s_yr_t          =>ctem_tile_yr%c2n_s_yr_t
        c2n_r_yr_t          =>ctem_tile_yr%c2n_r_yr_t
        c2n_wp_yr_t         =>ctem_tile_yr%c2n_wp_yr_t
        c2n_litr_yr_t       =>ctem_tile_yr%c2n_litr_yr_t
        c2n_humus_yr_t      =>ctem_tile_yr%c2n_humus_yr_t
        gleafmas_yr_t       =>ctem_tile_yr%gleafmas_yr_t
        gleafmasns_yr_t     =>ctem_tile_yr%gleafmasns_yr_t
        gleafmass_yr_t      =>ctem_tile_yr%gleafmass_yr_t
        bleafmas_yr_t       =>ctem_tile_yr%bleafmas_yr_t
        stemmass_yr_t       =>ctem_tile_yr%stemmass_yr_t
        stemmassns_yr_t     =>ctem_tile_yr%stemmassns_yr_t
        stemmasss_yr_t      =>ctem_tile_yr%stemmasss_yr_t
        rootmass_yr_t       =>ctem_tile_yr%rootmass_yr_t
        rootmassns_yr_t     =>ctem_tile_yr%rootmassns_yr_t
        rootmasss_yr_t      =>ctem_tile_yr%rootmasss_yr_t
        npp_yr_t            =>ctem_tile_yr%npp_yr_t
        gpp_yr_t            =>ctem_tile_yr%gpp_yr_t
        vcmax0_yr_t         =>ctem_tile_yr%vcmax0_yr_t
        leafns2s_yr_t       =>ctem_tile_yr%leafns2s_yr_t
        stemns2s_yr_t       =>ctem_tile_yr%stemns2s_yr_t
        rootns2s_yr_t       =>ctem_tile_yr%rootns2s_yr_t
        re_alloc_s2l_yr_t   =>ctem_tile_yr%re_alloc_s2l_yr_t
        re_alloc_r2l_yr_t   =>ctem_tile_yr%re_alloc_r2l_yr_t
        re_alloc_sr2l_yr_t  =>ctem_tile_yr%re_alloc_sr2l_yr_t
        vgbiomas_yr_t       =>ctem_tile_yr%vgbiomas_yr_t
        vgbiomasns_yr_t     =>ctem_tile_yr%vgbiomasns_yr_t
        vgbiomass_yr_t      =>ctem_tile_yr%vgbiomass_yr_t
        autores_yr_t        =>ctem_tile_yr%autores_yr_t
        totcmass_yr_t       =>ctem_tile_yr%totcmass_yr_t
        litrmass_yr_t       =>ctem_tile_yr%litrmass_yr_t
        soilcmas_yr_t       =>ctem_tile_yr%soilcmas_yr_t
        nh4_mass_yr_t       =>ctem_tile_yr%nh4_mass_yr_t
        no3_mass_yr_t       =>ctem_tile_yr%no3_mass_yr_t
        ngleafmas_yr_t      =>ctem_tile_yr%ngleafmas_yr_t
        ngleafmasns_yr_t    =>ctem_tile_yr%ngleafmasns_yr_t
        ngleafmass_yr_t     =>ctem_tile_yr%ngleafmass_yr_t
        nbleafmas_yr_t      =>ctem_tile_yr%nbleafmas_yr_t
        nstemmass_yr_t      =>ctem_tile_yr%nstemmass_yr_t
        nstemmassns_yr_t    =>ctem_tile_yr%nstemmassns_yr_t
        nstemmasss_yr_t     =>ctem_tile_yr%nstemmasss_yr_t
        nrootmass_yr_t      =>ctem_tile_yr%nrootmass_yr_t
        nrootmassns_yr_t    =>ctem_tile_yr%nrootmassns_yr_t
        nrootmasss_yr_t     =>ctem_tile_yr%nrootmasss_yr_t
        nlitrmass_yr_t      =>ctem_tile_yr%nlitrmass_yr_t
        soilnmas_yr_t       =>ctem_tile_yr%soilnmas_yr_t
        nvgbiomas_yr_t      =>ctem_tile_yr%nvgbiomas_yr_t
        nep_yr_t            =>ctem_tile_yr%nep_yr_t
        litres_yr_t         =>ctem_tile_yr%litres_yr_t
        soilcres_yr_t       =>ctem_tile_yr%soilcres_yr_t
        litrfall_yr_t       =>ctem_tile_yr%litrfall_yr_t
        hetrores_yr_t       =>ctem_tile_yr%hetrores_yr_t
        nbp_yr_t            =>ctem_tile_yr%nbp_yr_t
        emit_co2_yr_t       =>ctem_tile_yr%emit_co2_yr_t
        emit_co_yr_t        =>ctem_tile_yr%emit_co_yr_t
        emit_ch4_yr_t       =>ctem_tile_yr%emit_ch4_yr_t
        emit_nmhc_yr_t      =>ctem_tile_yr%emit_nmhc_yr_t
        emit_h2_yr_t        =>ctem_tile_yr%emit_h2_yr_t
        emit_nox_yr_t       =>ctem_tile_yr%emit_nox_yr_t
        emit_n2o_yr_t       =>ctem_tile_yr%emit_n2o_yr_t
        emit_pm25_yr_t      =>ctem_tile_yr%emit_pm25_yr_t
        emit_tpm_yr_t       =>ctem_tile_yr%emit_tpm_yr_t
        emit_tc_yr_t        =>ctem_tile_yr%emit_tc_yr_t
        emit_oc_yr_t        =>ctem_tile_yr%emit_oc_yr_t
        emit_bc_yr_t        =>ctem_tile_yr%emit_bc_yr_t
        burnfrac_yr_t       =>ctem_tile_yr%burnfrac_yr_t
        smfuncveg_yr_t      =>ctem_tile_yr%smfuncveg_yr_t
        bterm_yr_t          =>ctem_tile_yr%bterm_yr_t
        luc_emc_yr_t        =>ctem_tile_yr%luc_emc_yr_t
        lterm_yr_t          =>ctem_tile_yr%lterm_yr_t
        lucsocin_yr_t       =>ctem_tile_yr%lucsocin_yr_t
        mterm_yr_t          =>ctem_tile_yr%mterm_yr_t
        lucltrin_yr_t       =>ctem_tile_yr%lucltrin_yr_t
        ch4WetSpec_yr_t     =>ctem_tile_yr%ch4WetSpec_yr_t
        wetfdyn_yr_t        =>ctem_tile_yr%wetfdyn_yr_t
        ch4WetDyn_yr_t      =>ctem_tile_yr%ch4WetDyn_yr_t
        ch4soills_yr_t      =>ctem_tile_yr%ch4soills_yr_t
        veghght_yr_t        =>ctem_tile_yr%veghght_yr_t
        peatdep_yr_t        =>ctem_tile_yr%peatdep_yr_t
        bnf_yr_t            =>ctem_tile_yr%bnf_yr_t
        bnf_anthrop_yr_t    =>ctem_tile_yr%bnf_anthrop_yr_t
        bnf_natural_yr_t    =>ctem_tile_yr%bnf_natural_yr_t
        nitrif_yr_t         =>ctem_tile_yr%nitrif_yr_t
        no_nit_yr_t         =>ctem_tile_yr%no_nit_yr_t
        no_denit_yr_t       =>ctem_tile_yr%no_denit_yr_t
        no_nitdenit_yr_t    =>ctem_tile_yr%no_nitdenit_yr_t
        n2o_nit_yr_t        =>ctem_tile_yr%n2o_nit_yr_t
        n2o_denit_yr_t      =>ctem_tile_yr%n2o_denit_yr_t
        n2o_nitdenit_yr_t   =>ctem_tile_yr%n2o_nitdenit_yr_t
        n2_denit_yr_t       =>ctem_tile_yr%n2_denit_yr_t
        nvol_yr_t           =>ctem_tile_yr%nvol_yr_t
        nleach_yr_t         =>ctem_tile_yr%nleach_yr_t
        appl_fert_yr_t      =>ctem_tile_yr%appl_fert_yr_t
        ndep_nh4_yr_t       =>ctem_tile_yr%ndep_nh4_yr_t
        ndep_no3_yr_t       =>ctem_tile_yr%ndep_no3_yr_t
        ndemand_wp_yr_t     =>ctem_tile_yr%ndemand_wp_yr_t
        ndemand_wp_npp_yr_t =>ctem_tile_yr%ndemand_wp_npp_yr_t
        nuptake_p_nh4_yr_t  =>ctem_tile_yr%nuptake_p_nh4_yr_t
        nuptake_p_no3_yr_t  =>ctem_tile_yr%nuptake_p_no3_yr_t
        nuptake_a_actl_nh4_yr_t=>ctem_tile_yr%nuptake_a_actl_nh4_yr_t
        nuptake_a_actl_no3_yr_t=>ctem_tile_yr%nuptake_a_actl_no3_yr_t
        nalloc_l_yr_t       =>ctem_tile_yr%nalloc_l_yr_t
        nalloc_s_yr_t       =>ctem_tile_yr%nalloc_s_yr_t
        nalloc_r_yr_t       =>ctem_tile_yr%nalloc_r_yr_t
        nresorped_s_yr_t    =>ctem_tile_yr%nresorped_s_yr_t
        nresorped_r_yr_t    =>ctem_tile_yr%nresorped_r_yr_t
        nre_alloc_s2l_yr_t  =>ctem_tile_yr%nre_alloc_s2l_yr_t
        nre_alloc_r2l_yr_t  =>ctem_tile_yr%nre_alloc_r2l_yr_t
        nleafns2s_yr_t      =>ctem_tile_yr%nleafns2s_yr_t
        nstemns2s_yr_t      =>ctem_tile_yr%nstemns2s_yr_t
        nrootns2s_yr_t      =>ctem_tile_yr%nrootns2s_yr_t
        nlitr_l_yr_t        =>ctem_tile_yr%nlitr_l_yr_t
        nlitr_s_yr_t        =>ctem_tile_yr%nlitr_s_yr_t
        nlitr_r_yr_t        =>ctem_tile_yr%nlitr_r_yr_t
        gl2bl_grass_nflux_yr_t=>ctem_tile_yr%gl2bl_grass_nflux_yr_t
        nhumtrs_yr_t        =>ctem_tile_yr%nhumtrs_yr_t
        nmineral_litr_yr_t  =>ctem_tile_yr%nmineral_litr_yr_t
        nmineral_humus_yr_t =>ctem_tile_yr%nmineral_humus_yr_t
        nimmobil_nh4_yr_t   =>ctem_tile_yr%nimmobil_nh4_yr_t
        nimmobil_no3_yr_t   =>ctem_tile_yr%nimmobil_no3_yr_t
        fNnetland_yr_t      =>ctem_tile_yr%fNnetland_yr_t

        pftexistrow       => vrot%pftexist
        gppvegrow         => vrot%gppveg
        vcmax0row         => vrot%vcmax0
        leafns2srow       => vrot%leafns2s
        stemns2srow       => vrot%stemns2s
        rootns2srow       => vrot%rootns2s
        re_alloc_s2lrow   => vrot%re_alloc_s2l
        re_alloc_r2lrow   => vrot%re_alloc_r2l
        re_alloc_sr2lrow  => vrot%re_alloc_sr2l
        nepvegrow         => vrot%nepveg
        nbpvegrow         => vrot%nbpveg
        nppvegrow         => vrot%nppveg
        hetroresvegrow    => vrot%hetroresveg
        autoresvegrow     => vrot%autoresveg
        litresvegrow      => vrot%litresveg
        soilcresvegrow    => vrot%soilcresveg
        litrfallvegrow    => vrot%litrfallveg
        rmlvegaccrow      => vrot%rmlvegacc
        rmsvegrow         => vrot%rmsveg
        rmrvegrow         => vrot%rmrveg
        rgvegrow          => vrot%rgveg
        ailcgrow          => vrot%ailcg
        emit_co2row       => vrot%emit_co2
        emit_corow        => vrot%emit_co
        emit_ch4row       => vrot%emit_ch4
        emit_nmhcrow      => vrot%emit_nmhc
        emit_h2row        => vrot%emit_h2
        emit_noxrow       => vrot%emit_nox
        emit_n2orow       => vrot%emit_n2o
        emit_pm25row      => vrot%emit_pm25
        emit_tpmrow       => vrot%emit_tpm
        emit_tcrow        => vrot%emit_tc
        emit_ocrow        => vrot%emit_oc
        emit_bcrow        => vrot%emit_bc
        burnfracrow       => vrot%burnfrac
        burnvegfrow       => vrot%burnvegf
        smfuncvegrow      => vrot%smfuncveg
        btermrow          => vrot%bterm
        ltermrow          => vrot%lterm
        mtermrow          => vrot%mterm
        lucemcomrow       => vrot%lucemcom
        lucltrinrow       => vrot%lucltrin
        lucsocinrow       => vrot%lucsocin
        ch4WetSpecrow     => vrot%ch4WetSpec
        wetfdynrow        => vrot%wetfdyn
        ch4WetDynrow      => vrot%ch4WetDyn

        ch4soillsrow      => vrot%ch4_soills
        litrmassrow       => vrot%litrmass
        soilcmasrow       => vrot%soilcmas
        nh4_massrow       => vrot%nh4_mass
        no3_massrow       => vrot%no3_mass
        nlitrmassrow      => vrot%nlitrmass
        soilnmasrow       => vrot%soilnmas
        ngleafmasrow      => vrot%ngleafmas
        ngleafmasnsrow    => vrot%ngleafmas_ns
        ngleafmassrow     => vrot%ngleafmas_s
        nbleafmasrow      => vrot%nbleafmas
        nstemmassrow      => vrot%nstemmass
        nstemmassnsrow    => vrot%nstemmass_ns
        nstemmasssrow     => vrot%nstemmass_s
        nrootmassrow      => vrot%nrootmass
        nrootmassnsrow    => vrot%nrootmass_ns
        nrootmasssrow     => vrot%nrootmass_s
        vgbiomas_vegrow   => vrot%vgbiomas_veg
        vgbiomasns_vegrow => vrot%vgbiomasns_veg
        vgbiomass_vegrow  => vrot%vgbiomass_veg
        gleafmasrow       => vrot%gleafmas
        gleafmasnsrow     => vrot%gleafmas_ns
        gleafmassrow      => vrot%gleafmas_s
        stemmassrow       => vrot%stemmass
        stemmassnsrow     => vrot%stemmass_ns
        stemmasssrow      => vrot%stemmass_s
        bleafmasrow       => vrot%bleafmas
        rootmassrow       => vrot%rootmass
        rootmassnsrow     => vrot%rootmass_ns
        rootmasssrow      => vrot%rootmass_s
        fcancmxrow        => vrot%fcancmx
        veghghtrow        => vrot%veghght
        peatdeprow        => vrot%peatdep

        bnfrow            => vrot%bnf
        bnf_anthroprow    => vrot%bnf_anthrop
        bnf_naturalrow    => vrot%bnf_natural
        bnfvegrow         => vrot%bnfveg
        nitrifrow         => vrot%nitrif
        nitrifvegrow      => vrot%nitrifveg
        no_nitrow         => vrot%no_nit
        no_nitvegrow      => vrot%no_nitveg
        no_denitrow       => vrot%no_denit
        no_denitvegrow    => vrot%no_denitveg
        no_nitdenitrow    => vrot%no_nitdenit
        no_nitdenitvegrow => vrot%no_nitdenitveg
        n2o_nitrow        => vrot%n2o_nit
	      n2o_nitvegrow     => vrot%n2o_nitveg
        n2o_denitrow      => vrot%n2o_denit
	      n2o_denitvegrow   => vrot%n2o_denitveg
        n2o_nitdenitrow   => vrot%n2o_nitdenit
	      n2o_nitdenitvegrow=> vrot%n2o_nitdenitveg
        n2_denitrow       => vrot%n2_denit
        n2_denitvegrow    => vrot%n2_denitveg
        nvolrow           => vrot%nvol
        nvolvegrow        => vrot%nvolveg
        nleachrow         => vrot%nleach
	      nleachvegrow      => vrot%nleachveg
        appl_fertrow      => vrot%appl_fert
        ndep_nh4row       => vrot%ndep_nh4
        ndep_no3row       => vrot%ndep_no3
        ndemandveg_wprow  => vrot%ndemandveg_wp
        ndemandveg_wp_npprow    => vrot%ndemandveg_wp_npp
        nuptake_p_nh4row        => vrot%nuptake_p_nh4
        nuptakeveg_p_nh4row     => vrot%nuptakeveg_p_nh4
        nuptake_p_no3row        => vrot%nuptake_p_no3
        nuptakeveg_p_no3row     => vrot%nuptakeveg_p_no3
        nuptake_a_actl_nh4row   => vrot%nuptake_a_actl_nh4
        nuptakeveg_a_actl_nh4row=> vrot%nuptakeveg_a_actl_nh4
        nuptake_a_actl_no3row   => vrot%nuptake_a_actl_no3
        nuptakeveg_a_actl_no3row=> vrot%nuptakeveg_a_actl_no3
        nalloc_lrow       => vrot%nalloc_l
        nallocveg_lrow    => vrot%nallocveg_l
        nalloc_srow       => vrot%nalloc_s
        nallocveg_srow    => vrot%nallocveg_s
        nalloc_rrow       => vrot%nalloc_r
        nallocveg_rrow    => vrot%nallocveg_r
        nresorped_srow    => vrot%nresorped_s
        nresorpedveg_srow => vrot%nresorpedveg_s
        nresorped_rrow    => vrot%nresorped_r
        nresorpedveg_rrow => vrot%nresorpedveg_r
        nre_alloc_s2lrow  => vrot%nre_alloc_s2l
        nre_allocveg_s2lrow=> vrot%nre_allocveg_s2l
        nre_alloc_r2lrow  => vrot%nre_alloc_r2l
        nre_allocveg_r2lrow=> vrot%nre_allocveg_r2l
        nleafns2srow      => vrot%nleafns2s
        nleafns2svegrow   => vrot%nleafns2sveg
        nstemns2srow      => vrot%nstemns2s
        nstemns2svegrow   => vrot%nstemns2sveg
        nrootns2srow      => vrot%nrootns2s
        nrootns2svegrow   => vrot%nrootns2sveg
        nlitr_lrow        => vrot%nlitr_l
        nlitrveg_lrow     => vrot%nlitrveg_l
        nlitr_srow        => vrot%nlitr_s
        nlitrveg_srow     => vrot%nlitrveg_s
        nlitr_rrow        => vrot%nlitr_r
        nlitrveg_rrow     => vrot%nlitrveg_r
        gl2bl_grass_nfluxrow=> vrot%gl2bl_grass_nflux
        nhumtrsrow        => vrot%nhumtrs
        nhumtrsvegrow     => vrot%nhumtrsveg
        nmineral_litrrow  => vrot%nmineral_litr
        nmineralveg_litrrow=> vrot%nmineralveg_litr
        nmineral_humusrow => vrot%nmineral_humus
        nmineralveg_humusrow=> vrot%nmineralveg_humus
        nimmobil_nh4row   => vrot%nimmobil_nh4
        nimmobilveg_nh4row=> vrot%nimmobilveg_nh4
        nimmobil_no3row   => vrot%nimmobil_no3
        nimmobilveg_no3row=> vrot%nimmobilveg_no3
        fNnetlandrow      => vrot%fNnetland
        fNnetlandvegrow   => vrot%fNnetlandveg
        c2nveg_lrow       => vrot%c2nveg_l
        c2nveg_srow       => vrot%c2nveg_s
        c2nveg_rrow       => vrot%c2nveg_r
        c2nveg_wprow      => vrot%c2nveg_wp
        c2nveg_litrrow    => vrot%c2nveg_litr
        c2nveg_humusrow   => vrot%c2nveg_humus
        nvgbiomas_vegrow  => vrot%nvgbiomas_veg

        laimaxg_yr_g        =>ctem_grd_yr%laimaxg_yr_g
        c2n_l_yr_g          =>ctem_grd_yr%c2n_l_yr_g
        c2n_s_yr_g          =>ctem_grd_yr%c2n_s_yr_g
        c2n_r_yr_g          =>ctem_grd_yr%c2n_r_yr_g
        c2n_wp_yr_g         =>ctem_grd_yr%c2n_wp_yr_g
        c2n_litr_yr_g       =>ctem_grd_yr%c2n_litr_yr_g
        c2n_humus_yr_g      =>ctem_grd_yr%c2n_humus_yr_g
        gleafmas_yr_g       =>ctem_grd_yr%gleafmas_yr_g
        gleafmasns_yr_g     =>ctem_grd_yr%gleafmasns_yr_g
        gleafmass_yr_g      =>ctem_grd_yr%gleafmass_yr_g
        stemmass_yr_g       =>ctem_grd_yr%stemmass_yr_g
        stemmassns_yr_g     =>ctem_grd_yr%stemmassns_yr_g
        stemmasss_yr_g      =>ctem_grd_yr%stemmasss_yr_g
        bleafmas_yr_g       =>ctem_grd_yr%bleafmas_yr_g
        rootmass_yr_g       =>ctem_grd_yr%rootmass_yr_g
        rootmassns_yr_g     =>ctem_grd_yr%rootmassns_yr_g
        rootmasss_yr_g      =>ctem_grd_yr%rootmasss_yr_g
        litrmass_yr_g       =>ctem_grd_yr%litrmass_yr_g
        soilcmas_yr_g       =>ctem_grd_yr%soilcmas_yr_g
        nh4_mass_yr_g       =>ctem_grd_yr%nh4_mass_yr_g
        no3_mass_yr_g       =>ctem_grd_yr%no3_mass_yr_g
        ngleafmas_yr_g      =>ctem_grd_yr%ngleafmas_yr_g
        ngleafmasns_yr_g    =>ctem_grd_yr%ngleafmasns_yr_g
        ngleafmass_yr_g     =>ctem_grd_yr%ngleafmass_yr_g
        nbleafmas_yr_g      =>ctem_grd_yr%nbleafmas_yr_g
        nstemmass_yr_g      =>ctem_grd_yr%nstemmass_yr_g
        nstemmassns_yr_g    =>ctem_grd_yr%nstemmassns_yr_g
        nstemmasss_yr_g     =>ctem_grd_yr%nstemmasss_yr_g
        nrootmass_yr_g      =>ctem_grd_yr%nrootmass_yr_g
        nrootmassns_yr_g    =>ctem_grd_yr%nrootmassns_yr_g
        nrootmasss_yr_g     =>ctem_grd_yr%nrootmasss_yr_g
        nlitrmass_yr_g      =>ctem_grd_yr%nlitrmass_yr_g
        soilnmas_yr_g       =>ctem_grd_yr%soilnmas_yr_g
        npp_yr_g            =>ctem_grd_yr%npp_yr_g
        gpp_yr_g            =>ctem_grd_yr%gpp_yr_g
        vcmax0_yr_g         =>ctem_grd_yr%vcmax0_yr_g
        leafns2s_yr_g       =>ctem_grd_yr%leafns2s_yr_g
        stemns2s_yr_g       =>ctem_grd_yr%stemns2s_yr_g
        rootns2s_yr_g       =>ctem_grd_yr%rootns2s_yr_g
        re_alloc_s2l_yr_g   =>ctem_grd_yr%re_alloc_s2l_yr_g
        re_alloc_r2l_yr_g   =>ctem_grd_yr%re_alloc_r2l_yr_g
        re_alloc_sr2l_yr_g  =>ctem_grd_yr%re_alloc_sr2l_yr_g
        nep_yr_g            =>ctem_grd_yr%nep_yr_g
        nbp_yr_g            =>ctem_grd_yr%nbp_yr_g
        hetrores_yr_g       =>ctem_grd_yr%hetrores_yr_g
        autores_yr_g        =>ctem_grd_yr%autores_yr_g
        litres_yr_g         =>ctem_grd_yr%litres_yr_g
        soilcres_yr_g       =>ctem_grd_yr%soilcres_yr_g
        litrfall_yr_g       =>ctem_grd_yr%litrfall_yr_g
        vgbiomas_yr_g       =>ctem_grd_yr%vgbiomas_yr_g
        vgbiomasns_yr_g     =>ctem_grd_yr%vgbiomasns_yr_g
        vgbiomass_yr_g      =>ctem_grd_yr%vgbiomass_yr_g
        totcmass_yr_g       =>ctem_grd_yr%totcmass_yr_g
        emit_co2_yr_g       =>ctem_grd_yr%emit_co2_yr_g
        emit_co_yr_g        =>ctem_grd_yr%emit_co_yr_g
        emit_ch4_yr_g       =>ctem_grd_yr%emit_ch4_yr_g
        emit_nmhc_yr_g      =>ctem_grd_yr%emit_nmhc_yr_g
        emit_h2_yr_g        =>ctem_grd_yr%emit_h2_yr_g
        emit_nox_yr_g       =>ctem_grd_yr%emit_nox_yr_g
        emit_n2o_yr_g       =>ctem_grd_yr%emit_n2o_yr_g
        emit_pm25_yr_g      =>ctem_grd_yr%emit_pm25_yr_g
        emit_tpm_yr_g       =>ctem_grd_yr%emit_tpm_yr_g
        emit_tc_yr_g        =>ctem_grd_yr%emit_tc_yr_g
        emit_oc_yr_g        =>ctem_grd_yr%emit_oc_yr_g
        emit_bc_yr_g        =>ctem_grd_yr%emit_bc_yr_g
        smfuncveg_yr_g      =>ctem_grd_yr%smfuncveg_yr_g
        luc_emc_yr_g        =>ctem_grd_yr%luc_emc_yr_g
        lucltrin_yr_g       =>ctem_grd_yr%lucltrin_yr_g
        lucsocin_yr_g       =>ctem_grd_yr%lucsocin_yr_g
        burnfrac_yr_g       =>ctem_grd_yr%burnfrac_yr_g
        bterm_yr_g          =>ctem_grd_yr%bterm_yr_g
        lterm_yr_g          =>ctem_grd_yr%lterm_yr_g
        mterm_yr_g          =>ctem_grd_yr%mterm_yr_g
        ch4WetSpec_yr_g     =>ctem_grd_yr%ch4WetSpec_yr_g
        wetfdyn_yr_g        =>ctem_grd_yr%wetfdyn_yr_g
        ch4WetDyn_yr_g      =>ctem_grd_yr%ch4WetDyn_yr_g
        ch4soills_yr_g      =>ctem_grd_yr%ch4soills_yr_g
        veghght_yr_g        =>ctem_grd_yr%veghght_yr_g
        peatdep_yr_g        =>ctem_grd_yr%peatdep_yr_g
        bnf_yr_g            =>ctem_grd_yr%bnf_yr_g
        bnf_anthrop_yr_g    =>ctem_grd_yr%bnf_anthrop_yr_g
        bnf_natural_yr_g    =>ctem_grd_yr%bnf_natural_yr_g
        nitrif_yr_g         =>ctem_grd_yr%nitrif_yr_g
        no_nit_yr_g         =>ctem_grd_yr%no_nit_yr_g
        no_denit_yr_g       =>ctem_grd_yr%no_denit_yr_g
        no_nitdenit_yr_g    =>ctem_grd_yr%no_nitdenit_yr_g
        n2o_nit_yr_g        =>ctem_grd_yr%n2o_nit_yr_g
        n2o_denit_yr_g      =>ctem_grd_yr%n2o_denit_yr_g
        n2o_nitdenit_yr_g   =>ctem_grd_yr%n2o_nitdenit_yr_g
        n2_denit_yr_g       =>ctem_grd_yr%n2_denit_yr_g
        nvol_yr_g           =>ctem_grd_yr%nvol_yr_g
        nleach_yr_g         =>ctem_grd_yr%nleach_yr_g
        appl_fert_yr_g      =>ctem_grd_yr%appl_fert_yr_g
        ndep_nh4_yr_g       =>ctem_grd_yr%ndep_nh4_yr_g
        ndep_no3_yr_g       =>ctem_grd_yr%ndep_no3_yr_g
        ndemand_wp_yr_g     =>ctem_grd_yr%ndemand_wp_yr_g
        ndemand_wp_npp_yr_g =>ctem_grd_yr%ndemand_wp_npp_yr_g
        nuptake_p_nh4_yr_g  =>ctem_grd_yr%nuptake_p_nh4_yr_g
        nuptake_p_no3_yr_g  =>ctem_grd_yr%nuptake_p_no3_yr_g
        nuptake_a_actl_nh4_yr_g=>ctem_grd_yr%nuptake_a_actl_nh4_yr_g
        nuptake_a_actl_no3_yr_g=>ctem_grd_yr%nuptake_a_actl_no3_yr_g
        nalloc_l_yr_g       =>ctem_grd_yr%nalloc_l_yr_g
        nalloc_s_yr_g       =>ctem_grd_yr%nalloc_s_yr_g
        nalloc_r_yr_g       =>ctem_grd_yr%nalloc_r_yr_g
        nresorped_s_yr_g    =>ctem_grd_yr%nresorped_s_yr_g
        nresorped_r_yr_g    =>ctem_grd_yr%nresorped_r_yr_g
        nre_alloc_s2l_yr_g  =>ctem_grd_yr%nre_alloc_s2l_yr_g
        nre_alloc_r2l_yr_g  =>ctem_grd_yr%nre_alloc_r2l_yr_g
        nleafns2s_yr_g      =>ctem_grd_yr%nleafns2s_yr_g
        nstemns2s_yr_g      =>ctem_grd_yr%nstemns2s_yr_g
        nrootns2s_yr_g      =>ctem_grd_yr%nrootns2s_yr_g
        nlitr_l_yr_g        =>ctem_grd_yr%nlitr_l_yr_g
        nlitr_s_yr_g        =>ctem_grd_yr%nlitr_s_yr_g
        nlitr_r_yr_g        =>ctem_grd_yr%nlitr_r_yr_g
        gl2bl_grass_nflux_yr_g=>ctem_grd_yr%gl2bl_grass_nflux_yr_g
        nhumtrs_yr_g        =>ctem_grd_yr%nhumtrs_yr_g
        nmineral_litr_yr_g  =>ctem_grd_yr%nmineral_litr_yr_g
        nmineral_humus_yr_g =>ctem_grd_yr%nmineral_humus_yr_g
        nimmobil_nh4_yr_g   =>ctem_grd_yr%nimmobil_nh4_yr_g
        nimmobil_no3_yr_g   =>ctem_grd_yr%nimmobil_no3_yr_g
        nvgbiomas_yr_g      =>ctem_grd_yr%nvgbiomas_yr_g
        fNnetland_yr_g      =>ctem_grd_yr%fNnetland_yr_g

        !------------

        !> Accumulate yearly outputs

        i = 1 ! offline nlat is always 1 so this array position is always 1.
        do 883 m=1,nmtest
            do 884 j=1,icc

                !> Accumulate the variables at the per PFT level

                if (ailcgrow(i,m,j).gt.laimaxg_yr(i,m,j)) then
                    laimaxg_yr(i,m,j)=ailcgrow(i,m,j)
                end if

                npp_yr(i,m,j)      = npp_yr(i,m,j)      + nppvegrow(i,m,j)
                gpp_yr(i,m,j)      = gpp_yr(i,m,j)      + gppvegrow(i,m,j)
                vcmax0_yr(i,m,j)   = vcmax0_yr(i,m,j)   + vcmax0row(i,m,j)
                leafns2s_yr(i,m,j) = leafns2s_yr(i,m,j) + leafns2srow(i,m,j)
                stemns2s_yr(i,m,j) = stemns2s_yr(i,m,j) + stemns2srow(i,m,j)
                rootns2s_yr(i,m,j) = rootns2s_yr(i,m,j) + rootns2srow(i,m,j)
                re_alloc_s2l_yr(i,m,j) = re_alloc_s2l_yr(i,m,j) + re_alloc_s2lrow(i,m,j)
                re_alloc_r2l_yr(i,m,j) = re_alloc_r2l_yr(i,m,j) + re_alloc_r2lrow(i,m,j)
                re_alloc_sr2l_yr(i,m,j)= re_alloc_sr2l_yr(i,m,j)+ re_alloc_sr2lrow(i,m,j)
                nep_yr(i,m,j)      = nep_yr(i,m,j)      + nepvegrow(i,m,j)
                nbp_yr(i,m,j)      = nbp_yr(i,m,j)      + nbpvegrow(i,m,j)
                emit_co2_yr(i,m,j) = emit_co2_yr(i,m,j) + emit_co2row(i,m,j)
                emit_co_yr(i,m,j)  = emit_co_yr(i,m,j)  + emit_corow(i,m,j)
                emit_ch4_yr(i,m,j) = emit_ch4_yr(i,m,j) + emit_ch4row(i,m,j)
                emit_nmhc_yr(i,m,j)= emit_nmhc_yr(i,m,j)+ emit_nmhcrow(i,m,j)
                emit_h2_yr(i,m,j)  = emit_h2_yr(i,m,j)  + emit_h2row(i,m,j)
                emit_nox_yr(i,m,j) = emit_nox_yr(i,m,j) + emit_noxrow(i,m,j)
                emit_n2o_yr(i,m,j) = emit_n2o_yr(i,m,j) + emit_n2orow(i,m,j)
                emit_pm25_yr(i,m,j)= emit_pm25_yr(i,m,j)+ emit_pm25row(i,m,j)
                emit_tpm_yr(i,m,j) = emit_tpm_yr(i,m,j) + emit_tpmrow(i,m,j)
                emit_tc_yr(i,m,j)  = emit_tc_yr(i,m,j)  + emit_tcrow(i,m,j)
                emit_oc_yr(i,m,j)  = emit_oc_yr(i,m,j)  + emit_ocrow(i,m,j)
                emit_bc_yr(i,m,j)  = emit_bc_yr(i,m,j)  + emit_bcrow(i,m,j)

                bterm_yr(i,m,j)    = bterm_yr(i,m,j)    + (btermrow(i,m,j)*(1./real(lastDOY)))
                mterm_yr(i,m,j)    = mterm_yr(i,m,j)    + (mtermrow(i,m,j)*(1./real(lastDOY)))
                smfuncveg_yr(i,m,j)= smfuncveg_yr(i,m,j)+ (smfuncvegrow(i,m,j) * (1./real(lastDOY)))
                hetrores_yr(i,m,j) = hetrores_yr(i,m,j) + hetroresvegrow(i,m,j)
                autores_yr(i,m,j)  = autores_yr(i,m,j)  + autoresvegrow(i,m,j)
                litres_yr(i,m,j)   = litres_yr(i,m,j)   + litresvegrow(i,m,j)
                soilcres_yr(i,m,j) = soilcres_yr(i,m,j) + soilcresvegrow(i,m,j)
                litrfall_yr(i,m,j) = litrfall_yr(i,m,j) + litrfallvegrow(i,m,j)
                burnfrac_yr(i,m,j) = burnfrac_yr(i,m,j) + burnvegfrow(i,m,j)
                if (Ncycle_on) then
                  if (c2nveg_lrow(i,m,j) .lt. 1000.) then
                     countc2n_l(i,m,j)= countc2n_l(i,m,j) + 1
                     c2n_l_yr(i,m,j)  = c2n_l_yr(i,m,j) + c2nveg_lrow(i,m,j)
                  endif
                  if (c2nveg_srow(i,m,j) .lt. 1000.) then
                     countc2n_s(i,m,j)= countc2n_s(i,m,j) + 1
                     c2n_s_yr(i,m,j)  = c2n_s_yr(i,m,j) + c2nveg_srow(i,m,j)
                  endif
                  if (c2nveg_rrow(i,m,j) .lt. 1000.) then
                     countc2n_r(i,m,j)= countc2n_r(i,m,j) + 1
                     c2n_r_yr(i,m,j)  = c2n_r_yr(i,m,j) + c2nveg_rrow(i,m,j)
                  endif
                  if (c2nveg_wprow(i,m,j) .lt. 1000.) then
                     countc2n_wp(i,m,j)= countc2n_wp(i,m,j) + 1
                     c2n_wp_yr(i,m,j)  = c2n_wp_yr(i,m,j) + c2nveg_wprow(i,m,j)
                  endif
                  if (c2nveg_litrrow(i,m,j) .lt. 1000.) then
                     countc2n_litr(i,m,j)= countc2n_litr(i,m,j) + 1
                     c2n_litr_yr(i,m,j)  = c2n_litr_yr(i,m,j)+ c2nveg_litrrow(i,m,j)
                  endif
                  if (c2nveg_humusrow(i,m,j) .lt. 1000.) then
                     countc2n_humus(i,m,j)= countc2n_humus(i,m,j) + 1
                     c2n_humus_yr(i,m,j)  = c2n_humus_yr(i,m,j) + c2nveg_humusrow(i,m,j)
                  endif

                  appl_fert_yr(i,m,j)    = appl_fert_yr(i,m,j)    + appl_fertrow(i,m,j)
                  ndep_nh4_yr(i,m,j)     = ndep_nh4_yr(i,m,j)     + ndep_nh4row(i,m,j)
                  ndep_no3_yr(i,m,j)     = ndep_no3_yr(i,m,j)     + ndep_no3row(i,m,j)
                  bnf_yr(i,m,j)          = bnf_yr(i,m,j)          + bnfvegrow(i,m,j)
                  nitrif_yr(i,m,j)       = nitrif_yr(i,m,j)       + nitrifvegrow(i,m,j)
                  no_nit_yr(i,m,j)       = no_nit_yr(i,m,j)       + no_nitvegrow(i,m,j)
                  no_denit_yr(i,m,j)     = no_denit_yr(i,m,j)     + no_denitvegrow(i,m,j)
                  no_nitdenit_yr(i,m,j)  = no_nitdenit_yr(i,m,j)  + no_nitdenitvegrow(i,m,j)
                  n2o_nit_yr(i,m,j)      = n2o_nit_yr(i,m,j)      + n2o_nitvegrow(i,m,j)
                  n2o_denit_yr(i,m,j)    = n2o_denit_yr(i,m,j)    + n2o_denitvegrow(i,m,j)
                  n2o_nitdenit_yr(i,m,j) = n2o_nitdenit_yr(i,m,j) + n2o_nitdenitvegrow(i,m,j)
                  n2_denit_yr(i,m,j)     = n2_denit_yr(i,m,j)     + n2_denitvegrow(i,m,j)
                  nvol_yr(i,m,j)         = nvol_yr(i,m,j)         + nvolvegrow(i,m,j)
                  nleach_yr(i,m,j)       = nleach_yr(i,m,j)       + nleachvegrow(i,m,j)
                  ndemand_wp_npp_yr(i,m,j)= ndemand_wp_npp_yr(i,m,j)+ ndemandveg_wp_npprow(i,m,j)
                  nuptake_p_nh4_yr(i,m,j) = nuptake_p_nh4_yr(i,m,j) + nuptakeveg_p_nh4row(i,m,j)
                  nuptake_p_no3_yr(i,m,j) = nuptake_p_no3_yr(i,m,j) + nuptakeveg_p_no3row(i,m,j)
                  nuptake_a_actl_nh4_yr(i,m,j)= nuptake_a_actl_nh4_yr(i,m,j) + nuptakeveg_a_actl_nh4row(i,m,j)
                  nuptake_a_actl_no3_yr(i,m,j)= nuptake_a_actl_no3_yr(i,m,j) + nuptakeveg_a_actl_no3row(i,m,j)
                  nalloc_l_yr(i,m,j)     = nalloc_l_yr(i,m,j)     + nallocveg_lrow(i,m,j)
                  nalloc_s_yr(i,m,j)     = nalloc_s_yr(i,m,j)     + nallocveg_srow(i,m,j)
                  nalloc_r_yr(i,m,j)     = nalloc_r_yr(i,m,j)     + nallocveg_rrow(i,m,j)
                  nresorped_s_yr(i,m,j)  = nresorped_s_yr(i,m,j)  + nresorpedveg_srow(i,m,j)
                  nresorped_r_yr(i,m,j)  = nresorped_r_yr(i,m,j)  + nresorpedveg_rrow(i,m,j)
                  nre_alloc_s2l_yr(i,m,j)= nre_alloc_s2l_yr(i,m,j)+ nre_allocveg_s2lrow(i,m,j)
                  nre_alloc_r2l_yr(i,m,j)= nre_alloc_r2l_yr(i,m,j)+ nre_allocveg_r2lrow(i,m,j)
                  nleafns2s_yr(i,m,j)    = nleafns2s_yr(i,m,j)    + nleafns2svegrow(i,m,j)
                  nstemns2s_yr(i,m,j)    = nstemns2s_yr(i,m,j)    + nstemns2svegrow(i,m,j)
                  nrootns2s_yr(i,m,j)    = nrootns2s_yr(i,m,j)    + nrootns2svegrow(i,m,j)
                  nlitr_l_yr(i,m,j)      = nlitr_l_yr(i,m,j)      + nlitrveg_lrow(i,m,j)
                  nlitr_s_yr(i,m,j)      = nlitr_s_yr(i,m,j)      + nlitrveg_srow(i,m,j)
                  nlitr_r_yr(i,m,j)      = nlitr_r_yr(i,m,j)      + nlitrveg_rrow(i,m,j)
                  gl2bl_grass_nflux_yr(i,m,j)= gl2bl_grass_nflux_yr(i,m,j)+ gl2bl_grass_nfluxrow(i,m,j)
                  nhumtrs_yr(i,m,j)      = nhumtrs_yr(i,m,j)      + nhumtrsvegrow(i,m,j)
                  nmineral_litr_yr(i,m,j)= nmineral_litr_yr(i,m,j)+ nmineralveg_litrrow(i,m,j)
                  nmineral_humus_yr(i,m,j)= nmineral_humus_yr(i,m,j)+ nmineralveg_humusrow(i,m,j)
                  nimmobil_nh4_yr(i,m,j) = nimmobil_nh4_yr(i,m,j) + nimmobilveg_nh4row(i,m,j)
                  nimmobil_no3_yr(i,m,j) = nimmobil_no3_yr(i,m,j) + nimmobilveg_no3row(i,m,j)
                  fNnetland_yr(i,m,j)    = fNnetland_yr(i,m,j)    + fNnetlandvegrow(i,m,j)
                endif !Ncycle_on
884             continue

        !>  Also do the bare fraction amounts
        hetrores_yr(i,m,iccp1) = hetrores_yr(i,m,iccp1) + hetroresvegrow(i,m,iccp1)
        litres_yr(i,m,iccp1)   = litres_yr(i,m,iccp1)   + litresvegrow(i,m,iccp1)
        soilcres_yr(i,m,iccp1) = soilcres_yr(i,m,iccp1) + soilcresvegrow(i,m,iccp1)
        nep_yr(i,m,iccp1)      = nep_yr(i,m,iccp1)      + nepvegrow(i,m,iccp1)
        nbp_yr(i,m,iccp1)      = nbp_yr(i,m,iccp1)      + nbpvegrow(i,m,iccp1)
        if (Ncycle_on) then
          appl_fert_yr(i,m,iccp1)    = appl_fert_yr(i,m,iccp1)    + appl_fertrow(i,m,iccp1)
          ndep_nh4_yr(i,m,iccp1)     = ndep_nh4_yr(i,m,iccp1)     + ndep_nh4row(i,m,iccp1)
          ndep_no3_yr(i,m,iccp1)     = ndep_no3_yr(i,m,iccp1)     + ndep_no3row(i,m,iccp1)
          bnf_yr(i,m,iccp1)          = bnf_yr(i,m,iccp1)          + bnfvegrow(i,m,iccp1)
          nitrif_yr(i,m,iccp1)       = nitrif_yr(i,m,iccp1)       + nitrifvegrow(i,m,iccp1)
          no_nit_yr(i,m,iccp1)       = no_nit_yr(i,m,iccp1)       + no_nitvegrow(i,m,iccp1)
          no_denit_yr(i,m,iccp1)     = no_denit_yr(i,m,iccp1)     + no_denitvegrow(i,m,iccp1)
          no_nitdenit_yr(i,m,iccp1)  = no_nitdenit_yr(i,m,iccp1)  + no_nitdenitvegrow(i,m,iccp1)
          n2o_nit_yr(i,m,iccp1)      = n2o_nit_yr(i,m,iccp1)      + n2o_nitvegrow(i,m,iccp1)
          n2o_denit_yr(i,m,iccp1)    = n2o_denit_yr(i,m,iccp1)    + n2o_denitvegrow(i,m,iccp1)
          n2o_nitdenit_yr(i,m,iccp1) = n2o_nitdenit_yr(i,m,iccp1) + n2o_nitdenitvegrow(i,m,iccp1)
          n2_denit_yr(i,m,iccp1)     = n2_denit_yr(i,m,iccp1)     + n2_denitvegrow(i,m,iccp1)
          nvol_yr(i,m,iccp1)         = nvol_yr(i,m,iccp1)         + nvolvegrow(i,m,iccp1)
          nleach_yr(i,m,iccp1)       = nleach_yr(i,m,iccp1)       + nleachvegrow(i,m,iccp1)
          nhumtrs_yr(i,m,iccp1)      = nhumtrs_yr(i,m,iccp1)      + nhumtrsvegrow(i,m,iccp1)
          nmineral_litr_yr(i,m,iccp1)= nmineral_litr_yr(i,m,iccp1)+ nmineralveg_litrrow(i,m,iccp1)
          nmineral_humus_yr(i,m,iccp1)=nmineral_humus_yr(i,m,iccp1)+nmineralveg_humusrow(i,m,iccp1)
          nimmobil_nh4_yr(i,m,iccp1) = nimmobil_nh4_yr(i,m,iccp1) + nimmobilveg_nh4row(i,m,iccp1)
          nimmobil_no3_yr(i,m,iccp1) = nimmobil_no3_yr(i,m,iccp1) + nimmobilveg_no3row(i,m,iccp1)
          fNnetland_yr(i,m,iccp1)    = fNnetland_yr(i,m,iccp1)    + fNnetlandvegrow(i,m,iccp1)
          if (c2nveg_litrrow(i,m,iccp1) .lt. 1000.) then
            countc2n_litr(i,m,iccp1) = countc2n_litr(i,m,iccp1) + 1
            c2n_litr_yr(i,m,iccp1)   = c2n_litr_yr(i,m,iccp1)   + c2nveg_litrrow(i,m,iccp1)
          endif
          if (c2nveg_litrrow(i,m,iccp1) .lt. 1000.) then
            countc2n_humus(i,m,iccp1)= countc2n_humus(i,m,iccp1) + 1
            c2n_humus_yr(i,m,iccp1)  = c2n_humus_yr(i,m,iccp1)   + c2nveg_humusrow(i,m,iccp1)
          endif
        endif

!--------
        bnf_anthrop_yr_t(i,m) = bnf_anthrop_yr_t(i,m) + bnf_anthroprow(i,m)
        bnf_natural_yr_t(i,m) = bnf_natural_yr_t(i,m) + bnf_naturalrow(i,m)

        peatdep_yr_t(i,m) = peatdeprow(i,m) !YW September 04, 2015


        !> Accumulate the variables at the per tile level
        lterm_yr_t(i,m)     = lterm_yr_t(i,m)+(ltermrow(i,m)*(1./real(lastDOY)))
        wetfdyn_yr_t(i,m)   = wetfdyn_yr_t(i,m)+(wetfdynrow(i,m)*(1./real(lastDOY)))
        luc_emc_yr_t(i,m)   = luc_emc_yr_t(i,m)+lucemcomrow(i,m)
        lucsocin_yr_t(i,m)  = lucsocin_yr_t(i,m)+lucsocinrow(i,m)
        lucltrin_yr_t(i,m)  = lucltrin_yr_t(i,m)+lucltrinrow(i,m)
        ch4WetSpec_yr_t(i,m)= ch4WetSpec_yr_t(i,m)+ch4WetSpecrow(i,m)
        ch4WetDyn_yr_t(i,m) = ch4WetDyn_yr_t(i,m)+ch4WetDynrow(i,m)
        ch4soills_yr_t(i,m) = ch4soills_yr_t(i,m)+ch4soillsrow(i,m)

    883     continue ! m

        if (iday.eq.lastDOY) then

            do 900 m = 1, nmtest

                do 925 j=1,icc

                    !> The pools are looked at just at the end of the year.
                    gleafmas_yr(i,m,j)   = gleafmasrow(i,m,j)
                    gleafmasns_yr(i,m,j) = gleafmasnsrow(i,m,j)
                    gleafmass_yr(i,m,j)  = gleafmassrow(i,m,j)
                    bleafmas_yr(i,m,j)   = bleafmasrow(i,m,j)
                    stemmass_yr(i,m,j)   = stemmassrow(i,m,j)
                    stemmassns_yr(i,m,j) = stemmassnsrow(i,m,j)
                    stemmasss_yr(i,m,j)  = stemmasssrow(i,m,j)
                    rootmass_yr(i,m,j)   = rootmassrow(i,m,j)
                    rootmassns_yr(i,m,j) = rootmassnsrow(i,m,j)
                    rootmasss_yr(i,m,j)  = rootmasssrow(i,m,j)
                    litrmass_yr(i,m,j)   = litrmassrow(i,m,j)
                    soilcmas_yr(i,m,j)   = soilcmasrow(i,m,j)
                    vgbiomas_yr(i,m,j)   = vgbiomas_vegrow(i,m,j)
                    vgbiomasns_yr(i,m,j) = vgbiomasns_vegrow(i,m,j)
                    vgbiomass_yr(i,m,j)  = vgbiomass_vegrow(i,m,j)
                    totcmass_yr(i,m,j)   = vgbiomas_yr(i,m,j)+litrmass_yr(i,m,j)+soilcmas_yr(i,m,j)
                    veghght_yr(i,m,j)    = veghghtrow(i,m,j)
                    if (Ncycle_on) then
                      nh4_mass_yr(i,m,j)   = nh4_massrow(i,m,j)
                      no3_mass_yr(i,m,j)   = no3_massrow(i,m,j)
                      ngleafmas_yr(i,m,j)  = ngleafmasrow(i,m,j)
                      ngleafmasns_yr(i,m,j)= ngleafmasnsrow(i,m,j)
                      ngleafmass_yr(i,m,j) = ngleafmassrow(i,m,j)
                      nbleafmas_yr(i,m,j)  = nbleafmasrow(i,m,j)
                      nstemmass_yr(i,m,j)  = nstemmassrow(i,m,j)
                      nstemmassns_yr(i,m,j)= nstemmassnsrow(i,m,j)
                      nstemmasss_yr(i,m,j) = nstemmasssrow(i,m,j)
                      nrootmass_yr(i,m,j)  = nrootmassrow(i,m,j)
                      nrootmassns_yr(i,m,j)= nrootmassnsrow(i,m,j)
                      nrootmasss_yr(i,m,j) = nrootmasssrow(i,m,j)
                      nlitrmass_yr(i,m,j)  = nlitrmassrow(i,m,j)
                      soilnmas_yr(i,m,j)   = soilnmasrow(i,m,j)
                      nvgbiomas_yr(i,m,j)  = nvgbiomas_vegrow(i,m,j)
                      ndemand_wp_yr(i,m,j) = ndemandveg_wprow(i,m,j)

                      if (countc2n_l(i,m,j).ne.0) c2n_l_yr(i,m,j) = c2n_l_yr(i,m,j)/real(countc2n_l(i,m,j))
                      if (countc2n_s(i,m,j).ne.0) c2n_s_yr(i,m,j) = c2n_s_yr(i,m,j)/real(countc2n_s(i,m,j))
                      if (countc2n_r(i,m,j).ne.0) c2n_r_yr(i,m,j) = c2n_r_yr(i,m,j)/real(countc2n_r(i,m,j))
                      if (countc2n_wp(i,m,j).ne.0)c2n_wp_yr(i,m,j)= c2n_wp_yr(i,m,j)/real(countc2n_wp(i,m,j))
                      if (countc2n_litr(i,m,j).ne.0)  c2n_litr_yr(i,m,j) = c2n_litr_yr(i,m,j)/real(countc2n_litr(i,m,j))
                      if (countc2n_humus(i,m,j).ne.0) c2n_humus_yr(i,m,j)= c2n_humus_yr(i,m,j)/real(countc2n_humus(i,m,j))
                      countc2n_l(i,m,j)    = 0
                      countc2n_s(i,m,j)    = 0
                      countc2n_r(i,m,j)    = 0
                      countc2n_wp(i,m,j)   = 0
                      countc2n_litr(i,m,j) = 0
                      countc2n_humus(i,m,j)= 0
                    endif !for Ncycle_on
    925             continue


                peatdep_yr_g(i)         = peatdep_yr_g(i) + peatdep_yr_t(i,m)*farerot(i,m)    !YW September 04, 2015
                litrmass_yr(i,m,iccp1)  = litrmassrow(i,m,iccp1)
                soilcmas_yr(i,m,iccp1)  = soilcmasrow(i,m,iccp1)
                totcmass_yr(i,m,iccp1)  = litrmassrow(i,m,iccp1) + soilcmasrow(i,m,iccp1)
                nh4_mass_yr(i,m,iccp1)  = nh4_massrow(i,m,iccp1)
                no3_mass_yr(i,m,iccp1)  = no3_massrow(i,m,iccp1)
                nlitrmass_yr(i,m,iccp1) = nlitrmassrow(i,m,iccp1)
                soilnmas_yr(i,m,iccp1)  = soilnmasrow(i,m,iccp1)
                barefrac=1.0
                if (countc2n_litr(i,m,iccp1).ne.0)  c2n_litr_yr(i,m,iccp1) = c2n_litr_yr(i,m,iccp1)/real(countc2n_litr(i,m,iccp1))
                if (countc2n_humus(i,m,iccp1).ne.0) c2n_humus_yr(i,m,iccp1)= c2n_humus_yr(i,m,iccp1)/real(countc2n_humus(i,m,iccp1))
                countc2n_litr(i,m,iccp1) = 0
                countc2n_humus(i,m,iccp1)= 0

                !> Add values to the per tile vars
                do j=1,icc

                    laimaxg_yr_t(i,m)    = laimaxg_yr_t(i,m)    + laimaxg_yr(i,m,j)*fcancmxrow(i,m,j)
                    gleafmas_yr_t(i,m)   = gleafmas_yr_t(i,m)   + gleafmas_yr(i,m,j)*fcancmxrow(i,m,j)
                    gleafmasns_yr_t(i,m) = gleafmasns_yr_t(i,m) + gleafmasns_yr(i,m,j)*fcancmxrow(i,m,j)
                    gleafmass_yr_t(i,m)  = gleafmass_yr_t(i,m)  + gleafmass_yr(i,m,j)*fcancmxrow(i,m,j)
                    bleafmas_yr_t(i,m)   = bleafmas_yr_t(i,m)   + bleafmas_yr(i,m,j)*fcancmxrow(i,m,j)
                    stemmass_yr_t(i,m)   = stemmass_yr_t(i,m)   + stemmass_yr(i,m,j)*fcancmxrow(i,m,j)
                    stemmassns_yr_t(i,m) = stemmassns_yr_t(i,m) + stemmassns_yr(i,m,j)*fcancmxrow(i,m,j)
                    stemmasss_yr_t(i,m)  = stemmasss_yr_t(i,m)  + stemmasss_yr(i,m,j)*fcancmxrow(i,m,j)
                    rootmass_yr_t(i,m)   = rootmass_yr_t(i,m)   + rootmass_yr(i,m,j)*fcancmxrow(i,m,j)
                    rootmassns_yr_t(i,m) = rootmassns_yr_t(i,m) + rootmassns_yr(i,m,j)*fcancmxrow(i,m,j)
                    rootmasss_yr_t(i,m)  = rootmasss_yr_t(i,m)  + rootmasss_yr(i,m,j)*fcancmxrow(i,m,j)
                    litrmass_yr_t(i,m)   = litrmass_yr_t(i,m)   + litrmass_yr(i,m,j)*fcancmxrow(i,m,j)
                    soilcmas_yr_t(i,m)   = soilcmas_yr_t(i,m)   + soilcmas_yr(i,m,j)*fcancmxrow(i,m,j)
                    if (Ncycle_on) then
                      nh4_mass_yr_t(i,m)   = nh4_mass_yr_t(i,m)   + nh4_mass_yr(i,m,j)*fcancmxrow(i,m,j)
                      no3_mass_yr_t(i,m)   = no3_mass_yr_t(i,m)   + no3_mass_yr(i,m,j)*fcancmxrow(i,m,j)
                      ngleafmas_yr_t(i,m)  = ngleafmas_yr_t(i,m)  + ngleafmas_yr(i,m,j)*fcancmxrow(i,m,j)
                      ngleafmasns_yr_t(i,m)= ngleafmasns_yr_t(i,m)+ ngleafmasns_yr(i,m,j)*fcancmxrow(i,m,j)
                      ngleafmass_yr_t(i,m) = ngleafmass_yr_t(i,m) + ngleafmass_yr(i,m,j)*fcancmxrow(i,m,j)
                      nbleafmas_yr_t(i,m)  = nbleafmas_yr_t(i,m)  + nbleafmas_yr(i,m,j)*fcancmxrow(i,m,j)
                      nstemmass_yr_t(i,m)  = nstemmass_yr_t(i,m)  + nstemmass_yr(i,m,j)*fcancmxrow(i,m,j)
                      nstemmassns_yr_t(i,m)= nstemmassns_yr_t(i,m)+ nstemmassns_yr(i,m,j)*fcancmxrow(i,m,j)
                      nstemmasss_yr_t(i,m) = nstemmasss_yr_t(i,m) + nstemmasss_yr(i,m,j)*fcancmxrow(i,m,j)
                      nrootmass_yr_t(i,m)  = nrootmass_yr_t(i,m)  + nrootmass_yr(i,m,j)*fcancmxrow(i,m,j)
                      nrootmassns_yr_t(i,m)= nrootmassns_yr_t(i,m)+ nrootmassns_yr(i,m,j)*fcancmxrow(i,m,j)
                      nrootmasss_yr_t(i,m) = nrootmasss_yr_t(i,m) + nrootmasss_yr(i,m,j)*fcancmxrow(i,m,j)
                      nlitrmass_yr_t(i,m)  = nlitrmass_yr_t(i,m)  + nlitrmass_yr(i,m,j)*fcancmxrow(i,m,j)
                      soilnmas_yr_t(i,m)   = soilnmas_yr_t(i,m)   + soilnmas_yr(i,m,j)*fcancmxrow(i,m,j)
                      if (c2n_l_yr(i,m,j)    .lt. 1000.) c2n_l_yr_t(i,m)    = c2n_l_yr_t(i,m)    + c2n_l_yr(i,m,j) *fcancmxrow(i,m,j)
                      if (c2n_s_yr(i,m,j)    .lt. 1000.) c2n_s_yr_t(i,m)    = c2n_s_yr_t(i,m)    + c2n_s_yr(i,m,j) *fcancmxrow(i,m,j)
                      if (c2n_r_yr(i,m,j)    .lt. 1000.) c2n_r_yr_t(i,m)    = c2n_r_yr_t(i,m)    + c2n_r_yr(i,m,j) *fcancmxrow(i,m,j)
                      if (c2n_wp_yr(i,m,j)   .lt. 1000.) c2n_wp_yr_t(i,m)   = c2n_wp_yr_t(i,m)   + c2n_wp_yr(i,m,j)*fcancmxrow(i,m,j)
                      if (c2n_litr_yr(i,m,j) .lt. 1000.) c2n_litr_yr_t(i,m) = c2n_litr_yr_t(i,m) + c2n_litr_yr(i,m,j)*fcancmxrow(i,m,j)
                      if (c2n_humus_yr(i,m,j).lt. 1000.) c2n_humus_yr_t(i,m)= c2n_humus_yr_t(i,m)+ c2n_humus_yr(i,m,j)*fcancmxrow(i,m,j)
                      appl_fert_yr_t(i,m)   = appl_fert_yr_t(i,m)  + appl_fert_yr(i,m,j)   *fcancmxrow(i,m,j)
                      ndep_nh4_yr_t(i,m)    = ndep_nh4_yr_t(i,m)   + ndep_nh4_yr(i,m,j)    *fcancmxrow(i,m,j)
                      ndep_no3_yr_t(i,m)    = ndep_no3_yr_t(i,m)   + ndep_no3_yr(i,m,j)    *fcancmxrow(i,m,j)
                      bnf_yr_t(i,m)         = bnf_yr_t(i,m)        + bnf_yr(i,m,j)         *fcancmxrow(i,m,j)
                      nitrif_yr_t(i,m)      = nitrif_yr_t(i,m)     + nitrif_yr(i,m,j)      *fcancmxrow(i,m,j)
                      no_nit_yr_t(i,m)      = no_nit_yr_t(i,m)     + no_nit_yr(i,m,j)      *fcancmxrow(i,m,j)
                      no_denit_yr_t(i,m)    = no_denit_yr_t(i,m)   + no_denit_yr(i,m,j)    *fcancmxrow(i,m,j)
                      no_nitdenit_yr_t(i,m) = no_nitdenit_yr_t(i,m)+ no_nitdenit_yr(i,m,j) *fcancmxrow(i,m,j)
                      n2o_nit_yr_t(i,m)     = n2o_nit_yr_t(i,m)    + n2o_nit_yr(i,m,j)     *fcancmxrow(i,m,j)
                      n2o_denit_yr_t(i,m)   = n2o_denit_yr_t(i,m)  + n2o_denit_yr(i,m,j)   *fcancmxrow(i,m,j)
                      n2o_nitdenit_yr_t(i,m)= n2o_nitdenit_yr_t(i,m)+n2o_nitdenit_yr(i,m,j)*fcancmxrow(i,m,j)
                      n2_denit_yr_t(i,m)    = n2_denit_yr_t(i,m)   + n2_denit_yr(i,m,j)    *fcancmxrow(i,m,j)
                      nvol_yr_t(i,m)        = nvol_yr_t(i,m)       + nvol_yr(i,m,j)        *fcancmxrow(i,m,j)
                      nleach_yr_t(i,m)      = nleach_yr_t(i,m)     + nleach_yr(i,m,j)      *fcancmxrow(i,m,j)
                      ndemand_wp_yr_t(i,m)  = ndemand_wp_yr_t(i,m) + ndemand_wp_yr(i,m,j)  *fcancmxrow(i,m,j)
                      ndemand_wp_npp_yr_t(i,m)= ndemand_wp_npp_yr_t(i,m)+ ndemand_wp_npp_yr(i,m,j)*fcancmxrow(i,m,j)
                      nuptake_p_nh4_yr_t(i,m) = nuptake_p_nh4_yr_t(i,m) + nuptake_p_nh4_yr(i,m,j) *fcancmxrow(i,m,j)
                      nuptake_p_no3_yr_t(i,m) = nuptake_p_no3_yr_t(i,m) + nuptake_p_no3_yr(i,m,j) *fcancmxrow(i,m,j)
                      nuptake_a_actl_nh4_yr_t(i,m)= nuptake_a_actl_nh4_yr_t(i,m) + nuptake_a_actl_nh4_yr(i,m,j)*fcancmxrow(i,m,j)
                      nuptake_a_actl_no3_yr_t(i,m)= nuptake_a_actl_no3_yr_t(i,m) + nuptake_a_actl_no3_yr(i,m,j)*fcancmxrow(i,m,j)
                      nalloc_l_yr_t(i,m)    = nalloc_l_yr_t(i,m)+ nalloc_l_yr(i,m,j)     *fcancmxrow(i,m,j)
                      nalloc_s_yr_t(i,m)    = nalloc_s_yr_t(i,m)+ nalloc_s_yr(i,m,j)     *fcancmxrow(i,m,j)
                      nalloc_r_yr_t(i,m)    = nalloc_r_yr_t(i,m)+ nalloc_r_yr(i,m,j)     *fcancmxrow(i,m,j)
                      nresorped_s_yr_t(i,m) = nresorped_s_yr_t(i,m)+ nresorped_s_yr(i,m,j)*fcancmxrow(i,m,j)
                      nresorped_r_yr_t(i,m) = nresorped_r_yr_t(i,m)+ nresorped_r_yr(i,m,j)*fcancmxrow(i,m,j)
                      nre_alloc_s2l_yr_t(i,m)= nre_alloc_s2l_yr_t(i,m)+ nre_alloc_s2l_yr(i,m,j)*fcancmxrow(i,m,j)
                      nre_alloc_r2l_yr_t(i,m)= nre_alloc_r2l_yr_t(i,m)+ nre_alloc_r2l_yr(i,m,j)*fcancmxrow(i,m,j)
                      nleafns2s_yr_t(i,m)   = nleafns2s_yr_t(i,m)+ nleafns2s_yr(i,m,j)   *fcancmxrow(i,m,j)
                      nstemns2s_yr_t(i,m)   = nstemns2s_yr_t(i,m)+ nstemns2s_yr(i,m,j)   *fcancmxrow(i,m,j)
                      nrootns2s_yr_t(i,m)   = nrootns2s_yr_t(i,m)+ nrootns2s_yr(i,m,j)   *fcancmxrow(i,m,j)
                      nlitr_l_yr_t(i,m)     = nlitr_l_yr_t(i,m) + nlitr_l_yr(i,m,j)      *fcancmxrow(i,m,j)
                      nlitr_s_yr_t(i,m)     = nlitr_s_yr_t(i,m) + nlitr_s_yr(i,m,j)      *fcancmxrow(i,m,j)
                      nlitr_r_yr_t(i,m)     = nlitr_r_yr_t(i,m) + nlitr_r_yr(i,m,j)      *fcancmxrow(i,m,j)
                      gl2bl_grass_nflux_yr_t(i,m)= gl2bl_grass_nflux_yr_t(i,m) &
                                                                + gl2bl_grass_nflux_yr(i,m,j)*fcancmxrow(i,m,j)
                      nhumtrs_yr_t(i,m)       = nhumtrs_yr_t(i,m)       + nhumtrs_yr(i,m,j)       *fcancmxrow(i,m,j)
                      nmineral_litr_yr_t(i,m) = nmineral_litr_yr_t(i,m) + nmineral_litr_yr(i,m,j) *fcancmxrow(i,m,j)
                      nmineral_humus_yr_t(i,m)= nmineral_humus_yr_t(i,m)+ nmineral_humus_yr(i,m,j)*fcancmxrow(i,m,j)
                      nimmobil_nh4_yr_t(i,m)  = nimmobil_nh4_yr_t(i,m)  + nimmobil_nh4_yr(i,m,j)  *fcancmxrow(i,m,j)
                      nimmobil_no3_yr_t(i,m)  = nimmobil_no3_yr_t(i,m)  + nimmobil_no3_yr(i,m,j)  *fcancmxrow(i,m,j)
                      nvgbiomas_yr_t(i,m)     = nvgbiomas_yr_t(i,m)     + nvgbiomas_yr(i,m,j)     *fcancmxrow(i,m,j)
                      fNnetland_yr_t(i,m)     = fNnetland_yr_t(i,m)     + fNnetland_yr(i,m,j)     *fcancmxrow(i,m,j)
                    endif !for Ncycle_on
                    vgbiomas_yr_t(i,m)  = vgbiomas_yr_t(i,m)  + vgbiomas_yr(i,m,j)*fcancmxrow(i,m,j)
                    vgbiomasns_yr_t(i,m)= vgbiomasns_yr_t(i,m)+ vgbiomasns_yr(i,m,j)*fcancmxrow(i,m,j)
                    vgbiomass_yr_t(i,m) = vgbiomass_yr_t(i,m) + vgbiomass_yr(i,m,j)*fcancmxrow(i,m,j)
                    totcmass_yr_t(i,m)  = totcmass_yr_t(i,m)  + totcmass_yr(i,m,j)*fcancmxrow(i,m,j)
                    npp_yr_t(i,m)       = npp_yr_t(i,m)+ npp_yr(i,m,j)*fcancmxrow(i,m,j)
                    gpp_yr_t(i,m)       = gpp_yr_t(i,m)+ gpp_yr(i,m,j)*fcancmxrow(i,m,j)
                    vcmax0_yr_t(i,m)    = vcmax0_yr_t(i,m)+ vcmax0_yr(i,m,j)*fcancmxrow(i,m,j)
                    leafns2s_yr_t(i,m)  = leafns2s_yr_t(i,m)  + leafns2s_yr(i,m,j)*fcancmxrow(i,m,j)
                    stemns2s_yr_t(i,m)  = stemns2s_yr_t(i,m)  + stemns2s_yr(i,m,j)*fcancmxrow(i,m,j)
                    rootns2s_yr_t(i,m)  = rootns2s_yr_t(i,m)  + rootns2s_yr(i,m,j)*fcancmxrow(i,m,j)
                    re_alloc_s2l_yr_t(i,m) = re_alloc_s2l_yr_t(i,m) + re_alloc_s2l_yr(i,m,j)*fcancmxrow(i,m,j)
                    re_alloc_r2l_yr_t(i,m) = re_alloc_r2l_yr_t(i,m) + re_alloc_r2l_yr(i,m,j)*fcancmxrow(i,m,j)
                    re_alloc_sr2l_yr_t(i,m)= re_alloc_sr2l_yr_t(i,m)+ re_alloc_sr2l_yr(i,m,j)*fcancmxrow(i,m,j)
                    nep_yr_t(i,m)       = nep_yr_t(i,m)       + nep_yr(i,m,j)*fcancmxrow(i,m,j)
                    nbp_yr_t(i,m)       = nbp_yr_t(i,m)       + nbp_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_co2_yr_t(i,m)  = emit_co2_yr_t(i,m)  + emit_co2_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_co_yr_t(i,m)   = emit_co_yr_t(i,m)   + emit_co_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_ch4_yr_t(i,m)  = emit_ch4_yr_t(i,m)  + emit_ch4_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_nmhc_yr_t(i,m) = emit_nmhc_yr_t(i,m) + emit_nmhc_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_h2_yr_t(i,m)   = emit_h2_yr_t(i,m)   + emit_h2_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_nox_yr_t(i,m)  = emit_nox_yr_t(i,m)  + emit_nox_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_n2o_yr_t(i,m)  = emit_n2o_yr_t(i,m)  + emit_n2o_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_pm25_yr_t(i,m) = emit_pm25_yr_t(i,m) + emit_pm25_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_tpm_yr_t(i,m)  = emit_tpm_yr_t(i,m)  + emit_tpm_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_tc_yr_t(i,m)   = emit_tc_yr_t(i,m)   + emit_tc_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_oc_yr_t(i,m)   = emit_oc_yr_t(i,m)   + emit_oc_yr(i,m,j)*fcancmxrow(i,m,j)
                    emit_bc_yr_t(i,m)   = emit_bc_yr_t(i,m)   + emit_bc_yr(i,m,j)*fcancmxrow(i,m,j)
                    bterm_yr_t(i,m)     = bterm_yr_t(i,m)     + bterm_yr(i,m,j)*fcancmxrow(i,m,j)
                    mterm_yr_t(i,m)     = mterm_yr_t(i,m)     + mterm_yr(i,m,j)*fcancmxrow(i,m,j)
                    smfuncveg_yr_t(i,m) = smfuncveg_yr_t(i,m) + smfuncveg_yr(i,m,j)*fcancmxrow(i,m,j)
                    hetrores_yr_t(i,m)  = hetrores_yr_t(i,m)  + hetrores_yr(i,m,j)*fcancmxrow(i,m,j)
                    autores_yr_t(i,m)   = autores_yr_t(i,m)   + autores_yr(i,m,j)*fcancmxrow(i,m,j)
                    litres_yr_t(i,m)    = litres_yr_t(i,m)    + litres_yr(i,m,j)*fcancmxrow(i,m,j)
                    soilcres_yr_t(i,m)  = soilcres_yr_t(i,m)  + soilcres_yr(i,m,j)*fcancmxrow(i,m,j)
                    litrfall_yr_t(i,m)  = litrfall_yr_t(i,m)  + litrfall_yr(i,m,j)*fcancmxrow(i,m,j)
                    burnfrac_yr_t(i,m)  = burnfrac_yr_t(i,m)  + burnfrac_yr(i,m,j)*fcancmxrow(i,m,j)
                    veghght_yr_t(i,m)   = veghght_yr_t(i,m)   + veghght_yr(i,m,j)*fcancmxrow(i,m,j)
                    barefrac            = barefrac - fcancmxrow(i,m,j)

                end do !j

                litrmass_yr_t(i,m)  = litrmass_yr_t(i,m) + litrmass_yr(i,m,iccp1) *barefrac
                soilcmas_yr_t(i,m)  = soilcmas_yr_t(i,m) + soilcmas_yr(i,m,iccp1) *barefrac
                hetrores_yr_t(i,m)  = hetrores_yr_t(i,m) + hetrores_yr(i,m,iccp1) *barefrac
                litres_yr_t(i,m)    = litres_yr_t(i,m)   + litres_yr(i,m,iccp1)   *barefrac
                soilcres_yr_t(i,m)  = soilcres_yr_t(i,m) + soilcres_yr(i,m,iccp1) *barefrac
                nep_yr_t(i,m)       = nep_yr_t(i,m)      + nep_yr(i,m,iccp1)      *barefrac
                nbp_yr_t(i,m)       = nbp_yr_t(i,m)      + nbp_yr(i,m,iccp1)      *barefrac
                totcmass_yr_t(i,m)  = totcmass_yr_t(i,m) + (litrmass_yr(i,m,iccp1) + soilcmas_yr(i,m,iccp1))*barefrac
                if (Ncycle_on) then
                  nh4_mass_yr_t(i,m)  = nh4_mass_yr_t(i,m) + nh4_mass_yr(i,m,iccp1) *barefrac
                  no3_mass_yr_t(i,m)  = no3_mass_yr_t(i,m) + no3_mass_yr(i,m,iccp1) *barefrac
                  nlitrmass_yr_t(i,m) = nlitrmass_yr_t(i,m)+ nlitrmass_yr(i,m,iccp1)*barefrac
                  soilnmas_yr_t(i,m)  = soilnmas_yr_t(i,m) + soilnmas_yr(i,m,iccp1) *barefrac
                  if (c2n_humus_yr(i,m,iccp1).lt. 1000.) c2n_humus_yr_t(i,m)= c2n_humus_yr_t(i,m)+ c2n_humus_yr(i,m,iccp1)*barefrac
                  if (c2n_litr_yr(i,m,iccp1) .lt. 1000.) c2n_litr_yr_t(i,m) = c2n_litr_yr_t(i,m) + c2n_litr_yr(i,m,iccp1) *barefrac
                  appl_fert_yr_t(i,m)   = appl_fert_yr_t(i,m)   + appl_fert_yr(i,m,iccp1)   *barefrac
                  ndep_nh4_yr_t(i,m)    = ndep_nh4_yr_t(i,m)    + ndep_nh4_yr(i,m,iccp1)    *barefrac
                  ndep_no3_yr_t(i,m)    = ndep_no3_yr_t(i,m)    + ndep_no3_yr(i,m,iccp1)    *barefrac
                  bnf_yr_t(i,m)         = bnf_yr_t(i,m)         + bnf_yr(i,m,iccp1)         *barefrac
                  nitrif_yr_t(i,m)      = nitrif_yr_t(i,m)      + nitrif_yr(i,m,iccp1)      *barefrac
                  no_nit_yr_t(i,m)      = no_nit_yr_t(i,m)      + no_nit_yr(i,m,iccp1)      *barefrac
                  no_denit_yr_t(i,m)    = no_denit_yr_t(i,m)    + no_denit_yr(i,m,iccp1)    *barefrac
                  no_nitdenit_yr_t(i,m) = no_nitdenit_yr_t(i,m) + no_nitdenit_yr(i,m,iccp1) *barefrac
                  n2o_nit_yr_t(i,m)     = n2o_nit_yr_t(i,m)     + n2o_nit_yr(i,m,iccp1)     *barefrac
                  n2o_denit_yr_t(i,m)   = n2o_denit_yr_t(i,m)   + n2o_denit_yr(i,m,iccp1)   *barefrac
                  n2o_nitdenit_yr_t(i,m)= n2o_nitdenit_yr_t(i,m)+ n2o_nitdenit_yr(i,m,iccp1)*barefrac
                  n2_denit_yr_t(i,m)    = n2_denit_yr_t(i,m)    + n2_denit_yr(i,m,iccp1)    *barefrac
                  nvol_yr_t(i,m)        = nvol_yr_t(i,m)        + nvol_yr(i,m,iccp1)        *barefrac
                  nleach_yr_t(i,m)      = nleach_yr_t(i,m)      + nleach_yr(i,m,iccp1)      *barefrac
                  nhumtrs_yr_t(i,m)     = nhumtrs_yr_t(i,m)     + nhumtrs_yr(i,m,iccp1)     *barefrac
                  nmineral_litr_yr_t(i,m) = nmineral_litr_yr_t(i,m) + nmineral_litr_yr(i,m,iccp1) *barefrac
                  nmineral_humus_yr_t(i,m)= nmineral_humus_yr_t(i,m)+ nmineral_humus_yr(i,m,iccp1)*barefrac
                  nimmobil_nh4_yr_t(i,m)= nimmobil_nh4_yr_t(i,m)+ nimmobil_nh4_yr(i,m,iccp1)*barefrac
                  nimmobil_no3_yr_t(i,m)= nimmobil_no3_yr_t(i,m)+ nimmobil_no3_yr(i,m,iccp1)*barefrac
                  fNnetland_yr_t(i,m)   = fNnetland_yr_t(i,m)   + fNnetland_yr(i,m,iccp1)   *barefrac
                endif !for Ncycle_on

                !> Add values to the per gridcell vars
                laimaxg_yr_g(i)    = laimaxg_yr_g(i)     + laimaxg_yr_t(i,m)*FAREROT(i,m)
                gleafmas_yr_g(i)   = gleafmas_yr_g(i)    + gleafmas_yr_t(i,m)*FAREROT(i,m)
                gleafmasns_yr_g(i) = gleafmasns_yr_g(i)  + gleafmasns_yr_t(i,m)*FAREROT(i,m)
                gleafmass_yr_g(i)  = gleafmass_yr_g(i)   + gleafmass_yr_t(i,m)*FAREROT(i,m)
                bleafmas_yr_g(i)   = bleafmas_yr_g(i)    + bleafmas_yr_t(i,m)*FAREROT(i,m)
                stemmass_yr_g(i)   = stemmass_yr_g(i)    + stemmass_yr_t(i,m)*FAREROT(i,m)
                stemmassns_yr_g(i) = stemmassns_yr_g(i)  + stemmassns_yr_t(i,m)*FAREROT(i,m)
                stemmasss_yr_g(i)  = stemmasss_yr_g(i)   + stemmasss_yr_t(i,m)*FAREROT(i,m)
                rootmass_yr_g(i)   = rootmass_yr_g(i)    + rootmass_yr_t(i,m)*FAREROT(i,m)
                rootmassns_yr_g(i) = rootmassns_yr_g(i)  + rootmassns_yr_t(i,m)*FAREROT(i,m)
                rootmasss_yr_g(i)  = rootmasss_yr_g(i)   + rootmasss_yr_t(i,m)*FAREROT(i,m)
                litrmass_yr_g(i)   = litrmass_yr_g(i)    + litrmass_yr_t(i,m)*FAREROT(i,m)
                soilcmas_yr_g(i)   = soilcmas_yr_g(i)    + soilcmas_yr_t(i,m)*FAREROT(i,m)
                soilnmas_yr_g(i)   = soilnmas_yr_g(i)    + soilnmas_yr_t(i,m)*FAREROT(i,m)
                vgbiomas_yr_g(i)  = vgbiomas_yr_g(i)     + vgbiomas_yr_t(i,m)*FAREROT(i,m)
                vgbiomasns_yr_g(i)= vgbiomasns_yr_g(i)   + vgbiomasns_yr_t(i,m)*FAREROT(i,m)
                vgbiomass_yr_g(i) = vgbiomass_yr_g(i)    + vgbiomass_yr_t(i,m)*FAREROT(i,m)
                totcmass_yr_g(i)  = totcmass_yr_g(i)     + totcmass_yr_t(i,m)*FAREROT(i,m)
                npp_yr_g(i)       = npp_yr_g(i)          + npp_yr_t(i,m)*FAREROT(i,m)
                gpp_yr_g(i)       = gpp_yr_g(i)          + gpp_yr_t(i,m)*FAREROT(i,m)
                vcmax0_yr_g(i)    = vcmax0_yr_g(i)       + vcmax0_yr_t(i,m)*FAREROT(i,m)
                leafns2s_yr_g(i)  = leafns2s_yr_g(i)     + leafns2s_yr_t(i,m)*FAREROT(i,m)
                stemns2s_yr_g(i)  = stemns2s_yr_g(i)     + stemns2s_yr_t(i,m)*FAREROT(i,m)
                rootns2s_yr_g(i)  = rootns2s_yr_g(i)     + rootns2s_yr_t(i,m)*FAREROT(i,m)
                re_alloc_s2l_yr_g(i) = re_alloc_s2l_yr_g(i) + re_alloc_s2l_yr_t(i,m)*FAREROT(i,m)
                re_alloc_r2l_yr_g(i) = re_alloc_r2l_yr_g(i) + re_alloc_r2l_yr_t(i,m)*FAREROT(i,m)
                re_alloc_sr2l_yr_g(i)= re_alloc_sr2l_yr_g(i)+ re_alloc_sr2l_yr_t(i,m)*FAREROT(i,m)
                nep_yr_g(i)       = nep_yr_g(i)        + nep_yr_t(i,m)*FAREROT(i,m)
                nbp_yr_g(i)       = nbp_yr_g(i)        + nbp_yr_t(i,m)*FAREROT(i,m)
                emit_co2_yr_g(i)  = emit_co2_yr_g(i)   + emit_co2_yr_t(i,m)*FAREROT(i,m)
                emit_co_yr_g(i)   = emit_co_yr_g(i)    + emit_co_yr_t(i,m)*FAREROT(i,m)
                emit_ch4_yr_g(i)  = emit_ch4_yr_g(i)   + emit_ch4_yr_t(i,m)*FAREROT(i,m)
                emit_nmhc_yr_g(i) = emit_nmhc_yr_g(i)  + emit_nmhc_yr_t(i,m)*FAREROT(i,m)
                emit_h2_yr_g(i)   = emit_h2_yr_g(i)    + emit_h2_yr_t(i,m)*FAREROT(i,m)
                emit_nox_yr_g(i)  = emit_nox_yr_g(i)   + emit_nox_yr_t(i,m)*FAREROT(i,m)
                emit_n2o_yr_g(i)  = emit_n2o_yr_g(i)   + emit_n2o_yr_t(i,m)*FAREROT(i,m)
                emit_pm25_yr_g(i) = emit_pm25_yr_g(i)  + emit_pm25_yr_t(i,m)*FAREROT(i,m)
                emit_tpm_yr_g(i)  = emit_tpm_yr_g(i)   + emit_tpm_yr_t(i,m)*FAREROT(i,m)
                emit_tc_yr_g(i)   = emit_tc_yr_g(i)    + emit_tc_yr_t(i,m)*FAREROT(i,m)
                emit_oc_yr_g(i)   = emit_oc_yr_g(i)    + emit_oc_yr_t(i,m)*FAREROT(i,m)
                emit_bc_yr_g(i)   = emit_bc_yr_g(i)    + emit_bc_yr_t(i,m)*FAREROT(i,m)
                hetrores_yr_g(i)  = hetrores_yr_g(i)   + hetrores_yr_t(i,m)*FAREROT(i,m)
                autores_yr_g(i)   = autores_yr_g(i)    + autores_yr_t(i,m)*FAREROT(i,m)
                litres_yr_g(i)    = litres_yr_g(i)     + litres_yr_t(i,m)*FAREROT(i,m)
                soilcres_yr_g(i)  = soilcres_yr_g(i)   + soilcres_yr_t(i,m)*FAREROT(i,m)
                litrfall_yr_g(i)  = litrfall_yr_g(i)   + litrfall_yr_t(i,m)*FAREROT(i,m)
                burnfrac_yr_g(i)  = burnfrac_yr_g(i)   + burnfrac_yr_t(i,m)*FAREROT(i,m)
                smfuncveg_yr_g(i) = smfuncveg_yr_g(i)  + smfuncveg_yr_t(i,m)*FAREROT(i,m)
                bterm_yr_g(i)     = bterm_yr_g(i)      + bterm_yr_t(i,m)*FAREROT(i,m)
                lterm_yr_g(i)     = lterm_yr_g(i)      + lterm_yr_t(i,m)*FAREROT(i,m)
                mterm_yr_g(i)     = mterm_yr_g(i)      + mterm_yr_t(i,m)*FAREROT(i,m)
                luc_emc_yr_g(i)   = luc_emc_yr_g(i)    + luc_emc_yr_t(i,m)*FAREROT(i,m)
                lucsocin_yr_g(i)  = lucsocin_yr_g(i)   + lucsocin_yr_t(i,m)*FAREROT(i,m)
                lucltrin_yr_g(i)  = lucltrin_yr_g(i)   + lucltrin_yr_t(i,m)*FAREROT(i,m)
                ch4WetSpec_yr_g(i)= ch4WetSpec_yr_g(i) + ch4WetSpec_yr_t(i,m)*FAREROT(i,m)
                wetfdyn_yr_g(i)   = wetfdyn_yr_g(i)    + wetfdyn_yr_t(i,m)*FAREROT(i,m)
                ch4WetDyn_yr_g(i) = ch4WetDyn_yr_g(i)  + ch4WetDyn_yr_t(i,m)*FAREROT(i,m)
                ch4soills_yr_g(i) = ch4soills_yr_g(i)  + ch4soills_yr_t(i,m)*FAREROT(i,m)
                veghght_yr_g(i)   = veghght_yr_g(i)    + veghght_yr_t(i,m)*FAREROT(i,m)
                if (Ncycle_on) then
                  nh4_mass_yr_g(i)    = nh4_mass_yr_g(i)    + nh4_mass_yr_t(i,m)*FAREROT(i,m)
                  no3_mass_yr_g(i)    = no3_mass_yr_g(i)    + no3_mass_yr_t(i,m)*FAREROT(i,m)
                  ngleafmas_yr_g(i)   = ngleafmas_yr_g(i)   + ngleafmas_yr_t(i,m)*FAREROT(i,m)
                  ngleafmasns_yr_g(i) = ngleafmasns_yr_g(i) + ngleafmasns_yr_t(i,m)*FAREROT(i,m)
                  ngleafmass_yr_g(i)  = ngleafmass_yr_g(i)  + ngleafmass_yr_t(i,m)*FAREROT(i,m)
                  nbleafmas_yr_g(i)   = nbleafmas_yr_g(i)   + nbleafmas_yr_t(i,m)*FAREROT(i,m)
                  nstemmass_yr_g(i)   = nstemmass_yr_g(i)   + nstemmass_yr_t(i,m)*FAREROT(i,m)
                  nstemmassns_yr_g(i) = nstemmassns_yr_g(i) + nstemmassns_yr_t(i,m)*FAREROT(i,m)
                  nstemmasss_yr_g(i)  = nstemmasss_yr_g(i)  + nstemmasss_yr_t(i,m)*FAREROT(i,m)
                  nrootmass_yr_g(i)   = nrootmass_yr_g(i)   + nrootmass_yr_t(i,m)*FAREROT(i,m)
                  nrootmassns_yr_g(i) = nrootmassns_yr_g(i) + nrootmassns_yr_t(i,m)*FAREROT(i,m)
                  nrootmasss_yr_g(i)  = nrootmasss_yr_g(i)  + nrootmasss_yr_t(i,m)*FAREROT(i,m)
                  nvgbiomas_yr_g(i)   = nvgbiomas_yr_g(i)   + nvgbiomas_yr_t(i,m)*FAREROT(i,m)
                  c2n_l_yr_g(i)       = c2n_l_yr_g(i)       + c2n_l_yr_t(i,m)*FAREROT(i,m)
                  c2n_s_yr_g(i)       = c2n_s_yr_g(i)       + c2n_s_yr_t(i,m)*FAREROT(i,m)
                  c2n_r_yr_g(i)       = c2n_r_yr_g(i)       + c2n_r_yr_t(i,m)*FAREROT(i,m)
                  c2n_wp_yr_g(i)      = c2n_wp_yr_g(i)      + c2n_wp_yr_t(i,m)*FAREROT(i,m)
                  c2n_litr_yr_g(i)    = c2n_litr_yr_g(i)    + c2n_litr_yr_t(i,m)*FAREROT(i,m)
                  c2n_humus_yr_g(i)   = c2n_humus_yr_g(i)   + c2n_humus_yr_t(i,m)*FAREROT(i,m)
                  nlitrmass_yr_g(i)   = nlitrmass_yr_g(i)   + nlitrmass_yr_t(i,m)*FAREROT(i,m)
                  bnf_yr_g(i)         = bnf_yr_g(i)         + bnf_yr_t(i,m)*FAREROT(i,m)
                  bnf_anthrop_yr_g(i) = bnf_anthrop_yr_g(i) + bnf_anthrop_yr_t(i,m)*FAREROT(i,m)
                  bnf_natural_yr_g(i) = bnf_natural_yr_g(i) + bnf_natural_yr_t(i,m)*FAREROT(i,m)
                  nitrif_yr_g(i)      = nitrif_yr_g(i)      + nitrif_yr_t(i,m)*FAREROT(i,m)
                  no_nit_yr_g(i)      = no_nit_yr_g(i)      + no_nit_yr_t(i,m)*FAREROT(i,m)
                  no_denit_yr_g(i)    = no_denit_yr_g(i)    + no_denit_yr_t(i,m)*FAREROT(i,m)
                  no_nitdenit_yr_g(i) = no_nitdenit_yr_g(i) + no_nitdenit_yr_t(i,m)*FAREROT(i,m)
                  n2o_nit_yr_g(i)     = n2o_nit_yr_g(i)     + n2o_nit_yr_t(i,m)*FAREROT(i,m)
                  n2o_denit_yr_g(i)   = n2o_denit_yr_g(i)   + n2o_denit_yr_t(i,m)*FAREROT(i,m)
                  n2o_nitdenit_yr_g(i)= n2o_nitdenit_yr_g(i)+ n2o_nitdenit_yr_t(i,m)*FAREROT(i,m)
                  n2_denit_yr_g(i)    = n2_denit_yr_g(i)    + n2_denit_yr_t(i,m)*FAREROT(i,m)
                  nvol_yr_g(i)        = nvol_yr_g(i)        + nvol_yr_t(i,m)*FAREROT(i,m)
                  nleach_yr_g(i)      = nleach_yr_g(i)      + nleach_yr_t(i,m)*FAREROT(i,m)
                  appl_fert_yr_g(i)   = appl_fert_yr_g(i)   + appl_fert_yr_t(i,m)*FAREROT(i,m)
                  ndep_nh4_yr_g(i)    = ndep_nh4_yr_g(i)    + ndep_nh4_yr_t(i,m) *FAREROT(i,m)
                  ndep_no3_yr_g(i)    = ndep_no3_yr_g(i)    + ndep_no3_yr_t(i,m) *FAREROT(i,m)
                  ndemand_wp_yr_g(i)  = ndemand_wp_yr_g(i)  + ndemand_wp_yr_t(i,m)*FAREROT(i,m)
                  ndemand_wp_npp_yr_g(i)= ndemand_wp_npp_yr_g(i)+ ndemand_wp_npp_yr_t(i,m)*FAREROT(i,m)
                  nuptake_p_nh4_yr_g(i) = nuptake_p_nh4_yr_g(i) + nuptake_p_nh4_yr_t(i,m) *FAREROT(i,m)
                  nuptake_p_no3_yr_g(i) = nuptake_p_no3_yr_g(i) + nuptake_p_no3_yr_t(i,m) *FAREROT(i,m)
                  nuptake_a_actl_nh4_yr_g(i)= nuptake_a_actl_nh4_yr_g(i)+ nuptake_a_actl_nh4_yr_t(i,m)*FAREROT(i,m)
                  nuptake_a_actl_no3_yr_g(i)= nuptake_a_actl_no3_yr_g(i)+ nuptake_a_actl_no3_yr_t(i,m)*FAREROT(i,m)
                  nalloc_l_yr_g(i)    = nalloc_l_yr_g(i)     + nalloc_l_yr_t(i,m)     *FAREROT(i,m)
                  nalloc_s_yr_g(i)    = nalloc_s_yr_g(i)     + nalloc_s_yr_t(i,m)     *FAREROT(i,m)
                  nalloc_r_yr_g(i)    = nalloc_r_yr_g(i)     + nalloc_r_yr_t(i,m)     *FAREROT(i,m)
                  nresorped_s_yr_g(i) = nresorped_s_yr_g(i)  + nresorped_s_yr_t(i,m)  *FAREROT(i,m)
                  nresorped_r_yr_g(i) = nresorped_r_yr_g(i)  + nresorped_r_yr_t(i,m)  *FAREROT(i,m)
                  nre_alloc_s2l_yr_g(i)= nre_alloc_s2l_yr_g(i)+ nre_alloc_s2l_yr_t(i,m)*FAREROT(i,m)
                  nre_alloc_r2l_yr_g(i)= nre_alloc_r2l_yr_g(i)+ nre_alloc_r2l_yr_t(i,m)*FAREROT(i,m)
                  nleafns2s_yr_g(i)   = nleafns2s_yr_g(i)    + nleafns2s_yr_t(i,m)    *FAREROT(i,m)
                  nstemns2s_yr_g(i)   = nstemns2s_yr_g(i)    + nstemns2s_yr_t(i,m)    *FAREROT(i,m)
                  nrootns2s_yr_g(i)   = nrootns2s_yr_g(i)    + nrootns2s_yr_t(i,m)    *FAREROT(i,m)
                  nlitr_l_yr_g(i)     = nlitr_l_yr_g(i)      + nlitr_l_yr_t(i,m)      *FAREROT(i,m)
                  nlitr_s_yr_g(i)     = nlitr_s_yr_g(i)      + nlitr_s_yr_t(i,m)      *FAREROT(i,m)
                  nlitr_r_yr_g(i)     = nlitr_r_yr_g(i)      + nlitr_r_yr_t(i,m)      *FAREROT(i,m)
                  gl2bl_grass_nflux_yr_g(i)= gl2bl_grass_nflux_yr_g(i) &
                                                             + gl2bl_grass_nflux_yr_t(i,m)*FAREROT(i,m)
                  nhumtrs_yr_g(i)       = nhumtrs_yr_g(i)       + nhumtrs_yr_t(i,m)       *FAREROT(i,m)
                  nmineral_litr_yr_g(i) = nmineral_litr_yr_g(i) + nmineral_litr_yr_t(i,m) *FAREROT(i,m)
                  nmineral_humus_yr_g(i)= nmineral_humus_yr_g(i)+ nmineral_humus_yr_t(i,m)*FAREROT(i,m)
                  nimmobil_nh4_yr_g(i)  = nimmobil_nh4_yr_g(i)  + nimmobil_nh4_yr_t(i,m)  *FAREROT(i,m)
                  nimmobil_no3_yr_g(i)  = nimmobil_no3_yr_g(i)  + nimmobil_no3_yr_t(i,m)  *FAREROT(i,m)
                  fNnetland_yr_g(i)     = fNnetland_yr_g(i)     + fNnetland_yr_t(i,m)     *FAREROT(i,m)
                endif !for Ncycle_on
    900         continue !m


            !>Write to annual output files:

            ! Prepare the timestamp for this year  !FLAG this isn't correct for leap yet. Need to look at yrs before realyr too!
            timeStamp = (realyr - refyr) * lastDOY

            !> First write out the per gridcell values
            call writeOutput1D(lonLocalIndex,latLocalIndex,'laimaxg_yr_g' ,timeStamp,'lai', [laimaxg_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'vgbiomas_yr_g',timeStamp,'cVeg',[vgbiomas_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_yr_g',timeStamp,'cLeaf',[gleafmas_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmasns_yr_g',timeStamp,'cLeaf_ns',[gleafmasns_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmass_yr_g',timeStamp,'cLeaf_s',[gleafmass_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_yr_g',timeStamp,'cStem',[stemmass_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmassns_yr_g',timeStamp,'cStem_ns',[stemmassns_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmasss_yr_g',timeStamp,'cStem_s',[stemmasss_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_yr_g',timeStamp,'cRoot',[rootmass_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmassns_yr_g',timeStamp,'cRoot_ns',[rootmassns_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmasss_yr_g',timeStamp,'cRoot_s',[rootmasss_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'litrmass_yr_g',timeStamp,'cLitter',[litrmass_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcmas_yr_g',timeStamp,'cSoil',[soilcmas_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'totcmass_yr_g',timeStamp,'cLand',[totcmass_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'npp_yr_g'     ,timeStamp,'npp',[npp_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_yr_g'     ,timeStamp,'gpp',[gpp_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'vcmax0_yr_g'  ,timeStamp,'vcmax0',[vcmax0_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'leafns2s_yr_g'     ,timeStamp,'leafns2s',[leafns2s_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemns2s_yr_g'     ,timeStamp,'stemns2s',[stemns2s_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootns2s_yr_g'     ,timeStamp,'rootns2s',[rootns2s_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_s2l_yr_g' ,timeStamp,'realloc_s2l',[re_alloc_s2l_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_r2l_yr_g' ,timeStamp,'realloc_r2l',[re_alloc_r2l_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_sr2l_yr_g',timeStamp,'realloc_sr2l',[re_alloc_sr2l_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'nep_yr_g'     ,timeStamp,'nep',[nep_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'nbp_yr_g'     ,timeStamp,'nbp',[nbp_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'hetrores_yr_g',timeStamp,'rh',[hetrores_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'autores_yr_g' ,timeStamp,'ra',[autores_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'litres_yr_g'  ,timeStamp,'rhLitter',[litres_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcres_yr_g',timeStamp,'rhSoil',[soilcres_yr_g(i)])
            call writeOutput1D(lonLocalIndex,latLocalIndex,'litrfall_yr_g',timeStamp,'fVegLitter',[litrfall_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'veghght_yr_g' ,timeStamp,'vegHeight',[veghght_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetDyn_yr_g' ,timeStamp,'wetlandCH4dyn',[ch4WetDyn_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'wetfdyn_yr_g' ,timeStamp,'wetlandFrac',[wetfdyn_yr_g(i)])
            !call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4soills_yr_g' ,timeStamp,'soilCH4cons',[ch4soills_yr_g(i)])

            if (Ncycle_on) then
              call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_yr_g',timeStamp,'bnf',[bnf_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_anthrop_yr_g',timeStamp,'bnf_anthrop',[bnf_anthrop_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_natural_yr_g',timeStamp,'bnf_natural',[bnf_natural_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_yr_g',timeStamp,'nLeaf',[ngleafmas_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmasns_yr_g',timeStamp,'nLeaf_ns',[ngleafmasns_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmass_yr_g',timeStamp,'nLeaf_s',[ngleafmass_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nbleafmas_yr_g',timeStamp,'nbLeaf',[nbleafmas_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_yr_g',timeStamp,'nStem',[nstemmass_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmassns_yr_g',timeStamp,'nStem_ns',[nstemmassns_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmasss_yr_g',timeStamp,'nStem_s',[nstemmasss_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_yr_g',timeStamp,'nRoot',[nrootmass_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmassns_yr_g',timeStamp,'nRoot_ns',[nrootmassns_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmasss_yr_g',timeStamp,'nRoot_s',[nrootmasss_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_yr_g',timeStamp,'ndemand',[ndemand_wp_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_npp_yr_g',timeStamp,'ndemand_npp',[ndemand_wp_npp_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_l_yr_g' ,timeStamp,'c2n_l', [c2n_l_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_s_yr_g' ,timeStamp,'c2n_s', [c2n_s_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_r_yr_g' ,timeStamp,'c2n_r', [c2n_r_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_wp_yr_g' ,timeStamp,'c2n_wp', [c2n_wp_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_litr_yr_g' ,timeStamp,'c2n_litr', [c2n_litr_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_humus_yr_g' ,timeStamp,'c2n_humus', [c2n_humus_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitrmass_yr_g',timeStamp,'nLitter',[nlitrmass_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'soilnmas_yr_g',timeStamp,'nSoil',[soilnmas_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'nvgbiomas_yr_g',timeStamp,'nVeg',[nvgbiomas_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'nh4_mass_yr_g',timeStamp,'nh4',[nh4_mass_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'no3_mass_yr_g',timeStamp,'no3',[no3_mass_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'nitrif_yr_g',timeStamp,'nitrif',[nitrif_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nit_yr_g',timeStamp,'no_nit',[no_nit_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_denit_yr_g',timeStamp,'no_denit',[no_denit_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nitdenit_yr_g',timeStamp,'no',[no_nitdenit_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nit_yr_g',timeStamp,'n2o_nit',[n2o_nit_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_denit_yr_g',timeStamp,'n2o_denit',[n2o_denit_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nitdenit_yr_g',timeStamp,'n2o',[n2o_nitdenit_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2_denit_yr_g',timeStamp,'n2',[n2_denit_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nvol_yr_g',timeStamp,'nvol',[nvol_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nleach_yr_g',timeStamp,'nleach',[nleach_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'appl_fert_yr_g',timeStamp,'nfer_nh4',[appl_fert_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_nh4_yr_g',timeStamp,'ndep_nh4',[ndep_nh4_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_no3_yr_g',timeStamp,'ndep_no3',[ndep_no3_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_nh4_yr_g',timeStamp,'nuptake_p_nh4',[nuptake_p_nh4_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_no3_yr_g',timeStamp,'nuptake_p_no3',[nuptake_p_no3_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_nh4_yr_g',timeStamp,'nuptake_a_actl_nh4',[nuptake_a_actl_nh4_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_no3_yr_g',timeStamp,'nuptake_a_actl_no3',[nuptake_a_actl_no3_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_l_yr_g' ,timeStamp,'nalloc_l', [nalloc_l_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_s_yr_g' ,timeStamp,'nalloc_s', [nalloc_s_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_r_yr_g' ,timeStamp,'nalloc_r', [nalloc_r_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_s_yr_g' ,timeStamp,'nresorped_s', [nresorped_s_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_r_yr_g' ,timeStamp,'nresorped_r', [nresorped_r_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_s2l_yr_g' ,timeStamp,'nre_alloc_s2l', [nre_alloc_s2l_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_r2l_yr_g' ,timeStamp,'nre_alloc_r2l', [nre_alloc_r2l_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nleafns2s_yr_g' ,timeStamp,'nleafns2s', [nleafns2s_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemns2s_yr_g' ,timeStamp,'nstemns2s', [nstemns2s_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootns2s_yr_g' ,timeStamp,'nrootns2s', [nrootns2s_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_l_yr_g' ,timeStamp,'nlitr_l', [nlitr_l_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_s_yr_g' ,timeStamp,'nlitr_s', [nlitr_s_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_r_yr_g' ,timeStamp,'nlitr_r', [nlitr_r_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'gl2bl_grass_nflux_yr_g' ,timeStamp,'gl2bl_grass_nflux', [gl2bl_grass_nflux_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nhumtrs_yr_g' ,timeStamp,'nhumtrs', [nhumtrs_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_litr_yr_g',timeStamp,'nmineral_litr',[nmineral_litr_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_humus_yr_g',timeStamp,'nmineral_humus',[nmineral_humus_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_nh4_yr_g',timeStamp,'nimmobil_nh4',[nimmobil_nh4_yr_g(i)])
              !call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_no3_yr_g',timeStamp,'nimmobil_no3',[nimmobil_no3_yr_g(i)])
              call writeOutput1D(lonLocalIndex,latLocalIndex,'fNnetland_yr_g',timeStamp,'fNnetland',[fNnetland_yr_g(i)])

            endif

            if (transientOBSWETF .or. fixedYearOBSWETF .ne. -9999) then
              call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetSpec_yr_g' ,timeStamp,'wetlandCH4spec',[ch4WetSpec_yr_g(i)])
            end if

            ! We only want to record the fraction of the PFTs that are actually in existance.
            if (PFTCompetition) then !FLAG this needs to be tested!
                do m=1,nmtest
                    sumfare = 0.0
                    fcancmxNoSeed = 0.0
                    pftExist = 0.0
                    do j=1,icc
                        if (pftexistrow(i,1,j)) then
                            pftExist(j) = 1.0
                            sumfare=sumfare+fcancmxrow(i,m,j)
                            fcancmxNoSeed(j)=fcancmxrow(i,m,j)
                        end if
                    end do
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'pftexistrow_yr_g' ,timeStamp,'landCoverExist',[pftExist])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'fcancmxrow_yr_g' ,timeStamp,'landCoverFrac',[fcancmxNoSeed(1:icc), 1- sumfare])
                end do
            else
              do m=1,nmtest
                   sumfare = 0.0
                  do j=1,icc
                      sumfare=sumfare+fcancmxrow(i,m,j)
                  end do !j
                  !call writeOutput1D(lonLocalIndex,latLocalIndex,'fcancmxrow_yr_g' ,timeStamp,'landCoverFrac',[fcancmxrow(i,m,1:icc), 1- sumfare])
              end do !m
            end if

            ! if (dofire .or. lnduseon) then
            !     call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_ch4_yr_g' ,timeStamp,'fFireCH4',[emit_ch4_yr_g(i)])
            !     call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_co2_yr_g' ,timeStamp,'fFire',[emit_co2_yr_g(i)])
            !     call writeOutput1D(lonLocalIndex,latLocalIndex,'burnfrac_yr_g' ,timeStamp,'burntFractionAll',[burnfrac_yr_g(i)])
            ! end if
            if (lnduseon) then
                call writeOutput1D(lonLocalIndex,latLocalIndex,'luc_emc_yr_g' ,timeStamp,'fDeforestToAtmos',[luc_emc_yr_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'lucltrin_yr_g' ,timeStamp,'fDeforestToLitter',[lucltrin_yr_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'lucsocin_yr_g' ,timeStamp,'fDeforestToSoil',[lucsocin_yr_g(i)])
                call writeOutput1D(lonLocalIndex,latLocalIndex,'luctot_yr_g' ,timeStamp,'fDeforestTotal',&
                                  [lucsocin_yr_g(i)+lucltrin_yr_g(i)+luc_emc_yr_g(i)])
            end if

            if (doperpftoutput) then
                if (nmtest > 1) then
                    print*,'Per PFT and per tile outputs not implemented yet'
                else

                    m = 1 !FLAG only implemented for composite mode, tiles == 1!!!

                    call writeOutput1D(lonLocalIndex,latLocalIndex,'laimaxg_yr' ,timeStamp,'lai', [laimaxg_yr(i,m,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'vgbiomas_yr_g',timeStamp,'cVeg',[vgbiomas_yr_g(i)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_yr',timeStamp,'cLeaf',[gleafmas_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmasns_yr',timeStamp,'cLeaf_ns',[gleafmasns_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmass_yr',timeStamp,'cLeaf_s',[gleafmass_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_yr',timeStamp,'cStem',[stemmass_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmassns_yr',timeStamp,'cStem_ns',[stemmassns_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmasss_yr',timeStamp,'cStem_s',[stemmasss_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_yr',timeStamp,'cRoot',[rootmass_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmassns_yr',timeStamp,'cRoot_ns',[rootmassns_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmasss_yr',timeStamp,'cRoot_s',[rootmasss_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'litrmass_yr',timeStamp,'cLitter',[litrmass_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcmas_yr',timeStamp,'cSoil',[soilcmas_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'totcmass_yr',timeStamp,'cLand',[totcmass_yr(i,m,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'npp_yr'     ,timeStamp,'npp',[npp_yr(i,m,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_yr'     ,timeStamp,'gpp',[gpp_yr(i,m,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'vcmax0_yr'  ,timeStamp,'vcmax0',[vcmax0_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'leafns2s_yr',timeStamp,'leafns2s',[leafns2s_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'stemns2s_yr',timeStamp,'stemns2s',[stemns2s_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'rootns2s_yr',timeStamp,'rootns2s',[rootns2s_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_s2l_yr',timeStamp,'realloc_s2l',[re_alloc_s2l_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_r2l_yr',timeStamp,'realloc_r2l',[re_alloc_r2l_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_sr2l_yr',timeStamp,'realloc_sr2l',[re_alloc_sr2l_yr(i,m,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'nep_yr'     ,timeStamp,'nep',[nep_yr(i,m,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'nbp_yr'     ,timeStamp,'nbp',[nbp_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'hetrores_yr',timeStamp,'rh',[hetrores_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'autores_yr' ,timeStamp,'ra',[autores_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'litres_yr'  ,timeStamp,'rhLitter',[litres_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcres_yr',timeStamp,'rhSoil',[soilcres_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'litrfallveg_yr',timeStamp,'fVegLitter',[litrfall_yr(i,m,:)])
                    !call writeOutput1D(lonLocalIndex,latLocalIndex,'veghght_yr' ,timeStamp,'vegHeight',[veghght_yr(i,m,:)])

                    if (Ncycle_on) then
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_yr',timeStamp,'bnf',[bnf_yr(i,m,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nh4_mass_yr',timeStamp,'nh4',[nh4_mass_yr(i,m,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'no3_mass_yr',timeStamp,'no3',[no3_mass_yr(i,m,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_yr',timeStamp,'nLeaf',[ngleafmas_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmasns_yr',timeStamp,'nLeaf_ns',[ngleafmasns_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmass_yr',timeStamp,'nLeaf_s',[ngleafmass_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nbleafmas_yr',timeStamp,'nbLeaf',[nbleafmas_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_yr',timeStamp,'nStem',[nstemmass_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmassns_yr',timeStamp,'nStem_ns',[nstemmassns_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmasss_yr',timeStamp,'nStem_s',[nstemmasss_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_yr',timeStamp,'nRoot',[nrootmass_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmassns_yr',timeStamp,'nRoot_ns',[nrootmassns_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmasss_yr',timeStamp,'nRoot_s',[nrootmasss_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_yr',timeStamp,'ndemand',[ndemand_wp_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_npp_yr',timeStamp,'ndemand_npp',[ndemand_wp_npp_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_l_yr' ,timeStamp,'c2n_l', [c2n_l_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_s_yr' ,timeStamp,'c2n_s', [c2n_s_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_r_yr' ,timeStamp,'c2n_r', [c2n_r_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_wp_yr' ,timeStamp,'c2n_wp', [c2n_wp_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_litr_yr' ,timeStamp,'c2n_litr', [c2n_litr_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_humus_yr' ,timeStamp,'c2n_humus', [c2n_humus_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitrmass_yr',timeStamp,'nLitter',[nlitrmass_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'soilnmas_yr',timeStamp,'nSoil',[soilnmas_yr(i,m,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nvgbiomas_yr',timeStamp,'nVeg',[nvgbiomas_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nitrif_yr',timeStamp,'nitrif',[nitrif_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nit_yr',timeStamp,'no_nit',[no_nit_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_denit_yr',timeStamp,'no_denit',[no_denit_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nitdenit_yr',timeStamp,'no',[no_nitdenit_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nit_yr',timeStamp,'n2o_nit',[n2o_nit_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_denit_yr',timeStamp,'n2o_denit',[n2o_denit_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nitdenit_yr',timeStamp,'n2o',[n2o_nitdenit_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'n2_denit_yr',timeStamp,'n2',[n2_denit_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nvol_yr',timeStamp,'nvol',[nvol_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nleach_yr',timeStamp,'nleach',[nleach_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'appl_fert_yr',timeStamp,'nfer_nh4',[appl_fert_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_nh4_yr',timeStamp,'ndep_nh4',[ndep_nh4_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_no3_yr',timeStamp,'ndep_no3',[ndep_no3_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_nh4_yr',timeStamp,'nuptake_p_nh4',[nuptake_p_nh4_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_no3_yr',timeStamp,'nuptake_p_no3',[nuptake_p_no3_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_nh4_yr',timeStamp,'nuptake_a_actl_nh4',[nuptake_a_actl_nh4_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_no3_yr',timeStamp,'nuptake_a_actl_no3',[nuptake_a_actl_no3_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_l_yr' ,timeStamp,'nalloc_l', [nalloc_l_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_s_yr' ,timeStamp,'nalloc_s', [nalloc_s_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_r_yr' ,timeStamp,'nalloc_r', [nalloc_r_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_s_yr' ,timeStamp,'nresorped_s', [nresorped_s_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_r_yr' ,timeStamp,'nresorped_r', [nresorped_r_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_s2l_yr' ,timeStamp,'nre_alloc_s2l', [nre_alloc_s2l_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_r2l_yr' ,timeStamp,'nre_alloc_r2l', [nre_alloc_r2l_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nleafns2s_yr' ,timeStamp,'nleafns2s', [nleafns2s_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemns2s_yr' ,timeStamp,'nstemns2s', [nstemns2s_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootns2s_yr' ,timeStamp,'nrootns2s', [nrootns2s_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_l_yr' ,timeStamp,'nlitr_l', [nlitr_l_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_s_yr' ,timeStamp,'nlitr_s', [nlitr_s_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_r_yr' ,timeStamp,'nlitr_r', [nlitr_r_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'gl2bl_grass_nflux_yr' ,timeStamp,'gl2bl_grass_nflux', [gl2bl_grass_nflux_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nhumtrs_yr' ,timeStamp,'nhumtrs', [nhumtrs_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_litr_yr',timeStamp,'nmineral_litr',[nmineral_litr_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_humus_yr',timeStamp,'nmineral_humus',[nmineral_humus_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_nh4_yr',timeStamp,'nimmobil_nh4',[nimmobil_nh4_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_no3_yr',timeStamp,'nimmobil_no3',[nimmobil_no3_yr(i,m,:)])
                      !call writeOutput1D(lonLocalIndex,latLocalIndex,'fNnetland_yr',timeStamp,'fNnetland',[fNnetland_yr(i,m,:)])
                    endif

                    ! if (dofire .or. lnduseon) then
                    !     call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_ch4_yr' ,timeStamp,'fFireCH4',[emit_ch4_yr(i,m,:)])
                    !     call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_co2_yr' ,timeStamp,'fFire',[emit_co2_yr(i,m,:)])
                    !     call writeOutput1D(lonLocalIndex,latLocalIndex,'burnfrac_yr' ,timeStamp,'burntFractionAll',[burnfrac_yr(i,m,:)])
                    ! end if
    !                            smfuncveg_yr(i,m,j), &
    !                            bterm_yr(i,m,j),lterm_yr_t(i,m),mterm_yr(i,m,j), &
                end if
            end if

            if (dopertileoutput) then

                if (nmtest == 1) then
                    print*,'Switch selected for per tile output but number of tiles is only one.'
                else
                    !> Write out the per tile values
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'laimaxg_yr_t' ,timeStamp,'lai', [laimaxg_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'vgbiomas_yr_t',timeStamp,'cVeg',[vgbiomas_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmas_yr_t',timeStamp,'cLeaf',[gleafmas_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmasns_yr_t',timeStamp,'cLeaf_ns',[gleafmasns_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'gleafmass_yr_t',timeStamp,'cLeaf_s',[gleafmass_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmass_yr_t',timeStamp,'cStem',[stemmass_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmassns_yr_t',timeStamp,'cStem_ns',[stemmassns_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'stemmasss_yr_t',timeStamp,'cStem_s',[stemmasss_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmass_yr_t',timeStamp,'cRoot',[rootmass_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmassns_yr_t',timeStamp,'cRoot_ns',[rootmassns_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rootmasss_yr_t',timeStamp,'cRoot_s',[rootmasss_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'litrmass_yr_t',timeStamp,'cLitter',[litrmass_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcmas_yr_t',timeStamp,'cSoil',[soilcmas_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'totcmass_yr_t',timeStamp,'cLand',[totcmass_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'npp_yr_t'     ,timeStamp,'npp',[npp_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'gpp_yr_t'     ,timeStamp,'gpp',[gpp_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'vcmax0_yr_t'  ,timeStamp,'vcmax0',[vcmax0_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'leafns2s_yr_t',timeStamp,'leafns2s',[leafns2s_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'stemns2s_yr_t',timeStamp,'stemns2s',[stemns2s_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'rootns2s_yr_t',timeStamp,'rootns2s',[rootns2s_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_s2l_yr_t',timeStamp,'realloc_s2l',[re_alloc_s2l_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_r2l_yr_t',timeStamp,'realloc_r2l',[re_alloc_r2l_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'re_alloc_sr2l_yr_t',timeStamp,'realloc_sr2l',[re_alloc_sr2l_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'nep_yr_t'     ,timeStamp,'nep',[nep_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'nbp_yr_t'     ,timeStamp,'nbp',[nbp_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'hetrores_yr_t',timeStamp,'rh',[hetrores_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'autores_yr_t' ,timeStamp,'ra',[autores_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'litres_yr_t'  ,timeStamp,'rhLitter',[litres_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'soilcres_yr_t',timeStamp,'rhSoil',[soilcres_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'litrfall_yr_t',timeStamp,'fVegLitter',[litrfall_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'veghght_yr_t' ,timeStamp,'vegHeight',[veghght_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetDyn_yr_t' ,timeStamp,'wetlandCH4dyn',[ch4WetDyn_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'wetfdyn_yr_t' ,timeStamp,'wetlandFrac',[wetfdyn_yr_t(i,:)])
                    call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4soills_yr_t' ,timeStamp,'soilCH4cons',[ch4soills_yr_t(i,:)])

                    if (Ncycle_on) then
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_yr_t',timeStamp,'bnf',[bnf_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_anthrop_yr_t',timeStamp,'bnf_anthrop',[bnf_anthrop_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'bnf_natural_yr_t',timeStamp,'bnf_natural',[bnf_natural_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nh4_mass_yr_t',timeStamp,'nh4',[nh4_mass_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'no3_mass_yr_t',timeStamp,'no3',[no3_mass_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmas_yr_t',timeStamp,'nLeaf',[ngleafmas_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmasns_yr_t',timeStamp,'nLeaf_ns',[ngleafmasns_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'ngleafmass_yr_t',timeStamp,'nLeaf_s',[ngleafmass_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nbleafmas_yr_t',timeStamp,'nbLeaf',[nbleafmas_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmass_yr_t',timeStamp,'nStem',[nstemmass_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmassns_yr_t',timeStamp,'nStem_ns',[nstemmassns_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemmasss_yr_t',timeStamp,'nStem_s',[nstemmasss_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmass_yr_t',timeStamp,'nRoot',[nrootmass_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmassns_yr_t',timeStamp,'nRoot_ns',[nrootmassns_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootmasss_yr_t',timeStamp,'nRoot_s',[nrootmasss_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_yr_t',timeStamp,'ndemand',[ndemand_wp_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'ndemand_wp_npp_yr_t',timeStamp,'ndemand_npp',[ndemand_wp_npp_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_l_yr_t' ,timeStamp,'c2n_l', [c2n_l_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_s_yr_t' ,timeStamp,'c2n_s', [c2n_s_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_r_yr_t' ,timeStamp,'c2n_r', [c2n_r_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_wp_yr_t' ,timeStamp,'c2n_wp', [c2n_wp_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_litr_yr_t' ,timeStamp,'c2n_litr', [c2n_litr_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'c2n_humus_yr_t' ,timeStamp,'c2n_humus', [c2n_humus_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitrmass_yr_t',timeStamp,'nLitter',[nlitrmass_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'soilnmas_yr_t',timeStamp,'nSoil',[soilnmas_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nvgbiomas_yr_t',timeStamp,'nVeg',[nvgbiomas_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nitrif_yr_t',timeStamp,'nitrif',[nitrif_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nit_yr_t',timeStamp,'no_nit',[no_nit_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'no_denit_yr_t',timeStamp,'no_denit',[no_denit_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'no_nitdenit_yr_t',timeStamp,'no',[no_nitdenit_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nit_yr_t',timeStamp,'n2o_nit',[n2o_nit_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_denit_yr_t',timeStamp,'n2o_denit',[n2o_denit_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'n2o_nitdenit_yr_t',timeStamp,'n2o',[n2o_nitdenit_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'n2_denit_yr_t',timeStamp,'n2',[n2_denit_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nvol_yr_t',timeStamp,'nvol',[nvol_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nleach_yr_t',timeStamp,'nleach',[nleach_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'appl_fert_yr_t',timeStamp,'nfer_nh4',[appl_fert_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_nh4_yr_t',timeStamp,'ndep_nh4',[ndep_nh4_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'ndep_no3_yr_t',timeStamp,'ndep_no3',[ndep_no3_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_nh4_yr_t',timeStamp,'nuptake_p_nh4',[nuptake_p_nh4_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_p_no3_yr_t',timeStamp,'nuptake_p_no3',[nuptake_p_no3_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_nh4_yr_t',timeStamp,'nuptake_a_actl_nh4',[nuptake_a_actl_nh4_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nuptake_a_actl_no3_yr_t',timeStamp,'nuptake_a_actl_no3',[nuptake_a_actl_no3_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_l_yr_t' ,timeStamp,'nalloc_l', [nalloc_l_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_s_yr_t' ,timeStamp,'nalloc_s', [nalloc_s_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nalloc_r_yr_t' ,timeStamp,'nalloc_r', [nalloc_r_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_s_yr_t' ,timeStamp,'nresorped_s', [nresorped_s_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nresorped_r_yr_t' ,timeStamp,'nresorped_r', [nresorped_r_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_s2l_yr_t' ,timeStamp,'nre_alloc_s2l', [nre_alloc_s2l_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nre_alloc_r2l_yr_t' ,timeStamp,'nre_alloc_r2l', [nre_alloc_r2l_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nleafns2s_yr_t' ,timeStamp,'nleafns2s', [nleafns2s_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nstemns2s_yr_t' ,timeStamp,'nstemns2s', [nstemns2s_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nrootns2s_yr_t' ,timeStamp,'nrootns2s', [nrootns2s_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_l_yr_t' ,timeStamp,'nlitr_l', [nlitr_l_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_s_yr_t' ,timeStamp,'nlitr_s', [nlitr_s_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nlitr_r_yr_t' ,timeStamp,'nlitr_r', [nlitr_r_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'gl2bl_grass_nflux_yr_t' ,timeStamp,'gl2bl_grass_nflux', [gl2bl_grass_nflux_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nhumtrs_yr_t' ,timeStamp,'nhumtrs', [nhumtrs_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_litr_yr_t',timeStamp,'nmineral_litr',[nmineral_litr_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nmineral_humus_yr_t',timeStamp,'nmineral_humus',[nmineral_humus_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_nh4_yr_t',timeStamp,'nimmobil_nh4',[nimmobil_nh4_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'nimmobil_no3_yr_t',timeStamp,'nimmobil_no3',[nimmobil_no3_yr_t(i,:)])
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'fNnetland_yr_t',timeStamp,'fNnetland',[fNnetland_yr_t(i,:)])
                    endif

                    if (transientOBSWETF .or. fixedYearOBSWETF .ne. -9999) then
                      call writeOutput1D(lonLocalIndex,latLocalIndex,'ch4WetSpec_yr_t' ,timeStamp,'wetlandCH4spec',[ch4WetSpec_yr_t(i,:)])
                    end if
                    if (dofire .or. lnduseon) then
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_ch4_yr_t' ,timeStamp,'fFireCH4',[emit_ch4_yr_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'emit_co2_yr_t' ,timeStamp,'fFire',[emit_co2_yr_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'burnfrac_yr_t' ,timeStamp,'burntFractionAll',[burnfrac_yr_t(i,:)])
                    end if
                    if (lnduseon) then
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'luc_emc_yr_t' ,timeStamp,'fDeforestToAtmos',[luc_emc_yr_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'lucltrin_yr_t' ,timeStamp,'fDeforestToLitter',[lucltrin_yr_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'lucsocin_yr_t' ,timeStamp,'fDeforestToSoil',[lucsocin_yr_t(i,:)])
                        call writeOutput1D(lonLocalIndex,latLocalIndex,'luctot_yr_t' ,timeStamp,'fDeforestTotal',&
                                          [lucsocin_yr_t(i,:)+lucltrin_yr_t(i,:)+luc_emc_yr_t(i,:)])
                    end if
                end if
            end if

            !> Reset all annual vars in preparation for next year
            call resetyearend(nltest,nmtest)

        endif ! if iday=365/366

    end subroutine ctem_annual_aw
!>@}
!>\file
!>Central module that handles all CTEM preparation and writing of output files

end module prepareOutputs
