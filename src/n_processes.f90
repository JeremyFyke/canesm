!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Nitrogen Cycle Subroutine
!!@author Ali Asaadi
!!
!!This subroutine includes/calls all the processes/subroutines related to the Nitrogen cycle.



subroutine n_processes(il1, il2, spinfast, thliq, thice, thpor, zbotw, tbar, isand, iday, iyear, radj, daylngth,      &
                       lfstatus, THFC, THLW, fcancmx, delzw, sort, deltat, ipeatland, ROFB, CFLUX_GA, USTARBS_GA,     &
                       QFC, rootdpth, soilPH, nfertil, ndeposit, ntchlveg, ntchsveg, ntchrveg, gleafmas, gleafmas_ns, &
                       gleafmas_s, bleafmas, stemmass, stemmass_ns, stemmass_s, rootmass, rootmass_ns, rootmass_s,    &
                       litrmass, soilcmas, leafns2s, stemns2s, rootns2s, nol2pfts, tltrleaf, tltrstem, tltrroot,      &
                       gl2bl_grass_cflux, bl2ltr_grass_cflux, re_alloc_sr2l, ailcg, lfthrs, afrleaf_redu_nh,          &
                       afrleaf_redu_sh, lygleafmasmax, lystemmassmax, lyrootmassmax, humtrsvg, ltrestep, screstep,    &
!-------------------- inputs above this line
                       ngleafmas, ngleafmas_g, ngleafmas_ns, ngleafmas_s, nbleafmas, nbleafmas_g, nstemmass,          &
                       nstemmass_g, nstemmass_ns, nstemmass_s, nrootmass, nrootmass_g, nrootmass_ns, nrootmass_s,     &
                       nlitrmass, nlitrmass_g, soilnmas, soilnmas_g,                                                  &
!-------------------- variables updated above this line
                       bnf, bnf_anthrop, bnf_natural, bnfveg, nh4_mass, nh4_mass_g, no3_mass, no3_mass_g, nvol,       &
                       nvolveg, nleach, nleachveg, nitrif, nitrifveg,  no_nit, no_nitveg, no_denit, no_denitveg,      &
                       no_nitdenit, no_nitdenitveg, n2o_nit, n2o_nitveg, n2o_denit, n2o_denitveg, n2o_nitdenit,       &
                       n2o_nitdenitveg, n2_denit, n2_denitveg, appl_fert, ndep_amm, ndep_nit, ndemand_wp,             &
                       ndemandveg_wp, nuptake_p_nh4, nuptakeveg_p_nh4, nuptake_p_no3, nuptakeveg_p_no3,               &
                       nuptake_a_actl_nh4, nuptakeveg_a_actl_nh4, nuptake_a_actl_no3, nuptakeveg_a_actl_no3,          &
                       nalloc_l, nallocveg_l, nalloc_s, nallocveg_s, nalloc_r, nallocveg_r, nresorped_s,              &
                       nresorpedveg_s, nresorped_r, nresorpedveg_r, nre_alloc_s2l, nre_allocveg_s2l, nre_alloc_r2l,   &
                       nre_allocveg_r2l, nleafns2s, nleafns2sveg, nstemns2s, nstemns2sveg, nrootns2s, nrootns2sveg,   &
                       nlitr_l, nlitrveg_l, nlitr_s, nlitrveg_s, nlitr_r, nlitrveg_r, gl2bl_grass_nflux_gavg,         &
                       gl2bl_grass_nflux, c2n_l, c2nveg_l, c2n_s, c2nveg_s, c2n_r, c2nveg_r, c2n_wp, c2nveg_wp,       &
                       c2n_litr, c2nveg_litr, c2n_humus, c2nveg_humus, nhumtrs, nhumtrsveg, nmineral_litr,            &
                       nmineralveg_litr, nmineral_humus, nmineralveg_humus, nimmobil_nh4, nimmobilveg_nh4,            &
                       nimmobil_no3, nimmobilveg_no3)
!-------------------- outputs above this line
!
!----------------------------------------------------------------------
! 20 Feb. 2019: A. Asaadi


use ctem_params, only : ilg, ignd, ican, icc, iccp1, pftlist, pi, fertstd, fertend, zero, &
                        c2n_lmin, c2n_smin, c2n_rmin, c2n_lmax, c2n_smax, c2n_rmax,       &
                        min_ns2t_l, min_ns2t_s, min_ns2t_r, gleafmasmax, stemmassmax,     &
                        rootmassmax, initial_c2n, ntolerance

!use ctem_statevars, only : c_switch


implicit none

!
!ignd - no. of soil layers (currently 3)
!icc  - no. of ctem plant function types, currently 9
!iccp1- = icc + 1 for the bare ground
!ilg  - no. of grid cells in latitude circle
!

integer i,j
character(8) :: pftkind

!----- inputs
integer,intent(in) :: il1          !<il1=1
integer,intent(in) :: il2          !<il2=ilg (no. of grid cells in latitude circle)
integer,intent(in) :: iday         !<day of year
integer,intent(in) :: iyear        !<year of run
integer,intent(in) :: spinfast     !<spinup factor for soil carbon & nitrogen pools
integer,intent(in), dimension(icc)        :: sort           !<index for correspondence between 9 pfts and the 12 values in parameters vectors
integer,intent(in), dimension(ican)       :: nol2pfts       !<number of level 2 ctem pfts
integer,intent(in), dimension(ilg)        :: ipeatland      !<Peatland flag: 0 = not a peatland, 1= bog, 2 = fen
integer,intent(in), dimension(ilg,ignd)   :: isand          !<flag for bedrock or ice in a soil layer
integer,intent(in), dimension(ilg,icc)    :: lfstatus       !<integer indicating leaf status or mode
                                                            !<1- max. growth or onset, when all npp is allocated to leaves
                                                            !<2- normal growth, when npp is allocated to leaves, stem, and root
                                                            !<3- fall for dcd trees/harvest for crops, when allocation to leaves is zero.
                                                            !<4- no leaves
real,intent(in)                          :: deltat          !<CTEM timestep in days
real,intent(in), dimension(ilg,icc)      :: lygleafmasmax   !<last year maximum of the C gleafmas for individual PFTs (\f$kg C/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: lystemmassmax   !<last year maximum of the C stemmass for individual PFTs (\f$kg C/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: lyrootmassmax   !<last year maximum of the C rootmass for individual PFTs (\f$kg C/m^2\f$)
real,intent(in), dimension(ilg)          :: radj            !<latitude in radians
real,intent(in), dimension(ilg)          :: daylngth        !<day length as a function of latitude
real,intent(in), dimension(ilg,ignd)     :: tbar            !<soil temperature, k
real,intent(in), dimension(ilg,ignd)     :: thliq           !<liquid moisture content of soil layers \f$[m^3 m^{-3} ]\f$
real,intent(in), dimension(ilg,ignd)     :: thice           !<frozen soil moisture content of soil layers
real,intent(in), dimension(ilg,ignd)     :: thpor           !<soil total porosity \f$(cm^3 cm^{-3})\f$ - daily average
real,intent(in), dimension(ilg,ignd)     :: zbotw           !<bottom of soil layers
real,intent(in), dimension(ilg,icc)      :: fcancmx         !<max. fractional coverage of ctem's 9 pfts, but this can be
                                                            !<modified by land-use change, and competition between pfts.
real,intent(in), dimension(ilg,ignd)     :: THFC            !<input: field capacity soil moisture content
real,intent(in), dimension(ilg,ignd)     :: THLW            !<input: wilting point soil moisture content
real,intent(in), dimension(ilg)          :: soilPH          !<soil PH
real,intent(in), dimension(ilg)          :: nfertil         !<nitrogen fertilizer \f$(g N m^{-2} cropland yr^{-1}\f$
real,intent(in), dimension(ilg)          :: ndeposit        !<nitrogen deposition \f$(g N m^{-2} yr^{-1}\f$
real,intent(in), dimension(ilg)          :: CFLUX_GA        !<aerodynamic conductance (\f$[m s^{-1} ]\f$), inverse of boundary layer aerodynamic resistance (ra)
real,intent(in), dimension(ilg)          :: USTARBS_GA      !<Friction velocity to be used in nitrogen volatilization  \f$[m s^{-1} ]\f$
real,intent(in), dimension(ilg)          :: ROFB            !<Base flow from bottom of soil column \f$[kg m^{-2} s^{-1} ]\f$
real,intent(in), dimension(ilg,ignd)     :: QFC             !<Water removed from soil layers by transpiration \f$[kg m^{-2} s^{-1}]\f$
real,intent(in), dimension(ilg,ignd)     :: delzw           !<thicknesses of the soil layers (m)
real,intent(in), dimension(ilg,icc)      :: ntchlveg        !<net change in gleaf biomass after auto. resp. & allocation
real,intent(in), dimension(ilg,icc)      :: ntchsveg        !<net change in stem biomass after auto. resp. & allocation
real,intent(in), dimension(ilg,icc)      :: ntchrveg        !<net change in root biomass after auto. resp. & allocation
real,intent(in), dimension(ilg,icc)      :: rootdpth        !<99% soil rooting depth (m)
real,intent(in), dimension(ilg,icc)      :: gleafmas        !<green leaf carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: gleafmas_ns     !<non-structural green leaf carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: gleafmas_s      !<structural green leaf carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: bleafmas        !<brown leaf carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: stemmass        !<stem carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: stemmass_ns     !<non-structural stem carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: stemmass_s      !<structural stem carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: rootmass        !<root carbon mass for individual PFTs \f$kg C/m^2\f$
real,intent(in), dimension(ilg,icc)      :: rootmass_ns     !<non-structural root carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: rootmass_s      !<structural root carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,iccp1)    :: litrmass        !<litter carbon mass for individual PFTs + bare (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,iccp1)    :: soilcmas        !<soil carbon mass for individual PFTs + bare (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,icc)      :: tltrleaf        !<total carbon leaf litter fall rate (u-mol co2/m2.sec)
real,intent(in), dimension(ilg,icc)      :: tltrstem        !<total carbon stem litter fall rate (u-mol co2/m2.sec)
real,intent(in), dimension(ilg,icc)      :: tltrroot        !<total carbon root litter fall rate (u-mol co2/m2.sec)
real,intent(in), dimension(ilg,icc)      :: re_alloc_sr2l   !<reallocated non-structural C (i.e. NSC) from stem and root to leaves during leaf out
real,intent(in), dimension(ilg,icc)      :: ailcg           !<green lai for ctem's 9 pfts
real,intent(in), dimension(ilg,icc)      :: lfthrs          !<threshold lai to determine leaf status
real,intent(in), dimension(ilg)          :: afrleaf_redu_nh !<coeff. for reducing afrleaf after summer solstice in northern hemisphere
real,intent(in), dimension(ilg)          :: afrleaf_redu_sh !<coeff. for reducing afrleaf after summer solstice in southern hemisphere
real,intent(in), dimension(ilg,icc)      :: leafns2s        !<carbon flux from non-structural to structural leaf pool (u-mol co2/m2.sec)
real,intent(in), dimension(ilg,icc)      :: stemns2s        !<carbon flux from non-structural to structural stem pool (u-mol co2/m2.sec)
real,intent(in), dimension(ilg,icc)      :: rootns2s        !<carbon flux from non-structural to structural root pool (u-mol co2/m2.sec)
real,intent(in), dimension(ilg,icc)      :: gl2bl_grass_cflux  !<carbon flux from gleafmas to bleafmass (\f$kg C/m^2 day\f$)
real,intent(in), dimension(ilg,icc)      :: bl2ltr_grass_cflux !<litter carbon flux from bleafmas to litrmass (\f$kg C/m^2 day\f$)
real,intent(in), dimension(ilg,iccp1)    :: humtrsvg        !<humification rate individual PFTs + bare (\f$kg c/m^2\f$)
real,intent(in), dimension(ilg,iccp1)    :: ltrestep        !<litter c respiration rate for individual PFTs + bare (\f$kg C/m^2 day\f$)
real,intent(in), dimension(ilg,iccp1)    :: screstep        !<soil c respiration rate for individual PFTs + bare (\f$kg C/m^2 day\f$)

!----- outputs

real,intent(out), dimension(ilg)         :: bnf_anthrop            !<grid avg. anthropogenic biological nitrogen fixation (\f$g N/m^22 day\f$)
real,intent(out), dimension(ilg)         :: bnf_natural            !<grid avg. natural biological nitrogen fixation (\f$g N/m^22 day\f$)
real,intent(out), dimension(ilg)         :: bnf                    !<grid avg. biological nitrogen fixation (natural+anthropogenic; \f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: bnfveg                 !<biological nitrogen fixation (natural+anthropogenic) for individual pfts (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: nitrifveg              !<nitrification flux from ammonium pool to nitrate pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,intent(out), dimension(ilg)         :: nitrif                 !<grid avg. nitrification flux (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: no_nit                 !<grid avg. nitrification-induced NO loss (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: no_nitveg              !<nitrification-induced NO loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: no_denit               !<grid avg. NO loss through denitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: no_denitveg            !<NO loss (for individual 9 pfts + bare) through denitrification (\f$g N/m^2 day\f$
real,intent(out), dimension(ilg)         :: no_nitdenit            !<grid avg. total NO loss from denitrification and nitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: no_nitdenitveg         !<total NO loss from denitrification and nitrification (\f$g N/m^2 day\f$) for individual PFTs + bare
real,intent(out), dimension(ilg)         :: n2o_nit                !<grid avg. nitrification-induced N2O loss (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: n2o_nitveg             !<nitrification-induced N2O loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: n2o_denit              !<grid avg. N2O loss through denitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: n2o_denitveg           !<N2O loss (for individual 9 pfts + bare) through denitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: n2o_nitdenit           !<grid avg. total N2O loss from denitrification and nitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: n2o_nitdenitveg        !<total N2O loss from denitrification and nitrification (\f$g N/m^2 day\f$) for individual PFTs + bare
real,intent(out), dimension(ilg)         :: n2_denit               !<grid avg. N2 loss from denitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: n2_denitveg            !<N2 loss from denitrification (\f$g N/m^2 day\f$) for individual PFTs + bare
real,intent(out), dimension(ilg,iccp1)   :: nvolveg                !<nitrogen volatilization loss from nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nvol                   !<grid avg. nitrogen volatilization loss from nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: nleachveg              !<nitrogen leaching from nitrate pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nleach                 !<grid avg. nitrogen leaching from nitrate pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: appl_fert              !<daily applied nitrogen fertilizer for individual PFTs + bare (\f$(g N m^{-2} cropland day^{-1}\f$)
real,intent(out), dimension(ilg,iccp1)   :: ndep_amm               !<daily deposition influx into the Ammonium pool for individual PFTs + bare (\f$(g N m^{-2} day^{-1}\f$)
real,intent(out), dimension(ilg,iccp1)   :: ndep_nit               !<daily deposition influx into the Nitrate pool for individual PFTs + bare (\f$(g N m^{-2} day^{-1}\f$)
real,intent(out), dimension(ilg,icc)     :: ndemandveg_wp          !<nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: ndemand_wp             !<grid avg. whole plant nitrogen demand (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nuptakeveg_p_nh4       !<passive nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nuptake_p_nh4          !<grid avg. passive nh4+ uptake (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nuptakeveg_p_no3       !<passive no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nuptake_p_no3          !<grid avg. passive no3- uptake (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nuptakeveg_a_actl_nh4  !<actual active nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nuptake_a_actl_nh4     !<grid avg. actual active nh4+ uptake (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nuptakeveg_a_actl_no3  !<actual active no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nuptake_a_actl_no3     !<grid avg. actual active no3- uptake (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nleafns2sveg           !<nitrogen flux from non-structural to structural leaf pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nstemns2sveg           !<nitrogen flux from non-structural to structural stem pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nrootns2sveg           !<nitrogen flux from non-structural to structural root pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nleafns2s              !<grid avg. nitrogen flux from non-structural to structural leaf pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nstemns2s              !<grid avg. nitrogen flux from non-structural to structural stem pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nrootns2s              !<grid avg. nitrogen flux from non-structural to structural root pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nallocveg_l            !<nitrogen allocation to leaves for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nallocveg_s            !<nitrogen allocation to stem for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nallocveg_r            !<nitrogen allocation to root for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nalloc_l               !<grid avg. nitrogen allocation to leaves (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nalloc_s               !<grid avg. nitrogen allocation to stem (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nalloc_r               !<grid avg. nitrogen allocation to root (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nresorpedveg_s         !<resorped N from leaves to be allocated to stem (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nresorpedveg_r         !<resorped N from leaves to be allocated to root (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nresorped_s            !<grid avg. resorped N from leaves to be allocated to stem (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nresorped_r            !<grid avg. resorped N from leaves to be allocated to root (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nre_allocveg_s2l       !<reallocated N from S to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nre_allocveg_r2l       !<reallocated N from R to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nre_alloc_s2l          !<grid avg. reallocated N from S to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nre_alloc_r2l          !<grid avg. reallocated N from R to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nlitrveg_l             !<leaf N litterfall (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nlitrveg_s             !<stem N litterfall (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nlitrveg_r             !<root N litterfall (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nlitr_l                !<grid avg. leaf N litterfall (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nlitr_s                !<grid avg. stem N litterfall (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nlitr_r                !<grid avg. root N litterfall (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: gl2bl_grass_nflux_gavg !<grid avg. N flux from ngleafmas to nbleafmas (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: gl2bl_grass_nflux      !<N flux from ngleafmas to nbleafmas (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: c2nveg_l               !<simulated C:N ratio for leaves (\f$g C/g N\f$)
real,intent(out), dimension(ilg,icc)     :: c2nveg_s               !<simulated C:N ratio for stem (\f$g C/g N\f$)
real,intent(out), dimension(ilg,icc)     :: c2nveg_r               !<simulated C:N ratio for roots (\f$g C/g N\f$)
real,intent(out), dimension(ilg,icc)     :: c2nveg_wp              !<simulated C:N ratio for the whole plant (\f$g C/g N\f$)
real,intent(out), dimension(ilg)         :: c2n_l                  !<grid avg. simulated C:N ratio for leaves (\f$g C/g N\f$)
real,intent(out), dimension(ilg)         :: c2n_s                  !<grid avg. simulated C:N ratio for stem (\f$g C/g N\f$)
real,intent(out), dimension(ilg)         :: c2n_r                  !<grid avg. simulated C:N ratio for roots (\f$g C/g N\f$)
real,intent(out), dimension(ilg)         :: c2n_wp                 !<grid avg. simulated C:N ratio for the whole plant (\f$g C/g N\f$)
real,intent(out), dimension(ilg,iccp1)   :: c2nveg_litr            !<simulated C:N ratio for litter mass (\f$g C/g N\f$)
real,intent(out), dimension(ilg)         :: c2n_litr               !<grid avg. simulated C:N ratio for litter mass (\f$g C/g N\f$)
real,intent(out), dimension(ilg,iccp1)   :: c2nveg_humus           !<simulated C:N ratio for humus mass (\f$g C/g N\f$)
real,intent(out), dimension(ilg)         :: c2n_humus              !<grid avg. simulated C:N ratio for humus mass (\f$g C/g N\f$)
real,intent(out), dimension(ilg,iccp1)   :: nhumtrsveg             !<N humification for individual PFTs + bare (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nhumtrs                !<grid avg. N humification from litter mass (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: nmineralveg_litr       !<N mineralization from litter pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: nmineralveg_humus      !<N mineralization from organic soil pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: nimmobilveg_nh4        !<N immobilization from NH4+ pool to soilnmas (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: nimmobilveg_no3        !<N immobilization from NO3- pool to soilnmas (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nmineral_litr          !<grid avg. N mineralization from litter pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nmineral_humus         !<grid avg. N mineralization from organic soil pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nimmobil_nh4           !<grid avg. N immobilization from NH4+ pool to soilnmas (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nimmobil_no3           !<grid avg. N immobilization from NO3- pool to soilnmas (\f$g N/m^2 day\f$)
!----- variables updated

real,intent(inout), dimension(ilg,iccp1) :: nh4_mass       !<ammonium mass for individual 9 pfts + bare (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,iccp1) :: no3_mass       !<nitrate mass for individual 9 pfts + bare (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg)       :: nh4_mass_g     !<grid avg. NH4 mass after being updated within n_processes (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg)       :: no3_mass_g     !<grid avg. NO3 mass after being updated within n_processes (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: ngleafmas      !<green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg)       :: ngleafmas_g    !<grid avg. green leaf nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: ngleafmas_ns   !<non-structural green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: ngleafmas_s    !<structural green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: nbleafmas      !<brown leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg)       :: nbleafmas_g    !<grid avg. brown leaf nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: nstemmass      !<stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg)       :: nstemmass_g    !<grid avg. stem nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: nstemmass_ns   !<non-structural stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: nstemmass_s    !<structural stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: nrootmass      !<root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg)       :: nrootmass_g    !<grid avg. root nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: nrootmass_ns   !<non-structural root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,icc)   :: nrootmass_s    !<structural root nitrogen mass for individual PFTs (\f$g N/m^2\f)
real,intent(inout), dimension(ilg,iccp1) :: nlitrmass      !<litter nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg)       :: nlitrmass_g    !<grid avg. litter nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg,iccp1) :: soilnmas       !<soil organic nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,intent(inout), dimension(ilg)       :: soilnmas_g     !<grid avg. soil organic nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)

!----- local variables

real :: temp, temp1, temp2, temp3, temp4
integer ::  use_spinfast
real :: ns2t_nleaf_ratio             !<ratio of non-structural to total N leaf pools for individual PFTs
real :: ns2t_nstem_ratio             !<ratio of non-structural to total N stem pools for individual PFTs
real :: ns2t_nroot_ratio             !<ratio of non-structural to total N root pools for individual PFTs
real,dimension(ilg)       :: ngleafmas_ns_g   !<grid avg. non-structural green leaf nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: ngleafmas_s_g    !<grid avg. structural green leaf nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: nstemmass_ns_g   !<grid avg. non-structural stem nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: nstemmass_s_g    !<grid avg. structural stem nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: nrootmass_ns_g   !<grid avg. non-structural root nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: nrootmass_s_g    !<grid avg. structural root nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: pno3_mass        !<previous nitrate mass before being updated (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1) :: pnh4_mass        !<previous ammonium mass before being updated (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: pngleafmas       !<previous green leaf nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pngleafmas_ns    !<previous non-structural green leaf nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pngleafmas_s     !<previous structural green leaf nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnbleafmas       !<previous brown leaf nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnstemmass       !<previous stem nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnstemmass_ns    !<previous non-structural stem nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnstemmass_s     !<previous structural stem nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnrootmass       !<previous root nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnrootmass_ns    !<previous non-structural root nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnrootmass_s     !<previous structural root nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: pnlitrmass       !<previous litter nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: psoilnmas        !<previous soil organic nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnh4_mass_g      !<previous grid avg. NH4+ mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pno3_mass_g      !<previous grid avg. NO3- mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pngleafmas_g     !<previous grid avg. green leaf nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pngleafmas_ns_g  !<previous grid avg. non-structural green leaf nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pngleafmas_s_g   !<previous grid avg. structural green leaf nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnbleafmas_g     !<previous grid avg. brown leaf nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnstemmass_g     !<previous grid avg. stem nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnstemmass_ns_g  !<previous grid avg. non-structural stem nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnstemmass_s_g   !<previous grid avg. structural stem nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnrootmass_g     !<previous grid avg. root nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnrootmass_ns_g  !<previous grid avg. non-structural root nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnrootmass_s_g   !<previous grid avg. structural root nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnlitrmass_g     !<previous grid avg. litter nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: psoilnmas_g      !<previous grid avg. soil organic nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: barefrac         !<bare fraction of each grid cell
real,dimension(ilg,iccp1) :: solctempavg      !<soil carbon pool temperature (K) averaged over the soil layers above nitdenitdpth
real,dimension(ilg,iccp1) :: denitveg         !<total denitrification outflux from no3_mass pool for individual PFTs + bareground (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: denit            !<grid avg. total denitrification outflux from NO3- pool (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: appl_fert_g      !<grid avg. applied nitrogen fertilizer (\f$g N /m^2 day\f$)
real,dimension(ilg,icc)   :: nuptakeveg_nh4   !<total nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: nuptake_nh4      !<grid avg. total nh4+ uptake (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: nuptakeveg_no3   !<total no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: nuptake_no3      !<grid avg. total no3- uptake (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: ndemandveg_l     !<leaf nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: ndemandveg_s     !<stem nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: ndemandveg_r     !<root nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: nntchveg_l       !<net change in ngleafmas_ns after allocation, re_allocation & resorption (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: nntchveg_s       !<net change in nstemmass_ns after allocation, re_allocation & resorption (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: nntchveg_r       !<net change in nrootmass_ns after allocation, re_allocation & resorption (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: nntch_l          !<grid avg. net change in ngleafmas_ns after allocation, re_allocation & resorption (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: nntch_s          !<grid avg. net change in nstemmass_ns after allocation, re_allocation & resorption (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: nntch_r          !<grid avg. net change in nrootmass_ns after allocation, re_allocation & resorption (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: ly_ngleafmasmax  !<last year maximum of the N gleafmas for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: ly_nstemmassmax  !<last year maximum of the N stemmass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: ly_nrootmassmax  !<last year maximum of the N rootmass for individual PFTs (\f$g N/m^2\f$)
! real,dimension(ilg,icc)   :: nlitrveg_s_ns    !<non-structural stem N litterfall (\f$g N/m^2 day\f$)
! real,dimension(ilg,icc)   :: nlitrveg_s_s     !<structural stem N litterfall (\f$g N/m^2 day\f$)
! real,dimension(ilg,icc)   :: nlitrveg_r_ns    !<non-structural root N litterfall (\f$g N/m^2 day\f$)
! real,dimension(ilg,icc)   :: nlitrveg_r_s     !<structural root N litterfall (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1):: nh4_mass_in    !<temporary variable to check the mass conservation of NH4+ pool (\f$g N/m^2\f$)
real,dimension(ilg,iccp1):: no3_mass_in    !<temporary variable to check the mass conservation of NO3- pool (\f$g N/m^2\f$)

!***************************************************************************************************************
temp = 0.0
temp1= 0.0
temp2= 0.0
temp3= 0.0
temp4= 0.0
use_spinfast= 1
ns2t_nleaf_ratio= 0.0
ns2t_nstem_ratio= 0.0
ns2t_nroot_ratio= 0.0


do 80 i= il1, il2
   barefrac(i)   = 1.0
   nh4_mass_g(i) = 0.0
   no3_mass_g(i) = 0.0
   pnh4_mass_g(i)= 0.0
   pno3_mass_g(i)= 0.0
   ngleafmas_g(i)= 0.0
   ngleafmas_ns_g(i) = 0.0
   ngleafmas_s_g(i)  = 0.0
   pngleafmas_g(i)   = 0.0
   pngleafmas_ns_g(i)= 0.0
   pngleafmas_s_g(i) = 0.0
   nbleafmas_g(i)    = 0.0
   pnbleafmas_g(i)   = 0.0
   nstemmass_g(i)    = 0.0
   nstemmass_ns_g(i) = 0.0
   nstemmass_s_g(i)  = 0.0
   pnstemmass_g(i)   = 0.0
   pnstemmass_ns_g(i)= 0.0
   pnstemmass_s_g(i) = 0.0
   nrootmass_g(i)    = 0.0
   nrootmass_ns_g(i) = 0.0
   nrootmass_s_g(i)  = 0.0
   pnrootmass_g(i)   = 0.0
   pnrootmass_ns_g(i)= 0.0
   pnrootmass_s_g(i) = 0.0
   nlitrmass_g(i) = 0.0
   pnlitrmass_g(i)= 0.0
   soilnmas_g(i)  = 0.0
   psoilnmas_g(i) = 0.0
   appl_fert_g(i) = 0.0
   nvol(i)   = 0.0
   nntch_l(i)= 0.0
   nntch_s(i)= 0.0
   nntch_r(i)= 0.0
   nleafns2s(i)= 0.0
   nstemns2s(i)= 0.0
   nrootns2s(i)= 0.0
   nre_alloc_s2l(i)= 0.0
   nre_alloc_r2l(i)= 0.0
   nresorped_s(i)  = 0.0
   nresorped_r(i)  = 0.0
   ndemand_wp(i)   = 0.0
   nuptake_nh4(i)  = 0.0
   nuptake_no3(i)  = 0.0
   nuptake_p_nh4(i)= 0.0
   nuptake_p_no3(i)= 0.0
   nlitr_l(i)  = 0.0
   nlitr_s(i)  = 0.0
   nlitr_r(i)  = 0.0
   nalloc_l(i) = 0.0
   nalloc_s(i) = 0.0
   nalloc_r(i) = 0.0
   nleach(i)   = 0.0
   nitrif(i)   = 0.0
   no_nit(i)   = 0.0
   n2o_nit(i)  = 0.0
   no_denit(i) = 0.0
   n2o_denit(i)= 0.0
   n2_denit(i) = 0.0
   no_nitdenit(i) = 0.0
   n2o_nitdenit(i)= 0.0
   denit(i)    = 0.0
   c2n_l(i)    = initial_c2n !0.0
   c2n_s(i)    = initial_c2n !0.0
   c2n_r(i)    = initial_c2n !0.0
   c2n_wp(i)   = initial_c2n !0.0
   c2n_litr(i) = initial_c2n !0.0
   c2n_humus(i)= initial_c2n !0.0
   nuptake_a_actl_nh4(i)= 0.0
   nuptake_a_actl_no3(i)= 0.0
   gl2bl_grass_nflux_gavg(i) = 0.0
   nhumtrs(i)       = 0.0
   nmineral_litr(i) = 0.0
   nmineral_humus(i)= 0.0
   nimmobil_nh4(i)  = 0.0
   nimmobil_no3(i)  = 0.0

   do 90 j= 1, iccp1
      appl_fert(i,j)   = 0.0
      ndep_amm(i,j)    = 0.0
      ndep_nit(i,j)    = 0.0
      nh4_mass_in(i,j) = 0.0
      no3_mass_in(i,j) = 0.0
      c2nveg_litr(i,j) = initial_c2n !0.0
      c2nveg_humus(i,j)= initial_c2n !0.0
      no_nitdenitveg(i,j)  = 0.0
      n2o_nitdenitveg(i,j) = 0.0

      if (j.le.icc) then
        pftkind = pftlist(j)
        nleafns2sveg(i,j)= 0.0
        nstemns2sveg(i,j)= 0.0
        nrootns2sveg(i,j)= 0.0
        nntchveg_l(i,j)  = 0.0
        nntchveg_s(i,j)  = 0.0
        nntchveg_r(i,j)  = 0.0
        c2nveg_l(i,j)    = initial_c2n !0.0
        c2nveg_s(i,j)    = initial_c2n !0.0
        c2nveg_r(i,j)    = initial_c2n !0.0
        c2nveg_wp(i,j)   = initial_c2n !0.0
        ly_ngleafmasmax(i,j) = 0.0
        ly_nstemmassmax(i,j) = 0.0
        ly_nrootmassmax(i,j) = 0.0

        ! c2n ratios are initially set to a large number to avoid zero ratios that might occur
        ! when initializing the model the very first time
        !if (fcancmx(i,j).gt.0.0) then

          !C:N for gleaf mass
          if (ngleafmas(i,j).gt.1.E-3 .and. lfstatus(i,j).ne.4 .and. 1000.*gleafmas(i,j).gt.1.E-3) then !to avoid large C:N for L during fall
                c2nveg_l(i,j)= gleafmas(i,j)*1000./ngleafmas(i,j)
          endif

          !C:N for stem mass
          if (pftkind .ne. 'GrassC3 ' .and. pftkind .ne. 'GrassC4 ') then
             if (nstemmass(i,j).gt.1.E-3 .and. 1000.*stemmass(i,j).gt.1.E-3) then
                c2nveg_s(i,j)= stemmass(i,j)*1000./nstemmass(i,j)
             endif
          endif

          !C:N for root mass
          if (nrootmass(i,j).gt.1.E-3 .and. 1000.*rootmass(i,j).gt.1.E-3) then
             c2nveg_r(i,j)= rootmass(i,j)*1000./nrootmass(i,j)
          endif

          !C:N for the whole plant
          temp1 = ngleafmas(i,j)+ nbleafmas(i,j)+ nstemmass(i,j)+ nrootmass(i,j)
          temp2 = 1000.*(gleafmas(i,j) + bleafmas(i,j) + stemmass(i,j) + rootmass(i,j))
          if (temp1.gt.1.E-3 .and. temp2.gt.1.E-3) then
             c2nveg_wp(i,j)=temp2/temp1
          endif
          temp1=0.0
          temp2=0.0

        !endif ! for fcancmx
      endif ! (j.le.icc)

      !C:N for litter mass
      if (nlitrmass(i,j).gt.1.E-3 .and. 1000.*litrmass(i,j).gt.1.E-3) then
         c2nveg_litr(i,j)= litrmass(i,j)*1000./nlitrmass(i,j)
      endif

      !C:N for humus mass
      if (soilnmas(i,j).gt.1.E-3 .and. 1000.*soilcmas(i,j).gt.1.E-3) then
         c2nveg_humus(i,j)= soilcmas(i,j)*1000./soilnmas(i,j)
      endif

90 continue
80 continue

!!Store Nitrogen pools to check the conservation of mass within balnit.f90,
!!knowing initial sizes of all pools and final sizes at the end of this subroutine.
!
do 100 j = 1, iccp1
    do 110 i = il1, il2
       pno3_mass(i,j) = no3_mass(i,j)  !<nitrate mass before being updated
       pnh4_mass(i,j) = nh4_mass(i,j)
       pnlitrmass(i,j)= nlitrmass(i,j)
       psoilnmas(i,j) = soilnmas(i,j)
       if (j.le.icc) then
          pngleafmas(i,j)   = ngleafmas(i,j)
          pngleafmas_ns(i,j)= ngleafmas_ns(i,j)
          pngleafmas_s(i,j) = ngleafmas_s(i,j)
          pnbleafmas(i,j)   = nbleafmas(i,j)
          pnstemmass(i,j)   = nstemmass(i,j)
          pnstemmass_ns(i,j)= nstemmass_ns(i,j)
          pnstemmass_s(i,j) = nstemmass_s(i,j)
          pnrootmass(i,j)   = nrootmass(i,j)
          pnrootmass_ns(i,j)= nrootmass_ns(i,j)
          pnrootmass_s(i,j) = nrootmass_s(i,j)
       endif
110 continue
100 continue

!--- Calculate and save grid average of the initial pools

do 120 i = il1, il2
    do 130 j = 1, icc
       pnh4_mass_g(i)    = pnh4_mass_g(i)    + pnh4_mass(i,j)    *fcancmx(i,j)
       pno3_mass_g(i)    = pno3_mass_g(i)    + pno3_mass(i,j)    *fcancmx(i,j)
       pngleafmas_g(i)   = pngleafmas_g(i)   + pngleafmas(i,j)   *fcancmx(i,j)
       pngleafmas_ns_g(i)= pngleafmas_ns_g(i)+ pngleafmas_ns(i,j)*fcancmx(i,j)
       pngleafmas_s_g(i) = pngleafmas_s_g(i) + pngleafmas_s(i,j) *fcancmx(i,j)
       pnbleafmas_g(i)   = pnbleafmas_g(i)   + pnbleafmas(i,j)   *fcancmx(i,j)
       pnstemmass_g(i)   = pnstemmass_g(i)   + pnstemmass(i,j)   *fcancmx(i,j)
       pnstemmass_ns_g(i)= pnstemmass_ns_g(i)+ pnstemmass_ns(i,j)*fcancmx(i,j)
       pnstemmass_s_g(i) = pnstemmass_s_g(i) + pnstemmass_s(i,j) *fcancmx(i,j)
       pnrootmass_g(i)   = pnrootmass_g(i)   + pnrootmass(i,j)   *fcancmx(i,j)
       pnrootmass_ns_g(i)= pnrootmass_ns_g(i)+ pnrootmass_ns(i,j)*fcancmx(i,j)
       pnrootmass_s_g(i) = pnrootmass_s_g(i) + pnrootmass_s(i,j) *fcancmx(i,j)
       pnlitrmass_g(i)   = pnlitrmass_g(i)   + pnlitrmass(i,j)   *fcancmx(i,j)
       psoilnmas_g(i)    = psoilnmas_g(i)    + psoilnmas(i,j)    *fcancmx(i,j)
       barefrac(i)       = barefrac(i)       - fcancmx(i,j)
130 continue
       pnh4_mass_g(i)  = pnh4_mass_g(i) + pnh4_mass(i,iccp1) *barefrac(i)
       pno3_mass_g(i)  = pno3_mass_g(i) + pno3_mass(i,iccp1) *barefrac(i)
       pnlitrmass_g(i) = pnlitrmass_g(i)+ pnlitrmass(i,iccp1)*barefrac(i)
       psoilnmas_g(i)  = psoilnmas_g(i) + psoilnmas(i,iccp1) *barefrac(i)
120 continue


!--- Biological Nitrogen Fixation (BNF) influx into nh4_mass pool

     call bnfix(il1,  il2, spinfast, thliq,  zbotw, tbar, isand, delzw, iday, iyear, sort, &
                THFC, THLW, fcancmx, nh4_mass, bnf, bnf_anthrop, bnf_natural, bnfveg)


!--- N Fertlizer and Deposition:
!--- Fertilizer influx only to the nh4_mass pool and N deposition influx into both nh4_mass and no3_mass pools
!--- For non-tropical regions fertilizer will be applied during spring and autumn equinoxes for > 30 degrees N/S
do 140 j = 1, icc
   do 150 i = il1, il2
      pftkind = pftlist(j)

      !northern hemisphere
      if ( (pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. radj(i).gt.pi/6. .and. &
                                              iday.ge.fertstd .and. iday.lt.fertend) then

          appl_fert(i,j)= nfertil(i)/abs(fertend-fertstd)

      !southern hemisphere
      elseif ( (pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. radj(i).lt.-pi/6. .and. &
                                                   (iday.ge.fertend .or. iday.lt.fertstd)) then

          appl_fert(i,j)= nfertil(i)/abs(fertend-fertstd)

      !tropics: fertilizer is applied all year round
      elseif ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. abs(radj(i)).le. pi/6.) then

          appl_fert(i,j)= nfertil(i)/365.

      endif

      !grid avg. daily applied fertilizer
      appl_fert_g(i)= appl_fert_g(i) + appl_fert(i,j)*fcancmx(i,j)


      !--- Updating nh4_mass(i,j) pool for fertilizer & deposition

      nh4_mass_in(i,j)= nh4_mass(i,j) !to check the balance
      nh4_mass(i,j)   = nh4_mass(i,j) + real(spinfast)*(appl_fert(i,j)+(0.5*ndeposit(i)/365.))

      if (nh4_mass(i,j).lt.0.0) then
          write(*,*)'nh4_mass lt zero in n_processes.f90 at i = ',i,' for pft=',j
          write(*,*)'nh4_mass(i,j)      = ',nh4_mass(i,j)
          write(*,*)'appl_fert(i,j)     = ',appl_fert(i,j)
          write(*,*)'0.5*ndeposit(i)/365= ',0.5*ndeposit(i)/365.
          call xit ('n_processes',-100)
      endif

      if (spinfast.eq.1 .and. ( nh4_mass_in(i,j) - nh4_mass(i,j) + appl_fert(i,j)   &
                                +(0.5*ndeposit(i)/365.)) .gt. ntolerance ) then
          write(*,*)'imbalance in NH4+ pool within the bnf subroutine at (i)=',i,'pft=',j
          !Note: j=10 is bareground
      endif


      !--- Updating no3_mass(i,j) pool for deposition
      no3_mass_in(i,j)= no3_mass(i,j) !to check the balance
      no3_mass(i,j)   = no3_mass(i,j) + real(spinfast)*(0.5*ndeposit(i)/365.)

      if (no3_mass(i,j).lt.0.0) then
          write(*,*)'no3_mass lt zero in n_processes.f90 at i = ',i,' for pft=',j
          write(*,*)'no3_mass(i,j)      = ',no3_mass(i,j)
          write(*,*)'0.5*ndeposit(i)/365= ',0.5*ndeposit(i)/365.
          call xit ('n_processes',-200)
      endif

      if (spinfast.eq.1 .and. ( no3_mass_in(i,j) - no3_mass(i,j) +(0.5*ndeposit(i)/365.)) .gt. ntolerance ) then
          write(*,*)'imbalance in NO3- pool within the bnf subroutine at (i)=',i,'pft=',j !j=10 is bareground
          call xit ('n_processes',-300)
      endif

      ndep_amm(i,j) = 0.5*ndeposit(i)/365.
      ndep_nit(i,j) = 0.5*ndeposit(i)/365.

150  continue
140  continue


!--- NH3 volatilization from the NH4+ (i.e., ammonium) pool

     call volatilnh3(il1, il2, spinfast, tbar, CFLUX_GA, USTARBS_GA, soilPH,   &
     nh4_mass, nvolveg)


!--- Nitrification

     call nitrific(il1, il2, spinfast, zbotw, tbar, thliq, thice, thpor, THFC, &
     fcancmx, delzw, sort, isand, ipeatland, nh4_mass, no3_mass, solctempavg,  &
     nitrifveg, no_nitveg, n2o_nitveg)

!--- Denitrification

     call denitrific(il1, il2, spinfast, zbotw, isand, tbar, thliq, THFC, THLW,&
     solctempavg, no_nitveg, n2o_nitveg, no3_mass, no_denitveg, n2o_denitveg,  &
     n2_denitveg, denitveg)

!--- Leaching

    call leaching(il1, il2, spinfast, ROFB, no3_mass, nleachveg)

!--- Nitrogen uptake by vegetation

     call nuptake(il1, il2, spinfast, sort, nol2pfts, fcancmx, deltat, zbotw,  &
     delzw, thliq, rootdpth, QFC, ntchlveg, ntchsveg, ntchrveg, gleafmas,      &
     stemmass, rootmass, ngleafmas, nstemmass, lfstatus, iday, afrleaf_redu_nh,&
     afrleaf_redu_sh, nrootmass, nh4_mass, no3_mass, ndemandveg_l,ndemandveg_s,&
     ndemandveg_r, ndemandveg_wp, nuptakeveg_p_nh4, nuptakeveg_p_no3,          &
     nuptakeveg_a_actl_nh4, nuptakeveg_a_actl_no3, nuptakeveg_nh4, nuptakeveg_no3)

!--- Nitrogen allocation to different plant's components

     call nallocate(il1, il2, fcancmx, spinfast, lfstatus, sort, ndemandveg_l, &
     ndemandveg_s, ndemandveg_r, ndemandveg_wp, nuptakeveg_p_nh4,              &
     nuptakeveg_nh4, nuptakeveg_p_no3, nuptakeveg_no3, tltrleaf, deltat,       &
     gleafmas, gleafmas_ns, re_alloc_sr2l, ailcg, lfthrs,radj, iday, c2nveg_l, &
     c2nveg_s, c2nveg_r, leafns2s, stemns2s, rootns2s, ntchlveg, ntchsveg,     &
     ntchrveg, ngleafmas, ngleafmas_ns, ngleafmas_s, nstemmass, nstemmass_ns,  &
     nstemmass_s, nrootmass, nrootmass_ns, nrootmass_s, nntchveg_l, nntchveg_s,&
     nntchveg_r, nallocveg_l, nallocveg_s, nallocveg_r, nresorpedveg_s,        &
     nresorpedveg_r, nre_allocveg_s2l, nre_allocveg_r2l)

!--- Nitrogen litterfall from L, S, and R pools

     call nlitter(il1, il2, sort, fcancmx, spinfast, lfstatus, deltat,tltrleaf,&
     tltrstem, tltrroot, gl2bl_grass_cflux, bl2ltr_grass_cflux, gleafmas,      &
     bleafmas, stemmass, rootmass, c2nveg_l, ngleafmas, ngleafmas_ns,          &
     ngleafmas_s, nbleafmas, nstemmass, nstemmass_ns, nstemmass_s, nrootmass,  &
     nrootmass_ns, nrootmass_s, nlitrmass, gl2bl_grass_nflux, nlitrveg_l,      &
     nlitrveg_s,  nlitrveg_r)


!--- Nitrogen humification from nlitter pool to humus pool

     call nhumific(il1, il2, sort, fcancmx, spinfast, deltat, humtrsvg,        &
     c2nveg_litr, nlitrmass, soilnmas, nhumtrsveg)


!--- Nitrogen Mineralization & Immobilization

     call nmineralimm(il1, il2, spinfast, soilcmas, c2nveg_litr, c2nveg_humus, &
     ltrestep, screstep, nlitrmass, soilnmas, nh4_mass, no3_mass,              &
     nmineralveg_litr, nmineralveg_humus, nimmobilveg_nh4, nimmobilveg_no3)


! ---Updating NH4+ & NO3- Pools
! 
! do 160 j= 1, iccp1
!    do 170 i = il1, il2

      ! nh4_mass(i,j)= nh4_mass(i,j) + real(spinfast)*(  &!appl_fert(i,j)           &
      !                                                !   (0.5*ndeposit(i)/365.)   &
      !                                                ! + bnfveg(i,j)              &
      !                                                ! - nvolveg(i,j)             &
      !                                                !- nitrifveg(i,j)           &
      !                                                !- no_nitveg(i,j)           &
      !                                                !- n2o_nitveg(i,j)          &
      !                                                + nmineralveg_litr(i,j)    &
      !                                                + nmineralveg_humus(i,j)   &
      !                                                - nimmobilveg_nh4(i,j))

      ! no3_mass(i,j)= no3_mass(i,j) + real(spinfast)*( &!(0.5*ndeposit(i)/365.)     &
      !                                                !nitrifveg(i,j)           &
      !                                                !- denitveg(i,j)            &
      !                                                !- nleachveg(i,j)           &
      !                                                - nimmobilveg_no3(i,j))

       ! if (j.le.icc) then
       !     nh4_mass(i,j) = nh4_mass(i,j) - real(spinfast)*(nuptakeveg_nh4(i,j))
       !     no3_mass(i,j) = no3_mass(i,j) - real(spinfast)*(nuptakeveg_no3(i,j))
       ! endif

      ! ndep_amm(i,j) = 0.5*ndeposit(i)/365.
      ! ndep_nit(i,j) = 0.5*ndeposit(i)/365.

      ! if (nh4_mass(i,j).lt.0.0) then
      !    ! write(*,*)'nh4_mass lt zero at i = ',i,' for pft=',j
      !    ! write(*,*)'nh4_mass(i,j)         = ',nh4_mass(i,j)
      !    ! write(*,*)'appl_fert(i,j)        = ',appl_fert(i,j)
      !    ! write(*,*)'0.5*ndeposit(i)/365   = ',0.5*ndeposit(i)/365.
      !    ! write(*,*)'bnfveg(i,j)           = ',bnfveg(i,j)
      !    ! write(*,*)'nvolveg(i,j)          = ',nvolveg(i,j)
      !    ! write(*,*)'nitrifveg(i,j)        = ',nitrifveg(i,j)
      !    ! write(*,*)'no_nitveg(i,j)        = ',no_nitveg(i,j)
      !    ! write(*,*)'n2o_nitveg(i,j)       = ',n2o_nitveg(i,j)
      !    ! write(*,*)'nmineralveg_litr(i,j) = ',nmineralveg_litr(i,j)
      !    ! write(*,*)'nmineralveg_humus(i,j)= ',nmineralveg_humus(i,j)
      !    ! write(*,*)'nimmobilveg_nh4(i,j)  = ',nimmobilveg_nh4(i,j)
      !    temp  = real(spinfast)*( nvolveg(i,j) + nitrifveg(i,j) + no_nitveg(i,j) + n2o_nitveg(i,j) &
      !                             +nimmobilveg_nh4(i,j))
      !    if (j.le.icc) then
      !       !write(*,*)'nuptakeveg_nh4(i,j)= ',nuptakeveg_nh4(i,j)
      !       temp = temp + real(spinfast)*nuptakeveg_nh4(i,j)
      !       nuptakeveg_nh4(i,j) = nuptakeveg_nh4(i,j) - nuptakeveg_nh4(i,j)*abs(nh4_mass(i,j)/temp)
      !    endif
      !
      !    nvolveg(i,j)   = nvolveg(i,j)   - nvolveg(i,j)   *abs(nh4_mass(i,j)/temp)
      !    nitrifveg(i,j) = nitrifveg(i,j) - nitrifveg(i,j) *abs(nh4_mass(i,j)/temp)
      !    no_nitveg(i,j) = no_nitveg(i,j) - no_nitveg(i,j) *abs(nh4_mass(i,j)/temp)
      !    n2o_nitveg(i,j)= n2o_nitveg(i,j)- n2o_nitveg(i,j)*abs(nh4_mass(i,j)/temp)
      !    nimmobilveg_nh4(i,j)= nimmobilveg_nh4(i,j) - nimmobilveg_nh4(i,j)*abs(nh4_mass(i,j)/temp)
      !    nh4_mass(i,j)  = 0.0
      !    temp = 0.0
      ! endif
      ! if (no3_mass(i,j).lt.0.0) then
      !     ! write(*,*)'no3_mass lt zero at i  = ',i,' for pft=',j
      !    ! write(*,*)'no3_mass(i,j)          = ',no3_mass(i,j)
      !    ! write(*,*)'0.5*ndeposit(i)/365.   = ',0.5*ndeposit(i)/365.
      !    ! write(*,*)'nitrifveg(i,j)         = ',nitrifveg(i,j)
      !    ! write(*,*)'denitveg(i,j)          = ',denitveg(i,j)
      !    ! write(*,*)'nleachveg(i,j)         = ',nleachveg(i,j)
      !    ! write(*,*)'nimmobilveg_no3(i,j)   = ',nimmobilveg_no3(i,j)
      !    temp = real(spinfast)*(denitveg(i,j) + nleachveg(i,j) + nimmobilveg_no3(i,j))
      !    if (j.le.icc) then
      !        !write(*,*)'nuptakeveg_no3(i,j)= ',nuptakeveg_no3(i,j)
      !        temp = temp + real(spinfast)*nuptakeveg_no3(i,j)
      !        nuptakeveg_no3(i,j) = nuptakeveg_no3(i,j) - nuptakeveg_no3(i,j)*abs(no3_mass(i,j)/temp)
      !    endif
      !
      !    denitveg(i,j)  = denitveg(i,j) - denitveg(i,j) *abs(no3_mass(i,j)/temp)
      !    nleachveg(i,j) = nleachveg(i,j)- nleachveg(i,j)*abs(no3_mass(i,j)/temp)
      !    nimmobilveg_no3(i,j)= nimmobilveg_no3(i,j) - nimmobilveg_no3(i,j)*abs(no3_mass(i,j)/temp)
      !    no3_mass(i,j)  = 0.0
      !    temp = 0.0
      ! endif
!
! 170 continue
! 160 continue

!---Updating vegetation nitrogen pools
!
! do 180 j= 1, icc
!    pftkind = pftlist(j)
!    do 190 i = il1, il2

!--- N GREEN & BROWN LEAF MASSES

     ! if (ngleafmas(i,j).gt.0.0)  ns2t_nleaf_ratio = ngleafmas_ns(i,j)/ngleafmas(i,j)
     ! !N flux from non-structural L pool to its structural counterpart
     ! if (nntchveg_l(i,j).gt.0.0) nleafns2sveg(i,j)= 16. * nntchveg_l(i,j) * &
     !                                                max(0.,ns2t_nleaf_ratio-min_ns2t_l(sort(j)))
     !
     !
     ! !A) preventing -ve ngleafmas_ns(i,j) resulting from -ve nntchveg_l(i,j) during fall season for dcd trees
     ! if (lfstatus(i,j).eq.3 .and. (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' .or. pftkind == 'NdlDcTr ') &
     !                                                                            .and. ngleafmas(i,j).gt.0.0) then
     !
     !    !if it is fall for dcd species, L netchange (i.e., nntchveg_l) represents resorption and we cannot
     !    !take it out of NS pool alone. It needs to come out of both S and NS nitrogen pools.
     !    ngleafmas_ns(i,j)= ngleafmas_ns(i,j) - nleafns2sveg(i,j) + nntchveg_l(i,j)*(ngleafmas_ns(i,j)/ngleafmas(i,j))
     !    ngleafmas_s(i,j) = ngleafmas_s(i,j)  + nleafns2sveg(i,j) + nntchveg_l(i,j)*(ngleafmas_s(i,j)/ngleafmas(i,j))
     !
     ! !B) preventing -ve ngleafmas_ns(i,j) when nntchveg_l(i,j) & nleafns2sveg(i,j) are both +ve
     ! !   and nntchveg_l(i,j) .lt. nleafns2sveg(i,j)
     ! elseif (nntchveg_l(i,j).gt.0.0 .and. nntchveg_l(i,j).lt.nleafns2sveg(i,j)) then
     !
     !    nleafns2sveg(i,j)= nntchveg_l(i,j)
     !    ngleafmas_ns(i,j)= ngleafmas_ns(i,j) - nleafns2sveg(i,j) + nntchveg_l(i,j)
     !    ngleafmas_s(i,j) = ngleafmas_s(i,j)  + nleafns2sveg(i,j)
     !
     ! !C) preventing -ve ngleafmas_ns(i,j) when ntchlveg(i,j) is -ve & ncrespveg_l(i,j) is non-zero
     ! elseif (lfstatus(i,j).eq.3 .and. ntchlveg(i,j).lt.0.0 .and. nntchveg_l(i,j).lt.0.0 .and. &
     !                              nleafns2sveg(i,j).eq.0.0 .and. ngleafmas(i,j).ne.0.0) then
     !
     !    ngleafmas_ns(i,j)= ngleafmas_ns(i,j) - nleafns2sveg(i,j) + nntchveg_l(i,j)*(ngleafmas_ns(i,j)/ngleafmas(i,j))
     !    ngleafmas_s(i,j) = ngleafmas_s(i,j)  + nleafns2sveg(i,j) + nntchveg_l(i,j)*(ngleafmas_s(i,j)/ngleafmas(i,j))
     !
     ! !D) normal situation
     ! else
     !
     !    ngleafmas_ns(i,j)= ngleafmas_ns(i,j) - nleafns2sveg(i,j) + nntchveg_l(i,j)
     !    ngleafmas_s(i,j) = ngleafmas_s(i,j)  + nleafns2sveg(i,j)
     !
     ! endif
     !
     ! ngleafmas(i,j) = ngleafmas_ns(i,j) + ngleafmas_s(i,j)

     ! ! check for pool sizes here and crash if -ve
     ! if (ngleafmas_ns(i,j).lt.0.0 .or. ngleafmas_s(i,j).lt.0.0 .or. ngleafmas(i,j).lt.0.0) then
     !     write(*,*)'ngleafmas/_ns/s lt zero at i=',i,' for pft=',j
     !     write(*,*)'ngleafmas(i,j)   = ',ngleafmas(i,j)
     !     write(*,*)'ngleafmas_ns(i,j)= ',ngleafmas_ns(i,j)
     !     write(*,*)'ngleafmas_s(i,j) = ',ngleafmas_s(i,j)
     !     write(*,*)'nntchveg_l(i,j)  = ',nntchveg_l(i,j)
     !     write(*,*)'nleafns2sveg(i,j)= ',nleafns2sveg(i,j)
     !     call xit ('nprocesses',-100)
     ! endif


      !updating for brown leaf (for grasses) and leaf litter for other pfts
      !nlitrveg_l(i,j) = min(nlitrveg_l(i,j),ngleafmas(i,j)) !ngleafmas(i,j) is uptade above but nlitrveg_l(i,j) has been
                                                            !calculated using previous day ngleafmas(i,j) thus needs to be
                                                            !adjusted here to prevent -ve ngleafmas(i,j)
      ! if (ngleafmas(i,j).ne.0.0) then
      !    if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
      !          ngleafmas_ns(i,j)= ngleafmas_ns(i,j)- gl2bl_grass_nflux(i,j)*(ngleafmas_ns(i,j)/ngleafmas(i,j))
      !          ngleafmas_s(i,j) = ngleafmas_s(i,j) - gl2bl_grass_nflux(i,j)*(ngleafmas_s(i,j)/ngleafmas(i,j))
      !          nbleafmas(i,j)   = nbleafmas(i,j)   + gl2bl_grass_nflux(i,j) - nlitrveg_l(i,j)
      !
      !    else !trees and crops
      !          ngleafmas_ns(i,j)= ngleafmas_ns(i,j)- nlitrveg_l(i,j)*(ngleafmas_ns(i,j)/ngleafmas(i,j))
      !          ngleafmas_s(i,j) = ngleafmas_s(i,j) - nlitrveg_l(i,j)*(ngleafmas_s(i,j)/ngleafmas(i,j))
      !          nbleafmas(i,j)   = 0.0
      !    endif
      ! endif
      !
      ! ngleafmas(i,j)   = ngleafmas_ns(i,j) + ngleafmas_s(i,j)

      ! if (ngleafmas_ns(i,j).lt.0.0 .or. ngleafmas_s(i,j).lt.0.0 .or. ngleafmas(i,j).lt.0.0) then
      !     write(*,*)'ngleafmas/_ns/s lt zero at i=',i,' for pft=',j
      !     ! write(*,*)'ngleafmas(i,j)   = ',ngleafmas(i,j)
      !     ! write(*,*)'ngleafmas_ns(i,j)= ',ngleafmas_ns(i,j)
      !     ! write(*,*)'ngleafmas_s(i,j) = ',ngleafmas_s(i,j)
      !     ! write(*,*)'nntchveg_l(i,j)  = ',nntchveg_l(i,j)
      !     ! write(*,*)'nleafns2sveg(i,j)= ',nleafns2sveg(i,j)
      !     ! write(*,*)'nlitrveg_l(i,j)  = ',nlitrveg_l(i,j)
      !     call xit ('nprocesses',-200)
      ! endif


! !---- Crops get harvested and spinfast>1 does not work for them. Therefore we make spinfast=1 for crops' S & R pools
! !----     For now we skip spifast>1 for grasses as well as.
! if (pftkind == 'CropC3 ' .or. pftkind == 'CropC4 ' .or. pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
!    use_spinfast = 1
! else
!    use_spinfast = spinfast
! endif

!--- NSTEMMASS
!      if (nstemmass(i,j).gt.0.0)  ns2t_nstem_ratio = nstemmass_ns(i,j)/nstemmass(i,j)
      ! N flux from non-structural S pool to its structural counterpart
      ! if (nntchveg_s(i,j).gt.0.0) nstemns2sveg(i,j)= 16. * nntchveg_s(i,j) * &
      !                                                max(0.,ns2t_nstem_ratio-min_ns2t_s(sort(j)))

      ! !A) preventing -ve nstemmass_ns(i,j) resulting from -ve nntchveg_s(i,j) & zero nstemns2sveg(i,j)
      ! if (nntchveg_s(i,j).lt.0.0 .and. nstemns2sveg(i,j).eq.0.0 .and. nstemmass(i,j).gt.0.0 .and. &
      !      (nstemmass_ns(i,j)+real(use_spinfast)*(-nstemns2sveg(i,j)+nntchveg_s(i,j))).lt.0.0)  then
      !
      !     nstemmass_ns(i,j)= nstemmass_ns(i,j) + real(use_spinfast)*(- nstemns2sveg(i,j) + nntchveg_s(i,j)*(nstemmass_ns(i,j)/nstemmass(i,j)))
      !     nstemmass_s(i,j) = nstemmass_s(i,j)  + real(use_spinfast)*( nstemns2sveg(i,j) + nntchveg_s(i,j)*(nstemmass_s(i,j)/nstemmass(i,j)))
      !
      ! !B) preventing -ve nstemmass_ns(i,j) when nntchveg_s(i,j) & nstemns2sveg(i,j) are both +ve
      ! !   and nntchveg_s(i,j) is .lt. nstemns2sveg(i,j)
      ! elseif (nntchveg_s(i,j).gt.0.0 .and. nntchveg_s(i,j).lt.nstemns2sveg(i,j)) then
      !
      !    nstemns2sveg(i,j)= nntchveg_s(i,j)
      !    nstemmass_ns(i,j)= nstemmass_ns(i,j) + real(use_spinfast)*(- nstemns2sveg(i,j) + nntchveg_s(i,j))
      !    nstemmass_s(i,j) = nstemmass_s(i,j)  + real(use_spinfast)*( nstemns2sveg(i,j))
      !
      ! !C) normal situation
      ! else
      !
      !    nstemmass_ns(i,j)= nstemmass_ns(i,j) + real(use_spinfast)*(- nstemns2sveg(i,j) + nntchveg_s(i,j))
      !    nstemmass_s(i,j) = nstemmass_s(i,j)  + real(use_spinfast)*( nstemns2sveg(i,j))
      !
      ! endif
      !
      ! nstemmass(i,j) = nstemmass_ns(i,j) + nstemmass_s(i,j)

      ! !--- updating for nlitrveg_s
      ! if (nstemmass(i,j).ne.0.0) then
      !
      !    temp1 = real(use_spinfast)*nlitrveg_s(i,j)*(nstemmass_ns(i,j)/nstemmass(i,j))
      !    temp2 = real(use_spinfast)*nlitrveg_s(i,j)*(nstemmass_s(i,j)/nstemmass(i,j))
      !
      !    ! normal situation
      !    if ( (nstemmass_ns(i,j)-temp1).ge.0.0 .and. (nstemmass_s(i,j)-temp2).ge.0.0 ) then
      !
      !       nstemmass_ns(i,j)= nstemmass_ns(i,j) - temp1
      !       nstemmass_s(i,j) = nstemmass_s(i,j)  - temp2
      !
      !    ! preventing -ve nstemmass_ns(i,j)
      !    elseif ( (nstemmass_ns(i,j)-temp1).lt.0.0 .and. (nstemmass_s(i,j)-temp2).ge.0.0 ) then
      !
      !       temp3 = nstemmass_ns(i,j)/real(use_spinfast)
      !       !temp2 is what was meant to come out of S pool
      !       nlitrveg_s(i,j) = (temp2/real(use_spinfast)) + temp3
      !
      !       nstemmass_ns(i,j)= nstemmass_ns(i,j) - temp3*real(use_spinfast) !same as nstemmass_ns(i,j)= 0.0
      !       nstemmass_s(i,j) = nstemmass_s(i,j)  - temp2
      !       temp3 = 0.0
      !
      !    ! preventing -ve nstemmass_s(i,j)
      !    elseif ( (nstemmass_ns(i,j)-temp1).ge.0.0 .and. (nstemmass_s(i,j)-temp2).lt.0.0) then
      !
      !       temp3 = nstemmass_s(i,j)/real(use_spinfast)
      !       !temp1 is what was meant to come out of NS pool
      !       nlitrveg_s(i,j) = (temp1/real(use_spinfast)) + temp3
      !
      !       nstemmass_ns(i,j)= nstemmass_ns(i,j) - temp1
      !       nstemmass_s(i,j) = nstemmass_s(i,j)  - temp3*real(use_spinfast) !same as nstemmass_s(i,j)= 0.0
      !       temp3 = 0.0
      !
      !    ! preventing -ve nstemmass_ns(i,j) & nstemmass_s(i,j)
      !    elseif ( (nstemmass_ns(i,j)-temp1).lt.0.0 .and. (nstemmass_s(i,j)-temp2).lt.0.0) then
      !
      !       temp3 = nstemmass_ns(i,j)/real(use_spinfast)
      !       temp4 = nstemmass_s(i,j)/real(use_spinfast)
      !       nlitrveg_s(i,j) = temp3 + temp4
      !
      !       nstemmass_ns(i,j)= nstemmass_ns(i,j) - temp3*real(use_spinfast) !same as nstemmass_ns(i,j)= 0.0
      !       nstemmass_s(i,j) = nstemmass_s(i,j)  - temp4*real(use_spinfast) !same as nstemmass_s(i,j) = 0.0
      !       temp3 = 0.0
      !       temp4 = 0.0
      !
      !    endif
      !
      !    temp1 = 0.0
      !    temp2 = 0.0
      !
      !    nstemmass(i,j) = nstemmass_ns(i,j) + nstemmass_s(i,j)
      !
      ! endif ! for nstemmass(i,j)


      ! !--- check for pool sizes here and crash if -ve
      ! if (nstemmass_ns(i,j).lt.0.0 .or. nstemmass_s(i,j).lt.0.0 .or. nstemmass(i,j).lt.0.0) then
      !     write(*,*)'nstemmass/_ns/s lt zero at i=',i,' for pft=',j
      !     write(*,*)'nstemmass(i,j)   = ',nstemmass(i,j)
      !     write(*,*)'nstemmass_ns(i,j)= ',nstemmass_ns(i,j)
      !     write(*,*)'nstemmass_s(i,j) = ',nstemmass_s(i,j)
      !     write(*,*)'nntchveg_s(i,j)  = ',nntchveg_s(i,j)
      !     write(*,*)'nstemns2sveg(i,j)= ',nstemns2sveg(i,j)
      !     write(*,*)'nlitrveg_s(i,j)  = ',nlitrveg_s(i,j)*(nstemmass_s(i,j)/nstemmass(i,j))
      !     call xit ('nprocesses',-300)
      ! endif


!--- NROOTMASS
      !
      ! if (nrootmass(i,j).gt.0.0)  ns2t_nroot_ratio = nrootmass_ns(i,j)/nrootmass(i,j)
      !
      ! if (nntchveg_r(i,j).gt.0.0) nrootns2sveg(i,j)= 16. * nntchveg_r(i,j) * &
      !                                                max(0.,ns2t_nroot_ratio-min_ns2t_r(sort(j)))
      !
      ! !A) preventing -ve nrootmass_ns(i,j) resulting from -ve nntchveg_r(i,j) & zero nrootns2sveg(i,j)
      ! if (nntchveg_r(i,j).lt.0.0 .and. nrootns2sveg(i,j).eq.0.0 .and. nrootmass(i,j).gt.0.0 .and. &
      !     (nrootmass_ns(i,j)+real(use_spinfast)*(-nrootns2sveg(i,j)+nntchveg_r(i,j))).lt.0.0 ) then
      !
      !
      !       if ( abs(real(use_spinfast)*nntchveg_r(i,j)).lt.nrootmass(i,j) ) then
      !         nrootmass_ns(i,j)= nrootmass_ns(i,j) + real(use_spinfast)*(- nrootns2sveg(i,j) + nntchveg_r(i,j)*(nrootmass_ns(i,j)/nrootmass(i,j)))
      !         nrootmass_s(i,j) = nrootmass_s(i,j)  + real(use_spinfast)*( nrootns2sveg(i,j) + nntchveg_r(i,j)*(nrootmass_s(i,j)/nrootmass(i,j)))
      !       else
      !         nrootmass_ns(i,j)= nrootmass_ns(i,j) + 1.0*(- nrootns2sveg(i,j) + nntchveg_r(i,j)*(nrootmass_ns(i,j)/nrootmass(i,j)))
      !         nrootmass_s(i,j) = nrootmass_s(i,j)  + 1.0*( nrootns2sveg(i,j) + nntchveg_r(i,j)*(nrootmass_s(i,j)/nrootmass(i,j)))
      !       endif
      !
      ! !B) preventing -ve nrootmass_ns(i,j) when nntchveg_r(i,j) & nrootns2sveg(i,j) are both +ve
      ! !   and nntchveg_r(i,j) is .lt. nrootns2sveg(i,j)
      ! elseif (nntchveg_r(i,j).gt.0.0 .and. nntchveg_r(i,j).lt.nrootns2sveg(i,j)) then
      !
      !   nrootns2sveg(i,j)= nntchveg_r(i,j)
      !   nrootmass_ns(i,j)= nrootmass_ns(i,j) + real(use_spinfast)*(- nrootns2sveg(i,j) + nntchveg_r(i,j))
      !   nrootmass_s(i,j) = nrootmass_s(i,j)  + real(use_spinfast)*( nrootns2sveg(i,j))
      !
      ! !C) normal situation
      ! else
      !
      !   nrootmass_ns(i,j)= nrootmass_ns(i,j) + real(use_spinfast)*(- nrootns2sveg(i,j) + nntchveg_r(i,j))
      !   nrootmass_s(i,j) = nrootmass_s(i,j)  + real(use_spinfast)*( nrootns2sveg(i,j))
      !
      ! endif
      !
      ! nrootmass(i,j) = nrootmass_ns(i,j) + nrootmass_s(i,j)

      ! !--- updating for nlitrveg_r
      ! if (nrootmass(i,j).ne.0.0) then
      !
      !    temp1 = real(use_spinfast)*nlitrveg_r(i,j)*(nrootmass_ns(i,j)/nrootmass(i,j))
      !    temp2 = real(use_spinfast)*nlitrveg_r(i,j)*(nrootmass_s(i,j)/nrootmass(i,j))
      !
      !    ! normal situation
      !    if ( (nrootmass_ns(i,j)-temp1).ge.0.0 .and. (nrootmass_s(i,j)-temp2).ge.0.0 ) then
      !
      !       nrootmass_ns(i,j)= nrootmass_ns(i,j) - temp1
      !       nrootmass_s(i,j) = nrootmass_s(i,j)  - temp2
      !
      !    ! preventing -ve nrootmass_ns(i,j)
      !    elseif ( (nrootmass_ns(i,j)-temp1).lt.0.0 .and. (nrootmass_s(i,j)-temp2).ge.0.0 ) then
      !
      !       temp3 = nrootmass_ns(i,j)/real(use_spinfast)
      !       !temp2 is what was meant to come out of S pool
      !       nlitrveg_r(i,j) = (temp2/real(use_spinfast)) + temp3
      !
      !       nrootmass_ns(i,j)= nrootmass_ns(i,j) - temp3*real(use_spinfast) !same as nrootmass_ns(i,j)= 0.0
      !       nrootmass_s(i,j) = nrootmass_s(i,j)  - temp2
      !       temp3 = 0.0
      !
      !    ! preventing -ve nrootmass_s(i,j)
      !    elseif ( (nrootmass_ns(i,j)-temp1).ge.0.0 .and. (nrootmass_s(i,j)-temp2).lt.0.0) then
      !
      !       temp3 = nrootmass_s(i,j)/real(use_spinfast)
      !       !temp1 is what was meant to come out of NS pool
      !       nlitrveg_r(i,j) = (temp1/real(use_spinfast)) + temp3
      !
      !       nrootmass_ns(i,j)= nrootmass_ns(i,j) - temp1
      !       nrootmass_s(i,j) = nrootmass_s(i,j)  - temp3*real(use_spinfast) !same as nrootmass_s(i,j)= 0.0
      !       temp3 = 0.0
      !
      !    ! preventing -ve nrootmass_ns(i,j) & nrootmass_s(i,j)
      !    elseif ( (nrootmass_ns(i,j)-temp1).lt.0.0 .and. (nrootmass_s(i,j)-temp2).lt.0.0) then
      !
      !       temp3 = nrootmass_ns(i,j)/real(use_spinfast)
      !       temp4 = nrootmass_s(i,j)/real(use_spinfast)
      !       nlitrveg_r(i,j) = temp3 + temp4
      !
      !       nrootmass_ns(i,j)= nrootmass_ns(i,j) - temp3*real(use_spinfast) !same as nrootmass_ns(i,j)= 0.0
      !       nrootmass_s(i,j) = nrootmass_s(i,j)  - temp4*real(use_spinfast) !same as nrootmass_s(i,j) = 0.0
      !       temp3 = 0.0
      !       temp4 = 0.0
      !
      !    endif
      !
      !    temp1 = 0.0
      !    temp2 = 0.0
      !
      !    nrootmass(i,j) = nrootmass_ns(i,j) + nrootmass_s(i,j)
      !
      ! endif ! for nrootmass(i,j)
     !
     ! !--- check for pool sizes here and crash if -ve
     ! if (nrootmass_ns(i,j).lt.0.0 .or. nrootmass_s(i,j).lt.0.0 .or. nrootmass(i,j).lt.0.0) then
     !     write(*,*)'nrootmass/_ns/s lt zero at i=',i,' for pft=',j
     !     write(*,*)'nrootmass(i,j)   = ',nrootmass(i,j)
     !     write(*,*)'nrootmass_ns(i,j)= ',nrootmass_ns(i,j)
     !     write(*,*)'nrootmass_s(i,j) = ',nrootmass_s(i,j)
     !     write(*,*)'nntchveg_r(i,j)  = ',nntchveg_r(i,j)
     !     write(*,*)'nrootns2sveg(i,j)= ',nrootns2sveg(i,j)
     !     write(*,*)'nlitrveg_r(i,j)  = ',nlitrveg_r(i,j)
     !     call xit ('nprocesses',-400)
     ! endif
!
! 190 continue
! 180 continue

!--- NITROGEN LITTER MASS
!
! do 240 i = il1, il2
!    do 250 j= 1, iccp1
!      ! if (j.le.icc)then
!      !     nlitrmass(i,j) =  nlitrmass(i,j) - nmineralveg_litr(i,j) !& - nhumtrsveg(i,j) &
!      !                                       !&
!      !                                      !+ nlitrveg_l(i,j) &
!      !                                      !+ nlitrveg_s(i,j) &
!      !                                      !+ nlitrveg_r(i,j) &
!      !
!      !
!      ! else
!      !     nlitrmass(i,j) =  nlitrmass(i,j) &!- nhumtrsveg(i,j) &
!      !                                      - nmineralveg_litr(i,j)
!      ! endif
!
!      ! if (nlitrmass(i,j).lt.0.0) then
!      !    write(*,*)'nlitrmass lt zero at i = ',i,' for pft=',j
!      !    write(*,*)'nlitrmass(i,j)       = ',nlitrmass(i,j)
!      !    if (j.le.icc) then
!      !      write(*,*)'nlitrveg_l(i,j)      = ',nlitrveg_l(i,j)
!      !      write(*,*)'nlitrveg_s(i,j)      = ',nlitrveg_s(i,j)
!      !      write(*,*)'nlitrveg_r(i,j)      = ',nlitrveg_r(i,j)
!      !    endif
!      !    write(*,*)'nhumtrsveg(i,j)      = ',nhumtrsveg(i,j)
!      !    write(*,*)'nmineralveg_litr(i,j)= ',nmineralveg_litr(i,j)
!      !    temp = nhumtrsveg(i,j) + nmineralveg_litr(i,j)
!      !    nhumtrsveg(i,j)       = nhumtrsveg(i,j) - nhumtrsveg(i,j)*abs(nlitrmass(i,j)/temp)
!      !    nmineralveg_litr(i,j) = nmineralveg_litr(i,j) - nmineralveg_litr(i,j) *abs(nlitrmass(i,j)/temp)
!      !    nlitrmass(i,j)  = 0.0
!      !    temp = 0.0
!      ! endif
!
! 250 continue
! 240 continue

!--- NITROGEN SOIL ORGANIC MASS

! do 260 j= 1, iccp1
!    do 270 i = il1, il2
!
!       soilnmas(i,j) =  soilnmas(i,j) + real(spinfast)*(  &!nhumtrsveg(i,j)        &
!                                                        - nmineralveg_humus(i,j) &
!                                                        + nimmobilveg_nh4(i,j)   &
!                                                        + nimmobilveg_no3(i,j))
!       if (soilnmas(i,j).lt.0.0) then
!           ! write(*,*)'soilnmas lt zero at i = ',i,' for pft=',j
!           ! write(*,*)'soilnmas(i,j)         = ',soilnmas(i,j)
!           ! write(*,*)'nhumtrsveg(i,j)       = ',nhumtrsveg(i,j)
!           ! write(*,*)'nmineralveg_humus(i,j)= ',nmineralveg_humus(i,j)
!           ! write(*,*)'nimmobilveg_nh4(i,j)  = ',nimmobilveg_nh4(i,j)
!           ! write(*,*)'nimmobilveg_no3(i,j)  = ',nimmobilveg_no3(i,j)
!           temp =  real(spinfast)*nmineralveg_humus(i,j)
!           nmineralveg_humus(i,j) = nmineralveg_humus(i,j) - nmineralveg_humus(i,j) *abs(soilnmas(i,j)/temp)
!           soilnmas(i,j)  = 0.0
!           temp = 0.0
!       endif
!
! 270 continue
! 260 continue

!--- calculate grid-averaged values

do 280 i = il1, il2
      barefrac(i)   = 1.0
       do 290 j = 1, icc
          nh4_mass_g(i)    = nh4_mass_g(i)    + nh4_mass(i,j)     *fcancmx(i,j)
          no3_mass_g(i)    = no3_mass_g(i)    + no3_mass(i,j)     *fcancmx(i,j)
          ngleafmas_g(i)   = ngleafmas_g(i)   + ngleafmas(i,j)    *fcancmx(i,j)
          ngleafmas_ns_g(i)= ngleafmas_ns_g(i)+ ngleafmas_ns(i,j) *fcancmx(i,j)
          ngleafmas_s_g(i) = ngleafmas_s_g(i) + ngleafmas_s(i,j)  *fcancmx(i,j)
          nbleafmas_g(i)   = nbleafmas_g(i)   + nbleafmas(i,j)    *fcancmx(i,j)
          nstemmass_g(i)   = nstemmass_g(i)   + nstemmass(i,j)    *fcancmx(i,j)
          nstemmass_ns_g(i)= nstemmass_ns_g(i)+ nstemmass_ns(i,j) *fcancmx(i,j)
          nstemmass_s_g(i) = nstemmass_s_g(i) + nstemmass_s(i,j)  *fcancmx(i,j)
          nrootmass_g(i)   = nrootmass_g(i)   + nrootmass(i,j)    *fcancmx(i,j)
          nrootmass_ns_g(i)= nrootmass_ns_g(i)+ nrootmass_ns(i,j) *fcancmx(i,j)
          nrootmass_s_g(i) = nrootmass_s_g(i) + nrootmass_s(i,j)  *fcancmx(i,j)
          nlitrmass_g(i)   = nlitrmass_g(i)   + nlitrmass(i,j)    *fcancmx(i,j)
          soilnmas_g(i)    = soilnmas_g(i)    + soilnmas(i,j)     *fcancmx(i,j)

          !total NO & N2O losses from both nitrification and denitrification
          no_nitdenitveg(i,j)  = no_nitveg(i,j)  + no_denitveg(i,j)
          n2o_nitdenitveg(i,j) = n2o_nitveg(i,j) + n2o_denitveg(i,j)

          nvol(i)      = nvol(i)     + nvolveg(i,j)     *fcancmx(i,j)   !gavg. volatilization
          nitrif(i)    = nitrif(i)   + nitrifveg(i,j)   *fcancmx(i,j)   !gavg. nitrification
          no_nit(i)    = no_nit(i)   + no_nitveg(i,j)   *fcancmx(i,j)   !gavg. nitrification-induced NO loss
          n2o_nit(i)   = n2o_nit(i)  + n2o_nitveg(i,j)  *fcancmx(i,j)   !gavg. nitrification-induced N2O loss
          denit(i)     = denit(i)    + denitveg(i,j)    *fcancmx(i,j)   !gavg. total denitrification
          no_denit(i)  = no_denit(i) + no_denitveg(i,j) *fcancmx(i,j)   !gavg. NO loss through denitrification
          n2o_denit(i) = n2o_denit(i)+ n2o_denitveg(i,j)*fcancmx(i,j)   !gavg. N2O loss through denitrification
          n2_denit(i)  = n2_denit(i) + n2_denitveg(i,j) *fcancmx(i,j)   !gavg. N2 loss through denitrification

          nuptake_p_nh4(i)     = nuptake_p_nh4(i)      + nuptakeveg_p_nh4(i,j)     *fcancmx(i,j) !gavg. passive nh4+ uptake
          nuptake_p_no3(i)     = nuptake_p_no3(i)      + nuptakeveg_p_no3(i,j)     *fcancmx(i,j) !gavg. passive no3- uptake
          nuptake_a_actl_nh4(i)= nuptake_a_actl_nh4(i) + nuptakeveg_a_actl_nh4(i,j)*fcancmx(i,j) !gavg. actual active nh4+ uptake
          nuptake_a_actl_no3(i)= nuptake_a_actl_no3(i) + nuptakeveg_a_actl_no3(i,j)*fcancmx(i,j) !gavg. actual active no3- uptake
          nuptake_nh4(i)       = nuptake_nh4(i)        + nuptakeveg_nh4(i,j)       *fcancmx(i,j) !gavg. total nh4+ uptake
          nuptake_no3(i)       = nuptake_no3(i)        + nuptakeveg_no3(i,j)       *fcancmx(i,j) !gavg. total no3- uptake

          !gavg. N resorped from L to S & R (g N/m2 day)
          nresorped_s(i)   = nresorped_s(i)   + nresorpedveg_s(i,j)  *fcancmx(i,j)
          nresorped_r(i)   = nresorped_r(i)   + nresorpedveg_r(i,j)  *fcancmx(i,j)

          !gavg. N reallocation (g N/m2 day)
          nre_alloc_s2l(i) = nre_alloc_s2l(i) + nre_allocveg_s2l(i,j)*fcancmx(i,j)
          nre_alloc_r2l(i) = nre_alloc_r2l(i) + nre_allocveg_r2l(i,j)*fcancmx(i,j)

          !gavg. nitrogen demand (g N/m^2)
          ndemand_wp(i)  = ndemand_wp(i) + ndemandveg_wp(i,j)*fcancmx(i,j)

          nntch_l(i)   = nntch_l(i)   + nntchveg_l(i,j)   *fcancmx(i,j)
          nntch_s(i)   = nntch_s(i)   + nntchveg_s(i,j)   *fcancmx(i,j)
          nntch_r(i)   = nntch_r(i)   + nntchveg_r(i,j)   *fcancmx(i,j)
          nleafns2s(i) = nleafns2s(i) + nleafns2sveg(i,j) *fcancmx(i,j)
          nstemns2s(i) = nstemns2s(i) + nstemns2sveg(i,j) *fcancmx(i,j)
          nrootns2s(i) = nrootns2s(i) + nrootns2sveg(i,j) *fcancmx(i,j)

          !gavg. N litterfall from L, S, and R (g N/m2 day)
          nlitr_l(i) = nlitr_l(i) + nlitrveg_l(i,j)*fcancmx(i,j)
          nlitr_s(i) = nlitr_s(i) + nlitrveg_s(i,j)*fcancmx(i,j)
          nlitr_r(i) = nlitr_r(i) + nlitrveg_r(i,j)*fcancmx(i,j)

          gl2bl_grass_nflux_gavg(i)= gl2bl_grass_nflux_gavg(i) + gl2bl_grass_nflux(i,j)*fcancmx(i,j)

          !gavg. N allocations to L, S, and R (g N/m2 day)
          nalloc_l(i)= nalloc_l(i)+ nallocveg_l(i,j)*fcancmx(i,j)
          nalloc_s(i)= nalloc_s(i)+ nallocveg_s(i,j)*fcancmx(i,j)
          nalloc_r(i)= nalloc_r(i)+ nallocveg_r(i,j)*fcancmx(i,j)
          !gavg. N leaching
          nleach(i)  = nleach(i)  + nleachveg(i,j)*fcancmx(i,j)
          !gavg. N humification from litter mass (g N/m2 day)
          nhumtrs(i) = nhumtrs(i) + nhumtrsveg(i,j)*fcancmx(i,j)
          !gavg. N mineralization & immobilization (g N/m2 day)
          nmineral_litr(i) = nmineral_litr(i)  + nmineralveg_litr(i,j) *fcancmx(i,j)
          nmineral_humus(i)= nmineral_humus(i) + nmineralveg_humus(i,j)*fcancmx(i,j)
          nimmobil_nh4(i)  = nimmobil_nh4(i)   + nimmobilveg_nh4(i,j)  *fcancmx(i,j)
          nimmobil_no3(i)  = nimmobil_no3(i)   + nimmobilveg_no3(i,j)  *fcancmx(i,j)

          barefrac(i)= barefrac(i)      - fcancmx(i,j)

290    continue

       no_nitdenitveg(i,iccp1)  = no_nitveg(i,iccp1)  + no_denitveg(i,iccp1)
       n2o_nitdenitveg(i,iccp1) = n2o_nitveg(i,iccp1) + n2o_denitveg(i,iccp1)
       !bare fraction
       nh4_mass_g(i)    = nh4_mass_g(i) + nh4_mass(i,iccp1)    *barefrac(i)
       no3_mass_g(i)    = no3_mass_g(i) + no3_mass(i,iccp1)    *barefrac(i)
       nlitrmass_g(i)   = nlitrmass_g(i)+ nlitrmass(i,iccp1)   *barefrac(i)
       soilnmas_g(i)    = soilnmas_g(i) + soilnmas(i,iccp1)    *barefrac(i)
       nvol(i)          = nvol(i)       + nvolveg(i,iccp1)     *barefrac(i)
       nleach(i)        = nleach(i)     + nleachveg(i,iccp1)   *barefrac(i)
       nitrif(i)        = nitrif(i)     + nitrifveg(i,iccp1)   *barefrac(i)
       no_nit(i)        = no_nit(i)     + no_nitveg(i,iccp1)   *barefrac(i)
       n2o_nit(i)       = n2o_nit(i)    + n2o_nitveg(i,iccp1)  *barefrac(i)
       denit(i)         = denit(i)      + denitveg(i,iccp1)    *barefrac(i)
       no_denit(i)      = no_denit(i)   + no_denitveg(i,iccp1) *barefrac(i)
       n2o_denit(i)     = n2o_denit(i)  + n2o_denitveg(i,iccp1)*barefrac(i)
       n2_denit(i)      = n2_denit(i)   + n2_denitveg(i,iccp1) *barefrac(i)
       nmineral_litr(i) = nmineral_litr(i) + nmineralveg_litr(i,iccp1) *barefrac(i)
       nmineral_humus(i)= nmineral_humus(i)+ nmineralveg_humus(i,iccp1)*barefrac(i)
       nimmobil_nh4(i)  = nimmobil_nh4(i)  + nimmobilveg_nh4(i,iccp1)  *barefrac(i)
       nimmobil_no3(i)  = nimmobil_no3(i)  + nimmobilveg_no3(i,iccp1)  *barefrac(i)

       !---gavg. total NO & N2O losses from both nitrification and denitrification
       no_nitdenit(i) = no_nit(i) + no_denit(i)
       n2o_nitdenit(i)= n2o_nit(i)+ n2o_denit(i)

280  continue

!---calculate C:N ratios

do 300 i = il1, il2
   barefrac(i)= 1.0
   do 310  j = 1, icc
      pftkind = pftlist(j)
      barefrac(i)= barefrac(i)- fcancmx(i,j)

      !if (fcancmx(i,j).gt.0.0) then


         !---ngleafmas
         if (ngleafmas(i,j).gt.1.E-3 .and. 1000.*gleafmas(i,j).gt.1.E-3 .and. lfstatus(i,j).ne.4) then
            c2nveg_l(i,j)= gleafmas(i,j)*1000./ngleafmas(i,j)
         endif

         !---nstemmass
         if (pftkind .ne. 'GrassC3 ' .and. pftkind .ne. 'GrassC4 ') then
            if (nstemmass(i,j).gt.1.E-3 .and. 1000.*stemmass(i,j).gt.1.E-3) then
               c2nveg_s(i,j)= stemmass(i,j)*1000./nstemmass(i,j)
            endif
         endif

         !---nrootmass
         if (nrootmass(i,j).gt.1.E-3 .and. 1000.*rootmass(i,j).gt.1.E-3) then
            c2nveg_r(i,j)= rootmass(i,j)*1000./nrootmass(i,j)
         endif

         !---for the whole plant
         temp1= ngleafmas(i,j)+nbleafmas(i,j)+nstemmass(i,j)+nrootmass(i,j)
         temp2= 1000.*(gleafmas(i,j)+bleafmas(i,j)+stemmass(i,j)+rootmass(i,j))
         if (temp1.gt.1.E-3 .and. temp2.gt.1.E-3) then
            c2nveg_wp(i,j)=temp2/temp1
         endif
         temp1= 0.0
         temp2= 0.0

        !C:N for litter mass
        if (nlitrmass(i,j).gt.1.E-3 .and. 1000.*litrmass(i,j).gt.1.E-3) then
           c2nveg_litr(i,j)= litrmass(i,j)*1000./nlitrmass(i,j)
        endif

        !C:N for humus
        if (soilnmas(i,j).gt.1.E-3 .and. 1000.*soilcmas(i,j).gt.1.E-3) then
           c2nveg_humus(i,j)= soilcmas(i,j)*1000./soilnmas(i,j)
        endif

      !endif ! for fcancmx


      if (c2nveg_l(i,j).lt.0.0) then
         write(*,*)'c2nveg_l lt zero for i= ',i,' and pft= ',j
         c2nveg_l(i,j)=0.0
         call xit ('nprocesses',-500)
      elseif (c2nveg_s(i,j).lt.0.0) then
         write(*,*)'c2nveg_s lt zero for i= ',i,' and pft= ',j
         c2nveg_s(i,j)=0.0
         call xit ('nprocesses',-501)
      elseif (c2nveg_r(i,j).lt.0.0) then
         write(*,*)'c2nveg_r lt zero for i= ',i,' and pft= ',j
         c2nveg_r(i,j)=0.0
         call xit ('nprocesses',-502)
      elseif (c2nveg_litr(i,j).lt.0.0) then
         write(*,*)'c2nveg_litr lt zero for i= ',i,' and pft= ',j
         c2nveg_litr(i,j)=0.0
         call xit ('nprocesses',-503)
      elseif (c2nveg_humus(i,j).lt.0.0) then
         write(*,*)'c2nveg_humus lt zero for i= ',i,' and pft= ',j
         c2nveg_humus(i,j)=0.0
         call xit ('nprocesses',-504)
      endif

      !--- grid average C:N ratios
      c2n_l(i)   = c2n_l(i) + c2nveg_l(i,j) *fcancmx(i,j)
      if (pftkind .ne. 'GrassC3 ' .and. pftkind .ne. 'GrassC4 ') then
        c2n_s(i) = c2n_s(i) + c2nveg_s(i,j) *fcancmx(i,j)
      endif
      c2n_r(i)   = c2n_r(i) + c2nveg_r(i,j) *fcancmx(i,j)
      c2n_wp(i)  = c2n_wp(i)+ c2nveg_wp(i,j)*fcancmx(i,j)

      c2n_litr(i) = c2n_litr(i) + c2nveg_litr(i,j) *fcancmx(i,j)
      c2n_humus(i)= c2n_humus(i)+ c2nveg_humus(i,j)*fcancmx(i,j)

310 continue

    !bare fraction
     if (nlitrmass(i,iccp1).gt.1.E-3 .and. 1000.*litrmass(i,iccp1).gt.1.E-3) then
        c2nveg_litr(i,iccp1)= litrmass(i,iccp1)*1000./nlitrmass(i,iccp1)
     endif
     c2n_litr(i)= c2n_litr(i)+ c2nveg_litr(i,iccp1)*barefrac(i)

     if (soilnmas(i,iccp1).gt.1.E-3 .and. 1000.*soilcmas(i,iccp1).gt.1.E-3) then
        c2nveg_humus(i,iccp1)= soilcmas(i,iccp1)*1000./soilnmas(i,iccp1)
     endif
     c2n_humus(i)= c2n_humus(i)+ c2nveg_humus(i,iccp1)*barefrac(i)

300 continue

!< At this stage we have all required N fluxes and updated sizes of all pools. Now we call the balnit subroutine to make sure
!< that N in leaves, stem, root, litter, soil organic nitrogen, ammonium, and nitrate pools balances within a certain tolerance.

if (spinfast.eq.1) then

   ! call balnit(il1, il2, iday, radj, nfertil, appl_fert, appl_fert_g, ndeposit, bnfveg, bnf,            &
   !     nh4_mass, pnh4_mass, nh4_mass_g, pnh4_mass_g, no3_mass, pno3_mass, no3_mass_g, pno3_mass_g,      &
   !     ngleafmas, pngleafmas, ngleafmas_g, pngleafmas_g, ngleafmas_ns, pngleafmas_ns, ngleafmas_ns_g,   &
   !     pngleafmas_ns_g, ngleafmas_s, pngleafmas_s, ngleafmas_s_g, pngleafmas_s_g, nbleafmas,            &
   !     pnbleafmas, nbleafmas_g, pnbleafmas_g, nstemmass, pnstemmass, nstemmass_g, pnstemmass_g,         &
   !     nstemmass_ns, pnstemmass_ns, nstemmass_ns_g, pnstemmass_ns_g, nstemmass_s, pnstemmass_s,         &
   !     nstemmass_s_g, pnstemmass_s_g, nrootmass, pnrootmass, nrootmass_g, pnrootmass_g, nrootmass_ns,   &
   !     pnrootmass_ns, nrootmass_ns_g, pnrootmass_ns_g, nrootmass_s, pnrootmass_s, nrootmass_s_g,        &
   !     pnrootmass_s_g, nlitrmass, pnlitrmass, nlitrmass_g, pnlitrmass_g, soilnmas, psoilnmas,           &
   !     soilnmas_g, psoilnmas_g, nleachveg, nleach, nvolveg, nvol, nitrifveg, nitrif, denitveg, denit,   &
   !     no_nitveg, no_nit, n2o_nitveg, n2o_nit, nuptakeveg_nh4, nuptake_nh4, nuptakeveg_no3,             &
   !     nuptake_no3, nallocveg_l, nalloc_l, nallocveg_s, nalloc_s, nallocveg_r, nalloc_r, nresorpedveg_s,&
   !     nresorped_s, nresorpedveg_r, nresorped_r, nre_allocveg_s2l, nre_alloc_s2l, nre_allocveg_r2l,     &
   !     nre_alloc_r2l, nleafns2sveg, nleafns2s, nstemns2sveg, nstemns2s, nrootns2sveg, nrootns2s,        &
   !     nntchveg_l, nntch_l, nntchveg_s, nntch_s, nntchveg_r, nntch_r, lfstatus, nlitrveg_l, nlitr_l,    &
   !     nlitrveg_s, nlitr_s, nlitrveg_r, nlitr_r, gl2bl_grass_nflux, gl2bl_grass_nflux_gavg, nhumtrsveg, &
   !     nhumtrs, nmineralveg_litr, nmineral_litr, nmineralveg_humus, nmineral_humus, nimmobilveg_nh4,    &
   !     nimmobil_nh4, nimmobilveg_no3, nimmobil_no3)


endif

end
