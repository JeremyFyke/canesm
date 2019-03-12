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




subroutine nlitter(il1, il2, sort, fcancmx, spinfast, lfstatus, deltat, tltrleaf, tltrstem, tltrroot, &
                   gl2bl_grass_cflux, bl2ltr_grass_cflux, gleafmas, gleafmas_s, bleafmas, stemmass, rootmass,     &
                   ngleafmas, ngleafmas_s, nbleafmas, nstemmass, nstemmass_s, nrootmass, nrootmass_s, c2n_leaf,   &
                 !--- input variables above this line
                   gl2bl_grass_nflux, nlitrveg_l, nlitrveg_s, nlitrveg_r)
                 !--- output variables above this line

!-------------------------------------------------
! 04 March 2019: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, pftlist, nresorp_coeff, ntolerance

implicit none

!ignd: number of soil layers
!icc : number of ctem pfts, currently 9
!ilg : number of grid cells in each latitude circle
!ican: number of class pfts, currently 4

!----- inputs
integer                     :: il1                !<il1=1
integer                     :: il2                !<il2=ilg (no. of grid cells in latitude circle)
integer                     :: iday               !<day of year
real,dimension(ilg)         :: afrleaf_redu_sh    !<coeff. for reducing afrleaf after summer solstice in southern hemisphere
integer,intent(in)          :: spinfast           !<spinup factor for soil carbon & nitrogen pools
integer,dimension(ilg,icc)  :: lfstatus           !<integer indicating leaf status or mode (max. growth=1, normal growth=2, fall=3, no leaves=4)
integer,dimension(icc)      :: sort               !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real                        :: deltat             !<CTEM timestep in days
real,dimension(ilg,icc)     :: fcancmx            !<max. fractional coverage of ctem's 9 pfts
real,dimension(ilg,icc)     :: ngleafmas          !<green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: ngleafmas_s        !<structural green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nbleafmas          !<brown leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass          !<stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass_s        !<structural stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass          !<root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass_s        !<structural root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: tltrleaf           !<total carbon leaf litter fall rate (u-mol co2/m2.sec)
real,dimension(ilg,icc)     :: tltrstem           !<total carbon stem litter fall rate (u-mol co2/m2.sec)
real,dimension(ilg,icc)     :: tltrroot           !<total carbon root litter fall rate (u-mol co2/m2.sec)
real,dimension(ilg,icc)     :: gleafmas           !<green leaf carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,dimension(ilg,icc)     :: gleafmas_s         !<structural green leaf carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,dimension(ilg,icc)     :: bleafmas           !<brown leaf carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,dimension(ilg,icc)     :: stemmass           !<stem carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,dimension(ilg,icc)     :: rootmass           !<root carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,dimension(ilg,icc)     :: gl2bl_grass_cflux  !<carbon flux from gleafmas to bleafmass (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)     :: bl2ltr_grass_cflux !<litter carbon flux from bleafmas to litrmass (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)     :: c2n_leaf           !<simulated daily C:N ratio for leaves

!----- outputs

real,intent(out),dimension(ilg,icc) :: nlitrveg_l         !<leaf N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc) :: nlitrveg_s         !<stem N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc) :: nlitrveg_r         !<root N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc) :: gl2bl_grass_nflux  !<N flux from ngleafmas to nbleafmas (\f$g N/m^2 day\f$)

!----- local variables

integer i,j
character(8) :: pftkind
real :: gleafltr_fr, stemltr_fr, rootltr_fr    !<fraction of gleafmas, stemmass, and rootmass C falling as litter
real,dimension(ilg,icc)     :: ngleafmas_in    !<incoming green leaf N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass_in    !<incoming stem N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass_in    !<incoming root N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: ngleafmas_out   !<outgoing green leaf N mass after being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass_out   !<outgoing stem N mass after being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass_out   !<outgoing root N mass after being updated (\f$g N/m^2\f$)

!-----
gleafltr_fr= 0.0
stemltr_fr= 0.0
rootltr_fr= 0.0

!-----

do 100 i = il1, il2
   do 110 j = 1, icc
      nlitrveg_l(i,j) = 0.0
      nlitrveg_s(i,j) = 0.0
      nlitrveg_r(i,j) = 0.0
      ngleafmas_in(i,j) = 0.0
      nstemmass_in(i,j) = 0.0
      nrootmass_in(i,j) = 0.0
      ngleafmas_out(i,j)= 0.0
      nstemmass_out(i,j)= 0.0
      nrootmass_out(i,j)= 0.0
      gl2bl_grass_nflux(i,j)=0.0
110 continue
100 continue

!litterfall is calculated based on the fraction of L, S, and R carbon mass falling as litter multiplied
!by their N mass counterparts.
do 120 j= 1,icc
   pftkind = pftlist(j)
   do 130 i = il1, il2

     !Fraction of gleafmas, stemmass, and rootmass C falling as litter
     if (gleafmas(i,j).ne.0.0) then
       if ((pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') .and. ngleafmas_s(i,j).ne.0.0) then
          !gleafltr_fr = ((deltat/963.62)*tltrleaf(i,j))/(gleafmas(i,j)+bleafmas(i,j)) !tltrleaf is converted to (kg C/m^2 .day)
          !gl2bl_grass_nflux(i,j) = gl2bl_grass_cflux(i,j)*1000./(gleafmas_s(i,j)/ngleafmas_s(i,j))      !/c2n_leaf(i,j)
          gl2bl_grass_nflux(i,j) = gl2bl_grass_cflux(i,j)*1000./c2n_leaf(i,j)
          !write(*,*)'j, c2n_leaf, gl2bl_grass_nflux= ',j,c2n_leaf(i,j),gl2bl_grass_nflux(i,j)
          !write(*,*)'j, c2n_leaf, gl2bl_grass_nflux= ',j,(gleafmas_s(i,j)/ngleafmas_s(i,j)),gl2bl_grass_nflux(i,j)
       else
          gleafltr_fr = ((deltat/963.62)*tltrleaf(i,j))/gleafmas(i,j) !tltrleaf is converted to (kg C/m^2 .day)
       endif
     endif

     if (stemmass(i,j).ne.0.0) then
        stemltr_fr = ((deltat/963.62)*tltrstem(i,j))/stemmass(i,j) !tltrstem is converted to (kg C/m^2 .day)
        if(stemltr_fr.gt.1.0)then
!          write(*,*)'stemltr_fr gt one at i=',i,' for pft=',j
           stemltr_fr= 1.0
        endif
     endif

     if (rootmass(i,j).ne.0.0) then
        rootltr_fr = ((deltat/963.62)*tltrroot(i,j))/rootmass(i,j) !tltrroot is converted to (kg C/m^2 .day)
        if(rootltr_fr.gt.1.0)then
           write(*,*)'rootltr_fr gt one at i=',i,' for pft=',j
           rootltr_fr= 1.0
        endif
     endif

     !leaf N resorption during fall season for dcd trees (calculated in nallocate.f90 subroutine) has been set to 54%
     !thus the remaining 46% goes to the leaf litter for these pfts.
     if (lfstatus(i,j).eq.3  .and. (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' .or. pftkind == 'NdlDcTr ')) then

         nlitrveg_l(i,j) = (1.0-nresorp_coeff(sort(j)))*gleafltr_fr*ngleafmas(i,j) !gleafmas N falling as litter (g N/m^2 day)

     elseif (pftkind .ne. 'GrassC3 ' .and. pftkind .ne. 'GrassC4 ') then !gleafmas N litter fall for dcd trees outside fall season,
                                                                         !as well as all-year-round for the rest of pfts except grasses
         nlitrveg_l(i,j) = gleafltr_fr*ngleafmas(i,j)

     elseif(pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then

         nlitrveg_l(i,j) = (bl2ltr_grass_cflux(i,j)/bleafmas(i,j))*nbleafmas(i,j)

     endif

     nlitrveg_s(i,j) = stemltr_fr*nstemmass_s(i,j) !stemmass N falling as litter
     nlitrveg_r(i,j) = rootltr_fr*nrootmass_s(i,j) !gleafmas N falling as litter

130 continue
120 continue

!--- Check mass conservation without actually updating the pools

do 140 j= 1, icc
   pftkind = pftlist(j)
   do 150 i = il1, il2

        if (spinfast.eq.1) then
           ngleafmas_in(i,j) = ngleafmas(i,j)
           nstemmass_in(i,j) = nstemmass(i,j)
           nrootmass_in(i,j) = nrootmass(i,j)
           if (ngleafmas_in(i,j).gt.0.0) then
             if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
                if (ngleafmas_s(i,j)- gl2bl_grass_nflux(i,j).gt.0.0) then
                  ngleafmas_out(i,j)= ngleafmas_in(i,j) - gl2bl_grass_nflux(i,j)
                endif
             else !trees and crops
                ngleafmas_out(i,j)= ngleafmas_in(i,j) - nlitrveg_l(i,j)
             endif
           endif

           nstemmass_out(i,j)= nstemmass_in(i,j) - nlitrveg_s(i,j)
           nrootmass_out(i,j)= nrootmass_in(i,j) - nlitrveg_r(i,j)

          if (ngleafmas_out(i,j).lt.0.0) then
              write(*,*)'ngleafmas lt zero at i=',i,' for pft=',j
              write(*,*)'ngleafmas_in      = ',ngleafmas_in(i,j)
              write(*,*)'ngleafmas_out     = ',ngleafmas_out(i,j)
              write(*,*)'gl2bl_grass_nflux = ',gl2bl_grass_nflux(i,j)
              write(*,*)'nlitrveg_l        = ',nlitrveg_l(i,j)
              call xit ('nlitter',-100)
          elseif (nstemmass_out(i,j).lt.0.0) then
              write(*,*)'nstemmass lt zero at i=',i,' for pft=',j
              write(*,*)'nstemmass_out = ',nstemmass_out(i,j)
              call xit ('nlitter',-200)
          elseif (nrootmass_out(i,j).lt.0.0 .and. j.le.icc) then
              write(*,*)'nrootmass lt zero at i=',i,' for pft=',j
              write(*,*)'nrootmass_out = ',nrootmass_out(i,j)
              call xit ('nlitter',-300)
          endif

         if (abs(ngleafmas_in(i,j) - ngleafmas_out(i,j) - nlitrveg_l(i,j)).gt.ntolerance &
             .and. (pftkind .ne. 'GrassC3 ' .and. pftkind .ne. 'GrassC4 ')) then

                write(*,*)'imbalance in ngleafmas pool within the nlitter &
                           subroutine at (i)=',i,'pft=',j

         elseif (abs(ngleafmas_in(i,j) - ngleafmas_out(i,j) - gl2bl_grass_nflux(i,j)).gt.ntolerance &
                 .and. (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ')                           &
                 .and. (ngleafmas_s(i,j)- gl2bl_grass_nflux(i,j).gt.0.0)) then

                write(*,*)'imbalance in ngleafmas pool within the nlitter &
                           subroutine at (i)=',i,'pft=',j

         elseif (abs(nstemmass_in(i,j) - nstemmass_out(i,j) - nlitrveg_s(i,j)).gt.ntolerance) then

               write(*,*)'imbalance in nstemmass pool within the nlitter &
                          subroutine at (i)=',i,'pft=',j

         elseif (abs(nrootmass_in(i,j) - nrootmass_out(i,j) - nlitrveg_r(i,j)).gt.ntolerance) then

               write(*,*)'imbalance in nrootmass pool within the nlitter &
                          subroutine at (i)=',i,'pft=',j

         endif

       endif

150   continue
140   continue


end
