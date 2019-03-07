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




subroutine nlitter(il1, il2, fcancmx, spinfast, lfstatus, deltat, tltrleaf, tltrstem, tltrroot, &
                     gleafmas, bleafmas, stemmass, rootmass, ngleafmas, nstemmass, nrootmass,   &
                 !--- input variables above this line
                     nlitrveg_l, nlitr_l, nlitrveg_s, nlitr_s, nlitrveg_r, nlitr_r)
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
integer :: il1       !<il1=1
integer :: il2       !<il2=ilg (no. of grid cells in latitude circle)
integer :: iday      !<day of year
real,dimension(ilg)         :: afrleaf_redu_sh      !<coeff. for reducing afrleaf after summer solstice in southern hemisphere
!
integer,intent(in)          :: spinfast  !<spinup factor for soil carbon & nitrogen pools
integer,dimension(ilg,icc)  :: lfstatus  !<integer indicating leaf status or mode (max. growth=1, normal growth=2, fall=3, no leaves=4)
! integer,dimension(icc)      :: sort      !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real                        :: deltat    !<CTEM timestep in days
! real,dimension(ilg)         :: radj      !<latitude in radians
real,dimension(ilg,icc)     :: fcancmx              !<max. fractional coverage of ctem's 9 pfts
real,dimension(ilg,icc)     :: ngleafmas            !<green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass            !<stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass            !<root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
! real,dimension(ilg,icc)     :: nrootmass_ns         !<non-structural root N mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: tltrleaf             !<total carbon leaf litter fall rate (u-mol co2/m2.sec)
real,dimension(ilg,icc)     :: tltrstem             !<total carbon stem litter fall rate (u-mol co2/m2.sec)
real,dimension(ilg,icc)     :: tltrroot             !<total carbon root litter fall rate (u-mol co2/m2.sec)
real,dimension(ilg,icc)     :: gleafmas             !<green leaf carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,dimension(ilg,icc)     :: bleafmas             !<brown leaf carbon mass for individual PFTs (\f$kg c/m^2\f$)
real,dimension(ilg,icc)     :: stemmass             !<stem carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,dimension(ilg,icc)     :: rootmass             !<root carbon mass for individual PFTs (\f$kg C/m^2\f$)
! real,dimension(ilg,icc)     :: re_alloc_sr2l        !<reallocated non-structural C (i.e. NSC) from stem and root to leaves during leaf out
! real,dimension(ilg,icc)     :: ailcg                !<green lai for ctem's 9 pfts
! real,dimension(ilg,icc)     :: lfthrs               !<threshold lai to determine leaf status
! real,dimension(ilg)         :: afrleaf_redu_nh      !<coeff. for reducing afrleaf after summer solstice in northern hemisphere
!
!
!
!----- outputs

real,intent(out),dimension(ilg,icc) :: nlitrveg_l        !<leaf N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc) :: nlitrveg_s        !<stem N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc) :: nlitrveg_r        !<root N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)     :: nlitr_l           !<grid avg. leaf N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)     :: nlitr_s           !<grid avg. stem N litterfall (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)     :: nlitr_r           !<grid avg. root N litterfall (\f$g N/m^2 day\f$)
! real,intent(out),dimension(ilg,icc)   :: nallocveg_l       !<nitrogen allocation to leaves for individual PFTs (\f$g N/m^2 day\f$)
! real,intent(out),dimension(ilg,icc)   :: nallocveg_s       !<nitrogen allocation to stem for individual PFTs (\f$g N/m^2 day\f$)
! real,intent(out),dimension(ilg,icc)   :: nallocveg_r       !<nitrogen allocation to root for individual PFTs (\f$g N/m^2 day\f$)
!
!----- local variables
integer i,j
character(8) :: pftkind
! real :: temp, diff
real :: gleafltr_fr, nstemltr_fr, nrootltr_fr  !<fraction of gleafmas, stemmass, and rootmass C falling as litter
! real :: ngleafmas_resorped                   !<resorped N from leaves in fall to be allocated to stem and roots
! real :: nstemns2t                            !<temporary ratio for non-structural to total stem pool
! real :: nrootns2t                            !<temporary ratio for non-structural to total root pool
! real :: ns_s2sr                              !<temporary ratio for non-structural S to non-structural S+R pools
! real :: ns_r2sr                              !<temporary ratio for non-structural R to non-structural S+R pools
! real,dimension(ilg,icc) :: nre_allocveg_sr2l !<total N to be reallocated from S and R to L during leaf out (\f$g N/m^2 day\f$)
! real,dimension(ilg,icc) :: naleaf            !<reduced allocation to leaves (\f$g N/m^2 day\f$)
! real,dimension(ilg,icc) :: nastem            !<reduced allocation to stem (\f$g N/m^2 day\f$)
! real,dimension(ilg,icc) :: naroot            !<reduced allocation to root (\f$g N/m^2 day\f$)
!
! ! real :: c2n_leaf, c2n_stem, c2n_root                !<daily C:N ratio for leaves, stem, and roots
!
real,dimension(ilg,icc)     :: ngleafmas_in    !<incoming green leaf N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass_in    !<incoming stem N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass_in    !<incoming root N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: ngleafmas_out   !<outgoing green leaf N mass after being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass_out   !<outgoing stem N mass after being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass_out   !<outgoing root N mass after being updated (\f$g N/m^2\f$)

!-----
gleafltr_fr= 0.0
nstemltr_fr= 0.0
nrootltr_fr= 0.0

!-----

do 100 i = il1, il2
   nlitr_l(i)= 0.0
   nlitr_s(i)= 0.0
   nlitr_r(i)= 0.0
   do 110 j = 1, icc
      nlitrveg_l(i,j)= 0.0
      nlitrveg_s(i,j)= 0.0
      nlitrveg_r(i,j)= 0.0
      ngleafmas_in(i,j) = 0.0
      nstemmass_in(i,j) = 0.0
      nrootmass_in(i,j) = 0.0
      ngleafmas_out(i,j)= 0.0
      nstemmass_out(i,j)= 0.0
      nrootmass_out(i,j)= 0.0
110 continue
100 continue

!litterfall is calculated based on the fraction of L, S, and R carbon mass falling as litter multiplied
!by their N mass counterparts.
do 120 j= 1,icc
   pftkind = pftlist(j)
   do 130 i = il1, il2

     !Fraction of gleafmas, stemmass, and rootmass C falling as litter
     if (gleafmas(i,j).ne.0.0) then
        gleafltr_fr = ((deltat/963.62)*tltrleaf(i,j))/(gleafmas(i,j)+bleafmas(i,j)) !tltrleaf is converted to (kg C/m^2 .day)
     endif

     if (stemmass(i,j).ne.0.0) then
        nstemltr_fr = ((deltat/963.62)*tltrstem(i,j))/stemmass(i,j) !tltrstem is converted to (kg C/m^2 .day)
        if(nstemltr_fr.gt.1.0)then
!          write(*,*)'nstemltr_fr gt one at i=',i,' for pft=',j
           nstemltr_fr= 1.0
        endif
     endif

     if (rootmass(i,j).ne.0.0) then
        nrootltr_fr = ((deltat/963.62)*tltrroot(i,j))/rootmass(i,j) !tltrroot is converted to (kg C/m^2 .day)
        if(nrootltr_fr.gt.1.0)then
!           write(*,*)'nrootltr_fr gt one at i=',i,' for pft=',j
           nrootltr_fr= 1.0
        endif
     endif

     !leaf N resorption during fall season for dcd trees (calculated in nallocate.f90 subroutine) has been set to 54%
     !thus the remaining 46% goes to the leaf litter for these pfts.
     if (lfstatus(i,j).eq.3  .and. (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' .or. pftkind == 'NdlDcTr ')) then
         nlitrveg_l(i,j) = (1.0-nresorp_coeff)*gleafltr_fr*ngleafmas(i,j) !gleafmas N falling as litter (g N/m^2 day)
     else !gleafmas N litter fall for dcd trees outside fall season, as well as all-year-round for the rest of pfts
         nlitrveg_l(i,j) = gleafltr_fr*ngleafmas(i,j)
     endif

     nlitrveg_s(i,j) = nstemltr_fr*nstemmass(i,j) !stemmass N falling as litter
     nlitrveg_r(i,j) = nrootltr_fr*nrootmass(i,j) !gleafmas N falling as litter

     !--- grid avg. N litterfall from L, S, and R (g N/m2 day)
     nlitr_l(i)= nlitr_l(i)+ nlitrveg_l(i,j)*fcancmx(i,j)
     nlitr_s(i)= nlitr_s(i)+ nlitrveg_s(i,j)*fcancmx(i,j)
     nlitr_r(i)= nlitr_r(i)+ nlitrveg_r(i,j)*fcancmx(i,j)
130 continue
120 continue

!--- Check mass conservation without actually updating the pools

do 140 j= 1, icc
   do 150 i = il1, il2

        if (spinfast.eq.1) then
           ngleafmas_in(i,j) = ngleafmas(i,j)
           nstemmass_in(i,j) = nstemmass(i,j)
           nrootmass_in(i,j) = nrootmass(i,j)
           ngleafmas_out(i,j)= ngleafmas_in(i,j) - nlitrveg_l(i,j)
           nstemmass_out(i,j)= nstemmass_in(i,j) - nlitrveg_s(i,j)
           nrootmass_out(i,j)= nrootmass_in(i,j) - nlitrveg_r(i,j)

          if (ngleafmas_out(i,j).lt.0.0) then
              write(*,*)'ngleafmas lt zero at i=',i,' for pft=',j
              write(*,*)'ngleafmas_out = ',ngleafmas_out(i,j)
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

         if (abs(ngleafmas_in(i,j) - ngleafmas_out(i,j) - nlitrveg_l(i,j)).gt.ntolerance) then

                write(*,*)'imbalance in ngleafmas pool within the nmortality &
                           subroutine at (i)=',i,'pft=',j

         elseif (abs(nstemmass_in(i,j) - nstemmass_out(i,j) - nlitrveg_s(i,j)).gt.ntolerance) then

               write(*,*)'imbalance in nstemmass pool within the nmortality &
                          subroutine at (i)=',i,'pft=',j

         elseif (abs(nrootmass_in(i,j) - nrootmass_out(i,j) - nlitrveg_r(i,j)).gt.ntolerance) then

               write(*,*)'imbalance in nrootmass pool within the nmortality &
                          subroutine at (i)=',i,'pft=',j

         endif

       endif

150   continue
140   continue


end
