!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Subroutine to calculate plant nitrogen demand and uptake.
!!@author Ali Asaadi
!!
!!Minimum and maximum bounds for leaves, stem, and roots C:N ratios are set following Wania et al. (2012) [Carbon-nitrogen
!!feedbacks in the UVic ESCM, Geosci. Model Dev., 5, 1137-1160]. Nitrogen demand has been calculated for individual PFTs
!!based on whole plant's carbon pools and minimum C:N ratios.
!!Water content of the rooting zone (mm or kg/m2) and total water removed from soil layers above the rooting zone by
!!transpiration (g/m2.day) is calculated in order to obtain NH4+ & NO3- concentrations in rooting zone water (g.N/g.water).
!!Passive nitrogen uptake associated with inorganic pools is formulated as
!!\f$nuptakeveg_p_nh4(i,j)= qfc_rz(i,j)*coeff_p_nh4*nconc_rzw_nh4(i,j)\f$
!!\f$nuptakeveg_p_no3(i,j)= qfc_rz(i,j)*coeff_p_no3*nconc_rzw_no3(i,j)\f$
!!where qfc_rz(i,j) indicates the total water removed from soil layers above the rooting zone, nconc_rzw_nh4(i,j) is
!!NH4+/NO3- concentration in rooting zone water (g.N/g.water), and coeff_p_nh4/no3 is a coefficient to control how much
!!of the NH4+/NO3- is accessible to the plant.
!!Potential (i.e. max. possible) active nitrogen uptake is formulated as
!!\f$nuptakeveg_a_ptnl_nh4(i,j)= (nh4_mass(i,j)/b_nh4)*coeff_a*(finerootfr(i,j)*rootmass(i,j))/(kphalf*rootdpth(i,j)+(nh4_mass(i,j)/b_nh4))\f$
!!\f$nuptakeveg_a_ptnl_no3(i,j)= (no3_mass(i,j)/b_no3)*coeff_a*(finerootfr(i,j)*rootmass(i,j))/(kphalf*rootdpth(i,j)+(no3_mass(i,j)/b_no3))\f$
!!where fraction of fine roots (finerootfr(i,j)) is calculated based on total root biomass, coeff_a and kphalf are PFT-dependent maximum uptake
!!rate per unit root mass and half-saturation constant, following Wania et al. (2012). b_nh4 and b_no3 indicate sorption/desorption buffer factor
!!for NH4+ and NO3-.
!!Since the active N uptake is a costly process for plants, having potential active N uptake and depending on the amount of the total plant's
!!N demand, the actual active N uptake is calculated as a fraction of the potential active uptake. The final total nitrogen uptake by plant is
!!then equal to the passive uptake plus the actual active uptake, and it is what will be used to allocate to the plant.





subroutine nuptake(il1,                   il2,                  spinfast,          sort,          nol2pfts,   &
                   fcancmx,               deltat,               zbotw,             delzw,         thliq,      &
                   rootdpth,              QFC,                  ntchlveg,          ntchsveg,      ntchrveg,   &
                   gleafmas,              stemmass,             rootmass,          ngleafmas,     nstemmass,  &
                   lfstatus,              iday,                 afrleaf_redu_nh,   afrleaf_redu_sh,           &
                   !--- input variables above this line                                                       !
                   nrootmass,             nh4_mass,             no3_mass,                                     &
                   !--- variables updated above this line                                                     !
                   ndemandveg_l,          ndemandveg_s,         ndemandveg_r,      ndemandveg_wp,             &
                   ndemandveg_wp_npp,     nuptakeveg_p_nh4,     nuptakeveg_p_no3,  nuptakeveg_a_actl_nh4,     &
                   nuptakeveg_a_actl_no3, nuptakeveg_nh4,       nuptakeveg_no3)
                   !--- output variables above this line

!-------------------------------------------------
! 06 Nov. 2018: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, ican, pftlist, ntolerance, coeff_a, b_nh4, &
                        b_no3, kphalf, c2n_lmax, c2n_smax, c2n_rmax, c2n_lmin, c2n_smin,  &
                        c2n_rmin, coeff_p_nh4, coeff_p_no3, zero

implicit none

!ignd: number of soil layers
!icc : number of ctem pfts, currently 9
!ilg : number of grid cells in each latitude circle
!ican: number of class pfts, currently 4

!----- inputs

integer                               :: il1             !<il1=1
integer                               :: il2             !<il2=ilg (no. of grid cells in latitude circle)
real                                  :: deltat          !<CTEM timestep in days
integer,intent(in)                    :: iday            !<day of year
integer,intent(in)                    :: spinfast        !<spinup factor for soil carbon & nitrogen pools
integer,dimension(icc)                :: sort            !<index for correspondence between 9 pfts and the 12 values in parameters vectors
integer,dimension(ican)               :: nol2pfts        !<number of level 2 ctem pfts
integer,dimension(ilg,icc)            :: lfstatus        !<integer indicating leaf status or mode (max. growth=1, normal growth=2, fall=3, no leaves=4)
real,dimension(ilg,icc)               :: ntchlveg        !<net change in gleaf biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)               :: ntchsveg        !<net change in stem biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)               :: ntchrveg        !<net change in root biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)               :: fcancmx         !<max. fractional coverage of ctem's 9 pfts
real,dimension(ilg,ignd)              :: delzw           !<thicknesses of the soil layers (m)
real,dimension(ilg,ignd)              :: thliq           !<liquid moisture content of soil layers \f$[m^3 m^{-3} ]\f$
real,dimension(ilg,ignd)              :: zbotw           !<bottom of soil layers
real,dimension(ilg,ignd)              :: QFC             !<water removed from soil layers by transpiration \f$[kg m^{-2} s^{-1}]\f$
real,dimension(ilg,icc)               :: rootdpth        !<99% soil rooting depth (m)
real,dimension(ilg,icc)               :: gleafmas        !<green leaf carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,dimension(ilg,icc)               :: stemmass        !<stem carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,dimension(ilg,icc)               :: rootmass        !<root carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,dimension(ilg,icc)               :: ngleafmas       !<green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)               :: nstemmass       !<stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg)                   :: afrleaf_redu_nh !<coeff. for reducing afrleaf after summer solstice in northern hemisphere
real,dimension(ilg)                   :: afrleaf_redu_sh !<coeff. for reducing afrleaf after summer solstice in southern hemisphere

!----- updated vars
real,intent(inout),dimension(ilg,icc)   :: nrootmass     !<root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,iccp1) :: nh4_mass      !<ammonium (NH4+) mass for individual PFTs + bare (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,iccp1) :: no3_mass      !<nitrate (NO3-) mass for individual PFTs + bare (\f$g N/m^2\f$)

!----- outputs

real,intent(out),dimension(ilg,icc)   :: ndemandveg_l           !<leaf nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: ndemandveg_s           !<stem nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: ndemandveg_r           !<root nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: ndemandveg_wp          !<whole plant pool-based nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: ndemandveg_wp_npp      !<whole plant npp-based nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nuptakeveg_nh4         !<total nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nuptakeveg_no3         !<total no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nuptakeveg_p_nh4       !<passive nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nuptakeveg_p_no3       !<passive no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nuptakeveg_a_actl_nh4  !<actual active nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nuptakeveg_a_actl_no3  !<actual active no3- uptake for individual PFTs (\f$g N/m^2 day\f$)

!----- local variables

integer i,j,k, k1, k2, m
character(8) :: pftkind
real :: temp, temp_nh4, temp_no3, temp_mineral, total_nuptake_p, total_nuptake_a_ptnl,diff
real,dimension(ilg,icc)   :: qfc_rz                 !<water removed from rooting zone soil layers by transpiration \f$[g m^{-2} day^{-1}]\f$
real,dimension(ilg,icc)   :: rootzw                 !<water content in rooting zone (\f$g/m2\f$)
real,dimension(ilg,icc)   :: nconc_rzw_nh4          !<ammonium concentration in rooting zone for individual PFTs (\f$ g N/g water \f$)
real,dimension(ilg,icc)   :: nconc_rzw_no3          !<nitrate concentration in rooting zone for individual PFTs (\f$ g N/g water \f$)
real,dimension(ilg,iccp1) :: nh4_mass_in            !<incoming ammonium (NH4+) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: no3_mass_in            !<incoming nitrate (NO3-) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nrootmass_in           !<incoming root nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: finerootfr             !<fraction of fine roots for individual PFTs
!real,dimension(ilg)       :: ndemand_wp                !<grid avg. nitrogen demand (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nuptakeveg_a_ptnl_nh4  !<potential active nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: nuptake_a_ptnl_nh4     !<grid avg. potential active nh4+ uptake (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: nuptakeveg_a_ptnl_no3  !<potential active no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: nuptake_a_ptnl_no3     !<grid avg. potential active no3- uptake (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: ndeffrac_wp            !<N deficit fraction used to calculate nuptake_a_coeff
real,dimension(ilg,icc)   :: ndemand_l_coeff        !<coeff. for leaf N demand
!-----

temp    = 0.0
temp_nh4= 0.0
temp_no3= 0.0
temp_mineral= 0.0
diff    = 0.0
total_nuptake_p= 0.0
total_nuptake_a_ptnl= 0.0



do 100 i = il1, il2
       !ndemand_wp(i)        = 0.0
       nuptake_a_ptnl_nh4(i)= 0.0
       nuptake_a_ptnl_no3(i)= 0.0
    do 110 j = 1, icc
       ndemandveg_l(i,j)     = 0.0
       ndemandveg_s(i,j)     = 0.0
       ndemandveg_r(i,j)     = 0.0
       ndemandveg_wp(i,j)    = 0.0
       ndemandveg_wp_npp(i,j)= 0.0
       nconc_rzw_nh4(i,j)    = 0.0
       nconc_rzw_no3(i,j)    = 0.0
       rootzw(i,j)           = 0.0
       qfc_rz(i,j)           = 0.0
       nuptakeveg_p_nh4(i,j) = 0.0
       nuptakeveg_p_no3(i,j) = 0.0
       nuptakeveg_a_ptnl_nh4(i,j)= 0.0
       nuptakeveg_a_ptnl_no3(i,j)= 0.0
       nuptakeveg_a_actl_nh4(i,j)= 0.0
       nuptakeveg_a_actl_no3(i,j)= 0.0
       nuptakeveg_nh4(i,j) = 0.0
       nuptakeveg_no3(i,j) = 0.0
       nrootmass_in(i,j)   = 0.0
       finerootfr(i,j)     = 0.0
       ndeffrac_wp(i,j)    = 0.0
       ndemand_l_coeff(i,j)= 1.0
110 continue
    do 120 j = 1, iccp1
      no3_mass_in(i,j) = 0.0
      nh4_mass_in(i,j) = 0.0
120 continue
100 continue

!--- Nitrogen demand for individual PFTs based on current time step's NPP (which we call net change)
! we realized that the NPP-based ndemand won't work during periods of negative NPP
do 130 j= 1,icc
   pftkind = pftlist(j)
   do 140 i = il1, il2

      if (fcancmx(i,j).gt.0.0) then

         !if (ntchlveg(i,j).gt.0.0) then
            ndemandveg_l(i,j)= (ntchlveg(i,j)*deltat/963.62)*1000./c2n_lmin(sort(j))   !in (g N/m^2 day)
         !endif
         !if (ntchsveg(i,j).gt.0.0 .and. pftkind.ne.'GrassC3 ' .and. pftkind.ne.'GrassC4 ') then
         if (pftkind.ne.'GrassC3 ' .and. pftkind.ne.'GrassC4 ') then
            ndemandveg_s(i,j)= (ntchsveg(i,j)*deltat/963.62)*1000./c2n_smin(sort(j))   !in (g N/m^2 day)
         endif
         !if (ntchrveg(i,j).gt.0.0) then
            ndemandveg_r(i,j)= (ntchrveg(i,j)*deltat/963.62)*1000./c2n_rmin(sort(j))   !in (g N/m^2 day)
         !endif
         ndemandveg_wp_npp(i,j)= ndemandveg_l(i,j) + ndemandveg_s(i,j) + ndemandveg_r(i,j)  !in (g N/m^2 day)

         !--- grid avg. nitrogen demand
         !ndemand_wp(i)  = ndemand_wp(i) + ndemandveg_wp(i,j)*fcancmx(i,j) !in (g N/m^2 day)
         !write(*,*)'j, ntchgavg, ndemand= ',j, ntchgavg(i), ndemand(i)

     endif !fcancmx

140 continue
130 continue

!--- Nitrogen demand for individual PFTs based on whole plant's carbon pools and minimum C:N ratios

do 150 j= 1,icc
   pftkind = pftlist(j)
   do 160 i = il1, il2
        ndemandveg_l(i,j)= 0.0
        ndemandveg_s(i,j)= 0.0
        ndemandveg_r(i,j)= 0.0
      if (fcancmx(i,j).gt.0.0) then

       if (gleafmas(i,j).gt.0.0 .and. lfstatus(i,j).ne.3 .and. lfstatus(i,j).ne.4) then
          !---NO demand for leaves in fall and dormant phenology modes
          ndemandveg_l(i,j)= gleafmas(i,j)*1000./c2n_lmin(sort(j))   !in (g N/m^2)
          ndemandveg_l(i,j)= max(0.0,ndemandveg_l(i,j) - ngleafmas(i,j))

          ! !---Reduce N allocation to L after summer solstice for dcd cold trees (BDL & NDL) and C3 grasses
          ! !---similar to what has been done in the C cycle.
          ! if (afrleaf_redu_nh(i).gt.0.0) then !Northern hemisphere
          !    ndemandveg_l(i,j)= ndemandveg_l(i,j) * afrleaf_redu_nh(i)
          ! elseif (afrleaf_redu_sh(i).gt.0.0) then !Southern hemisphere
          !    ndemandveg_l(i,j)= ndemandveg_l(i,j) * afrleaf_redu_sh(i)
          ! endif

       endif
       if (stemmass(i,j).gt.0.0 .and. ntchsveg(i,j).gt.0.0 ) then
          !---don't uptake N when no NPP. This should stop active N uptake when leaves are gone.
          ndemandveg_s(i,j)= stemmass(i,j)*1000./c2n_smin(sort(j))   !in (g N/m^2)
          ndemandveg_s(i,j)= max(0.0,ndemandveg_s(i,j) - nstemmass(i,j))
       endif

       if (rootmass(i,j).gt.0.0 .and. ntchrveg(i,j).gt.0.0 ) then
          !---don't uptake N when no NPP. This should stop active N uptake when leaves are gone.
          ndemandveg_r(i,j)= rootmass(i,j)*1000./c2n_rmin(sort(j))   !in (g N/m^2)
          ndemandveg_r(i,j)= max(0.0,ndemandveg_r(i,j) - nrootmass(i,j))
       endif
       ndemandveg_wp(i,j)= ndemandveg_l(i,j) + ndemandveg_s(i,j) + ndemandveg_r(i,j) !in (g N/m^2)

       ! !---coeff. for increasing ndemandveg_l in CO2 only runs
       ! if (pftkind.ne.'GrassC3 ' .and. pftkind.ne.'GrassC4 ') then
       !    ndeffrac_wp(i,j) = ndemandveg_wp(i,j)/((gleafmas(i,j)*1000./c2n_lmin(sort(j))) &
       !                                           +stemmass(i,j)*1000./c2n_smin(sort(j))  &
       !                                           +rootmass(i,j)*1000./c2n_rmin(sort(j)))
       ! else
       !    ndeffrac_wp(i,j) = ndemandveg_wp(i,j)/((gleafmas(i,j)*1000./c2n_lmin(sort(j))) &
       !                                           +rootmass(i,j)*1000./c2n_rmin(sort(j)))
       ! endif
       ! if (ndeffrac_wp(i,j) .lt. 0.15) then
       !    ndemand_l_coeff(i,j)= 1.0
       ! else
       !    !(0.7-0.5)/(0.24-0.15) = 2.22
       !    !0.5 is our usual ndemand_l_coeff
       !    !0.7 is what we want it to be for CO2 only run by 2018
       !    !0.12 and 0.24 are deficit fractions for PI and 2018 in CO2-only run
       !    ndemand_l_coeff(i,j)= 1.0 + max(0.0,2.22*(ndeffrac_wp(i,j)-0.15))
       ! ! endif
       !
       ! if (ndemand_l_coeff(i,j).gt.1.0 .and. pftkind.ne.'CropC3 ' .and. pftkind.ne.'CropC4 ') then !only for natural PFTs
       !
       !    diff = (ndemand_l_coeff(i,j)*ndemandveg_l(i,j)) - ndemandveg_l(i,j)
       !    ndemandveg_l(i,j) = ndemand_l_coeff(i,j)*ndemandveg_l(i,j)
       !    ndemandveg_r(i,j) = ndemand_l_coeff(i,j)*ndemandveg_r(i,j)
       !    ndemandveg_s(i,j) = ndemand_l_coeff(i,j)*ndemandveg_s(i,j)
       !    ndemandveg_wp(i,j)= ndemandveg_l(i,j) + ndemandveg_s(i,j) + ndemandveg_r(i,j)
       !
       ! endif


      endif !fcancmx

160 continue
150 continue

!--- water content of the rooting zone (mm or kg/m2) and total water removed from soil layers
!--- above the rooting zone by transpiration (g/m2.day)
do 170 j = 1, icc
  do 180 i = il1, il2
    do 190 k = 1, ignd

       if (zbotw(i,k).le.rootdpth(i,j)) then
           rootzw(i,j)= rootzw(i,j) + 1000.*thliq(i,k)*delzw(i,k) !water in rooting zone (mm or kg/m2)
!---------- qfc unit is kg/m2.sec = mm/s (it's the average daily transpiration)
           qfc_rz(i,j)= qfc_rz(i,j) + 1000.*86400.*qfc(i,k)       !total water removed (g/m2.day or 10^(-3) mm/day)
       endif

190 continue
    rootzw(i,j) = rootzw(i,j)*1000. !convert to (g/m2)

    !--- NH4+ & NO3- concentrations in rooting zone water (g.N/g.water)
    if (rootzw(i,j).ne.0.0) then

        nconc_rzw_nh4(i,j)= nh4_mass(i,j)/rootzw(i,j) !(g.N/g.water)
        nconc_rzw_no3(i,j)= no3_mass(i,j)/rootzw(i,j) !(g.N/g.water)

    endif

180 continue
170 continue

!----- passive nitrogen uptake

do 200 j= 1,icc
   do 210 i = il1, il2

      if (fcancmx(i,j).gt.0.0) then

        ! we need two coeffs to control how much of the NH4/NO3 is accessible
        nuptakeveg_p_nh4(i,j) = 0.5*qfc_rz(i,j)*coeff_p_nh4*nconc_rzw_nh4(i,j) !in (g N/m2 day)
        nuptakeveg_p_no3(i,j) = 0.5*qfc_rz(i,j)*coeff_p_no3*nconc_rzw_no3(i,j) !in (g N/m2 day)

        if(nuptakeveg_p_nh4(i,j).lt.0.0) then
            write(*,*)'Negative passive NH4+ uptake'
            write(*,*)'nuptakeveg_p_nh4 lt zero at i=',i,' for pft=',j
            write(*,*)'nuptakeveg_p_nh4 = ',nuptakeveg_p_nh4(i,j)
            call xit ('nuptake',-100)
        endif
        if(nuptakeveg_p_no3(i,j).lt.0.0) then
            write(*,*)'Negative passive NO3- uptake'
            write(*,*)'nuptakeveg_p_no3 lt zero at i=',i,' for pft=',j
            write(*,*)'nuptakeveg_p_no3 = ',nuptakeveg_p_no3(i,j)
            call xit ('nuptake',-200)
        endif

      endif !fcancmx

210 continue
200 continue

!--- fraction of fine roots based on total root biomass
k1=0
do 220 j = 1, ican
   if(j.eq.1) then
     k1 = k1 + 1
   else
     k1 = k1 + nol2pfts(j-1)
   endif
   k2 = k1 + nol2pfts(j) - 1

   do 230 m = k1, k2
     do 240 i = il1, il2

      if(j.le.2)then     ! trees
         finerootfr(i,m) = 1.-rootmass(i,m)/(0.6+rootmass(i,m))
      else               ! crop and grass
         finerootfr(i,m) = 1.0
      endif
240  continue
230  continue
220  continue

!--- potential (i.e. max. possible) active nitrogen uptake
!--- Note: potential "total" nitrogen uptake = passive uptake + potential active uptake
do 250 j= 1,icc
   do 260 i = il1, il2

    if (fcancmx(i,j).gt.0.0) then

      ! !---coeff. for active uptake
      ! if (pftkind.ne.'GrassC3 ' .and. pftkind.ne.'GrassC4 ') then
      !    ndeffrac_wp(i,j) = ndemandveg_wp(i,j)/((gleafmas(i,j)*1000./c2n_lmin(sort(j))) &
      !                                           +stemmass(i,j)*1000./c2n_smin(sort(j))  &
      !                                           +rootmass(i,j)*1000./c2n_rmin(sort(j)))
      ! else
      !    ndeffrac_wp(i,j) = ndemandveg_wp(i,j)/((gleafmas(i,j)*1000./c2n_lmin(sort(j))) &
      !                                           +rootmass(i,j)*1000./c2n_rmin(sort(j)))
      ! endif
      ! if (ndeffrac_wp(i,j) .lt. 0.15) then
      !    nuptake_a_coeff(i,j)= 0.5
      ! else
      !    ! (0.7-0.5)/(0.24-0.15) = 2.22
      !    ! 0.5 is our usual nuptake_a_coeff
      !    ! 0.7 is what we want it to be for CO2 only run by 2018
      !    ! 0.12 and 0.24 are deficit fractions for PI and 2018 in CO2-only run
      !    nuptake_a_coeff(i,j)= 0.5 + min(0.3,max(0.,2.22*(ndeffrac_wp(i,j)-0.15)))
      ! endif


      temp     = coeff_a*(finerootfr(i,j)*rootmass(i,j)*1000.) !rootmass converted to g.C/m2

      !temp_nh4= kphalf*rootdpth(i,j)  + (nh4_mass(i,j)/b_nh4)
      !temp_no3= kphalf*rootdpth(i,j)  + (no3_mass(i,j)/b_no3)
      !if (rootdpth(i,j).ne.0.0 .and. temp_nh4.ne.0.0) then
      !    nuptakeveg_a_ptnl_nh4(i,j)= 0.5*(nh4_mass(i,j)/b_nh4)*temp/temp_nh4 !in (g N/m2 day)
      !endif
      !if (rootdpth(i,j).ne.0.0 .and. temp_no3.ne.0.0) then
      !    nuptakeveg_a_ptnl_no3(i,j)= 0.5*(no3_mass(i,j)/b_no3)*temp/temp_no3 !in (g N/m2 day)
      !endif

      temp_mineral= kphalf*rootdpth(i,j)  + (nh4_mass(i,j)/b_nh4) + (no3_mass(i,j)/b_no3)
      if (rootdpth(i,j).ne.0.0 .and. temp_mineral.ne.0.0) then
          nuptakeveg_a_ptnl_nh4(i,j)= 1.0*(nh4_mass(i,j)/b_nh4)*temp/temp_mineral !in (g N/m2 day)
          nuptakeveg_a_ptnl_no3(i,j)= 1.0*(no3_mass(i,j)/b_no3)*temp/temp_mineral !in (g N/m2 day)
      endif

      temp=0.0
      temp_mineral=0.0

      !--- grid avg. (g N/m2 day)
      nuptake_a_ptnl_nh4(i)  = nuptake_a_ptnl_nh4(i)  + nuptakeveg_a_ptnl_nh4(i,j)*fcancmx(i,j)
      nuptake_a_ptnl_no3(i)  = nuptake_a_ptnl_no3(i)  + nuptakeveg_a_ptnl_no3(i,j)*fcancmx(i,j)

      if( nuptakeveg_a_ptnl_nh4(i,j).lt.0.0) then
           write(*,*)'nuptakeveg_a_ptnl_nh4 lt zero at i=',i,' for pft=',j
           write(*,*)'nuptakeveg_a_ptnl_nh4 = ',nuptakeveg_a_ptnl_nh4(i,j)
           call xit ('nuptake',-300)
      endif
      if( nuptakeveg_a_ptnl_no3(i,j).lt.0.0) then
           write(*,*)'nuptakeveg_a_ptnl_no3 lt zero at i=',i,' for pft=',j
           write(*,*)'nuptakeveg_a_ptnl_no3 = ',nuptakeveg_a_ptnl_no3(i,j)
           call xit ('nuptake',-400)
      endif

    endif !fcancmx

260 continue
250 continue

!--- actual active nitrogen uptake

do 270 j= 1, icc
   !pftkind= pftlist(j)
   do 280 i = il1, il2

    if (fcancmx(i,j).gt.0.0) then

     total_nuptake_p      = nuptakeveg_p_nh4(i,j) + nuptakeveg_p_no3(i,j)
     total_nuptake_a_ptnl = nuptakeveg_a_ptnl_nh4(i,j) + nuptakeveg_a_ptnl_no3(i,j)

     !--- calculate actual active N uptake
      !if (ndemandveg_wp(i,j) .ge. (total_nuptake_p+total_nuptake_a_ptnl)) then
      if (ndemandveg_wp_npp(i,j) .ge. (total_nuptake_p+total_nuptake_a_ptnl)) then

          nuptakeveg_a_actl_nh4(i,j)= nuptakeveg_a_ptnl_nh4(i,j)
          nuptakeveg_a_actl_no3(i,j)= nuptakeveg_a_ptnl_no3(i,j)

      !elseif ((ndemandveg_wp(i,j) .ge. total_nuptake_p) .and. (ndemandveg_wp(i,j) .lt. (total_nuptake_p+total_nuptake_a_ptnl))) then
      elseif ((ndemandveg_wp_npp(i,j) .ge. total_nuptake_p) .and. (ndemandveg_wp_npp(i,j) .lt. (total_nuptake_p+total_nuptake_a_ptnl))) then

          !nuptakeveg_a_actl_nh4(i,j)= (ndemandveg_wp(i,j)-total_nuptake_p)*(nuptakeveg_a_ptnl_nh4(i,j)/total_nuptake_a_ptnl)
          !nuptakeveg_a_actl_no3(i,j)= (ndemandveg_wp(i,j)-total_nuptake_p)*(nuptakeveg_a_ptnl_no3(i,j)/total_nuptake_a_ptnl)
          nuptakeveg_a_actl_nh4(i,j)= (ndemandveg_wp_npp(i,j)-total_nuptake_p)*(nuptakeveg_a_ptnl_nh4(i,j)/total_nuptake_a_ptnl)
          nuptakeveg_a_actl_no3(i,j)= (ndemandveg_wp_npp(i,j)-total_nuptake_p)*(nuptakeveg_a_ptnl_no3(i,j)/total_nuptake_a_ptnl)

      !elseif (ndemandveg_wp(i,j) .lt. total_nuptake_p) then
      elseif (ndemandveg_wp_npp(i,j) .lt. total_nuptake_p) then

          nuptakeveg_a_actl_nh4(i,j)= 0.0
          nuptakeveg_a_actl_no3(i,j)= 0.0

      endif
      !

      ! ! testing Vivek's suggestion ---\
      ! nuptakeveg_p_nh4(i,j)= min(ndemandveg_wp(i,j),nh4_mass(i,j)/real(spinfast))
      ! nuptakeveg_p_no3(i,j)= 0.0
      ! nuptakeveg_a_actl_nh4(i,j)=0.0
      ! nuptakeveg_a_actl_no3(i,j)=0.0
      ! ! testing Vivek's suggestion ---/


      nuptakeveg_nh4(i,j)= nuptakeveg_p_nh4(i,j) + nuptakeveg_a_actl_nh4(i,j) !in (g N/m2 day)
      nuptakeveg_no3(i,j)= nuptakeveg_p_no3(i,j) + nuptakeveg_a_actl_no3(i,j) !in (g N/m2 day)

    endif !fcancmx

280 continue
270 continue


!--- Updating pools and checking the mass conservation
     !
     !Note that for the nrootmass(i,j) pool, the total nuptake (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))
     !comes in through nallocveg_l/s/r(i,j) in nallocate.f90, therefore no need to update the nrootmass(i,j)
     !pool here.
do 290 j= 1, icc
   do 300 i = il1, il2

      !--- nh4_mass & no3_mass
      !if ((nh4_mass(i,j)+no3_mass(i,j)).ne.0.0) then

        no3_mass_in(i,j) = no3_mass(i,j) !to check the balance
        nh4_mass_in(i,j) = nh4_mass(i,j) !to check the balance

        nh4_mass(i,j) = nh4_mass(i,j) - real(spinfast)*nuptakeveg_nh4(i,j)
        no3_mass(i,j) = no3_mass(i,j) - real(spinfast)*nuptakeveg_no3(i,j)

        ! if (spinfast.gt.1 .and. nh4_mass(i,j).lt.0.0 .and. abs(nh4_mass(i,j)).lt.1.E-15) then
        !    nh4_mass(i,j)= 0.0
        ! endif

        !adjusting outfluxes to prevent -ve nh4_mass(i,j)
        if (nh4_mass(i,j).lt.0.0) then
            write(*,*)'nh4_mass lt zero in nuptake.f90 at i=',i,' for pft=',j
            ! write(*,*)'nh4_mass_in(i,j)   = ',nh4_mass_in(i,j)
            ! write(*,*)'nh4_mass(i,j)      = ',nh4_mass(i,j)
            ! write(*,*)'nuptakeveg_nh4(i,j)= ',real(spinfast)*nuptakeveg_nh4(i,j)
            write(*,*)'adjusting outfluxes to prevent -ve nh4_mass(i,j)'
            temp = real(spinfast)*nuptakeveg_nh4(i,j)
            nuptakeveg_nh4(i,j) = nuptakeveg_nh4(i,j) - nuptakeveg_nh4(i,j) *abs(nh4_mass(i,j)/temp)
            nh4_mass(i,j) = 0.0
            temp = 0.0
        endif

        !adjusting outfluxes to prevent -ve no3_mass(i,j)
        if (no3_mass(i,j).lt.0.0) then
            write(*,*)'no3_mass lt in nuptake.f90 zero at i=',i,' for pft=',j
            ! write(*,*)'no3_mass(i,j)      = ',no3_mass(i,j)
            ! write(*,*)'nuptakeveg_no3(i,j)= ',nuptakeveg_no3(i,j)
            write(*,*)'adjusting outfluxes to prevent -ve no3_mass(i,j)'
            temp = real(spinfast)*nuptakeveg_no3(i,j)
            nuptakeveg_no3(i,j) = nuptakeveg_no3(i,j) - nuptakeveg_no3(i,j) *abs(no3_mass(i,j)/temp)
            no3_mass(i,j)       = 0.0
            temp = 0.0
        endif

        !checking mass conservation for nh4_mass(i,j)
        if ((nh4_mass_in(i,j) - nh4_mass(i,j)-nuptakeveg_nh4(i,j)) .gt. ntolerance &
                                                           .and. spinfast.eq.1) then
            write(*,*)'imbalance in ammonium pool within the nuptake subroutine at (i)=',i,'pft=',j
            call xit ('nuptake',-700)
        endif

        !checking mass conservation for no3_mass(i,j)
        if ((no3_mass_in(i,j) - no3_mass(i,j)-nuptakeveg_no3(i,j)) .gt. ntolerance &
                                                           .and. spinfast.eq.1) then
            write(*,*)'imbalance in nitrate pool within the nuptake subroutine at (i)=',i,'pft=',j
            call xit ('nuptake',-800)
        endif


300   continue
290   continue



end
