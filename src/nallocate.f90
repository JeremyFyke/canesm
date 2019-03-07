!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Subroutine to calculate nitrification.
!!@author Ali Asaadi
!!
!!Minimum and maximum bounds for leaves, stem, and roots C:n ratios are set following Wania et al. (2012) [Carbon-nitrogen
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




subroutine nallocate(il1, il2, fcancmx, spinfast, lfstatus, sort, ndemandveg_l, ndemandveg_s, ndemandveg_r, &
                     ndemandveg_wp, nuptakeveg_p_nh4, nuptakeveg_nh4, nuptakeveg_p_no3, nuptakeveg_no3,     &
                     ngleafmas, ngleafmas_ns, nstemmass, nstemmass_ns, nrootmass, nrootmass_ns, tltrleaf,   &
                     deltat, gleafmas, re_alloc_sr2l, ailcg, lfthrs, afrleaf_redu_nh, afrleaf_redu_sh, radj,&
                     iday, c2n_leaf, c2n_stem, c2n_root, leafns2s, stemns2s, rootns2s,                      &
                 !--- input variables above this line
                     nlmaxt, nsmaxt, nrmaxt, lyngleafmasmax, lynstemmassmax, lynrootmassmax,                &
                     nallocveg_l, nalloc_l, nallocveg_s, nalloc_s, nallocveg_r, nalloc_r, nresorpedveg_s,   &
                     nresorped_s, nresorpedveg_r, nresorped_r, nre_allocveg_s2l, nre_alloc_s2l,             &
                     nre_allocveg_r2l, nre_alloc_r2l, nleafns2s, nstemns2s, nrootns2s)
                 !--- output variables above this line

!-------------------------------------------------
! 06 Nov. 2018: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, ntolerance, pftlist, nresorp_coeff,&
                        min_ns2t_l, min_ns2t_s, min_ns2t_r, zero, ngleafmasmax,   &
                        nstemmassmax, nrootmassmax

implicit none

!ignd: number of soil layers
!icc : number of ctem pfts, currently 9
!ilg : number of grid cells in each latitude circle
!ican: number of class pfts, currently 4

!----- inputs
integer :: il1       !<il1=1
integer :: il2       !<il2=ilg (no. of grid cells in latitude circle)
integer :: iday      !<day of year
integer,intent(in)          :: spinfast  !<spinup factor for soil carbon & nitrogen pools
integer,dimension(ilg,icc)  :: lfstatus  !<integer indicating leaf status or mode (max. growth=1, normal growth=2, fall=3, no leaves=4)
integer,dimension(icc)      :: sort      !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real                        :: deltat    !<CTEM timestep in days
real,dimension(ilg)         :: radj      !<latitude in radians
real,dimension(ilg,icc)     :: fcancmx              !<max. fractional coverage of ctem's 9 pfts
real,dimension(ilg,icc)     :: ndemandveg_l         !<leaf nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)     :: ndemandveg_s         !<stem nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)     :: ndemandveg_r         !<root nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)     :: ndemandveg_wp        !<whole plant nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)     :: nuptakeveg_p_nh4     !<passive nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$
real,dimension(ilg,icc)     :: nuptakeveg_nh4       !<total nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)     :: nuptakeveg_p_no3     !<passive no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)     :: nuptakeveg_no3       !<total no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)     :: ngleafmas            !<green leaf N mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: ngleafmas_ns         !<non-structural green leaf N mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass            !<stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass_ns         !<non-structural stem N mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass            !<root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass_ns         !<non-structural root N mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: tltrleaf             !<total carbon leaf litter fall rate (u-mol co2/m2.sec)
real,dimension(ilg,icc)     :: gleafmas             !<green leaf carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,dimension(ilg,icc)     :: re_alloc_sr2l        !<reallocated non-structural C (i.e. NSC) from stem and root to leaves during leaf out
real,dimension(ilg,icc)     :: ailcg                !<green lai for ctem's 9 pfts
real,dimension(ilg,icc)     :: lfthrs               !<threshold lai to determine leaf status
real,dimension(ilg)         :: afrleaf_redu_nh      !<coeff. for reducing afrleaf after summer solstice in northern hemisphere
real,dimension(ilg)         :: afrleaf_redu_sh      !<coeff. for reducing afrleaf after summer solstice in southern hemisphere
real,dimension(ilg,icc)     :: c2n_leaf             !<simulated daily C:N ratio for leaves
real,dimension(ilg,icc)     :: c2n_stem             !<simulated daily C:N ratio for stem
real,dimension(ilg,icc)     :: c2n_root             !<simulated daily C:N ratio for roots
real,dimension(ilg,icc)     :: leafns2s             !<carbon flux from non-structural to structural leaf pool (\f$kg C/m^2.day\f$)
real,dimension(ilg,icc)     :: stemns2s             !<carbon flux from non-structural to structural stem pool (\f$kg C/m^2.day\f$)
real,dimension(ilg,icc)     :: rootns2s             !<carbon flux from non-structural to structural root pool (\f$kg C/m^2.day\f$)


!----- outputs

real,intent(out),dimension(ilg,icc)   :: nallocveg_l       !<nitrogen allocation to leaves for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nallocveg_s       !<nitrogen allocation to stem for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nallocveg_r       !<nitrogen allocation to root for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: nalloc_l          !<grid avg. nitrogen allocation to leaves (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: nalloc_s          !<grid avg. nitrogen allocation to stem (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: nalloc_r          !<grid avg. nitrogen allocation to root (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nresorpedveg_s    !<resorped N from leaves to be allocated to stem (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nresorpedveg_r    !<resorped N from leaves to be allocated to root (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: nresorped_s       !<grid avg. resorped N from leaves to be allocated to stem (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: nresorped_r       !<grid avg. resorped N from leaves to be allocated to root (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nre_allocveg_s2l  !<reallocated N from S to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nre_allocveg_r2l  !<reallocated N from R to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: nre_alloc_s2l     !<grid avg. reallocated N from S to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: nre_alloc_r2l     !<grid avg. reallocated N from R to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nleafns2s         !<nitrogen flux from non-structural to structural leaf pool (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nstemns2s         !<nitrogen flux from non-structural to structural stem pool (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nrootns2s         !<nitrogen flux from non-structural to structural root pool (\f$g N/m^2 day\f$)

real,intent(out),dimension(ilg,icc)  :: lyngleafmasmax   !<maximum of the last year ngleafmas (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)  :: lynstemmassmax   !<maximum of the last year nstemmass (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)  :: lynrootmassmax   !<maximum of the last year nrootmass (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)  :: nlmaxt           !<temp var to find previous year ngleafmas max
real,intent(out),dimension(ilg,icc)  :: nsmaxt           !<temp var to find previous year nstemmass max
real,intent(out),dimension(ilg,icc)  :: nrmaxt           !<temp var to find previous year nrootmass max



!----- local variables
integer i,j
character(8) :: pftkind
real :: temp, diff
real :: gleafltr_fr                          !<fraction of gleafmas C falling as litter
real :: ngleafmas_resorped                   !<resorped N from leaves in fall to be allocated to stem and roots
real :: nstemns2t                            !<temporary ratio for non-structural to total stem pool
real :: nrootns2t                            !<temporary ratio for non-structural to total root pool
real :: ns_s2sr                              !<temporary ratio for non-structural S to non-structural S+R pools
real :: ns_r2sr                              !<temporary ratio for non-structural R to non-structural S+R pools

real :: ns2t_nl_ratio       !<temporary ratio of non-structural to total N leaf pools
real :: ns2t_ns_ratio       !<temporary ratio of non-structural to total N stem pools
real :: ns2t_nr_ratio       !<temporary ratio of non-structural to total N root pools


real,dimension(ilg,icc) :: nlitrveg_l        !<leaf N litterfall (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: nre_allocveg_sr2l !<total N to be reallocated from S and R to L during leaf out (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: naleaf            !<reduced allocation to leaves (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: nastem            !<reduced allocation to stem (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: naroot            !<reduced allocation to root (\f$g N/m^2 day\f$)

real,dimension(ilg,icc)     :: ngleafmas_in    !<incoming green leaf N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass_in    !<incoming stem N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass_in    !<incoming root N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: ngleafmas_out   !<outgoing green leaf N mass after being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nstemmass_out   !<outgoing stem N mass after being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)     :: nrootmass_out   !<outgoing root N mass after being updated (\f$g N/m^2\f$)


!-----

! Allocation of N
! 1. N uptake to be divided into L, S and R in proportion to their demand
! 2. Allocate N to non structural pools.
! 3. Keep NS:S ratio same for C and N

! 4. Reallocate N from L to S and R when lfstatus.eq.3  (fall)
! 5. Litterfall calculation

! In n_processes
! 6. Calculate C:N ratios of L,S,R after updating N pools. Also calculate total/whole plant C:N ratio, and
!    then grid-averaged C:N ratio of whole plant

!-----
diff = 0.0
temp = 0.0
ns_s2sr= 0.0
ns_r2sr= 0.0
nstemns2t= 0.0
nrootns2t= 0.0
gleafltr_fr= 0.0
ngleafmas_resorped= 0.0

!-----

do 100 i = il1, il2
   nalloc_l(i)= 0.0
   nalloc_s(i)= 0.0
   nalloc_r(i)= 0.0
   nre_alloc_s2l(i)= 0.0
   nre_alloc_r2l(i)= 0.0
   nresorped_s(i)  = 0.0
   nresorped_r(i)  = 0.0
   do 110 j = 1, icc
      naleaf(i,j)= 0.0
      nastem(i,j)= 0.0
      naroot(i,j)= 0.0
      nallocveg_l(i,j)= 0.0
      nallocveg_s(i,j)= 0.0
      nallocveg_r(i,j)= 0.0
      nlitrveg_l(i,j) = 0.0
      nleafns2s(i,j)  = 0.0
      nstemns2s(i,j)  = 0.0
      nrootns2s(i,j)  = 0.0
      ngleafmas_in(i,j) = 0.0
      nstemmass_in(i,j) = 0.0
      nrootmass_in(i,j) = 0.0
      ngleafmas_out(i,j)= 0.0
      nstemmass_out(i,j)= 0.0
      nrootmass_out(i,j)= 0.0
      nresorpedveg_s(i,j)   = 0.0
      nresorpedveg_r(i,j)   = 0.0
      nre_allocveg_sr2l(i,j)= 0.0
      nre_allocveg_s2l(i,j) = 0.0
      nre_allocveg_r2l(i,j) = 0.0
110 continue
100 continue


do 120 j= 1,icc
   pftkind = pftlist(j)
   do 130 i = il1, il2

!--- 1) NITROGEN ALLOCATION
     !
     !total N uptake will be distributed among L, S, R
     !
     !A) in proportion to their demands:
     if (ndemandveg_wp(i,j).gt.0.0) then

        !ndemandveg_l(i,j) is zero in fall and dormant phenology modes and so is nallocveg_l(i,j)
         nallocveg_l(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*ndemandveg_l(i,j)*1000./ndemandveg_wp(i,j)

        if (pftkind .ne. 'GrassC3 ' .and. pftkind .ne. 'GrassC4 ') then !Grasses do not have a stem component
          nallocveg_s(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*ndemandveg_s(i,j)*1000./ndemandveg_wp(i,j)
        endif

        nallocveg_r(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*ndemandveg_r(i,j)*1000./ndemandveg_wp(i,j)
     !B) in proportion to their pool sizes:
     else !if demand is zero, the total nitrogen uptake (only passive in this case) will be partitioned into
          !L, S and R in proportion to their pool sizes.
          !demand only controls active uptake. N is still coming in thru passive uptake.

        temp = ngleafmas(i,j) + nstemmass(i,j) + nrootmass(i,j)
        if (temp.ne.0.0) then
           nallocveg_l(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*ngleafmas(i,j)/temp
           nallocveg_s(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*nstemmass(i,j)/temp
           nallocveg_r(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*nrootmass(i,j)/temp
        endif
        temp= 0.0
     endif
     !
!--- 2) NO NITROGEN ALLOCATION TO LEAVES DURING LEAF FALL
     !
     !no allocation to leaves during fall season for dcd trees and therefore adjusting nallocveg_s and nallocveg_r.
     !
     if (lfstatus(i,j).eq.3  .and. (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' .or. pftkind == 'NdlDcTr ')) then

       if (nallocveg_l(i,j).ne.0.0) then

         nallocveg_l(i,j)= 0.0 ! no allocation to leaves during fall season

         !now adjust nallocveg_s and nallocveg_r
         temp = ndemandveg_s(i,j) + ndemandveg_r(i,j)
         if (temp.gt.0.0) then
            nallocveg_s(i,j)= (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*ndemandveg_s(i,j)/temp
            nallocveg_r(i,j)= (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*ndemandveg_r(i,j)/temp
            temp = 0.0
         else
            !passive N uptake still has to be distributed between stem and root
            temp = nstemmass(i,j) + nrootmass(i,j)
            if (temp.ne.0.0) then
               nallocveg_s(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*nstemmass(i,j)/temp
               nallocveg_r(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*nrootmass(i,j)/temp
            endif
            temp = 0.0
         endif

       endif
       !
!--- 3) RESORPTION OF LEAF NITROGEN DURING FALL
       !
       !leaf N resorption (i.e., reallocation of leaf N to stem and root during fall phenology mode) for deciduous trees
       !is set to 54% (following Yasumura et al., 2005) of the total gleafmas N falling as litter. We might need to replace
       !the fixed value of 54% in future by a time varying PFT-dependent resorption efficiency coeff. (nresorp_coeff)

       !Fraction of gleafmas C falling as litter
       if (gleafmas(i,j).ne.0.0) then
          gleafltr_fr = ((deltat/963.62)*tltrleaf(i,j))/gleafmas(i,j) !tltrleaf is converted to (kg C/m^2 .day)
       endif

       !gleafmas N resorped back
       ngleafmas_resorped = nresorp_coeff*gleafltr_fr*ngleafmas(i,j)

       !resorped N from leaves to be allocated to stem and roots in proportion to their existing pool sizes
       temp = nstemmass(i,j) + nrootmass(i,j)
       if (temp.gt.0.0 .and. ngleafmas_resorped.gt.0.0 ) then
          nresorpedveg_s(i,j) = ngleafmas_resorped *nstemmass(i,j)/temp
          nresorpedveg_r(i,j) = ngleafmas_resorped *nrootmass(i,j)/temp
          temp = 0.0
       elseif (temp.eq.0.0 .and. ngleafmas_resorped.gt.0.0) then
          call xit ('nallocate',-100)
       endif

       !grid avg. N resorped from leaves (g N/m2 day)
       nresorped_s(i)= nresorped_s(i)+ nresorpedveg_s(i,j)*fcancmx(i,j)
       nresorped_r(i)= nresorped_r(i)+ nresorpedveg_r(i,j)*fcancmx(i,j)

     endif ! for { lfstatus(i,j).eq.3  .and. pftkind =... }

130 continue
120 continue
!
!--- 4) REALLOCATION OF N FROM STEM AND ROOTS TO LEAVES DURING LEAF OUT
!
!similar to what we have done in C cycle, non-structural N will be reallocated from S and R to L
!(for dcd trees and grasses) during early spring (max. growth mode) in order to push out leaves
!faster following observation.

do 140 j= 1,icc
        pftkind = pftlist(j)
  do 150 i = il1, il2

     if (lfstatus(i,j).eq.1 .and. re_alloc_sr2l(i,j).gt.0.0 .and. ailcg(i,j).lt.lfthrs(i,j) .and. gleafmas(i,j).ne.0.0) then
        !take N from NSN stem and root to maintain min C:N ratio of new leaves.
        !when C reallocation happens (in phenology subroutine), we reallocate N as well, without
        !changing the current C:N ratio of leaves.
        !nre_allocveg_sr2l(i,j)= ((gleafmas(i,j)+(re_alloc_sr2l(i,j)/1000.))/gleafmas(i,j))*ngleafmas(i,j) !ask Vivek the 1000
        ! CHOOSE ONE OF THE FOLLOWING
        !nre_allocveg_sr2l(i,j)= ( re_alloc_sr2l(i,j)/c2nl_min(j) )
        !nre_allocveg_sr2l(i,j)= ( gleafmas(i,j)/c2nl_min(j) ) - ngleafmas(i,j)
        ! instead of using c2nl_min use current c2n ratio for leaves
        if (c2n_leaf(i,j).ne.0.0) then
           nre_allocveg_sr2l(i,j)= re_alloc_sr2l(i,j)/c2n_leaf(i,j)
        else
           nre_allocveg_sr2l(i,j)= 0.0
        endif

        !for dcd trees
        if (nstemmass(i,j).gt.0.0 .and. nrootmass(i,j).gt.0.0 .and. &
            (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' .or. pftkind == 'NdlDcTr ')) then

           nstemns2t= nstemmass_ns(i,j)/nstemmass(i,j)
           nrootns2t= nrootmass_ns(i,j)/nrootmass(i,j)

           if (nstemns2t.lt.1.0 .and. nrootns2t.lt.1.0) then
               temp = nstemmass_ns(i,j)+nrootmass_ns(i,j)
               if (temp.ne.0.0) then
                 ns_s2sr = nstemmass_ns(i,j)/temp
                 ns_r2sr = nrootmass_ns(i,j)/temp
                 temp = 0.0
               endif

              if (nstemns2t .gt. min_ns2t_s(sort(j)) .and. nrootns2t .gt. min_ns2t_r(sort(j)))then
                 nre_allocveg_s2l(i,j) = nre_allocveg_sr2l(i,j)*ns_s2sr
                 nre_allocveg_r2l(i,j) = nre_allocveg_sr2l(i,j)*ns_r2sr
              elseif(nstemns2t .gt. min_ns2t_s(sort(j)) .and. nrootns2t .le. min_ns2t_r(sort(j))) then
                 nre_allocveg_s2l(i,j) = nre_allocveg_sr2l(i,j)
                 nre_allocveg_r2l(i,j) = 0.0
              elseif(nstemns2t .le. min_ns2t_s(sort(j)) .and. nrootns2t .gt. min_ns2t_r(sort(j))) then
                 nre_allocveg_s2l(i,j) = 0.0
                 nre_allocveg_r2l(i,j) = nre_allocveg_sr2l(i,j)
              elseif(nstemns2t .le. min_ns2t_s(sort(j)) .and. nrootns2t .le. min_ns2t_r(sort(j))) then
                 nre_allocveg_sr2l(i,j)= 0.0
                 nre_allocveg_s2l(i,j) = 0.0
                 nre_allocveg_r2l(i,j) = 0.0
              endif

           endif

        endif
        !for grasses
        if (nrootmass(i,j).gt.0.0 .and. (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ')) then
           nrootns2t= nrootmass_ns(i,j)/nrootmass(i,j)
         if (nrootns2t .ne. 1.0) then

           if(nrootns2t .gt. min_ns2t_r(sort(j))) then
              nre_allocveg_s2l(i,j) = 0.0
              nre_allocveg_r2l(i,j) = nre_allocveg_sr2l(i,j)
           else
              nre_allocveg_sr2l(i,j)= 0.0
              nre_allocveg_s2l(i,j) = 0.0
              nre_allocveg_r2l(i,j) = 0.0
          endif
         endif
        endif !for grasses

     endif !for reallocation during leaf out period


     !    do we need to check for NSN pools becoming negative for stem and root????????/




     !--- grid avg. N reallocation (g N/m2 day)
     nre_alloc_s2l(i)= nre_alloc_s2l(i)+ nre_allocveg_s2l(i,j)*fcancmx(i,j)
     nre_alloc_r2l(i)= nre_alloc_r2l(i)+ nre_allocveg_r2l(i,j)*fcancmx(i,j)


150 continue
140 continue


!
!--- 5 ) REDUCE NITROGEN ALLOCATION TO LEAVES AFTER SUMMER SOLSTICE FOR DCD COLD TREES (BDL AND NDL) AND C3 GRASSES
!
!similar to what we have done before in the C cycle.

do 160 j= 1,icc
   pftkind = pftlist(j)
   do 170 i = il1, il2
     naleaf(i,j)= nallocveg_l(i,j)
     nastem(i,j)= nallocveg_s(i,j)
     naroot(i,j)= nallocveg_r(i,j)
     !for ndl-dcd,bdl-dcd-cold, and C3 grasses.

     if (afrleaf_redu_nh(i).gt.0.0) then !Northern hemisphere

           naleaf(i,j) = nallocveg_l(i,j) * afrleaf_redu_nh(i)

     elseif (afrleaf_redu_sh(i).gt.0.0) then !Southern hemisphere

           naleaf(i,j) = nallocveg_l(i,j) * afrleaf_redu_sh(i)

     endif

     diff = nallocveg_l(i,j) - naleaf(i,j)

     temp = nstemmass_ns(i,j) + nrootmass_ns(i,j)

     if (diff.ne.0.0 .and. temp.ne.0.0) then
          ns_s2sr = nstemmass_ns(i,j)/temp
          ns_r2sr = nrootmass_ns(i,j)/temp

          nastem(i,j) = nallocveg_s(i,j) + diff*ns_s2sr
          naroot(i,j) = nallocveg_r(i,j) + diff*ns_r2sr
          temp = 0.0

          !uptade allocations to L, S, and R
          nallocveg_l(i,j)= naleaf(i,j)
          nallocveg_s(i,j)= nastem(i,j)
          nallocveg_r(i,j)= naroot(i,j)

     endif

     !--- grid avg. N allocations to L, S, and R (g N/m2 day)
     nalloc_l(i)= nalloc_l(i)+ nallocveg_l(i,j)*fcancmx(i,j)
     nalloc_s(i)= nalloc_s(i)+ nallocveg_s(i,j)*fcancmx(i,j)
     nalloc_r(i)= nalloc_r(i)+ nallocveg_r(i,j)*fcancmx(i,j)

170 continue
160 continue

!
!--- 6 ) NITROGEN ALLOCATION FROM NON-STRUCTURAL L, S, AND R POOLS TO THEIR STRUCTURAL COUNTERPARTS
!
!When C allocation from nsc to s (in ctem.f90) happens for L, S, and R, we allocate N as well,
!without changing the current C:N ratios of L, S, and R.

!>Ratio of the nonstructural N leaf pool to its approximate maximum during normal growth mode
!>
do 180 j= 1,icc
   pftkind = pftlist(j)
   do 190 i = il1, il2
      if (mod(iday,365).eq.1) then ! i.e. when iday.eq.1
         lyngleafmasmax(i,j)= nlmaxt(i,j)
         lynstemmassmax(i,j)= nsmaxt(i,j)
         lynrootmassmax(i,j)= nrmaxt(i,j)
         nlmaxt(i,j) = 0.
         nsmaxt(i,j) = 0.
         nrmaxt(i,j) = 0.
      endif
      if(ngleafmas(i,j).gt.nlmaxt(i,j)) then
         nlmaxt(i,j) = ngleafmas(i,j)
      endif
      if(nstemmass(i,j).gt.nsmaxt(i,j)) then
         nsmaxt(i,j) = nstemmass(i,j)
      endif
      if(nrootmass(i,j).gt.nrmaxt(i,j)) then
         nrmaxt(i,j) = nrootmass(i,j)
      endif
!
      if(lyngleafmasmax(i,j).eq.0.) then
         ns2t_nl_ratio= ngleafmas_ns(i,j)/ngleafmasmax(sort(j))
      else
         ns2t_nl_ratio= ngleafmas_ns(i,j)/lyngleafmasmax(i,j)
      endif
      if(lynstemmassmax(i,j).eq.0. .and. j.lt.8) then !there is no stem for grasses
         ns2t_ns_ratio= nstemmass_ns(i,j)/nstemmassmax(sort(j))
      elseif(lynstemmassmax(i,j).eq.0. .and. j.ge.8) then
         ns2t_ns_ratio= 0.0
      else
         ns2t_ns_ratio= nstemmass_ns(i,j)/lynstemmassmax(i,j)
      endif
      if(lynrootmassmax(i,j).eq.0.) then
         ns2t_nr_ratio= nrootmass_ns(i,j)/nrootmassmax(sort(j))
      else
         ns2t_nr_ratio= nrootmass_ns(i,j)/lynrootmassmax(i,j)
      endif

!------------

        if (leafns2s(i,j).gt.0.0 ) then!.and. c2n_leaf(i,j).gt.zero) then
           temp = nallocveg_l(i,j) + nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j) - nresorpedveg_s(i,j) - nresorpedveg_r(i,j)
           !nleafns2s(i,j)= (1000.*(leafns2s(i,j)*deltat/963.62)/c2n_leaf(i,j))*max(0.,ns2t_nl_ratio-min_ns2t_l(sort(j))) !leafns2s converted to (g C/m^2 day)
           nleafns2s(i,j)= 0.1*temp*max(0.,ns2t_nl_ratio-min_ns2t_l(sort(j)))
           temp = 0.0
           !write(*,*)'ns2t_nl_ratio, min_ns2t_l= ',ns2t_nl_ratio,min_ns2t_l(sort(j))
        else
           nleafns2s(i,j)= 0.0
        endif

        if (stemns2s(i,j).gt.0.0 ) then !.and. c2n_stem(i,j).gt.zero) then
           !nstemns2s(i,j)= 1000.*(stemns2s(i,j)*deltat/963.62)/c2n_stem(i,j)
           temp = nallocveg_s(i,j) + nresorpedveg_s(i,j) - nre_allocveg_s2l(i,j)
           nstemns2s(i,j)= 0.1*temp*max(0.,ns2t_ns_ratio-min_ns2t_s(sort(j)))
           temp = 0.0
        else
           nstemns2s(i,j)= 0.0
        endif

        if (rootns2s(i,j).gt.0.0 ) then !.and. c2n_root(i,j).gt.zero) then !.and. nrootmass_ns(i,j).gt.0.0) then
           !nrootns2s(i,j)= 1000.*(rootns2s(i,j)*deltat/963.62)/c2n_root(i,j)
           temp = nallocveg_r(i,j) + nresorpedveg_r(i,j) - nre_allocveg_r2l(i,j)
           nrootns2s(i,j)= 0.1*temp*max(0.,ns2t_nr_ratio-min_ns2t_r(sort(j)))
           temp = 0.0
        else
           nrootns2s(i,j)= 0.0
        endif

190 continue
180 continue

!--- Check mass conservation without actually updating the pools

do 200 j= 1, icc
   do 210 i = il1, il2

       if (spinfast.eq.1) then
          ngleafmas_in(i,j)   = ngleafmas(i,j)
          nstemmass_in(i,j)   = nstemmass(i,j)
          nrootmass_in(i,j)   = nrootmass(i,j)
          ngleafmas_out(i,j)  = ngleafmas_in(i,j) + nallocveg_l(i,j)      + nre_allocveg_s2l(i,j) &
                                                  + nre_allocveg_r2l(i,j) - nresorpedveg_s(i,j)   &
                                                  - nresorpedveg_r(i,j)
          nstemmass_out(i,j)  = nstemmass_in(i,j) + nallocveg_s(i,j)      + nresorpedveg_s(i,j)   &
                                                  - nre_allocveg_s2l(i,j)
          nrootmass_out(i,j)  = nrootmass_in(i,j) + nallocveg_r(i,j)      + nresorpedveg_r(i,j)   &
                                                  - nre_allocveg_r2l(i,j)
      !
         ! if (ngleafmas_out(i,j).lt.0.0) then
         !     write(*,*)'ngleafmas lt zero at i=',i,' for pft=',j
         !     write(*,*)'ngleafmas_out = ',ngleafmas_out(i,j)
         !     call xit ('nallocate',-200)
         ! elseif (nstemmass_out(i,j).lt.0.0) then
         !     write(*,*)'nstemmass lt zero at i=',i,' for pft=',j
         !     write(*,*)'nstemmass_out = ',nstemmass_out(i,j)
         !     call xit ('nallocate',-300)
         ! elseif (nrootmass_out(i,j).lt.0.0 .and. j.le.icc) then
         !     write(*,*)'nrootmass lt zero at i=',i,' for pft=',j
         !     write(*,*)'nrootmass_out = ',nrootmass_out(i,j)
         !     call xit ('nallocate',-400)
         ! endif
      !
         if (abs(ngleafmas_in(i,j) - ngleafmas_out(i,j) + nallocveg_l(i,j) + nre_allocveg_s2l(i,j)  &
                + nre_allocveg_r2l(i,j) - nresorpedveg_s(i,j) - nresorpedveg_r(i,j)).gt.ntolerance) then

                write(*,*)'imbalance in ngleafmas pool within the nallocate &
                           subroutine at (i)=',i,'pft=',j

         elseif (abs(nstemmass_in(i,j) - nstemmass_out(i,j) + nallocveg_s(i,j) + nresorpedveg_s(i,j) &
                    - nre_allocveg_s2l(i,j)).gt.ntolerance) then

               write(*,*)'imbalance in nstemmass pool within the nallocate &
                          subroutine at (i)=',i,'pft=',j

         elseif (abs(nrootmass_in(i,j) - nrootmass_out(i,j) + nallocveg_r(i,j) + nresorpedveg_r(i,j) &
                    - nre_allocveg_r2l(i,j)).gt.ntolerance) then

               write(*,*)'imbalance in nrootmass pool within the nallocate &
                          subroutine at (i)=',i,'pft=',j

         endif

       endif

210   continue
200   continue


end
