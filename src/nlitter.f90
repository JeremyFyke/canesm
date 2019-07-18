!>\file
!>Calculates the N litter generated from leaves, stem, and root components after
!!vegetation dies due to reduced growth efficiency or due to aging (the intrinsic mortality)
!!@author Ali Asaadi
!!
!!Minimum and maximum bounds for leaves, stem, and roots C:N ratios are set following Wania et al. (2012) [Carbon-nitrogen
!!feedbacks in the UVic ESCM, Geosci. Model Dev., 5, 1137-1160]. Nitrogen demand has been calculated for individual PFTs
!!based on whole plant's carbon pools and minimum C:N ratios.
!!Water content of the rooting zone (mm or kg/m2) and total water removed from soil layers above the rooting zone by
!!transpiration (g/m2.day) is calculated in order to obtain NH4+ & NO3- concentrations in rooting zone water (g.N/g.water).
!!Passive nitrogen uptake from each inorganic pool is formulated as
!!\f$nuptakeveg_p_nh4(i,j)= qfc_rz(i,j)*coeff_p_nh4*nconc_rzw_nh4(i,j)\f$
!!\f$nuptakeveg_p_no3(i,j)= qfc_rz(i,j)*coeff_p_no3*nconc_rzw_no3(i,j)\f$
!!where qfc_rz(i,j) indicates the total water removed from soil layers above the rooting zone, nconc_rzw_nh4(i,j) is
!!NH4+/NO3- concentration in rooting zone water (g.N/g.water), and coeff_p_nh4/no3 is a coefficient to control how much
!!of the NH4+/NO3- is accessible to the plant.
!!Potential (i.e. max. possible) active nitrogen uptake is formulates as
!!\f$nuptakeveg_a_ptnl_nh4(i,j)= (nh4_mass(i,j)/b_nh4)*coeff_a*(finerootfr(i,j)*rootmass(i,j))/(kphalf*rootdpth(i,j)+(nh4_mass(i,j)/b_nh4))\f$
!!\f$nuptakeveg_a_ptnl_no3(i,j)= (no3_mass(i,j)/b_no3)*coeff_a*(finerootfr(i,j)*rootmass(i,j))/(kphalf*rootdpth(i,j)+(no3_mass(i,j)/b_no3))\f$
!!where fraction of fine roots (finerootfr(i,j)) is calculated based on total root biomass, coeff_a and kphalf are PFT-dependent maximum uptake
!!rate per unit root mass and half-saturation constant, following Wania et al. (2012). b_nh4 and b_no3 indicate sorption/desorption buffer factor
!!for NH4+ and NO3-.
!!Since the active N uptake is a costly process for plants, having potential active N uptake and depending on the amount of the total plant's
!!N demand, the actual active N uptake is calculated as a fraction of the potential active uptake. The final total nitrogen uptake by plant is
!!then equal to the passive uptake plus the actual active uptake, and it is what will be used to allocate to the plant.




subroutine nlitter(il1,               il2,          sort,              fcancmx,           &
                   spinfast,          lfstatus,     deltat,            tltrleaf,          &
                   tltrstem,          tltrroot,     gl2bl_grass_cflux, bl2ltr_grass_cflux,&
                   gleafmas,          bleafmas,     stemmass,          rootmass,          &
                   c2nveg_l,                                                              &
                   !--- input variables above this line                                   !
                   ngleafmas,         ngleafmas_ns, ngleafmas_s,       nbleafmas,         &
                   nstemmass,         nstemmass_ns, nstemmass_s,       nrootmass,         &
                   nrootmass_ns,      nrootmass_s,  nlitrmass,                            &
                   !--- variables updated above this line                                 !
                   gl2bl_grass_nflux, nlitrveg_l, nlitrveg_s,          nlitrveg_r)
                   !--- output variables above this line

!-------------------------------------------------
! 04 March 2019: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, pftlist, nresorp_coeff, ntolerance, c2n_lmin

implicit none

!ignd: number of soil layers
!icc : number of ctem pfts, currently 9
!ilg : number of grid cells in each latitude circle
!ican: number of class pfts, currently 4

!----- inputs
integer,intent(in)                     :: il1                !<il1=1
integer,intent(in)                     :: il2                !<il2=ilg (no. of grid cells in latitude circle)
integer                                :: iday               !<day of year
integer,intent(in)                     :: spinfast           !<spinup factor for soil carbon & nitrogen pools
integer,intent(in),dimension(ilg,icc)  :: lfstatus           !<integer indicating leaf status or mode (max. growth=1, normal growth=2, fall=3, no leaves=4)
integer,intent(in),dimension(icc)      :: sort               !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real,dimension(ilg)                    :: afrleaf_redu_sh    !<coeff. for reducing afrleaf after summer solstice in southern hemisphere
real,intent(in)                        :: deltat             !<CTEM timestep in days
real,intent(in),dimension(ilg,icc)     :: fcancmx            !<max. fractional coverage of ctem's 9 pfts
real,intent(in),dimension(ilg,icc)     :: tltrleaf           !<total carbon leaf litter fall rate (u-mol co2/m2.sec)
real,intent(in),dimension(ilg,icc)     :: tltrstem           !<total carbon stem litter fall rate (u-mol co2/m2.sec)
real,intent(in),dimension(ilg,icc)     :: tltrroot           !<total carbon root litter fall rate (u-mol co2/m2.sec)
real,intent(in),dimension(ilg,icc)     :: gleafmas           !<green leaf carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,intent(in),dimension(ilg,icc)     :: bleafmas           !<brown leaf carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,intent(in),dimension(ilg,icc)     :: stemmass           !<stem carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,intent(in),dimension(ilg,icc)     :: rootmass           !<root carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,intent(in),dimension(ilg,icc)     :: gl2bl_grass_cflux  !<carbon flux from gleafmas to bleafmass (\f$kg C/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: bl2ltr_grass_cflux !<litter carbon flux from bleafmas to litrmass (\f$kg C/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: c2nveg_l           !<simulated daily C:N ratio for leaves

!----- outputs
real,intent(out),dimension(ilg,icc)    :: nlitrveg_l         !<leaf N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)    :: nlitrveg_s         !<stem N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)    :: nlitrveg_r         !<root N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)    :: gl2bl_grass_nflux  !<N flux from ngleafmas to nbleafmas (\f$g N/m^2 day\f$)

!----- updated vars
real,intent(inout),dimension(ilg,icc)  :: ngleafmas          !<green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)  :: ngleafmas_ns       !<non-structural green leaf N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)  :: ngleafmas_s        !<structural green leaf N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)  :: nbleafmas          !<brown leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)  :: nstemmass          !<stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)  :: nstemmass_ns       !<non-structural stem N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)  :: nstemmass_s        !<structural stem N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)  :: nrootmass          !<root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)  :: nrootmass_ns       !<non-structural root N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)  :: nrootmass_s        !<structural root N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,iccp1):: nlitrmass          !<N litter mass for individual PFTs + bare (\f$g N/m^2\f$)

!----- local variables
integer i, j, use_spinfast
character(8) :: pftkind
real         :: temp, temp1,temp2,temp3    !<temporary variable
real         :: gleafltr_fr                !<fraction of C gleafmas falling as litter
real         :: stemltr_fr                 !<fraction of C stemmass falling as litter
real         :: rootltr_fr                 !<fraction of C rootmass falling as litter
real,dimension(ilg,icc)   :: ngleafmas_ns_in  !<incoming non-structural N green leaf mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: ngleafmas_s_in   !<incoming structural N green leaf mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: ngleafmas_in     !<incoming total N green leaf mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nbleafmas_in     !<incoming N brown leaf mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nstemmass_ns_in  !<incoming non-structural N stem mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nstemmass_s_in   !<incoming structural N stem mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nstemmass_in     !<incoming total N stem mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nrootmass_ns_in  !<incoming non-structural N root mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nrootmass_s_in   !<incoming structural N root mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nrootmass_in     !<incoming total N root mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: nlitrmass_in     !<incoming N litter mass before being updated (\f$g N/m^2\f$)

!-----
temp = 0.0
temp1= 0.0
temp2= 0.0
temp3= 0.0
gleafltr_fr = 0.0
stemltr_fr  = 0.0
rootltr_fr  = 0.0
use_spinfast= 1
!-----

do 100 i = il1, il2
   do 110 j = 1, icc
      nlitrveg_l(i,j)       = 0.0
      nlitrveg_s(i,j)       = 0.0
      nlitrveg_r(i,j)       = 0.0
      ngleafmas_ns_in(i,j)  = 0.0
      ngleafmas_s_in(i,j)   = 0.0
      ngleafmas_in(i,j)     = 0.0
      nbleafmas_in(i,j)     = 0.0
      nstemmass_ns_in(i,j)  = 0.0
      nstemmass_s_in(i,j)   = 0.0
      nstemmass_in(i,j)     = 0.0
      nrootmass_ns_in(i,j)  = 0.0
      nrootmass_s_in(i,j)   = 0.0
      nrootmass_in(i,j)     = 0.0
      nlitrmass_in(i,j)     = 0.0
      gl2bl_grass_nflux(i,j)= 0.0
110 continue
      nlitrmass_in(i,iccp1)= 0.0
100 continue

!litterfall is calculated based on the fraction of L, S, and R carbon mass falling as litter multiplied
!by their N mass counterparts.
do 120 j= 1,icc
   pftkind = pftlist(j)
   do 130 i = il1, il2
    if (fcancmx(i,j).gt.0.0) then
     !Fraction of gleafmas falling as litter
       if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
         if (ngleafmas(i,j).gt.0.0 .and. gleafmas(i,j).ne.0.0) then

          !gl2bl_grass_nflux(i,j) = (gl2bl_grass_cflux(i,j)/gleafmas(i,j)) * ngleafmas(i,j)
          gl2bl_grass_nflux(i,j) = (gl2bl_grass_cflux(i,j)/(gl2bl_grass_cflux(i,j)+gleafmas(i,j))) * ngleafmas(i,j)
          ! CHECK THIS BACK AGAIN
          !gl2bl_grass_nflux(i,j) = gl2bl_grass_cflux(i,j)*1000./c2nveg_l(i,j)

         endif
       else !trees and crops
          if (gleafmas(i,j).ne.0.0) then
             temp1 = (deltat/963.62)*tltrleaf(i,j) !tltrleaf converted to (kg C/m^2 .day)
             gleafltr_fr = min(temp1/(temp1+gleafmas(i,j)),1.0)
          endif
       endif


     !leaf N resorption during fall season for dcd trees (calculated in nallocate.f90 subroutine) has been set to 54%
     !thus the remaining 46% goes to the leaf litter for these pfts.
     if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
         if (bleafmas(i,j).ne.0.0) then
            nlitrveg_l(i,j) = (bl2ltr_grass_cflux(i,j)/bleafmas(i,j))*nbleafmas(i,j)
         endif
     else !trees and crops

        ! resorption of N for BdlDCoTr, BdlDDrTr, NdlDcTr PFTs during leaf fall
        if (lfstatus(i,j).eq.3  .and. (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' .or. pftkind == 'NdlDcTr ')) then

            nlitrveg_l(i,j) = (1.0-nresorp_coeff(sort(j)))*gleafltr_fr*ngleafmas(i,j) !gleafmas N falling as litter (g N/m^2 day)

        else !crops, evg, and not fall for dcd

            nlitrveg_l(i,j) = gleafltr_fr*ngleafmas(i,j)

        endif

     endif
     gleafltr_fr = 0.0

     ! stem litter
     if (stemmass(i,j).ne.0.0) then
        temp2 = (deltat/963.62)*tltrstem(i,j)
        stemltr_fr = min(temp2/(temp2+stemmass(i,j)),1.0)
     endif
     nlitrveg_s(i,j)= stemltr_fr*nstemmass(i,j) !stem N mass falling as litter
     temp2 = 0.0
     stemltr_fr = 0.0

     ! root litter
     if (rootmass(i,j).ne.0.0) then
        temp3 = (deltat/963.62)*tltrroot(i,j)
        rootltr_fr = min(temp3/(temp3+rootmass(i,j)),1.0)
     endif
     nlitrveg_r(i,j)= rootltr_fr*nrootmass(i,j) !root N mass falling as litter
     temp3 = 0.0
     rootltr_fr = 0.0

    endif !for fcancmx

130 continue
120 continue

!--- Updating pools and checking the mass conservation

do 140 j= 1, icc
   pftkind = pftlist(j)
   do 150 i = il1, il2

      ngleafmas_ns_in(i,j)= ngleafmas_ns(i,j) !to check the balance
      ngleafmas_s_in(i,j) = ngleafmas_s(i,j)  !to check the balance
      ngleafmas_in(i,j)   = ngleafmas(i,j)    !to check the balance
      nbleafmas_in(i,j)   = nbleafmas(i,j)    !to check the balance
      nstemmass_ns_in(i,j)= nstemmass_ns(i,j) !to check the balance
      nstemmass_s_in(i,j) = nstemmass_s(i,j)  !to check the balance
      nstemmass_in(i,j)   = nstemmass(i,j)    !to check the balance
      nrootmass_ns_in(i,j)= nrootmass_ns(i,j) !to check the balance
      nrootmass_s_in(i,j) = nrootmass_s(i,j)  !to check the balance
      nrootmass_in(i,j)   = nrootmass(i,j)    !to check the balance
      nlitrmass_in(i,j)   = nlitrmass(i,j)    !to check the balance

      !-------------------------------------------------------------
      !--- 1) ngleafmas

      if (ngleafmas(i,j).ne.0.0) then

         if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
            ngleafmas_ns(i,j)= ngleafmas_ns_in(i,j)- gl2bl_grass_nflux(i,j)*(ngleafmas_ns_in(i,j)/ngleafmas_in(i,j))
            ngleafmas_s(i,j) = ngleafmas_s_in(i,j) - gl2bl_grass_nflux(i,j)*(ngleafmas_s_in(i,j)/ngleafmas_in(i,j))
         else !trees and crops
            ngleafmas_ns(i,j)= ngleafmas_ns_in(i,j)- nlitrveg_l(i,j)*(ngleafmas_ns_in(i,j)/ngleafmas_in(i,j))
            ngleafmas_s(i,j) = ngleafmas_s_in(i,j) - nlitrveg_l(i,j)*(ngleafmas_s_in(i,j)/ngleafmas_in(i,j))
         endif

      endif !for ngleafmas(i,j)

      ngleafmas(i,j)= ngleafmas_ns(i,j) + ngleafmas_s(i,j)

      !adjusting outfluxes to prevent -ve ngleafmas_ns(i,j)
      if (ngleafmas_ns(i,j) .lt. 0.0) then
         write(*,*)'ngleafmas_ns lt zero in nlitter.f90 at i=',i,' for pft=',j
         write(*,*)'ngleafmas_ns(i,j)     = ',ngleafmas_ns(i,j)
         write(*,*)'nlitrveg_l(i,j)       = ',nlitrveg_l(i,j)
         write(*,*)'gl2bl_grass_nflux(i,j)= ',gl2bl_grass_nflux(i,j)
         write(*,*)'adjusting outfluxes to prevent -ve ngleafmas_ns(i,j)'

         if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
            temp = gl2bl_grass_nflux(i,j)*(ngleafmas_ns_in(i,j)/ngleafmas_in(i,j))
            gl2bl_grass_nflux(i,j) = gl2bl_grass_nflux(i,j) - gl2bl_grass_nflux(i,j)*abs(ngleafmas_ns(i,j)/temp)
            ngleafmas_s(i,j) = ngleafmas_s_in(i,j) - gl2bl_grass_nflux(i,j)*(ngleafmas_s_in(i,j)/ngleafmas_in(i,j))
         else
            temp = nlitrveg_l(i,j)*(ngleafmas_ns_in(i,j)/ngleafmas_in(i,j))
            nlitrveg_l(i,j)= nlitrveg_l(i,j) - nlitrveg_l(i,j)*abs(ngleafmas_ns(i,j)/temp)
            ngleafmas_s(i,j) = ngleafmas_s_in(i,j) - nlitrveg_l(i,j)*(ngleafmas_s_in(i,j)/ngleafmas_in(i,j))
         endif
         ngleafmas_ns(i,j) = 0.0
         temp              = 0.0
         ngleafmas(i,j)    = ngleafmas_ns(i,j) + ngleafmas_s(i,j)
      endif ! for ngleafmas_ns(i,j)

      !adjusting outfluxes to prevent -ve ngleafmas_s(i,j)
      if (ngleafmas_s(i,j) .lt. 0.0) then
         write(*,*)'ngleafmas_s lt zero in nlitter.f90 at i=',i,' for pft=',j
         write(*,*)'ngleafmas_s(i,j)      = ',ngleafmas_s(i,j)
         write(*,*)'nlitrveg_l(i,j)       = ',nlitrveg_l(i,j)
         write(*,*)'gl2bl_grass_nflux(i,j)= ',gl2bl_grass_nflux(i,j)
         write(*,*)'adjusting outfluxes to prevent -ve ngleafmas_s(i,j)'
         if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
            temp = gl2bl_grass_nflux(i,j)*(ngleafmas_s_in(i,j)/ngleafmas_in(i,j))
            gl2bl_grass_nflux(i,j) = gl2bl_grass_nflux(i,j) - gl2bl_grass_nflux(i,j)*abs(ngleafmas_s(i,j)/temp)
            ngleafmas_ns(i,j)= ngleafmas_ns_in(i,j)- gl2bl_grass_nflux(i,j)*(ngleafmas_ns_in(i,j)/ngleafmas_in(i,j))
         else
            temp = nlitrveg_l(i,j)*(ngleafmas_s_in(i,j)/ngleafmas_in(i,j))
            nlitrveg_l(i,j)= nlitrveg_l(i,j) - nlitrveg_l(i,j)*abs(ngleafmas_s(i,j)/temp)
            ngleafmas_ns(i,j)= ngleafmas_ns_in(i,j)- nlitrveg_l(i,j)*(ngleafmas_ns_in(i,j)/ngleafmas_in(i,j))
         endif
         ngleafmas_s(i,j)  = 0.0
         temp              = 0.0
         ngleafmas(i,j)    = ngleafmas_ns(i,j) + ngleafmas_s(i,j)
      endif ! for ngleafmas_s(i,j)


      !checking mass conservation for ngleafmas(i,j)
      if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
        if ((ngleafmas_in(i,j) - ngleafmas(i,j) - gl2bl_grass_nflux(i,j)).gt.ntolerance &
                                                                .and. spinfast.eq.1) then
           write(*,*)'imbalance in ngleafmas pool within the nlitter subroutine at (i)=',i,'pft=',j
           call xit ('nlitter',-100)
        endif
      else
        if ((ngleafmas_in(i,j) - ngleafmas(i,j) - nlitrveg_l(i,j)).gt.ntolerance &
                                                         .and. spinfast.eq.1) then
           write(*,*)'imbalance in ngleafmas pool within the nlitter subroutine at (i)=',i,'pft=',j
           call xit ('nlitter',-200)
        endif
      endif

      !-------------------------------------------------------------
      !--- 2) nbleafmas

      if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
        nbleafmas(i,j) = nbleafmas(i,j) + gl2bl_grass_nflux(i,j) - nlitrveg_l(i,j)
      else !trees and crops
        nbleafmas(i,j) = 0.0
      endif

      !adjusting outfluxes to prevent -ve nbleafmas(i,j)
      if (nbleafmas(i,j) .lt. 0.0) then
         write(*,*)'nbleafmas lt zero in nlitter.f90 at i=',i,' for pft=',j
         write(*,*)'nbleafmas(i,j)        = ',nbleafmas(i,j)
         write(*,*)'nlitrveg_l(i,j)       = ',nlitrveg_l(i,j)
         write(*,*)'gl2bl_grass_nflux(i,j)= ',gl2bl_grass_nflux(i,j)
         write(*,*)'adjusting outfluxes to prevent -ve nbleafmas(i,j)'

         if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
            temp = nlitrveg_l(i,j)
            nlitrveg_l(i,j) = nlitrveg_l(i,j) - nlitrveg_l(i,j)*abs(nbleafmas(i,j)/temp)
         endif
         nbleafmas(i,j) = 0.0
         temp           = 0.0
      endif

      !checking mass conservation for nbleafmas(i,j)
      if ((nbleafmas_in(i,j) - nbleafmas(i,j) + gl2bl_grass_nflux(i,j) - nlitrveg_l(i,j)).gt.ntolerance &
                                                                                .and. spinfast.eq.1) then
         write(*,*)'imbalance in nbleafmas pool within the nlitter subroutine at (i)=',i,'pft=',j
         call xit ('nlitter',-300)
      endif

      !-------------------------------------------------------------
      !
      !---- Crops get harvested and spinfast>1 does not work for them. Therefore we make spinfast=1 for crops' S & R pools
      !---- For now we skip spifast>1 for grasses as well as.
      if (pftkind == 'CropC3 ' .or. pftkind == 'CropC4 ') then ! .or. pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
         use_spinfast = 1
      else
         use_spinfast = spinfast
      endif

      !--- 3) nstemmass

      if (nstemmass(i,j).ne.0.0) then
          nstemmass_ns(i,j)= nstemmass_ns_in(i,j)- real(use_spinfast)*nlitrveg_s(i,j)*(nstemmass_ns_in(i,j)/nstemmass_in(i,j))
          nstemmass_s(i,j) = nstemmass_s_in(i,j) - real(use_spinfast)*nlitrveg_s(i,j)*(nstemmass_s_in(i,j)/nstemmass_in(i,j))
      endif

      nstemmass(i,j)= nstemmass_ns(i,j) + nstemmass_s(i,j)

      !adjusting outfluxes to prevent -ve nstemmass_ns(i,j)
      if (nstemmass_ns(i,j) .lt. 0.0) then
         write(*,*)'nstemmass_ns lt zero in nlitter.f90 at i=',i,' for pft=',j
         write(*,*)'nstemmass_ns(i,j)= ',nstemmass_ns(i,j)
         write(*,*)'nlitrveg_s(i,j)  = ',nlitrveg_s(i,j)
         write(*,*)'adjusting outfluxes to prevent -ve nstemmass_ns(i,j)'

         temp = real(use_spinfast)*(nlitrveg_s(i,j)*(nstemmass_ns_in(i,j)/nstemmass_in(i,j)))
         nlitrveg_s(i,j)   = nlitrveg_s(i,j)  - nlitrveg_s(i,j)*abs(nstemmass_ns(i,j)/temp)
         nstemmass_ns(i,j) = 0.0
         temp = 0.0
         nstemmass_s(i,j) = nstemmass_s_in(i,j) - real(use_spinfast)*nlitrveg_s(i,j)  &
                                               *(nstemmass_s_in(i,j)/nstemmass_in(i,j))
         nstemmass(i,j)   = nstemmass_ns(i,j)+ nstemmass_s(i,j)
      endif

      !adjusting outfluxes to prevent -ve nstemmass_s(i,j)
      if (nstemmass_s(i,j) .lt. 0.0) then
         write(*,*)'nstemmass_s lt zero in nlitter.f90 at i=',i,' for pft=',j
         write(*,*)'nstemmass_s(i,j) = ',nstemmass_s(i,j)
         write(*,*)'nlitrveg_s(i,j)  = ',nlitrveg_s(i,j)
         write(*,*)'adjusting outfluxes to prevent -ve nstemmass_s(i,j)'

         temp = real(use_spinfast)*(nlitrveg_s(i,j)*(nstemmass_s_in(i,j)/nstemmass_in(i,j)))
         nlitrveg_s(i,j) = nlitrveg_s(i,j)  - nlitrveg_s(i,j)*abs(nstemmass_s(i,j)/temp)
         nstemmass_s(i,j)= 0.0
         temp = 0.0
         nstemmass_ns(i,j)= nstemmass_ns_in(i,j)- real(use_spinfast)*nlitrveg_s(i,j) &
                                           *(nstemmass_ns_in(i,j)/nstemmass_in(i,j))
         nstemmass(i,j)   = nstemmass_ns(i,j)+ nstemmass_s(i,j)
      endif

      !checking mass conservation for nstemmass(i,j)
      if ((nstemmass_in(i,j) - nstemmass(i,j) - nlitrveg_s(i,j)) .gt. ntolerance &
                                                         .and. spinfast.eq.1) then
         write(*,*)'imbalance in nstemmass pool within the nlitter subroutine at (i)=',i,'pft=',j
         call xit ('nlitter',-400)
      endif


      !--- 4) nrootmass

      if (nrootmass(i,j).ne.0.0) then
          nrootmass_ns(i,j)= nrootmass_ns(i,j)- real(use_spinfast)*nlitrveg_r(i,j)*(nrootmass_ns(i,j)/nrootmass(i,j))
          nrootmass_s(i,j) = nrootmass_s(i,j) - real(use_spinfast)*nlitrveg_r(i,j)*(nrootmass_s(i,j)/nrootmass(i,j))
      endif

      nrootmass(i,j)= nrootmass_ns(i,j) + nrootmass_s(i,j)

      !adjusting outfluxes to prevent -ve nrootmass_ns(i,j)
      if (nrootmass_ns(i,j) .lt. 0.0) then
         write(*,*)'nrootmass_ns lt zero in nlitter.f90 at i=',i,' for pft=',j
         write(*,*)'nrootmass_ns(i,j)= ',nrootmass_ns(i,j)
         write(*,*)'nlitrveg_r(i,j)  = ',nlitrveg_r(i,j)
         write(*,*)'adjusting outfluxes to prevent -ve nrootmass_ns(i,j)'

         temp = real(use_spinfast)*(nlitrveg_r(i,j)*(nrootmass_ns(i,j)/nrootmass(i,j)))
         nlitrveg_r(i,j)   = nlitrveg_r(i,j)  - nlitrveg_r(i,j)*abs(nrootmass_ns(i,j)/temp)
         nrootmass_ns(i,j) = 0.0
         temp = 0.0
         nrootmass_s(i,j)  = nrootmass_s(i,j) - real(use_spinfast)*nlitrveg_r(i,j) &
                                                *(nrootmass_s(i,j)/nrootmass(i,j))
         nrootmass(i,j)    = nrootmass_ns(i,j)+ nrootmass_s(i,j)
      endif

      !adjusting outfluxes to prevent -ve nrootmass_s(i,j)
      if (nrootmass_s(i,j) .lt. 0.0) then
         write(*,*)'nrootmass_s lt zero in nlitter.f90 at i=',i,' for pft=',j
         write(*,*)'nrootmass_s(i,j) = ',nrootmass_s(i,j)
         write(*,*)'nlitrveg_r(i,j)  = ',nlitrveg_r(i,j)
         write(*,*)'adjusting outfluxes to prevent -ve nrootmass_s(i,j)'

         temp = real(use_spinfast)*(nlitrveg_r(i,j)*(nrootmass_s(i,j)/nrootmass(i,j)))
         nlitrveg_r(i,j) = nlitrveg_r(i,j)  - nlitrveg_r(i,j)*abs(nrootmass_s(i,j)/temp)
         nrootmass_s(i,j)= 0.0
         temp = 0.0
         nrootmass_ns(i,j)= nrootmass_ns(i,j)- real(use_spinfast)*nlitrveg_r(i,j) &
                                              *(nrootmass_ns(i,j)/nrootmass(i,j))
         nrootmass(i,j)   = nrootmass_ns(i,j)+ nrootmass_s(i,j)
      endif

      !checking mass conservation for nrootmass(i,j)
      if ((nrootmass_in(i,j) - nrootmass(i,j) - nlitrveg_r(i,j)) .gt. ntolerance &
                                                         .and. spinfast.eq.1) then
         write(*,*)'imbalance in nrootmass pool within the nlitter subroutine at (i)=',i,'pft=',j
         call xit ('nlitter',-500)
      endif


      !--- 5) nlitrmass

      nlitrmass(i,j)= nlitrmass(i,j) + real(use_spinfast)*( nlitrveg_l(i,j) + nlitrveg_s(i,j) + nlitrveg_r(i,j) )

      if (nlitrmass(i,j) .lt. 0.0) then
         write(*,*)'nlitrmass lt zero in nlitter.f90 at i=',i,' for pft=',j
         write(*,*)'nlitrmass(i,j)  = ',nlitrmass(i,j)
         write(*,*)'nlitrveg_l(i,j) = ',nlitrveg_l(i,j)
         write(*,*)'nlitrveg_s(i,j) = ',nlitrveg_s(i,j)
         write(*,*)'nlitrveg_r(i,j) = ',nlitrveg_r(i,j)
         call xit ('nlitter',-600)
      endif

      !checking mass conservation for nlitrmass(i,j)
      if ((nlitrmass_in(i,j) - nlitrmass(i,j) + nlitrveg_l(i,j)      &
                                              + nlitrveg_s(i,j)      &
                                              + nlitrveg_r(i,j) )    &
                                              .gt. ntolerance        &
                                              .and. spinfast.eq.1) then
         write(*,*)'imbalance in nlitrmass pool within the nlitter subroutine at (i)=',i,'pft=',j
         ! write(*,*)'nlitrmass_in(i,j) = ',nlitrmass_in(i,j)
         ! write(*,*)'nlitrmass(i,j)    = ',nlitrmass(i,j)
         ! write(*,*)'nlitrveg_l(i,j)   = ',nlitrveg_l(i,j)
         ! write(*,*)'nlitrveg_s(i,j)   = ',nlitrveg_s(i,j)
         ! write(*,*)'nlitrveg_r(i,j)   = ',nlitrveg_r(i,j)
         ! write(*,*)'spinfast---',real(spinfast)*(nlitrveg_l(i,j)+nlitrveg_s(i,j)+nlitrveg_r(i,j))
         ! write(*,*)'first two terms---',nlitrmass_in(i,j) - nlitrmass(i,j)
         call xit ('nlitter',-700)
      endif


! !if (j.eq.6 .and. nlitrmass(i,j).gt.10000) then
! write(*,*)'inputs to litter pool in nlitter.f90 -------------------- j= ',j
! write(*,*)'nlitrmass(i,j)  = ',nlitrmass(i,j)
! write(*,*)'nlitrveg_l(i,j) = ',nlitrveg_l(i,j)
! write(*,*)'nlitrveg_s(i,j) = ',nlitrveg_s(i,j)
! write(*,*)'nlitrveg_r(i,j) = ',nlitrveg_r(i,j)
! write(*,*)''
! !endif

150   continue
140   continue


end
