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




subroutine nallocate(il1,              il2,              fcancmx,          spinfast,         lfstatus,        &
                     sort,             ndemandveg_l,     ndemandveg_s,     ndemandveg_r,     ndemandveg_wp,   &
                     nuptakeveg_p_nh4, nuptakeveg_nh4,   nuptakeveg_p_no3, nuptakeveg_no3,   tltrleaf,        &
                     deltat,           gleafmas,         gleafmas_ns,      re_alloc_sr2l,    ailcg,           &
                     lfthrs,           radj,             iday,             c2nveg_l,         c2nveg_s,        &
                     c2nveg_r,         leafns2s,         stemns2s,         rootns2s,         ntchlveg,        &
                     ntchsveg,         ntchrveg,                                                              &
                     !--- input variables above this line                                                     !
                     ngleafmas,        ngleafmas_ns,     ngleafmas_s,      nstemmass,        nstemmass_ns,    &
                     nstemmass_s,      nrootmass,        nrootmass_ns,     nrootmass_s,      nleafns2sveg,    &
                     nstemns2sveg,     nrootns2sveg,                                                          &
                     !--- variables updated above this line                                                   !
                     nntchveg_l,       nntchveg_s,       nntchveg_r,       nallocveg_l,      nallocveg_s,     &
                     nallocveg_r,      nresorpedveg_s,   nresorpedveg_r,   nre_allocveg_s2l, nre_allocveg_r2l)
                     !--- output variables above this line

!-------------------------------------------------
! 06 Nov. 2018: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, ntolerance, pftlist, nresorp_coeff, min_ns2t_l, &
                        min_ns2t_s, min_ns2t_r, zero, c2n_lmin, c2n_smin, c2n_rmin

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
real,intent(in),dimension(ilg)         :: radj                 !<latitude in radians
real,intent(in),dimension(ilg,icc)     :: fcancmx              !<max. fractional coverage of ctem's 9 pfts
real,intent(in),dimension(ilg,icc)     :: ndemandveg_l         !<leaf nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: ndemandveg_s         !<stem nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: ndemandveg_r         !<root nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: ndemandveg_wp        !<whole plant nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: nuptakeveg_p_nh4     !<passive nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$
real,intent(in),dimension(ilg,icc)     :: nuptakeveg_nh4       !<total nh4+ uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: nuptakeveg_p_no3     !<passive no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: nuptakeveg_no3       !<total no3- uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: gleafmas             !<green leaf carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,intent(in),dimension(ilg,icc)     :: gleafmas_ns          !<non-structural green leaf carbon mass for individual PFTs (\f$kg C/m^2\f$)
real,intent(in),dimension(ilg,icc)     :: re_alloc_sr2l        !<reallocated non-structural C (i.e. NSC) from stem and root to leaves during leaf out
real,intent(in),dimension(ilg,icc)     :: ailcg                !<green lai for ctem's 9 pfts
real,intent(in),dimension(ilg,icc)     :: lfthrs               !<threshold lai to determine leaf status
real,intent(in),dimension(ilg,icc)     :: c2nveg_l             !<simulated daily C:N ratio for leaves
real,intent(in),dimension(ilg,icc)     :: c2nveg_s             !<simulated daily C:N ratio for stem
real,intent(in),dimension(ilg,icc)     :: c2nveg_r             !<simulated daily C:N ratio for roots
real,intent(in),dimension(ilg,icc)     :: leafns2s             !<carbon flux from non-structural to structural leaf pool (\f$kg C/m^2.day\f$)
real,intent(in),dimension(ilg,icc)     :: stemns2s             !<carbon flux from non-structural to structural stem pool (\f$kg C/m^2.day\f$)
real,intent(in),dimension(ilg,icc)     :: rootns2s             !<carbon flux from non-structural to structural root pool (\f$kg C/m^2.day\f$)
real,intent(in),dimension(ilg,icc)     :: ntchlveg             !<net change in gleaf biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: ntchsveg             !<net change in stem biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: ntchrveg             !<net change in root biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,intent(in),dimension(ilg,icc)     :: tltrleaf             !<total carbon leaf litter fall rate (u-mol co2/m2.sec)

!----- updated vars

real,intent(inout),dimension(ilg,icc)     :: ngleafmas            !<green leaf N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)     :: ngleafmas_ns         !<non-structural green leaf N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)     :: ngleafmas_s          !<structural green leaf N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)     :: nstemmass            !<stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)     :: nstemmass_ns         !<non-structural stem N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)     :: nstemmass_s          !<structural stem N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)     :: nrootmass            !<root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)     :: nrootmass_ns         !<non-structural root N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)     :: nrootmass_s          !<structural root N mass for individual PFTs (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,icc)     :: nleafns2sveg         !<N flux from non-structural to structural leaf pool (\f$g N/m^2 day\f$)
real,intent(inout),dimension(ilg,icc)     :: nstemns2sveg         !<N flux from non-structural to structural stem pool (\f$g N/m^2 day\f$)
real,intent(inout),dimension(ilg,icc)     :: nrootns2sveg         !<N flux from non-structural to structural root pool (\f$g N/m^2 day\f$)


!----- outputs

real,intent(out),dimension(ilg,icc)   :: nallocveg_l       !<nitrogen allocation to leaves for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nallocveg_s       !<nitrogen allocation to stem for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nallocveg_r       !<nitrogen allocation to root for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nresorpedveg_s    !<resorped N from leaves to be allocated to stem (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nresorpedveg_r    !<resorped N from leaves to be allocated to root (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nre_allocveg_s2l  !<reallocated N from S to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nre_allocveg_r2l  !<reallocated N from R to L during leaf out period (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nntchveg_l        !<N net change in ngleafmas after allocation, re_allocation & resorption (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nntchveg_s        !<N net change in nstemmass after allocation, re_allocation & resorption (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nntchveg_r        !<N net change in nrootmass after allocation, re_allocation & resorption (\f$g N/m^2 day\f$)

!----- local variables
integer :: i, j, use_spinfast
character(8) :: pftkind
real :: temp, diff
real :: gleafltr_fr                          !<fraction of gleafmas C falling as litter
real :: ns2t_nleaf_ratio                     !<ratio of non-structural to total N leaf pools for individual PFTs
real :: ns2t_nstem_ratio                     !<ratio of non-structural to total N stem pools for individual PFTs
real :: ns2t_nroot_ratio                     !<ratio of non-structural to total N root pools for individual PFTs
real :: ns2t_cleaf_ratio                     !<ratio of non-structural to total C leaf pools for individual PFTs
real :: ngleafmas_resorped                   !<resorped N from leaves in fall to be allocated to stem and roots
real :: nstemns2t                            !<temporary ratio for non-structural to total S pool
real :: nrootns2t                            !<temporary ratio for non-structural to total R pool
real :: ns_r2sr                              !<temporary ratio for non-structural S to non-structural S+R pools
real :: ns_s2sr                              !<temporary ratio for non-structural R to non-structural S+R pools
real :: c_loss_frac_of_gleafmas_ns
real,dimension(ilg,icc) :: nlitrveg_l        !<leaf N litterfall (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: nre_allocveg_sr2l !<total N to be reallocated from S and R to L during leaf out (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: naleaf            !<reduced allocation to leaves (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: nastem            !<reduced allocation to stem (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: naroot            !<reduced allocation to root (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: ngleafmas_in      !<incoming green leaf N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc) :: nstemmass_in      !<incoming stem N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc) :: nrootmass_in      !<incoming root N mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc) :: ncrespveg_l       !<total leaf nitrogen resorped back to S & R to compensate for C respiration during -ve netchange (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: ncrespveg_s       !<leaf N resorped back to S to compensate for C respiration during -ve netchange (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: ncrespveg_r       !<leaf N resorped back to R to compensate for C respiration during -ve netchange (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: temp_ns           !<temporary variable to store N netchange associated with non-structural pools
real,dimension(ilg,icc) :: temp_s            !<temporary variable to store N netchange associated with structural pools

!----- REMOVE FOLLOWING COMMENTS AFTER COMPLETING COMMENTS ABOVE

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
gleafltr_fr  = 0.0
use_spinfast = 1
ngleafmas_resorped= 0.0
ns2t_nleaf_ratio  = 0.0
ns2t_nstem_ratio  = 0.0
ns2t_nroot_ratio  = 0.0
ns2t_cleaf_ratio  = 0.0
c_loss_frac_of_gleafmas_ns= 0.0

!-----

do 100 i = il1, il2
   do 110 j = 1, icc
      pftkind = pftlist(j)
      temp_ns(i,j)= 0.0
      temp_s(i,j) = 0.0
      naleaf(i,j) = 0.0
      nastem(i,j) = 0.0
      naroot(i,j) = 0.0
      nallocveg_l(i,j)= 0.0
      nallocveg_s(i,j)= 0.0
      nallocveg_r(i,j)= 0.0
      nlitrveg_l(i,j) = 0.0
      nntchveg_l(i,j) = 0.0
      nntchveg_s(i,j) = 0.0
      nntchveg_r(i,j) = 0.0
      ncrespveg_l(i,j)= 0.0
      ncrespveg_s(i,j)= 0.0
      ncrespveg_r(i,j)= 0.0
      nleafns2sveg(i,j) = 0.0
      nstemns2sveg(i,j) = 0.0
      nrootns2sveg(i,j) = 0.0
      ngleafmas_in(i,j) = 0.0
      nstemmass_in(i,j) = 0.0
      nrootmass_in(i,j) = 0.0
      nresorpedveg_s(i,j)= 0.0
      nresorpedveg_r(i,j)= 0.0
      nre_allocveg_sr2l(i,j)= 0.0
      nre_allocveg_s2l(i,j) = 0.0
      nre_allocveg_r2l(i,j) = 0.0

      !---- Crops get harvested and spinfast>1 does not work for them.
      if (pftkind == 'CropC3 ' .or. pftkind == 'CropC4 ') then
         use_spinfast = 1
      else
         use_spinfast = spinfast
      endif

110 continue
100 continue


do 120 j= 1,icc
   pftkind = pftlist(j)
   do 130 i = il1, il2

!--- 1) NITROGEN ALLOCATION: total N uptake will be distributed among L, S, R
     if (fcancmx(i,j).gt.0.0) then

        !A) in proportion to their demands:
        if (ndemandveg_wp(i,j).gt.0.0) then
           !if ndemandveg_l/s/r(i,j) is zero then nallocveg_l/s/r(i,j) will be zero as well
            nallocveg_l(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*ndemandveg_l(i,j)/ndemandveg_wp(i,j)

            if (pftkind .ne. 'GrassC3 ' .and. pftkind .ne. 'GrassC4 ') then !Grasses do not have a stem component
               nallocveg_s(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*ndemandveg_s(i,j)/ndemandveg_wp(i,j)
            endif

            nallocveg_r(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*ndemandveg_r(i,j)/ndemandveg_wp(i,j)

        !
        !B) in proportion to their minimum C:N ratios
        else
           if (pftkind .ne. 'GrassC3 ' .and. pftkind .ne. 'GrassC4 ') then
              temp = (1./c2n_lmin(sort(j))) + (1./c2n_smin(sort(j))) + (1./c2n_rmin(sort(j)))
           else
              temp = (1./c2n_lmin(sort(j))) + (1./c2n_rmin(sort(j)))
           endif
           if (temp.ne.0.0) then
              nallocveg_l(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*(1./c2n_lmin(sort(j)))/temp
              if (pftkind .ne. 'GrassC3 ' .and. pftkind .ne. 'GrassC4 ') then !no stem for grasses
                 nallocveg_s(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*(1./c2n_smin(sort(j)))/temp
              endif
              nallocveg_r(i,j) = (nuptakeveg_nh4(i,j)+nuptakeveg_no3(i,j))*(1./c2n_rmin(sort(j)))/temp
           endif
           temp = 0.0

         endif

     endif !fcancmx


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

       endif !for nallocveg_l(i,j).ne.0.0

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
       ngleafmas_resorped = nresorp_coeff(sort(j))*gleafltr_fr*ngleafmas(i,j)

       !resorped N from leaves to be allocated to stem and roots in proportion to their existing pool sizes
       temp = nstemmass(i,j) + nrootmass(i,j)

       !for now, we use the following condition to allow resorption only after
       !summer solstice and avoid it on occasions in the spring season when lfstatus becomes 3.
       if (ngleafmas_resorped.gt.0.0 .and. ( (radj(i).gt.0. .and. iday.ge.172) .or. &
                                             (radj(i).lt.0. .and. (iday.ge.356 .or. iday.le.172)))) then
          if (temp.gt.0.0) then
             nresorpedveg_s(i,j) = ngleafmas_resorped*nstemmass(i,j)/temp
             nresorpedveg_r(i,j) = ngleafmas_resorped*nrootmass(i,j)/temp
             temp = 0.0
          elseif (temp.eq.0.0) then
             ! since stem and root N pools are zero we can't proportionally allocate N
             ! split resorped N based on predetermined ratios
             nresorpedveg_s(i,j) = ngleafmas_resorped*0.75
             nresorpedveg_r(i,j) = ngleafmas_resorped*0.25
          endif
        endif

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
        ! CHOOSE ONE OF THE FOLLOWING
        !nre_allocveg_sr2l(i,j)= ( re_alloc_sr2l(i,j)/c2nl_min(j) )
        !nre_allocveg_sr2l(i,j)= ( gleafmas(i,j)/c2nl_min(j) ) - ngleafmas(i,j)
        ! instead of using c2nl_min use current c2n ratio for leaves
        if (c2nveg_l(i,j).ne.0.0) then
           nre_allocveg_sr2l(i,j)= re_alloc_sr2l(i,j)/c2nveg_l(i,j)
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

              if (nstemns2t .gt. min_ns2t_s(sort(j)) .and. nrootns2t .gt. min_ns2t_r(sort(j)) .and. &
                                        nre_allocveg_sr2l(i,j)*ns_s2sr .le. nstemmass_ns(i,j) .and. &
                                        nre_allocveg_sr2l(i,j)*ns_r2sr .le. nrootmass_ns(i,j)) then

                 nre_allocveg_s2l(i,j) = nre_allocveg_sr2l(i,j)*ns_s2sr
                 nre_allocveg_r2l(i,j) = nre_allocveg_sr2l(i,j)*ns_r2sr

              elseif(nstemns2t .gt. min_ns2t_s(sort(j)) .and. nrootns2t .le. min_ns2t_r(sort(j)) .and. &
                                            nre_allocveg_sr2l(i,j) .le. nstemmass_ns(i,j)) then

                 nre_allocveg_s2l(i,j) = nre_allocveg_sr2l(i,j)
                 nre_allocveg_r2l(i,j) = 0.0

              elseif(nstemns2t .le. min_ns2t_s(sort(j)) .and. nrootns2t .gt. min_ns2t_r(sort(j)) .and. &
                                                     nre_allocveg_sr2l(i,j) .le. nrootmass_ns(i,j)) then

                 nre_allocveg_s2l(i,j) = 0.0
                 nre_allocveg_r2l(i,j) = nre_allocveg_sr2l(i,j)

              elseif(nstemns2t .le. min_ns2t_s(sort(j)) .and. nrootns2t .le. min_ns2t_r(sort(j))) then

                 nre_allocveg_s2l(i,j) = 0.0
                 nre_allocveg_r2l(i,j) = 0.0

              endif
              nre_allocveg_s2l(i,j) = min(real(use_spinfast)*nre_allocveg_s2l(i,j),nstemmass(i,j))
              nre_allocveg_r2l(i,j) = min(real(use_spinfast)*nre_allocveg_r2l(i,j),nrootmass(i,j))
              nre_allocveg_sr2l(i,j)= nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j)

           endif

        endif
        !for grasses
        if (nrootmass(i,j).gt.0.0 .and. (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ')) then
          nrootns2t= nrootmass_ns(i,j)/nrootmass(i,j)
          if (nrootns2t .ne. 1.0) then ! if it's not all non-structural
           if(nrootns2t .gt. min_ns2t_r(sort(j)) .and. real(spinfast)*nre_allocveg_sr2l(i,j).lt.nrootmass_ns(i,j)) then
              nre_allocveg_s2l(i,j) = 0.0
              nre_allocveg_r2l(i,j) = nre_allocveg_sr2l(i,j)
           else
              nre_allocveg_s2l(i,j) = 0.0
              nre_allocveg_r2l(i,j) = 0.0
           endif
           nre_allocveg_sr2l(i,j)= nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j)
          endif
        endif !for grasses

     endif !for reallocation during leaf out period

150 continue
140 continue

!--- 5 ) ncrespveg_l = N flux generated when C respiration reduces C:N ratio.

! This situation is more apparent in leaf pool especially for the broad-leaf EVG trees during -ve NPP when
! ntchlveg(i,j) is -ve. As a solution, we relocate N from both non-structural and structural leaf pools
! to non-structural stem & root pools. It is not an unreasonable assumption to think of leaf as all being non-structural N.
!

do 160 j= 1,icc
   pftkind = pftlist(j)
   do 170 i = il1, il2

      if (ntchlveg(i,j) .lt. 0.0 .and. c2nveg_l(i,j) .lt. c2n_lmin(sort(j)) .and. &
                          ngleafmas(i,j).gt.0.0 .and. c2nveg_l(i,j).ne.0.0) then
         ncrespveg_l(i,j)= abs(ntchlveg(i,j)*deltat/963.62)*1000./c2nveg_l(i,j)
         ncrespveg_l(i,j)= min(ncrespveg_l(i,j),ngleafmas(i,j))

         if (pftkind == 'GrassC3 ' .or. pftkind == 'GrassC4 ') then
            ncrespveg_s(i,j)= 0.0
            ncrespveg_r(i,j)= ncrespveg_l(i,j)
         else
            if (c2nveg_s(i,j).ne.0.0 .and. c2nveg_r(i,j).ne.0.0) then
              temp= (1./c2nveg_s(i,j)) + (1./c2nveg_r(i,j))
              ncrespveg_s(i,j)= ncrespveg_l(i,j)*((1./c2nveg_s(i,j))/temp)
              ncrespveg_r(i,j)= ncrespveg_l(i,j)*((1./c2nveg_r(i,j))/temp)
            endif
         endif
         temp = 0.0

      endif

170 continue
160 continue

!--- N netchange including all the above 5 allocation types
!
do 180 j= 1,icc
   do 190 i = il1, il2

      nntchveg_l(i,j) =  nallocveg_l(i,j)   + nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j) &
                       - nresorpedveg_s(i,j)- nresorpedveg_r(i,j)   - ncrespveg_l(i,j)
      nntchveg_s(i,j) =  nallocveg_s(i,j)   - nre_allocveg_s2l(i,j) + nresorpedveg_s(i,j)   &
                       + ncrespveg_s(i,j)
      nntchveg_r(i,j) =  nallocveg_r(i,j)   - nre_allocveg_r2l(i,j) + nresorpedveg_r(i,j)   &
                       + ncrespveg_r(i,j)

190 continue
180 continue
!--------------------------------------------------------------

!--- Updating pools and checking the mass conservation

!--- 1) N GREEN LEAF MASS

do 200 j= 1, icc
   pftkind = pftlist(j)
   do 210 i = il1, il2

     ngleafmas_in(i,j) = ngleafmas(i,j) !to check the balance

     if (ngleafmas(i,j).ne.0.0)  ns2t_nleaf_ratio = ngleafmas_ns(i,j)/ngleafmas(i,j)

     !N from non-structural L pool to its structural counterpart
     if (nntchveg_l(i,j).gt.0.0) nleafns2sveg(i,j)= 16. * nntchveg_l(i,j) * &
                                                    max(0.,ns2t_nleaf_ratio-min_ns2t_l(sort(j)))

     !A) preventing -ve ngleafmas_ns(i,j) resulting from -ve nntchveg_l(i,j) during fall season for dcd trees
     if (lfstatus(i,j).eq.3 .and. (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' .or. pftkind == 'NdlDcTr ') &
                                                                             .and. ngleafmas(i,j).gt.0.0) then

        ! if it is fall for dcd species, L netchange (i.e., nntchveg_l) represents resorption and we cannot
        ! take it out of NS pool alone. It needs to come out of both S and NS nitrogen pools.
        temp_ns(i,j) = nntchveg_l(i,j)*(ngleafmas_ns(i,j)/ngleafmas(i,j))
        temp_s(i,j)  = nntchveg_l(i,j)*(ngleafmas_s(i,j)/ngleafmas(i,j))

     !B) preventing -ve ngleafmas_ns(i,j) when nntchveg_l(i,j) & nleafns2sveg(i,j) are both +ve
     !   and nntchveg_l(i,j) .lt. nleafns2sveg(i,j)
     elseif (nntchveg_l(i,j).gt.0.0 .and. nntchveg_l(i,j).lt.nleafns2sveg(i,j) .and. nleafns2sveg(i,j).ne.0.0) then

        nleafns2sveg(i,j)= nntchveg_l(i,j)
        temp_ns(i,j) = nntchveg_l(i,j)
        temp_s(i,j)  = 0.0

     !C) preventing -ve ngleafmas_ns(i,j) when ntchlveg(i,j) is -ve & ncrespveg_l(i,j) is non-zero
     !elseif (lfstatus(i,j).eq.3 .and. ntchlveg(i,j).lt.0.0 .and. nntchveg_l(i,j).lt.0.0 .and. &
     elseif (ntchlveg(i,j).lt.0.0 .and. nntchveg_l(i,j).lt.0.0 .and. &
                                  nleafns2sveg(i,j).eq.0.0 .and. ngleafmas(i,j).ne.0.0) then

        temp_ns(i,j) = nntchveg_l(i,j)*(ngleafmas_ns(i,j)/ngleafmas(i,j))
        temp_s(i,j)  = nntchveg_l(i,j)*(ngleafmas_s(i,j)/ngleafmas(i,j))

     !D) preventing -ve ngleafmas_ns(i,j) when ntchlveg(i,j) & nntchveg_l(i,j) are both -ve and ncrespveg_l(i,j)>0
     elseif (lfstatus(i,j).eq.1 .and. ntchlveg(i,j).lt.0.0 .and. nntchveg_l(i,j).lt.0.0 .and. &
                                               abs(ncrespveg_l(i,j)).gt.ngleafmas_ns(i,j)) then

        temp_ns(i,j) = nntchveg_l(i,j)*(ngleafmas_ns(i,j)/ngleafmas(i,j))
        temp_s(i,j)  = nntchveg_l(i,j)*(ngleafmas_s(i,j)/ngleafmas(i,j))

     !E) normal situation
     else

        temp_ns(i,j) = nntchveg_l(i,j)
        temp_s(i,j)  = 0.0

     endif

     !updating ngleafmas pools
     ngleafmas_ns(i,j)= ngleafmas_ns(i,j) - nleafns2sveg(i,j) + temp_ns(i,j)
     ngleafmas_s(i,j) = ngleafmas_s(i,j)  + nleafns2sveg(i,j) + temp_s(i,j)
     ngleafmas(i,j)   = ngleafmas_ns(i,j) + ngleafmas_s(i,j)
     temp_ns(i,j) = 0.0
     temp_s(i,j)  = 0.0

     !adjusting outfluxes to prevent -ve ngleafmas_ns(i,j)
     if (ngleafmas_ns(i,j).lt.0.0 .or. ngleafmas_s(i,j).lt.0.0 .or. ngleafmas(i,j).lt.0.0) then
         write(*,*)'ngleafmas lt zero in nallocate.f90 at i=',i,' for pft=',j
         ! write(*,*)'ngleafmas_ns(i,j) = ',ngleafmas_ns(i,j)
         ! write(*,*)'ngleafmas_s(i,j)  = ',ngleafmas_s(i,j)
         ! write(*,*)'ngleafmas_s(i,j)  = ',ngleafmas(i,j)
         ! write(*,*)'nntchveg_l(i,j)      = ',nntchveg_l(i,j)
         ! write(*,*)'temp_ns(i,j)         = ',temp_ns(i,j)
         ! write(*,*)'nallocveg_l(i,j)     = ',nallocveg_l(i,j)
         ! write(*,*)'nre_allocveg_s2l(i,j)= ',nre_allocveg_s2l(i,j)
         ! write(*,*)'nre_allocveg_r2l(i,j)= ',nre_allocveg_r2l(i,j)
         ! write(*,*)'nresorpedveg_s(i,j)  = ',nresorpedveg_s(i,j)
         ! write(*,*)'nresorpedveg_r(i,j)  = ',nresorpedveg_r(i,j)
         ! write(*,*)'ncrespveg_l(i,j)     = ',ncrespveg_l(i,j)
         ! write(*,*)'nleafns2sveg(i,j)    = ',nleafns2sveg(i,j)
         !write(*,*)'adjusting outfluxes to prevent -ve ngleafmas_ns(i,j)'
         ! if (temp_ns(i,j).eq.nntchveg_l(i,j)) then
         !    temp = nleafns2sveg(i,j) + (nresorpedveg_s(i,j) + nresorpedveg_r(i,j) + ncrespveg_l(i,j))
         ! else
         !    temp = nleafns2sveg(i,j) + (nresorpedveg_s(i,j) + nresorpedveg_r(i,j) + ncrespveg_l(i,j))&
         !                               *(ngleafmas_ns(i,j)/ngleafmas(i,j))
         ! endif
         ! nleafns2sveg(i,j)   = nleafns2sveg(i,j)   - nleafns2sveg(i,j)  *abs(ngleafmas_ns(i,j)/temp)
         ! nresorpedveg_s(i,j) = nresorpedveg_s(i,j) - nresorpedveg_s(i,j)*abs(ngleafmas_ns(i,j)/temp)
         ! nresorpedveg_r(i,j) = nresorpedveg_r(i,j) - nresorpedveg_r(i,j)*abs(ngleafmas_ns(i,j)/temp)
         ! ncrespveg_l(i,j)    = ncrespveg_l(i,j)    - ncrespveg_l(i,j)   *abs(ngleafmas_ns(i,j)/temp)
         ! ngleafmas_ns(i,j)   = 0.0
         ! temp                = 0.0
         ! nntchveg_l(i,j)     = nallocveg_l(i,j)   + nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j) &
         !                      -nresorpedveg_s(i,j)- nresorpedveg_r(i,j)   - ncrespveg_l(i,j)
         ! ngleafmas(i,j)      = ngleafmas_ns(i,j)  + ngleafmas_s(i,j)
         call xit ('nallocate',-100)
     endif !for ngleafmas_ns(i,j)

     ! !adjusting outfluxes to prevent -ve ngleafmas_s(i,j)
     ! if (ngleafmas_s(i,j) .lt. 0.0) then
     !     write(*,*)'ngleafmas_s lt zero in nallocate.f90 at i=',i,' for pft=',j
     !     write(*,*)'ngleafmas_s(i,j)= ',ngleafmas_s(i,j)
     !     write(*,*)'nntchveg_l(i,j)  = ',nntchveg_l(i,j)
     !     write(*,*)'temp_s(i,j)      = ',temp_s(i,j)
     !     write(*,*)'nleafns2sveg(i,j)= ',nleafns2sveg(i,j)
     !     write(*,*)'adjusting outfluxes to prevent -ve ngleafmas_s(i,j)'
     !     if (temp_ns(i,j).ne.0.0) then
     !        temp = (nresorpedveg_s(i,j) + nresorpedveg_r(i,j) + ncrespveg_l(i,j)) &
     !                                     *(ngleafmas_s(i,j)/ngleafmas(i,j))
     !     endif
     !     nresorpedveg_s(i,j) = nresorpedveg_s(i,j) - nresorpedveg_s(i,j)*abs(ngleafmas_s(i,j)/temp)
     !     nresorpedveg_r(i,j) = nresorpedveg_r(i,j) - nresorpedveg_r(i,j)*abs(ngleafmas_s(i,j)/temp)
     !     ncrespveg_l(i,j)    = ncrespveg_l(i,j)    - ncrespveg_l(i,j)   *abs(ngleafmas_s(i,j)/temp)
     !     ngleafmas_s(i,j)    = 0.0
     !     temp                = 0.0
     !     nntchveg_l(i,j)     = nallocveg_l(i,j)   + nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j) &
     !                          -nresorpedveg_s(i,j)- nresorpedveg_r(i,j)   - ncrespveg_l(i,j)
     !     ngleafmas(i,j)      = ngleafmas_ns(i,j)  + ngleafmas_s(i,j)
     ! endif !for ngleafmas_s(i,j)
     !
     ! temp_ns(i,j) = 0.0
     ! temp_s(i,j)  = 0.0

     !checking mass conservation for ngleafmas(i,j)
     if ( (ngleafmas_in(i,j) - ngleafmas(i,j) + nallocveg_l(i,j)      + nre_allocveg_s2l(i,j) &
                                              + nre_allocveg_r2l(i,j) - nresorpedveg_s(i,j)   &
                                              - nresorpedveg_r(i,j)   - ncrespveg_l(i,j) )    &
                                              .gt. ntolerance .and. spinfast.eq.1) then
          write(*,*)'imbalance in ngleafmas pool in nallocate subroutine at (i)=',i,'pft=',j
          call xit ('nallocate',-200)
     endif

210   continue
200   continue


!--- 2) N STEM MASS

do 220 j= 1, icc
   pftkind = pftlist(j)
   do 230 i = il1, il2

     nstemmass_in(i,j) = nstemmass(i,j) !to check the balance

     if (nstemmass(i,j).gt.0.0)  ns2t_nstem_ratio = nstemmass_ns(i,j)/nstemmass(i,j)

     ! N flux from non-structural S pool to its structural counterpart
     if (nntchveg_s(i,j).gt.0.0) nstemns2sveg(i,j)= 16. * nntchveg_s(i,j) * &
                                                    max(0.,ns2t_nstem_ratio-min_ns2t_s(sort(j)))

     !A) preventing -ve nstemmass_ns(i,j) resulting from -ve nntchveg_s(i,j) & zero nstemns2sveg(i,j)
     if (nntchveg_s(i,j).lt.0.0 .and. nstemns2sveg(i,j).eq.0.0 .and. nstemmass(i,j).gt.0.0 .and. &
        (nstemmass_ns(i,j)+real(use_spinfast)*(-nstemns2sveg(i,j)+nntchveg_s(i,j))).lt.0.0)  then

        temp_ns(i,j) = nntchveg_s(i,j)*(nstemmass_ns(i,j)/nstemmass(i,j))
        temp_s(i,j)  = nntchveg_s(i,j)*(nstemmass_s(i,j)/nstemmass(i,j))

     !B) preventing -ve nstemmass_ns(i,j) when nntchveg_s(i,j) & nstemns2sveg(i,j) are both +ve
     !   and nntchveg_s(i,j) is .lt. nstemns2sveg(i,j)
     elseif (nntchveg_s(i,j).gt.0.0 .and. nntchveg_s(i,j).lt.nstemns2sveg(i,j)) then

        nstemns2sveg(i,j)= nntchveg_s(i,j)
        temp_ns(i,j) = nntchveg_s(i,j)
        temp_s(i,j)  = 0.0

     !C) normal situation
     else

        temp_ns(i,j) = nntchveg_s(i,j)
        temp_s(i,j)  = 0.0

     endif

     nstemmass_ns(i,j)= nstemmass_ns(i,j) + real(use_spinfast)*(-nstemns2sveg(i,j) + temp_ns(i,j))
     nstemmass_s(i,j) = nstemmass_s(i,j)  + real(use_spinfast)*( nstemns2sveg(i,j) + temp_s(i,j))
     nstemmass(i,j)   = nstemmass_ns(i,j) + nstemmass_s(i,j)

     !adjusting outfluxes to prevent -ve nstemmass_ns(i,j)
     if (nstemmass_ns(i,j).lt.0.0 .or. nstemmass_s(i,j).lt.0.0 .or. nstemmass(i,j).lt.0.0) then
         write(*,*)'nstemmass_ns lt zero in nallocate.f90 at i=',i,' for pft=',j
         ! write(*,*)'nstemmass_ns    = ',nstemmass_ns(i,j)
         ! write(*,*)'nntchveg_s      = ',nntchveg_s(i,j)
         ! write(*,*)'temp_ns         = ',temp_ns(i,j)
         ! write(*,*)'nstemns2sveg    = ',nstemns2sveg(i,j)
         ! write(*,*)'nallocveg_s     = ',nallocveg_s(i,j)
         ! write(*,*)'nre_allocveg_s2l= ',nre_allocveg_s2l(i,j)
         ! write(*,*)'nresorpedveg_s  = ',nresorpedveg_s(i,j)
         ! write(*,*)'ncrespveg_s     = ',ncrespveg_s(i,j)
         ! write(*,*)'lfstatus        = ',lfstatus(i,j)

         ! write(*,*)'adjusting outfluxes to prevent -ve nstemmass_ns(i,j)'
         ! if (temp_ns(i,j).eq.nntchveg_s(i,j)) then
         !    temp = real(use_spinfast)*(nstemns2sveg(i,j) + nre_allocveg_s2l(i,j))
         ! else
         !    temp = real(use_spinfast)*(nstemns2sveg(i,j) + nre_allocveg_s2l(i,j))*(nstemmass_ns(i,j)/nstemmass(i,j))
         ! endif
         ! nstemns2sveg(i,j)    = nstemns2sveg(i,j)    - nstemns2sveg(i,j)    *abs(nstemmass_ns(i,j)/temp)
         ! nre_allocveg_s2l(i,j)= nre_allocveg_s2l(i,j)- nre_allocveg_s2l(i,j)*abs(nstemmass_ns(i,j)/temp)
         ! nstemmass_ns(i,j) = 0.0
         ! temp              = 0.0
         ! temp_ns(i,j) = 0.0
         ! temp_s(i,j)  = 0.0
         ! nntchveg_s(i,j)   = nallocveg_s(i,j)  - nre_allocveg_s2l(i,j) + nresorpedveg_s(i,j) + ncrespveg_s(i,j)
         ! nstemmass(i,j)    = nstemmass_ns(i,j) + nstemmass_s(i,j)
         call xit ('nallocate',-300)
     endif

     ! !adjusting outfluxes to prevent -ve nstemmass_s(i,j)
     ! if (nstemmass_s(i,j) .lt. 0.0) then
     !     write(*,*)'nstemmass_s lt zero in nallocate.f90 at i=',i,' for pft=',j
     !     write(*,*)'nstemmass_s(i,j) = ',nstemmass_s(i,j)
     !     write(*,*)'nntchveg_s(i,j)  = ',nntchveg_s(i,j)
     !     write(*,*)'temp_s(i,j)      = ',temp_s(i,j)
     !     write(*,*)'nstemns2sveg(i,j)= ',nstemns2sveg(i,j)
     !     write(*,*)'adjusting outfluxes to prevent -ve nstemmass_s(i,j)'
     !     if (temp_s(i,j).ne.0.0) then
     !        temp = real(spinfast)*nre_allocveg_s2l(i,j)*(nstemmass_s(i,j)/nstemmass(i,j))
     !     endif
     !     nre_allocveg_s2l(i,j) = nre_allocveg_s2l(i,j) - nre_allocveg_s2l(i,j)*abs(nstemmass_s(i,j)/temp)
     !     nstemmass_s(i,j) = 0.0
     !     temp             = 0.0
     !     nntchveg_s(i,j)  = nallocveg_s(i,j)  - nre_allocveg_s2l(i,j) + nresorpedveg_s(i,j) + ncrespveg_s(i,j)
     !     nstemmass(i,j)   = nstemmass_ns(i,j) + nstemmass_s(i,j)
     ! endif
     ! temp_ns(i,j) = 0.0
     ! temp_s(i,j)  = 0.0

     !checking mass conservation for nstemmass(i,j)
     if ( (nstemmass_in(i,j) - nstemmass(i,j) + nallocveg_s(i,j)      &
                                              - nre_allocveg_s2l(i,j) &
                                              + nresorpedveg_s(i,j)   &
                                              + ncrespveg_s(i,j) )    &
                                              .gt.  ntolerance        &
                                              .and. spinfast.eq.1) then
          write(*,*)'imbalance in nstemmass pool in nallocate subroutine at (i)=',i,'pft=',j
          call xit ('nallocate',-400)
     endif

230  continue
220  continue
!--------------------------------------------------------------

!--- 3) N ROOT MASS

do 240 j= 1, icc
   pftkind = pftlist(j)
   do 250 i = il1, il2

     nrootmass_in(i,j) = nrootmass(i,j) !to check the balance

     ! ratio of non-structural to total root pool
     if (nrootmass(i,j).gt.0.0)  ns2t_nroot_ratio = nrootmass_ns(i,j)/nrootmass(i,j)

     ! N flux from non-structural R pool to its structural counterpart
     if (nntchveg_r(i,j).gt.0.0) nrootns2sveg(i,j)= 16. * nntchveg_r(i,j) * &
                                                    max(0.,ns2t_nroot_ratio-min_ns2t_r(sort(j)))

     !A) preventing -ve nrootmass_ns(i,j) resulting from -ve nntchveg_r(i,j) & zero nrootns2sveg(i,j)
     if (nntchveg_r(i,j).lt.0.0 .and. nrootns2sveg(i,j).eq.0.0 .and. nrootmass(i,j).gt.0.0 .and. &
        (nrootmass_ns(i,j)+real(use_spinfast)*nntchveg_r(i,j)).lt.0.0)  then

        temp_ns(i,j) = nntchveg_r(i,j)*(nrootmass_ns(i,j)/nrootmass(i,j))
        temp_s(i,j)  = nntchveg_r(i,j)*(nrootmass_s(i,j)/nrootmass(i,j))

     !B) preventing -ve nrootmass_ns(i,j) when nntchveg_r(i,j) & nrootns2sveg(i,j) are both +ve
     !   and nntchveg_r(i,j) is .lt. nrootns2sveg(i,j)
     elseif (nntchveg_r(i,j).gt.0.0 .and. nntchveg_r(i,j).lt.nrootns2sveg(i,j)) then

        nrootns2sveg(i,j)= nntchveg_r(i,j)
        temp_ns(i,j) = nntchveg_r(i,j)
        temp_s(i,j)  = 0.0

     !C) normal situation
     else

        temp_ns(i,j) = nntchveg_r(i,j)
        temp_s(i,j)  = 0.0

     endif

     nrootmass_ns(i,j)= nrootmass_ns(i,j) + real(use_spinfast)*(-nrootns2sveg(i,j) + temp_ns(i,j))
     nrootmass_s(i,j) = nrootmass_s(i,j)  + real(use_spinfast)*( nrootns2sveg(i,j) + temp_s(i,j))
     nrootmass(i,j)   = nrootmass_ns(i,j) + nrootmass_s(i,j)
     temp_ns(i,j) = 0.0
     temp_s(i,j)  = 0.0

     !adjusting outfluxes to prevent -ve nrootmass_ns(i,j)
     if (nrootmass_ns(i,j).lt.0.0 .or. nrootmass_s(i,j).lt.0.0 .or. nrootmass(i,j).lt.0.0) then
         write(*,*)'nrootmass lt zero in nallocate.f90 at i=',i,' for pft=',j
         ! write(*,*)'nrootmass_ns(i,j)= ',nrootmass_ns(i,j)
         ! write(*,*)'nrootmass_s(i,j) = ',nrootmass_s(i,j)
         ! write(*,*)'nrootmass(i,j)   = ',nrootmass(i,j)
         ! write(*,*)'nntchveg_r(i,j)  = ',nntchveg_r(i,j)
         ! write(*,*)'temp_ns(i,j)     = ',temp_ns(i,j)
         ! write(*,*)'nrootns2sveg(i,j)= ',nrootns2sveg(i,j)
         ! write(*,*)'adjusting outfluxes to prevent -ve nrootmass_ns(i,j)'
         ! if (temp_ns(i,j).eq.nntchveg_r(i,j)) then
         !    temp = real(spinfast)*(nrootns2sveg(i,j) + nre_allocveg_r2l(i,j))
         ! else
         !    temp = real(spinfast)*(nrootns2sveg(i,j) + nre_allocveg_r2l(i,j))*(nrootmass_ns(i,j)/nrootmass(i,j))
         ! endif
         ! nrootns2sveg(i,j)    = nrootns2sveg(i,j)    - nrootns2sveg(i,j)    *abs(nrootmass_ns(i,j)/temp)
         ! nre_allocveg_r2l(i,j)= nre_allocveg_r2l(i,j)- nre_allocveg_r2l(i,j)*abs(nrootmass_ns(i,j)/temp)
         ! nrootmass_ns(i,j) = 0.0
         ! temp              = 0.0
         ! nntchveg_r(i,j)   = nallocveg_r(i,j)  - nre_allocveg_r2l(i,j) + nresorpedveg_r(i,j) + ncrespveg_r(i,j)
         ! nrootmass(i,j)    = nrootmass_ns(i,j) + nrootmass_s(i,j)
         call xit ('nallocate',-500)
     endif !for nrootmass_ns(i,j)

     ! !adjusting outfluxes to prevent -ve nrootmass_s(i,j)
     ! if (nrootmass_s(i,j) .lt. 0.0) then
     !     write(*,*)'nrootmass_s lt zero in nallocate.f90 at i=',i,' for pft=',j
     !     write(*,*)'nrootmass_s(i,j) = ',nrootmass_s(i,j)
     !     write(*,*)'nntchveg_r(i,j)  = ',nntchveg_r(i,j)
     !     write(*,*)'temp_s(i,j)      = ',temp_s(i,j)
     !     write(*,*)'nrootns2sveg(i,j)= ',nrootns2sveg(i,j)
     !     write(*,*)'adjusting outfluxes to prevent -ve nrootmass_s(i,j)'
     !     if (temp_s(i,j).ne.0.0) then
     !        temp = real(spinfast)*nre_allocveg_r2l(i,j)*(nrootmass_s(i,j)/nrootmass(i,j))
     !     endif
     !     nre_allocveg_r2l(i,j) = nre_allocveg_r2l(i,j) - nre_allocveg_r2l(i,j)*abs(nrootmass_s(i,j)/temp)
     !     nrootmass_s(i,j) = 0.0
     !     temp             = 0.0
     !     nntchveg_r(i,j)  = nallocveg_r(i,j)  - nre_allocveg_r2l(i,j) + nresorpedveg_r(i,j) + ncrespveg_r(i,j)
     !     nrootmass(i,j)   = nrootmass_ns(i,j) + nrootmass_s(i,j)
     ! endif !for nrootmass_s(i,j)
     ! temp_ns(i,j) = 0.0
     ! temp_s(i,j)  = 0.0

     !checking mass conservation for nrootmass(i,j)
     if ( (nrootmass_in(i,j) - nrootmass(i,j) + nallocveg_r(i,j)      &
                                              - nre_allocveg_r2l(i,j) &
                                              + nresorpedveg_r(i,j)   &
                                              + ncrespveg_r(i,j) )    &
                                              .gt.  ntolerance        &
                                              .and. spinfast.eq.1) then
          write(*,*)'imbalance in nrootmass pool in nallocate.f90 subroutine at (i)=',i,'pft=',j
          call xit ('nallocate',-600)
     endif

250  continue
240  continue



end
