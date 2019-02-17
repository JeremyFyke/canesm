!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Nitrogen Cycle Subroutine
!!
!!This subroutine includes/calls all the processes/subroutines related to the Nitrogen cycle.



subroutine n_processes(il1, il2, spinfast, thliq, thice, thpor, zbotw, tbar, isand, iday, iyear, radj, daylngth,  &
                       lfstatus, THFC, THLW, fcancmx, delzw, sort, deltat, ipeatland, ROFB, CFLUX_GA, USTARBS_GA, &
                       QFC, rootdpth, soilPH, nfertil, ndeposit, ntchlveg, ntchsveg, ntchrveg, rootmass, nol2pfts,&
!-------------------- inputs above this line
!-------------------- variables updated above this line
                       ngleafmas, ngleafmas_g, ngleafmas_ns, ngleafmas_s, nbleafmas, nbleafmas_g, nstemmass,      &
                       nstemmass_g, nstemmass_ns, nstemmass_s, nrootmass, nrootmass_g, nrootmass_ns, nrootmass_s, &
                       nlitrmass, nlitrmass_g, soilnmas, soilnmas_g,                                              &
                       bnf, bnf_anthrop, bnf_natural, bnfveg, nh4_mass, nh4_mass_g, no3_mass, no3_mass_g, nvol,   &
                       nvolveg, nleach, nleachveg, nitrif, nitrifveg,  no_nit, no_nitveg, no_denit, no_denitveg,  &
                       no_nitdenit, no_nitdenitveg, n2o_nit, n2o_nitveg, n2o_denit, n2o_denitveg, n2o_nitdenit,   &
                       n2o_nitdenitveg, n2_denit, n2_denitveg, appl_fert, ndep_amm, ndep_nit, ndemand, ndemandveg,&
                       nuptakeveg_p, nuptake_p, nuptakeveg_a, nuptake_a, nuptake, nuptakeveg)
!-------------------- outputs above this line
!
!----------------------------------------------------------------------
! 20 Feb. 2019: A. Asaadi



use ctem_params, only : ilg, ignd, ican, icc, iccp1, pftlist, pi, fertstd, fertend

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
integer,intent(in) :: il1                             !<il1=1
integer,intent(in) :: il2                             !<il2=ilg (no. of grid cells in latitude circle)
integer,intent(in) :: iday                            !<day of year
integer,intent(in) :: iyear                           !<year of run
integer,intent(in) :: spinfast                        !<spinup factor for soil carbon & nitrogen pools.
integer,intent(in), dimension(ican)     :: nol2pfts   !<number of level 2 ctem pfts
integer,intent(in), dimension(ilg)      :: ipeatland  !<Peatland flag: 0 = not a peatland, 1= bog, 2 = fen
integer,intent(in), dimension(ilg,ignd) :: isand      !<flag for bedrock or ice in a soil layer
integer,intent(in), dimension(ilg,icc)  :: lfstatus   !<integer indicating leaf status or mode
                                                      !<1 - max. growth or onset, when all npp is allocated to leaves
                                                      !<2 - normal growth, when npp is allocated to leaves, stem, and root
                                                      !<3 - fall for dcd trees/harvest for crops, when allocation to leaves is zero.
                                                      !<4 - no leaves
real,intent(in)                        :: deltat      !< CTEM timestep in days
real,intent(in), dimension(ilg)        :: radj        !<latitude in radians
real,intent(in), dimension(ilg)        :: daylngth    !<day length as a function of latitude
real,intent(in), dimension(ilg,ignd)   :: tbar        !<soil temperature, k
real,intent(in), dimension(ilg,ignd)   :: thliq       !<liquid moisture content of soil layers \f$[m^3 m^{-3} ]\f$
real,intent(in), dimension(ilg,ignd)   :: thice       !<frozen soil moisture content of soil layers
real,intent(in), dimension(ilg,ignd)   :: thpor       !<soil total porosity \f$(cm^3 cm^{-3})\f$ - daily average
real,intent(in), dimension(ilg,ignd)   :: zbotw       !<bottom of soil layers
real,intent(in), dimension(ilg,icc)    :: fcancmx     !<max. fractional coverage of ctem's 9 pfts, but this can be
                                                      !<modified by land-use change, and competition between pfts.
real,intent(in), dimension(ilg,ignd)   :: THFC        !<input: field capacity soil moisture content
real,intent(in), dimension(ilg,ignd)   :: THLW        !<input: wilting point soil moisture content
real,intent(in), dimension(ilg)        :: soilPH      !<soil PH
real,intent(in), dimension(ilg)        :: nfertil     !<nitrogen fertilizer \f$(g N m^{-2} cropland yr^{-1}\f$
real,intent(in), dimension(ilg)        :: ndeposit    !<nitrogen deposition \f$(g N m^{-2} yr^{-1}\f$
real,intent(in), dimension(ilg)        :: CFLUX_GA    !<aerodynamic conductance (\f$[m s^{-1} ]\f$), inverse of boundary layer aerodynamic resistance (ra)
real,intent(in), dimension(ilg)        :: USTARBS_GA  !<Friction velocity to be used in nitrogen volatilization  \f$[m s^{-1} ]\f$
real,intent(in), dimension(ilg)        :: ROFB        !<Base flow from bottom of soil column \f$[kg m^{-2} s^{-1} ]\f$
real,intent(in), dimension(ilg,ignd)   :: QFC         !<Water removed from soil layers by transpiration \f$[kg m^{-2} s^{-1}]\f$
real,intent(in), dimension(ilg,ignd)   :: delzw       !<thicknesses of the soil layers (m)
integer,intent(in), dimension(icc)     :: sort        !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real,intent(in), dimension(ilg,icc)    :: ntchlveg    !<net change in gleaf biomass after auto. resp. & allocation
real,intent(in), dimension(ilg,icc)    :: ntchsveg    !<net change in stem biomass after auto. resp. & allocation
real,intent(in), dimension(ilg,icc)    :: ntchrveg    !<net change in root biomass after auto. resp. & allocation
real,intent(in), dimension(ilg,icc)    :: rootdpth    !<99% soil rooting depth (m)
real,intent(in), dimension(ilg,icc)    :: rootmass    !<root carbon mass for individual PFTs \f$kg C/m^2\f$

!----- outputs

real,intent(out), dimension(ilg)         :: bnf_anthrop    !<grid avg. anthropogenic biological nitrogen fixation (\f$g N/m2 day\f$)
real,intent(out), dimension(ilg)         :: bnf_natural    !<grid avg. natural biological nitrogen fixation (\f$g N/m2 day\f$)
real,intent(out), dimension(ilg)         :: bnf            !<grid avg. biological nitrogen fixation (natural+anthropogenic; \f$g N/m2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: bnfveg         !<biological nitrogen fixation (natural+anthropogenic) for individual pfts (\f$g N/m2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: nitrifveg      !<nitrification flux from ammonium pool to nitrate pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,intent(out), dimension(ilg)         :: nitrif         !<grid avg. nitrification flux (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: no_nit         !<grid avg. nitrification-induced NO loss (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: no_nitveg      !<nitrification-induced NO loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: no_denit       !<grid avg. NO loss through denitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: no_denitveg    !<NO loss (for individual 9 pfts + bare) through denitrification (\f$g N/m^2 day\f$
real,intent(out), dimension(ilg)         :: no_nitdenit    !<grid avg. total NO loss from denitrification and nitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: no_nitdenitveg !<total NO loss from denitrification and nitrification (\f$g N/m^2 day\f$) for individual PFTs + bare
real,intent(out), dimension(ilg)         :: n2o_nit        !<grid avg. nitrification-induced N2O loss (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: n2o_nitveg     !<nitrification-induced N2O loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: n2o_denit      !<grid avg. N2O loss through denitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: n2o_denitveg   !<N2O loss (for individual 9 pfts + bare) through denitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: n2o_nitdenit   !<grid avg. total N2O loss from denitrification and nitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: n2o_nitdenitveg!<total N2O loss from denitrification and nitrification (\f$g N/m^2 day\f$) for individual PFTs + bare
real,intent(out), dimension(ilg)         :: n2_denit       !<grid avg. N2 loss from denitrification (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: n2_denitveg    !<N2 loss from denitrification (\f$g N/m^2 day\f$) for individual PFTs + bare
real,intent(out), dimension(ilg,iccp1)   :: nvolveg        !<nitrogen volatilization loss from nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nvol           !<grid avg. nitrogen volatilization loss from nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: nleachveg      !<nitrogen leaching from nitrate pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nleach         !<grid avg. nitrogen leaching from nitrate pool (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,iccp1)   :: appl_fert      !<daily applied nitrogen fertilizer for individual PFTs + bare (\f$(g N m^{-2} cropland day^{-1}\f$)
real,intent(out), dimension(ilg,iccp1)   :: ndep_amm       !<daily deposition influx into the Ammonium pool for individual PFTs + bare (\f$(g N m^{-2} day^{-1}\f$)
real,intent(out), dimension(ilg,iccp1)   :: ndep_nit       !<daily deposition influx into the Nitrate pool for individual PFTs + bare (\f$(g N m^{-2} day^{-1}\f$)
real,intent(out), dimension(ilg,icc)     :: ndemandveg     !<nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: ndemand        !<grid avg. nitrogen demand (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nuptakeveg_p   !<passive nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nuptake_p      !<grid avg. passive nitrogen uptake (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nuptakeveg_a   !<active nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nuptake_a      !<grid avg. active nitrogen uptake (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg,icc)     :: nuptakeveg     !<nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out), dimension(ilg)         :: nuptake        !<grid avg. nitrogen uptake (\f$g N/m^2 day\f$)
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


!----- variables updated



!----- local variables
real :: temp1,temp2,temp3
real,dimension(ilg,iccp1) :: pno3_mass      !<previous nitrate mass before being updated (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1) :: pnh4_mass      !<previous ammonium mass before being updated (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: pngleafmas     !<previous green leaf nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnbleafmas     !<previous brown leaf nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnstemmass     !<previous stem nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: pnrootmass     !<previous root nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: pnlitrmass     !<previous litter nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: psoilnmas      !<previous soil organic nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnh4_mass_g    !<previous grid avg. NH4+ mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pno3_mass_g    !<previous grid avg. NO3- mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pngleafmas_g   !<previous grid avg. green leaf nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnbleafmas_g   !<previous grid avg. brown leaf nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnstemmass_g   !<previous grid avg. stem nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnrootmass_g   !<previous grid avg. root nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pnlitrmass_g   !<previous grid avg. litter nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: psoilnmas_g    !<previous grid avg. soil organic nitrogen mass coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: barefrac       !<bare fraction of each grid cell
real,dimension(ilg,iccp1) :: solctempavg    !<soil carbon pool temperature (K) averaged over the soil layers above nitdenitdpth
real,dimension(ilg,iccp1) :: denitveg       !<total denitrification outflux from no3_mass pool for individual PFTs + bareground (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: denit          !<grid avg. total denitrification outflux from NO3- pool (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: appl_fert_g    !<grid avg. applied nitrogen fertilizer (\f$g N /m^2 day\f$)

!***************************************************************************************************************

temp1 = 0.0
temp2 = 0.0
temp3 = 0.0

do 80 i= il1, il2
   barefrac(i)    = 1.0
   nh4_mass_g(i)  = 0.0
   no3_mass_g(i)  = 0.0
   pnh4_mass_g(i) = 0.0
   pno3_mass_g(i) = 0.0
   ngleafmas_g(i) = 0.0
   pngleafmas_g(i)= 0.0
   nbleafmas_g(i) = 0.0
   pnbleafmas_g(i)= 0.0
   nstemmass_g(i) = 0.0
   pnstemmass_g(i)= 0.0
   nrootmass_g(i) = 0.0
   pnrootmass_g(i)= 0.0
   nlitrmass_g(i) = 0.0
   pnlitrmass_g(i)= 0.0
   soilnmas_g(i)  = 0.0
   psoilnmas_g(i) = 0.0
   appl_fert_g(i) = 0.0
   do 90 j= 1, iccp1
      appl_fert(i,j)= 0.0
      ndep_amm(i,j) = 0.0
      ndep_nit(i,j) = 0.0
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
          pngleafmas(i,j) = ngleafmas(i,j)
          pnbleafmas(i,j) = nbleafmas(i,j)
          pnstemmass(i,j) = nstemmass(i,j)
          pnrootmass(i,j) = nrootmass(i,j)
       endif
110 continue
100 continue

!--- Calculate and store grid average of the initial pools

do 120 i = il1, il2
    do 130 j = 1, icc
       pnh4_mass_g(i)  = pnh4_mass_g(i) + pnh4_mass(i,j) *fcancmx(i,j)
       pno3_mass_g(i)  = pno3_mass_g(i) + pno3_mass(i,j) *fcancmx(i,j)
       pngleafmas_g(i) = pngleafmas_g(i)+ pngleafmas(i,j)*fcancmx(i,j)
       pnbleafmas_g(i) = pnbleafmas_g(i)+ pnbleafmas(i,j)*fcancmx(i,j)
       pnstemmass_g(i) = pnstemmass_g(i)+ pnstemmass(i,j)*fcancmx(i,j)
       pnrootmass_g(i) = pnrootmass_g(i)+ pnrootmass(i,j)*fcancmx(i,j)
       pnlitrmass_g(i) = pnlitrmass_g(i)+ pnlitrmass(i,j)*fcancmx(i,j)
       psoilnmas_g(i)  = psoilnmas_g(i) + psoilnmas(i,j) *fcancmx(i,j)
       barefrac(i)     = barefrac(i)    - fcancmx(i,j)
130 continue
       pnh4_mass_g(i)  = pnh4_mass_g(i) + pnh4_mass(i,iccp1) *barefrac(i)
       pno3_mass_g(i)  = pno3_mass_g(i) + pno3_mass(i,iccp1) *barefrac(i)
       pnlitrmass_g(i) = pnlitrmass_g(i)+ pnlitrmass(i,iccp1)*barefrac(i)
       psoilnmas_g(i)  = psoilnmas_g(i) + psoilnmas(i,iccp1) *barefrac(i)
120 continue


!--- Biological Nitrogen Fixation (BNF) influx into nh4_mass pool

     call bnfix(il1,  il2, spinfast, thliq,  zbotw, tbar, isand, delzw, iday, iyear, sort, &
                THFC, THLW, fcancmx, nh4_mass, bnf, bnf_anthrop, bnf_natural, bnfveg)


!--- Fertilizer influx to nh4_mass pool ONLY and nitrogen deposition influx
!--- into BOTH nh4_mass and no3_mass pools

     do 140 j = 1, icc
        do 150 i = il1, il2
         pftkind = pftlist(j)

         !---Fertilizer
         !Non-tropical: fertilizer will be applied during spring and autumn equinoxes for > 30 degrees N/S

               !Northern hemisphere
               if ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. radj(i).gt.pi/6. .and. &
                   iday.ge.fertstd .and. iday.lt.fertend) then
                  appl_fert(i,j)= nfertil(i)/abs(fertend-fertstd)
               !Southern hemisphere
               elseif ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. radj(i).lt.-pi/6. .and. &
                       (iday.ge.fertend .or. iday.lt.fertstd)) then
                  appl_fert(i,j)= nfertil(i)/abs(fertend-fertstd)
               !Tropics: fertilizer is applied all year round
               elseif ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. abs(radj(i)).le. pi/6.) then
                  appl_fert(i,j)= nfertil(i)/365.
               endif

               !grid avg. daily applied fertilizer
                appl_fert_g(i)= appl_fert_g(i) + appl_fert(i,j)*fcancmx(i,j)

150  continue
140  continue

!--- NH3 volatilization from the NH4+ (i.e., ammonium) pool
     call volatilnh3(il1, il2, spinfast, fcancmx, tbar, CFLUX_GA, USTARBS_GA, soilPH, nh4_mass, nvolveg, nvol)


!--- Nitrogen Uptake by plant
     call uptake(il1, il2, spinfast, sort, nol2pfts, fcancmx, deltat, zbotw, delzw, thliq, rootdpth, QFC, ntchlveg, &
                 ntchsveg, ntchrveg, rootmass, nh4_mass, no3_mass, nrootmass, ndemandveg, ndemand, nuptakeveg_p,    &
                 nuptake_p, nuptakeveg_a, nuptake_a, nuptakeveg, nuptake)

!--- Nitrification
     call nitrific(il1, il2, spinfast, zbotw, tbar, thliq, thice, thpor, THFC, fcancmx, delzw, sort, &
                   isand, ipeatland, nh4_mass, no3_mass, solctempavg, nitrif, nitrifveg, no_nit,     &
                   no_nitveg, n2o_nit, n2o_nitveg)

!--- Denitrification
     call denitrific(il1, il2, spinfast, zbotw, isand, fcancmx, tbar, thliq, THFC, THLW, solctempavg,&
                     no_nit, no_nitveg, n2o_nit, n2o_nitveg, no3_mass, no_denit, no_denitveg,        &
                     n2o_denit, n2o_denitveg, no_nitdenit, no_nitdenitveg, n2o_nitdenit,             &
                     n2o_nitdenitveg, n2_denit, n2_denitveg, denitveg, denit)

!--- Leaching
    call leaching(il1, il2, spinfast, fcancmx, ROFB, no3_mass, nleachveg, nleach)

!---Updating NH4+ & NO3- Pools

do 160 j= 1, iccp1
   do 170 i = il1, il2

      nh4_mass(i,j)= nh4_mass(i,j) + real(spinfast)*(appl_fert(i,j) + (0.5*ndeposit(i)/365.) + &
                                                     bnfveg(i,j)    - nvolveg(i,j)           - &
                                                     nitrifveg(i,j) - no_nitveg(i,j)         - &
                                                     n2o_nitveg(i,j))

      no3_mass(i,j)= no3_mass(i,j) + real(spinfast)*((0.5*ndeposit(i)/365.) + nitrifveg(i,j) -&
                                                      denitveg(i,j) - nleachveg(i,j))

!       if (j.le.icc) then
!           nh4_mass(i,j) = nh4_mass(i,j) - real(spinfast)*nuptakeveg(i,j)*(nh4_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
!           no3_mass(i,j) = no3_mass(i,j) - real(spinfast)*nuptakeveg(i,j)*(no3_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
!       endif

      ndep_amm(i,j) = 0.5*ndeposit(i)/365.
      ndep_nit(i,j) = 0.5*ndeposit(i)/365.

      if (nh4_mass(i,j).lt.0.0) then

         write(*,*)'nh4_mass lt zero at i=',i,' for pft=',j
         write(*,*)'nh4_mass(i,j)        = ',nh4_mass(i,j)
         write(*,*)'appl_fert(i,j)       = ',appl_fert(i,j)
         write(*,*)'0.5*ndeposit(i)/365  = ',0.5*ndeposit(i)/365.
         write(*,*)'bnfveg(i,j)          = ',bnfveg(i,j)
         write(*,*)'nvolveg(i,j)         = ',nvolveg(i,j)
         write(*,*)'nitrifveg(i,j)       = ',nitrifveg(i,j)
         write(*,*)'no_nitveg(i,j)       = ',no_nitveg(i,j)
         write(*,*)'n2o_nitveg(i,j)      = ',n2o_nitveg(i,j)

         temp1  = nvolveg(i,j) + nitrifveg(i,j) + no_nitveg(i,j) + n2o_nitveg(i,j)
!          if (j.le.icc) then
!            write(*,*)'nuptakeveg(i,j)    = ',nuptakeveg(i,j)*(nh4_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
!            temp1 = temp1 + nuptakeveg(i,j)*abs(nh4_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
!            nuptakeveg(i,j) = nuptakeveg(i,j) - nuptakeveg(i,j)*abs(nh4_mass(i,j))/temp1
!          endif
         nvolveg(i,j)   = nvolveg(i,j)   - nvolveg(i,j)   *abs(nh4_mass(i,j))/temp1
         nitrifveg(i,j) = nitrifveg(i,j) - nitrifveg(i,j) *abs(nh4_mass(i,j))/temp1
         no_nitveg(i,j) = no_nitveg(i,j) - no_nitveg(i,j) *abs(nh4_mass(i,j))/temp1
         n2o_nitveg(i,j)= n2o_nitveg(i,j)- n2o_nitveg(i,j)*abs(nh4_mass(i,j))/temp1
         nh4_mass(i,j)  = 0.0

      elseif (no3_mass(i,j).lt.0.0) then

         write(*,*)'no3_mass lt zero at i=',i,' for pft=',j
         write(*,*)'no3_mass(i,j)        = ',no3_mass(i,j)
         write(*,*)'0.5*ndeposit(i)/365. = ',0.5*ndeposit(i)/365.
         write(*,*)'nitrifveg(i,j)       = ',nitrifveg(i,j)
         write(*,*)'denitveg(i,j)        = ',denitveg(i,j)
         write(*,*)'nleachveg(i,j)       = ',nleachveg(i,j)

         temp2  = denitveg(i,j) + nleachveg(i,j)
!          if (j.le.icc) then
!             write(*,*)'nuptakeveg(i,j)    = ',nuptakeveg(i,j)*(no3_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
!             temp2 = temp2 + nuptakeveg(i,j)*abs(no3_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
!             nuptakeveg(i,j) = nuptakeveg(i,j) - nuptakeveg(i,j)*abs(no3_mass(i,j))/temp2
!          endif
         denitveg(i,j)  = denitveg(i,j) - denitveg(i,j) *abs(no3_mass(i,j))/temp2
         nleachveg(i,j) = nleachveg(i,j)- nleachveg(i,j)*abs(no3_mass(i,j))/temp2
         no3_mass(i,j)  = 0.0
      endif
170 continue
160 continue

!---Updating vegetation nitrogen pools

!do 180 j= 1, icc
!   do 190 i = il1, il2

!       nrootmass(i,j)= nrootmass(i,j)+ real(spinfast)*nuptakeveg(i,j)

!       if (nrootmass(i,j).lt.0.0) then
!          write(*,*)'nrootmass lt zero at i=',i,' for pft=',j
!          write(*,*)'nrootmass(i,j)        = ',nrootmass(i,j)
!          write(*,*)'nuptakeveg(i,j)       = ',nuptakeveg(i,j)

!          temp3 = nuptakeveg(i,j)
!          nuptakeveg(i,j)= nuptakeveg(i,j) - nuptakeveg(i,j)*abs(nrootmass(i,j))/temp3
!          nrootmass(i,j) = 0.0
!       endif

!190 continue
!180 continue




!--- Calculate grid averaged pools

do 200 i = il1, il2
        barefrac(i)   = 1.0
       do 210 j = 1, icc
          nh4_mass_g(i)  = nh4_mass_g(i) + nh4_mass(i,j) *fcancmx(i,j)
          no3_mass_g(i)  = no3_mass_g(i) + no3_mass(i,j) *fcancmx(i,j)
          ngleafmas_g(i) = ngleafmas_g(i)+ ngleafmas(i,j)*fcancmx(i,j)
          nbleafmas_g(i) = nbleafmas_g(i)+ nbleafmas(i,j)*fcancmx(i,j)
          nstemmass_g(i) = nstemmass_g(i)+ nstemmass(i,j)*fcancmx(i,j)
          nrootmass_g(i) = nrootmass_g(i)+ nrootmass(i,j)*fcancmx(i,j)
          nlitrmass_g(i) = nlitrmass_g(i)+ nlitrmass(i,j)*fcancmx(i,j)
          soilnmas_g(i)  = soilnmas_g(i) + soilnmas(i,j)*fcancmx(i,j)
          barefrac(i)    = barefrac(i)   - fcancmx(i,j)
210    continue
       nh4_mass_g(i)  = nh4_mass_g(i) + nh4_mass(i,iccp1) *barefrac(i)
       no3_mass_g(i)  = no3_mass_g(i) + no3_mass(i,iccp1) *barefrac(i)
       nlitrmass_g(i) = nlitrmass_g(i)+ nlitrmass(i,iccp1)*barefrac(i)
       soilnmas_g(i)  = soilnmas_g(i) + soilnmas(i,iccp1) *barefrac(i)
200  continue


!>--- At this stage we have all required N fluxes and updated sizes of all pools. Now we call the balnit subroutine to make sure
!that N in leaves, stem, root, litter, soil organic nitrogen, ammonium, and nitrate pools balances within a certain tolerance.

if (spinfast.eq.1) then

   call balnit(il1, il2, iday, radj, nfertil, appl_fert, appl_fert_g, ndeposit, bnfveg, bnf,      &
       nh4_mass, pnh4_mass, nh4_mass_g, pnh4_mass_g, no3_mass, pno3_mass, no3_mass_g, pno3_mass_g,&
       ngleafmas, pngleafmas, ngleafmas_g, pngleafmas_g, nbleafmas, pnbleafmas, nbleafmas_g,      &
       pnbleafmas_g, nstemmass, pnstemmass, nstemmass_g, pnstemmass_g, nrootmass, pnrootmass,     &
       nrootmass_g, pnrootmass_g, nlitrmass, pnlitrmass, nlitrmass_g, pnlitrmass_g, soilnmas,     &
       psoilnmas, soilnmas_g, psoilnmas_g, nleachveg, nleach, nvolveg, nvol, nitrifveg, nitrif,   &
       denitveg, denit, no_nitveg, no_nit, n2o_nitveg, n2o_nit, nuptakeveg, nuptake)


endif


end
