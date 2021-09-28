!> \file
!! Performs allocation of nitrogen taken up by the plant into its different tissues.
!> @author A. Asaadi
!!


subroutine nallocate(il1, il2, fcancmx, spinfast, lfstatus, sort, ailcg, lfthrs, radj, & ! In
                     iday, dayl, dayl_max, ntchlveg, ntchsveg, ntchrveg, tltrleaf, & ! In
                     ndemandveg_l_npp, ndemandveg_s_npp, ndemandveg_r_npp, & ! In
                     ndemandveg_wp_npp, nuptakeveg_p_nh4, nuptakeveg_nh4, & ! In
                     nuptakeveg_p_no3, nuptakeveg_no3, gleafmas, gleafmas_ns, & ! In
                     re_alloc_sr2l, c2nveg_l, c2nveg_s, c2nveg_r, leafns2s, & ! In
                     stemns2s, rootns2s, & ! In
                     ngleafmas, ngleafmas_ns, ngleafmas_s, nstemmass, nstemmass_ns, & ! In/Out
                     nstemmass_s, nrootmass, nrootmass_ns, nrootmass_s, nleafns2sveg, & ! In/Out
                     nstemns2sveg, nrootns2sveg, & ! In/Out
                     nntchveg_l, nntchveg_s, nntchveg_r, nallocveg_l, nallocveg_s, & ! Out
                     nallocveg_r, nresorpedveg_s, nresorpedveg_r, nre_allocveg_s2l, & ! Out
                     nre_allocveg_r2l) ! Out


  use classicParams, only : ilg, ignd, icc, iccp1, ntolerance, ctempfts, &
                            deltat, nresorp_coeff, min_ns2t_l, min_ns2t_s, &
                            min_ns2t_r, zero, c2n_lmin, c2n_smin, c2n_rmin

  implicit none

  integer,intent(in) :: il1       !< il1=1
  integer,intent(in) :: il2       !< il2=ilg (no. of grid cells in latitude circle)
  integer,intent(in) :: iday      !< day of year
  integer,intent(in) :: spinfast  !< spinup factor for soil carbon & nitrogen pools
  integer,intent(in),dimension(ilg,icc) :: lfstatus          !< integer indicating leaf status or mode (max. growth=1, normal growth=2, fall=3, no leaves=4)
  integer,intent(in),dimension(icc) :: sort                  !< index for correspondence between PFTs and the 12 values in parameters vectors
  real,intent(in),dimension(ilg) :: radj                     !< latitude in radians
  real,intent(in),dimension(ilg) :: dayl_max                 !< maximum daylength
  real,intent(in),dimension(ilg) :: dayl                     !< daylength
  real,intent(in),dimension(ilg,icc) :: fcancmx              !< max. fractional coverage of PFTs
  real,intent(in),dimension(ilg,icc) :: ndemandveg_l_npp     !< leaf nitrogen demand for each PFT based on NPP, \f$g N m^{-2} day^{-1}\f$ 
  real,intent(in),dimension(ilg,icc) :: ndemandveg_s_npp     !< stem nitrogen demand for each PFT based on NPP, \f$g N m^{-2} day^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: ndemandveg_r_npp     !< root nitrogen demand for each PFT based on NPP, \f$g N m^{-2} day^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: ndemandveg_wp_npp    !< whole plant nitrogen demand for each PFT  based on NPP, \f$g N m^{-2} day^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: nuptakeveg_p_nh4     !< passive nh4+ uptake for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: nuptakeveg_nh4       !< total nh4+ uptake for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: nuptakeveg_p_no3     !< passive no3- uptake for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: nuptakeveg_no3       !< total no3- uptake for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: gleafmas             !< green leaf carbon for each PFT, \f$kg C m^{-2}\f$
  real,intent(in),dimension(ilg,icc) :: gleafmas_ns          !< non-structural green leaf carbon for each PFT, \f$kg C m^{-2}\f$ 
  real,intent(in),dimension(ilg,icc) :: re_alloc_sr2l        !< carbon from stem and root allocated to leaf during leaf onset for each PFT, \f$g C m^{-2} day^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: ailcg                !< green lai
  real,intent(in),dimension(ilg,icc) :: lfthrs               !< threshold lai to determine leaf status 
  real,intent(in),dimension(ilg,icc) :: c2nveg_l             !< simulated C:N ratio for leaf, \f$g C g N^{-1}\f$ 
  real,intent(in),dimension(ilg,icc) :: c2nveg_s             !< simulated C:N ratio for stem, \f$g C g N^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: c2nveg_r             !< simulated C:N ratio for root, \f$g C g N^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: leafns2s             !< carbon flux from non-structural to structural leaf carbon, \f$umol CO2 m^{-2} sec^{-1}\f$ 
  real,intent(in),dimension(ilg,icc) :: stemns2s             !< carbon flux from non-structural to structural stem carbon, \f$umol CO2 m^{-2} sec^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: rootns2s             !< carbon flux from non-structural to structural root carbon, \f$umol CO2 m^{-2} sec^{-1}\f$
  real,intent(in),dimension(ilg,icc) :: ntchlveg             !< C allocation to leaf, \f$kg C m^{-2} day^{-1}/f$
  real,intent(in),dimension(ilg,icc) :: ntchsveg             !< C allocation to stem, \f$kg C m^{-2} day^{-1}/f$
  real,intent(in),dimension(ilg,icc) :: ntchrveg             !< C allocation to root, \f$kg C m^{-2} day^{-1}/f$
  real,intent(in),dimension(ilg,icc) :: tltrleaf             !< total leaf carbon litter fall rate, \f$umol CO2 m^{-2} sec^{-1}\f$

  real,intent(inout),dimension(ilg,icc) :: ngleafmas         !< green leaf nitrogen for each PFT, \f$g N m^{-2}\f$ 
  real,intent(inout),dimension(ilg,icc) :: ngleafmas_ns      !< non-structural green leaf nitrogen for each PFT, \f$g N m^{-2}\f$
  real,intent(inout),dimension(ilg,icc) :: ngleafmas_s       !< structural green leaf nitrogen for each PFT, \f$g N m^{-2}\f$
  real,intent(inout),dimension(ilg,icc) :: nstemmass         !< stem nitrogen for each PFT, \f$g N m^{-2}\f$
  real,intent(inout),dimension(ilg,icc) :: nstemmass_ns      !< non-structural stem nitrogen for each PFT, \f$g N m^{-2}\f$
  real,intent(inout),dimension(ilg,icc) :: nstemmass_s       !< structural stem nitrogen for each PFT, \f$g N m^{-2}\f$
  real,intent(inout),dimension(ilg,icc) :: nrootmass         !< root nitrogen for each PFT, \f$g N m^{-2}\f$
  real,intent(inout),dimension(ilg,icc) :: nrootmass_ns      !< non-structural root nitrogen for each PFT, \f$g N m^{-2}\f$
  real,intent(inout),dimension(ilg,icc) :: nrootmass_s       !< structural root nitrogen for each PFT, \f$g N m^{-2}\f$
  real,intent(inout),dimension(ilg,icc) :: nleafns2sveg      !< nitrogen flux from non-structural to structural leaf nitrogen, \f$g N m^{-2} day^{-1}\f$
  real,intent(inout),dimension(ilg,icc) :: nstemns2sveg      !< nitrogen flux from non-structural to structural stem nitrogen, \f$g N m^{-2} day^{-1}\f$
  real,intent(inout),dimension(ilg,icc) :: nrootns2sveg      !< nitrogen flux from non-structural to structural root nitrogen, \f$g N m^{-2} day^{-1}\f$

  real,intent(out),dimension(ilg,icc) :: nallocveg_l         !< nitrogen allocation to leaf for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg,icc) :: nallocveg_s         !< nitrogen allocation to stem for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg,icc) :: nallocveg_r         !< nitrogen allocation to root for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg,icc) :: nresorpedveg_s      !< nitrogen from leaf allocated to stem during leaf offset for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg,icc) :: nresorpedveg_r      !< nitrogen from leaf allocated to root during leaf offset for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg,icc) :: nre_allocveg_s2l    !< nitrogen from stem allocated to leaf during leaf onset for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg,icc) :: nre_allocveg_r2l    !< nitrogen from root allocated to leaf during leaf onset for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg,icc) :: nntchveg_l          !< nitrogen net change in ngleafmas_ns after nitrogen allocation and reallocation for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg,icc) :: nntchveg_s          !< nitrogen net change in nstemmass_ns after nitrogen allocation and reallocation for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg,icc) :: nntchveg_r          !< nitrogen net change in nrootmass_ns after nitrogen allocation and reallocation for each PFT, \f$g N m^{-2} day^{-1}\f$

  ! local variables
  integer :: i, j
  character(8) :: pftkind
  real :: temp_cn             !< temporary denominator of nitrogen allocation (for NPP < 0)
  real :: temp_ndemand        !< temporary denominator of nitrogen allocation (during leaf offset)
  real :: temp_reallocation_onset   !< temporary denominator of nitrogen reallocation during leaf onset
  real :: temp_reallocation_offset  !< temporary denominator of nitrogen reallocation during leaf offset
  real :: temp_reallocation   !< temporary denomination of nitrogen reallocation when leaf C:N ratio less than minimum leaf C:N ratio 
  real :: gleafltr_fr         !< total leaf carbon litter fall as a fraction of green leaf carbon 
  real :: ns2t_nleaf_ratio    !< temporary ratio of non-structural leaf nitrogen to total leaf nitrogen 
  real :: ns2t_nstem_ratio    !< temporary ratio of non-structural stem nitrogen to total stem nitrogen 
  real :: ns2t_nroot_ratio    !< temporary ratio of non-structural root nitrogen to total root nitrogen 
  real :: ngleafmas_resorped  !< nitrogen from leaf allocated to stem and root during leaf offset, \f$g N m^{-2}\f$
  real :: nstemns2t           !< temporary ratio of non-structural stem nitrogen to total stem nitrogen 
  real :: nrootns2t           !< temporary ratio of non-structural root nitrogen to total root nitrogen
  real :: ns_r2sr             !< temporary ratio of non-structural stem nitrogen to non-structural stem and root nitrogen 
  real :: ns_s2sr             !< temporary ratio of non-structural root nitrogen to non-structural stem and root nitrogen 
  real,dimension(ilg,icc) :: nre_allocveg_sr2l !< total nitrogen from stem and root allocated to leaf during leaf onset for each PFT, \f$g N m^{-2} day^{-1}\f$
  real,dimension(ilg,icc) :: ngleafmas_in      !< previous green leaf nitrogen for each PFT, \f$g N m^{-2}\f$
  real,dimension(ilg,icc) :: nstemmass_in      !< previous stem nitrogen for each PFT, \f$g N m^{-2}\f$
  real,dimension(ilg,icc) :: nrootmass_in      !< previous root nitrogen for each PFT, \f$g N m^{-2}\f$
  real,dimension(ilg,icc) :: ncrespveg_l       !< nitrogen from leaf allocated to stem and root when leaf C:N < minimum leaf C:N, \f$g N m^{-2} day^{-1}\f$
  real,dimension(ilg,icc) :: ncrespveg_s       !< nitrogen from leaf allocated to stem when leaf C:N < minimum leaf C:N, \f$g N m^{-2} day^{-1}\f$
  real,dimension(ilg,icc) :: ncrespveg_r       !< nitrogen from leaf allocated to root when leaf C:N < minimum leaf C:N, \f$g N m^{-2} day^{-1}\f$
  real,dimension(ilg,icc) :: temp_ns           !< temporary nitrogen flux to non-structural nitrogen 
  real,dimension(ilg,icc) :: temp_s            !< temporary nitrogen flux to structural nitrogen

  temp_cn = 0.0
  temp_ndemand = 0.0
  temp_reallocation_onset = 0.0
  temp_reallocation_offset = 0.0
  temp_reallocation = 0.0
  gleafltr_fr = 0.0
  ngleafmas_resorped = 0.0
  ns2t_nleaf_ratio = 0.0
  ns2t_nstem_ratio = 0.0
  ns2t_nroot_ratio = 0.0
  do i = il1,il2
     do j = 1,icc
        pftkind = ctempfts(j)
        temp_ns(i,j) = 0.0
        temp_s(i,j) = 0.0
        nallocveg_l(i,j) = 0.0
        nallocveg_s(i,j) = 0.0
        nallocveg_r(i,j) = 0.0
        nntchveg_l(i,j) = 0.0
        nntchveg_s(i,j) = 0.0
        nntchveg_r(i,j) = 0.0
        ncrespveg_l(i,j) = 0.0
        ncrespveg_s(i,j) = 0.0
        ncrespveg_r(i,j) = 0.0
        nleafns2sveg(i,j) = 0.0
        nstemns2sveg(i,j) = 0.0
        nrootns2sveg(i,j) = 0.0
        ngleafmas_in(i,j) = 0.0
        nstemmass_in(i,j) = 0.0
        nrootmass_in(i,j) = 0.0
        nresorpedveg_s(i,j) = 0.0
        nresorpedveg_r(i,j) = 0.0
        nre_allocveg_sr2l(i,j) = 0.0
        nre_allocveg_s2l(i,j) = 0.0
        nre_allocveg_r2l(i,j) = 0.0
     end do ! loop 110
  end do ! loop 100
  !!
  do j = 1,icc ! loop 120
     pftkind = ctempfts(j)
     do i = il1,il2 ! loop 130

        !> 1) NITROGEN ALLOCATION TO ALL TISSUES: N uptake is distributed to leaf, stem, and root:
        if (fcancmx(i,j) > 0.0) then

          !! A) in proportion to their N demand (NPP > 0): <br>
          !! (see equations 4 and 12 in Asaadi and Arora (2021); https://doi.org/10.5194/bg-2020-147) <br>
          !! \f$ a_i = \frac{\Delta_i}{\Delta_{WP}} \f$ <br>
          !! \f$ A_{R2L} = a_L(U_{NH_4}+U_{NO_3}) \f$ <br>
          !! \f$ A_{R2S} = a_S(U_{NH_4}+U_{NO_3}) \f$ <br>
          if (ndemandveg_wp_npp(i,j) > 0.0) then

             nallocveg_l(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                * (ndemandveg_l_npp(i,j) / ndemandveg_wp_npp(i,j))

             select case (pftkind)
             case ('NdlEvgTr','NdlDcdTr','BdlEvgTr','BdlDCoTr','BdlDDrTr',&
                   'CropC3  ','CropC4  ','BdlEvgSh','BdlDCoSh')
                nallocveg_s(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                   * (ndemandveg_s_npp(i,j) / ndemandveg_wp_npp(i,j))
             case ('GrassC3 ','GrassC4 ','Sedge   ')
                ! do nothing
             case default
                print * ,'Unknown CTEM PFT in nallocate ',pftkind
                call errorHandler('nallocate', - 1)
             end select

             nallocveg_r(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                * (ndemandveg_r_npp(i,j) / ndemandveg_wp_npp(i,j))

          !! B) in proportion to their minimum C:N ratio (NPP < 0): <br>
          !! (see equations 4 and 13 in Asaadi and Arora (2021); https://doi.org/10.5194/bg-2020-147) <br>
          !! \f$ a_i = frac{1/C:N_{i,min}}{1/C:N_{L,min}+1/C:N_{S,min}+1/C:N_{R,min}} \f$ <br>
          !! \f$ A_{R2L} = a_L(U_{NH_4}+U_{NO_3}) \f$ <br>
          !! \f$ A_{R2S} = a_S(U_{NH_4}+U_{NO_3}) \f$ <br>
          else

             select case (pftkind)

             case ('NdlEvgTr','NdlDcdTr','BdlEvgTr','BdlDCoTr','BdlDDrTr',&
                   'CropC3  ','CropC4  ','BdlEvgSh','BdlDCoSh')

                   !if (gleafmas(i,j) == 0.0 .or. lfstatus(i,j) == 3 .or. lfstatus(i,j) == 4) then
                   if (gleafmas(i,j) < zero .or. lfstatus(i,j) == 3 .or. lfstatus(i,j) == 4) then
                      nallocveg_l(i,j) = 0.0
                      temp_cn = (1. / c2n_smin(sort(j))) + (1. / c2n_rmin(sort(j)))
                      if (temp_cn /= 0.0) then
                         nallocveg_s(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                            * (1. / c2n_smin(sort(j))) / temp_cn
                         nallocveg_r(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                            * (1. / c2n_rmin(sort(j))) / temp_cn
                      end if
                   else
                      temp_cn = (1. / c2n_lmin(sort(j))) + (1. / c2n_smin(sort(j))) &
                        + (1. / c2n_rmin(sort(j)))
                      if (temp_cn /= 0.0) then
                      nallocveg_l(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                         * (1. / c2n_lmin(sort(j))) / temp_cn
                      nallocveg_s(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                         * (1. / c2n_smin(sort(j))) / temp_cn
                      nallocveg_r(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                         * (1. / c2n_rmin(sort(j))) / temp_cn
                      end if
                   end if

             case ('GrassC3 ','GrassC4 ','Sedge   ')

                 temp_cn = (1. / c2n_lmin(sort(j))) + (1. / c2n_rmin(sort(j)))
                 if (temp_cn /= 0.0) then
                   !if (gleafmas(i,j) == 0.0 .or. lfstatus(i,j) == 3 .or. lfstatus(i,j) == 4) then
                   if (gleafmas(i,j) <  zero .or. lfstatus(i,j) == 3 .or. lfstatus(i,j) == 4) then
                      nallocveg_l(i,j) = 0.0
                      nallocveg_r(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j))
                   else
                      nallocveg_l(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                         * (1. / c2n_lmin(sort(j))) / temp_cn
                      nallocveg_r(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                         * (1. / c2n_rmin(sort(j))) / temp_cn
                   end if
                 end if

             case default
                print * ,'Unknown CTEM PFT in nallocate ',pftkind
                call errorHandler('nallocate', - 2)
             end select
             temp_cn = 0.0

          end if

        end if !fcancmx

     !> 2) NITROGEN ALLOCATION TO TISSUES DURING LEAF OFFSET: 
     !! N uptake is distributed to stem and root during leaf offset but not to leaves
     if (lfstatus(i,j) == 3  .and. nallocveg_l(i,j) /= 0.0) then

        select case (pftkind)

        case ('NdlDcdTr','BdlDCoTr','BdlDDrTr','BdlDCoSh')

           nallocveg_l(i,j) = 0.0

           ! Adjust nallocveg_s and nallocveg_r (N uptake distributed to stem and root):
           temp_ndemand = ndemandveg_s_npp(i,j) + ndemandveg_r_npp(i,j)
           if (temp_ndemand > 0.0) then
              nallocveg_s(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                 * ndemandveg_s_npp(i,j) / temp_ndemand
              nallocveg_r(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                 * ndemandveg_r_npp(i,j) / temp_ndemand
              temp_ndemand = 0.0
           else
              temp_ndemand = nstemmass(i,j) + nrootmass(i,j)
              if (temp_ndemand /= 0.0) then
                 nallocveg_s(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                    * nstemmass(i,j) / temp_ndemand
                 nallocveg_r(i,j) = (nuptakeveg_nh4(i,j) + nuptakeveg_no3(i,j)) &
                                    * nrootmass(i,j) / temp_ndemand
              end if
              temp_ndemand = 0.0
           end if

        case ('NdlEvgTr','BdlEvgTr','CropC3  ','CropC4  ',&
              'GrassC3 ','GrassC4 ','Sedge   ','BdlEvgSh')
           ! do nothing
        case default
           print * ,'Unknown CTEM PFT in nallocate ',pftkind
           call errorHandler('nallocate', - 3)
        end select

     end if

     !> 3) REALLOCATION OF NITROGEN FROM LEAF TO STEM AND ROOT DURING LEAF OFFSET <br>
     !! Leaf N resorption (i.e., reallocation of leaf N to stem and root during
     !! fall phenology mode) for deciduous trees is set to 54% (following
     !! Yasumura et al., 2005) of the total gleafmas N falling as litter.
     !! (see equation 14 in Asaadi and Arora (2021); https://doi.org/10.5194/bg-2020-147) <br>
     !! \f$ R_{L2R} = r_L LF_L\frac{N_{R,NS}}{N_{R,NS}+N_{S,NS}} \f$ <br>
     !! \f$ R_{L2S} = r_L LF_L\frac{N_{S,NS}}{N_{R,NS}+N_{S,NS}} \f$ <br>
     if (lfstatus(i,j) == 3) then

        select case (pftkind)

        case ('NdlDcdTr','BdlDCoTr','BdlDDrTr','BdlDCoSh')

          !if (gleafmas(i,j) /= 0.0) then
          if (gleafmas(i,j) < zero) then
             gleafltr_fr = ((deltat / 963.62) * tltrleaf(i,j)) &
                            /gleafmas(i,j)
          end if

          ngleafmas_resorped = nresorp_coeff(sort(j)) * gleafltr_fr &
                               * ngleafmas(i,j)

          !! Resorped N from leaves to be allocated to stem and roots
          !! in proportion to their existing pool sizes.
          !! For now, we use the following condition to allow resorption
          !! only after summer solstice in each hemisphere (indicated by radj, latitude in radians) 
          !! and before winter solstice.
          !! This avoids N resorption on occasions in the spring season when lfstatus becomes 3.

          temp_reallocation_offset = nstemmass_ns(i,j) + nrootmass_ns(i,j)
          if (ngleafmas_resorped > 0.0 .and. ( (radj(i) > 0. .and. iday >= 172) .or. &
                            (radj(i) < 0. .and. (iday >= 356 .or. iday <= 172)))) then
             if (temp_reallocation_offset > 0.0) then
                nresorpedveg_s(i,j) = ngleafmas_resorped * nstemmass_ns(i,j) / temp_reallocation_offset
                nresorpedveg_r(i,j) = ngleafmas_resorped * nrootmass_ns(i,j) / temp_reallocation_offset
                temp_reallocation_offset = 0.0
             else if (temp_reallocation_offset == 0.0) then
                nresorpedveg_s(i,j) = ngleafmas_resorped * 0.75
                nresorpedveg_r(i,j) = ngleafmas_resorped * 0.25
             end if
          end if

        case ('NdlEvgTr','BdlEvgTr','CropC3  ','CropC4  ',&
              'GrassC3 ','GrassC4 ','Sedge   ','BdlEvgSh')
           ! do nothing
        case default
           print * ,'Unknown CTEM PFT in nallocate ',pftkind
           call errorHandler('nallocate', - 4)
        end select

     end if

     end do ! for i, loop 130
  end do ! for j, loop 120

  !> 4) REALLOCATION OF NITROGEN FROM STEM AND ROOT TO LEAVES DURING LEAF ONSET
  !! Similar to what has been done in C cycle for deciduous trees and grasses,
  !! Non-structural N is reallocated from stem and root to leaves during early
  !! spring (max. growth mode) in order to push out leaves faster. <br>
  !! (see equation 15 in Asaadi and Arora (2021); https://doi.org/10.5194/bg-2020-147) <br>
  !! \f$ R_{R2L} = \frac{R_{R2L,C}}{C:N_L} \frac{N_{R,NS}}{N_{R,NS}+N_{S,NS}} \f$ <br>
  !! \f$ R_{S2L} = \frac{R_{S2L,C}}{C:N_L} \frac{N_{S,NS}}{N_{R,NS}+N_{S,NS}} \f$ <br>
  do j = 1,icc
     pftkind = ctempfts(j)
     do i = il1,il2

        if (lfstatus(i,j) == 1 .and. re_alloc_sr2l(i,j) > 0.0 .and. &
            !ailcg(i,j) < lfthrs(i,j) .and. gleafmas(i,j) /= 0.0) then
            ailcg(i,j) < lfthrs(i,j) .and. gleafmas(i,j) > zero) then
            if (c2nveg_l(i,j) /= 0.0) then
               nre_allocveg_sr2l(i,j) = re_alloc_sr2l(i,j) / c2nveg_l(i,j)
            else
               nre_allocveg_sr2l(i,j) = 0.0
            end if

            select case (pftkind)

            case ('NdlDcdTr','BdlDCoTr','BdlDDrTr','BdlDCoSh') ! for dcd trees

              if (nstemmass(i,j) > 0.0 .and. nrootmass(i,j) > 0.0) then
                  nstemns2t = nstemmass_ns(i,j) / nstemmass(i,j)
                  nrootns2t = nrootmass_ns(i,j) / nrootmass(i,j)

                  if (nstemns2t < 1.0 .and. nrootns2t < 1.0) then
                      temp_reallocation_onset = nstemmass_ns(i,j) + nrootmass_ns(i,j)
                      if (temp_reallocation_onset /= 0.0) then
                        ns_s2sr = nstemmass_ns(i,j) / temp_reallocation_onset
                        ns_r2sr = nrootmass_ns(i,j) / temp_reallocation_onset
                        temp_reallocation_onset = 0.0
                      end if

                      if (nstemns2t > min_ns2t_s(sort(j)) &
                          .and. nrootns2t > min_ns2t_r(sort(j)) &
                          .and. nre_allocveg_sr2l(i,j) * ns_s2sr <= nstemmass_ns(i,j) &
                          .and. nre_allocveg_sr2l(i,j) * ns_r2sr <= nrootmass_ns(i,j)) then

                          nre_allocveg_s2l(i,j) = nre_allocveg_sr2l(i,j) * ns_s2sr
                          nre_allocveg_r2l(i,j) = nre_allocveg_sr2l(i,j) * ns_r2sr

                      else if (nstemns2t > min_ns2t_s(sort(j)) &
                          .and. nrootns2t <= min_ns2t_r(sort(j)) &
                          .and. nre_allocveg_sr2l(i,j) <= nstemmass_ns(i,j)) then

                          nre_allocveg_s2l(i,j) = nre_allocveg_sr2l(i,j)
                          nre_allocveg_r2l(i,j) = 0.0

                      else if (nstemns2t <= min_ns2t_s(sort(j)) &
                          .and. nrootns2t > min_ns2t_r(sort(j)) &
                          .and. nre_allocveg_sr2l(i,j) <= nrootmass_ns(i,j)) then

                          nre_allocveg_s2l(i,j) = 0.0
                          nre_allocveg_r2l(i,j) = nre_allocveg_sr2l(i,j)

                      else if (nstemns2t <= min_ns2t_s(sort(j)) &
                          .and. nrootns2t <= min_ns2t_r(sort(j))) then

                          nre_allocveg_s2l(i,j) = 0.0
                          nre_allocveg_r2l(i,j) = 0.0

                      end if

                      nre_allocveg_sr2l(i,j) = nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j)

                  end if
              end if

            case ('GrassC3 ','GrassC4 ','Sedge   ') ! for grasses

              if (nrootmass(i,j) > 0.0) then
                  nrootns2t = nrootmass_ns(i,j) / nrootmass(i,j)

                  if (nrootns2t /= 1.0) then

                     if (nrootns2t > min_ns2t_r(sort(j)) .and. &
                         nre_allocveg_sr2l(i,j) < nrootmass_ns(i,j)) then
                         nre_allocveg_s2l(i,j) = 0.0
                         nre_allocveg_r2l(i,j) = nre_allocveg_sr2l(i,j)
                     else
                         nre_allocveg_s2l(i,j) = 0.0
                         nre_allocveg_r2l(i,j) = 0.0
                     end if
                     nre_allocveg_sr2l(i,j) = nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j)

                  end if

              end if

            case ('NdlEvgTr','BdlEvgTr','CropC3  ','CropC4  ','BdlEvgSh')
              ! do nothing

            case default
              print * ,'Unknown CTEM PFT in nallocate ',pftkind
              call errorHandler('nallocate', - 5)

            end select
        end if

     end do ! for i, loop 150
  end do ! for j, loop 140

  !> 5) REALLOCATION OF NITROGEN FROM LEAF TO STEM AND ROOT WHEN LEAF C:N RATIO
  !! LESS THAN MINIMUM LEAF C:N RATIO 
  !! This situation occurrs especially for EVG trees during periods of
  !! negative NPP (i.e. when ntchlveg(i,j) is negative)
  !! To account for this N s reallocated from both non-structural and structural leaf pools
  !! to non-structural stem & root pools. 

  do j = 1,icc
     pftkind = ctempfts(j)
     do i = il1, il2

        if (ntchlveg(i,j) < 0.0 .and. c2nveg_l(i,j) < c2n_lmin(sort(j)) .and. &
            ngleafmas(i,j) > 0.0 .and. c2nveg_l(i,j) /= 0.0) then

            ncrespveg_l(i,j) = abs(ntchlveg(i,j) * deltat / 963.62) &
                               * 1000. / c2nveg_l(i,j)
            ncrespveg_l(i,j) = min(ncrespveg_l(i,j), ngleafmas(i,j))

            select case (pftkind)

            case ('GrassC3 ','GrassC4 ','Sedge   ') ! for grasses

               ncrespveg_s(i,j) = 0.0
               ncrespveg_r(i,j) = ncrespveg_l(i,j)

            case ('NdlEvgTr','NdlDcdTr','BdlEvgTr','BdlDCoTr','BdlDDrTr',&
                  'CropC3  ','CropC4  ','BdlEvgSh','BdlDCoSh')

               if (c2nveg_s(i,j) /= 0.0 .and. c2nveg_r(i,j) /= 0.0) then
                  temp_reallocation = (1. / c2nveg_s(i,j)) + (1. / c2nveg_r(i,j))
                  ncrespveg_s(i,j) = ncrespveg_l(i,j) * ((1. / c2nveg_s(i,j)) / temp_reallocation)
                  ncrespveg_r(i,j) = ncrespveg_l(i,j) * ((1. / c2nveg_r(i,j)) / temp_reallocation)
               end if

            case default
               print * ,'Unknown CTEM PFT in nallocate ',pftkind
               call errorHandler('nallocate', - 6)
            end select
            temp_reallocation = 0.0

        end if

     end do ! loop 170
  end do ! loop 160


  !> Calculate nitrogen net change with the above 5 allocation types  
  do j = 1,icc
     do i = il1,il2

        nntchveg_l(i,j) = nallocveg_l(i,j) + nre_allocveg_s2l(i,j) &
                          + nre_allocveg_r2l(i,j) - nresorpedveg_s(i,j) &
                          - nresorpedveg_r(i,j) - ncrespveg_l(i,j)
        nntchveg_s(i,j) = nallocveg_s(i,j) - nre_allocveg_s2l(i,j) &
                          + nresorpedveg_s(i,j) + ncrespveg_s(i,j)
        nntchveg_r(i,j) = nallocveg_r(i,j) - nre_allocveg_r2l(i,j) &
                          + nresorpedveg_r(i,j) + ncrespveg_r(i,j)

    end do ! loop 190
  end do ! loop 180


  !> Update vegetation pools and checking conservation

  !! 1) N GREEN LEAF MASS
  do j = 1,icc
     pftkind = ctempfts(j)
     do i = il1,il2
       select case (pftkind)
       case ('NdlEvgTr','NdlDcdTr','BdlEvgTr','BdlDCoTr','BdlDDrTr',&
              'CropC3  ','CropC4  ','GrassC3 ','GrassC4 ','Sedge   ','BdlEvgSh','BdlDCoSh')
         ngleafmas_in(i,j) = ngleafmas(i,j) !to check the balance

         if (ngleafmas(i,j) /= 0.0)  ns2t_nleaf_ratio = ngleafmas_ns(i,j) / ngleafmas(i,j)

         !! Nitrogen flux from non-structural to structural leaf nitrogen
         if (nntchveg_l(i,j) > 0.0) nleafns2sveg(i,j) = 16. * nntchveg_l(i,j) * &
                                    max(0., ns2t_nleaf_ratio - min_ns2t_l(sort(j)))

         !! A) Preventing negative ngleafmas_ns(i,j) resulting from negative
         !! nntchveg_l(i,j) during leaf offset for dcd trees
         if (lfstatus(i,j) == 3 .and. (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' &
             .or. pftkind == 'NdlDcdTr ' .or. pftkind == 'BdlDCoSh') .and. ngleafmas(i,j) > 0.0) then

            ! nresorpedveg_s and nresorpedveg_r are from both non-structural and structural leaf nitrogen
            temp_ns(i,j) = nntchveg_l(i,j) * (ngleafmas_ns(i,j) / ngleafmas(i,j))
            temp_s(i,j) = nntchveg_l(i,j) * (ngleafmas_s(i,j) / ngleafmas(i,j))

         !! B) Preventing negative ngleafmas_ns(i,j) when nntchveg_l(i,j)
         !! and nleafns2sveg(i,j) are both positive and nntchveg_l(i,j) is
         !! less than nleafns2sveg(i,j)
         else if (nntchveg_l(i,j) > 0.0 .and. nntchveg_l(i,j) < nleafns2sveg(i,j) &
                  .and. nleafns2sveg(i,j) /= 0.0) then

            nleafns2sveg(i,j) = nntchveg_l(i,j)
            temp_ns(i,j) = nntchveg_l(i,j)
            temp_s(i,j) = 0.0

         !! C) Preventing negative ngleafmas_ns(i,j) when ntchlveg(i,j) is negative
         !! (i.e., ncrespveg_l(i,j) is positive), nntchveg_l(i,j) is negative, and
	 !! zero nleafns2sveg(i,j)
         else if (ntchlveg(i,j) < 0.0 .and. nntchveg_l(i,j) < 0.0 .and. &
                  nleafns2sveg(i,j) == 0.0 .and. ngleafmas(i,j) /= 0.0) then

            temp_ns(i,j) = nntchveg_l(i,j) * (ngleafmas_ns(i,j) / ngleafmas(i,j))
            temp_s(i,j) = nntchveg_l(i,j) * (ngleafmas_s(i,j) / ngleafmas(i,j))

         !! D) Preventing negative ngleafmas_ns(i,j) when ntchlveg(i,j) is negative
	 !! (i.e., ncrespveg_l(i,j) is positive), nntchveg_l(i,j) is negative, and
	 !! ncrespveg_l(i,j) > ngleafmas_ns(i,j) during leaf onset
         else if (lfstatus(i,j) == 1 .and. ntchlveg(i,j) < 0.0 .and. &
                  nntchveg_l(i,j) < 0.0 .and. abs(ncrespveg_l(i,j)) > ngleafmas_ns(i,j)) then

            temp_ns(i,j) = nntchveg_l(i,j) * (ngleafmas_ns(i,j) / ngleafmas(i,j))
            temp_s(i,j)  = nntchveg_l(i,j) * (ngleafmas_s(i,j) / ngleafmas(i,j))

         !! E) normal situation
         else

            temp_ns(i,j) = nntchveg_l(i,j)
            temp_s(i,j) = 0.0

         end if

       case default
         print * ,'Unknown CTEM PFT in nallocate ',pftkind
         call errorHandler('nallocate', - 7)
       end select

       !! Updating ngleafmas pools
       ngleafmas_ns(i,j) = ngleafmas_ns(i,j) - nleafns2sveg(i,j) + temp_ns(i,j)
       ngleafmas_s(i,j) = ngleafmas_s(i,j) + nleafns2sveg(i,j) + temp_s(i,j)
       ngleafmas(i,j) = ngleafmas_ns(i,j) + ngleafmas_s(i,j)
       temp_ns(i,j) = 0.0
       temp_s(i,j) = 0.0

       if (ngleafmas_ns(i,j) < 0.0 .or. ngleafmas_s(i,j) < 0.0 .or. &
           ngleafmas(i,j) < 0.0) then
           write(*,*)'ngleafmas lt zero in nallocate.f90 at i=',i,' for pft=',j
           !write(*,*)'ngleafmas_ns = ',ngleafmas_ns(i,j)
           !write(*,*)'ngleafmas_s  = ',ngleafmas_s(i,j)
           !write(*,*)'ngleafmas    = ',ngleafmas(i,j)
           call errorHandler('nallocate', - 8)
       end if

       !! Checking conservation for ngleafmas(i,j)
       if ((ngleafmas_in(i,j) - ngleafmas(i,j) + nallocveg_l(i,j) &
            + nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j) &
            - nresorpedveg_s(i,j) - nresorpedveg_r(i,j) &
            - ncrespveg_l(i,j)) > ntolerance .and. spinfast == 1) then
            write(*,*)'imbalance in ngleafmas pool in nallocate subroutine at (i)=',i,'pft=',j
            call errorHandler('nallocate', - 9)
       end if

     end do ! loop 210
  end do ! loop 200

  !> 2) N STEM MASS

  do j = 1,icc
     do i = il1,il2

       nstemmass_in(i,j) = nstemmass(i,j) 

       !! Nitrogen flux from non-structural to structural stem nitrogen
       if (nstemmass(i,j) > 0.0) ns2t_nstem_ratio = nstemmass_ns(i,j) / nstemmass(i,j)
       if (nntchveg_s(i,j) > 0.0) nstemns2sveg(i,j) = 16. * nntchveg_s(i,j) * &
                                  max(0., ns2t_nstem_ratio - min_ns2t_s(sort(j)))

       !! A) Preventing negative nstemmass_ns(i,j) resulting from negative nntchveg_s(i,j)
       !! and zero nstemns2sveg(i,j)
       if (nntchveg_s(i,j) < 0.0 .and. nstemns2sveg(i,j) == 0.0 .and. &
           nstemmass(i,j) > 0.0 .and. (nstemmass_ns(i,j) + nntchveg_s(i,j)) < 0.0)  then

          if ( (nstemmass_ns(i,j) + nntchveg_s(i,j) * nstemmass_ns(i,j) / nstemmass(i,j)) >= 0.0 .and. &
               (nstemmass_s(i,j) + nntchveg_s(i,j) * nstemmass_s(i,j) / nstemmass(i,j)) >= 0.0 ) then

              temp_ns(i,j) = nntchveg_s(i,j) * (nstemmass_ns(i,j) / nstemmass(i,j))
              temp_s(i,j) = nntchveg_s(i,j) * (nstemmass_s(i,j) / nstemmass(i,j))

          else
              nre_allocveg_s2l(i,j) = nstemmass(i,j)
              nre_allocveg_sr2l(i,j) = nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j)
              nntchveg_s(i,j) = nallocveg_s(i,j) - nre_allocveg_s2l(i,j) + nresorpedveg_s(i,j) + ncrespveg_s(i,j)
              temp_ns(i,j) = nntchveg_s(i,j) * (nstemmass_ns(i,j) / nstemmass(i,j))
              temp_s(i,j) = nntchveg_s(i,j) * (nstemmass_s(i,j) / nstemmass(i,j))
          endif

       !! B) Preventing negative nstemmass_ns(i,j) when nntchveg_s(i,j) & nstemns2sveg(i,j)
       !! are both positive  and nntchveg_s(i,j) < nstemns2sveg(i,j)
       else if (nntchveg_s(i,j) > 0.0 .and. nntchveg_s(i,j) < nstemns2sveg(i,j)) then

          nstemns2sveg(i,j) = nntchveg_s(i,j)
          temp_ns(i,j) = nntchveg_s(i,j)
          temp_s(i,j) = 0.0

       !! C) normal situation
       else

          temp_ns(i,j) = nntchveg_s(i,j)
          temp_s(i,j) = 0.0

       end if

       nstemmass_ns(i,j) = nstemmass_ns(i,j) - nstemns2sveg(i,j) + temp_ns(i,j)
       nstemmass_s(i,j) = nstemmass_s(i,j)  + nstemns2sveg(i,j) + temp_s(i,j)
       nstemmass(i,j) = nstemmass_ns(i,j) + nstemmass_s(i,j)
       temp_ns(i,j) = 0.0
       temp_s(i,j) = 0.0


       if (nstemmass_ns(i,j) < 0.0 .and. abs(nstemmass_ns(i,j)) < 1.E-10) then
          nstemmass_ns(i,j) = 0.0
          nstemmass(i,j) = nstemmass_s(i,j)
       end if
       if (nstemmass_s(i,j) < 0.0 .and. abs(nstemmass_s(i,j)) < 1.E-10) then
          nstemmass_s(i,j) = 0.0
          nstemmass(i,j) = nstemmass_ns(i,j)
       end if

       !
       if (nstemmass_ns(i,j) < 0.0 .or. nstemmass_s(i,j) < 0.0 .or. nstemmass(i,j) < 0.0) then
           write(*,*)'nstemmass_ns lt zero in nallocate.f90 at i=',i,' for pft=',j
           ! write(*,*)'nstemmass_ns = ',nstemmass_ns(i,j)
           ! write(*,*)'nstemmass_s  = ',nstemmass_s(i,j)
           ! write(*,*)'nstemmass    = ',nstemmass(i,j)
           call errorHandler('nallocate', - 10)
       end if

       !! Checking conservation for nstemmass(i,j)
       if ((nstemmass_in(i,j) - nstemmass(i,j) + nallocveg_s(i,j) &
            - nre_allocveg_s2l(i,j) + nresorpedveg_s(i,j) &
            + ncrespveg_s(i,j)) > ntolerance .and. spinfast == 1) then
            write(*,*)'imbalance in nstemmass pool in nallocate subroutine at (i)=',i,'pft=',j
            call errorHandler('nallocate', - 11)
       end if

     end do ! loop 230
  end do ! loop 220

  !> 3) N ROOT MASS

  do j = 1,icc
     pftkind = ctempfts(j)
     do i = il1,il2

       nrootmass_in(i,j) = nrootmass(i,j)

       !! Nitrogen flux from non-structural to structural root nitrogen
       if (nrootmass(i,j) > 0.0) ns2t_nroot_ratio = nrootmass_ns(i,j) / nrootmass(i,j)
       if (nntchveg_r(i,j) > 0.0) nrootns2sveg(i,j) = 16. * nntchveg_r(i,j) * &
                                  max(0., ns2t_nroot_ratio - min_ns2t_r(sort(j)))

       !! A) Preventing negative nrootmass_ns(i,j) resulting from negative
       !! nntchveg_r(i,j) & zero nrootns2sveg(i,j)
       if (nntchveg_r(i,j) < 0.0 .and. nrootns2sveg(i,j) == 0.0 .and. &
           nrootmass(i,j) > 0.0 .and. (nrootmass_ns(i,j) + nntchveg_r(i,j)) < 0.0)  then

          if ((nrootmass_ns(i,j) + nntchveg_r(i,j) * nrootmass_ns(i,j) / nrootmass(i,j)) >= 0.0 .and. &
              (nrootmass_s(i,j) + nntchveg_r(i,j) * nrootmass_s(i,j) / nrootmass(i,j)) >= 0.0 ) then
              temp_ns(i,j) = nntchveg_r(i,j) * (nrootmass_ns(i,j) / nrootmass(i,j))
              temp_s(i,j) = nntchveg_r(i,j) * (nrootmass_s(i,j) / nrootmass(i,j))
          else
              nre_allocveg_r2l(i,j) = nrootmass(i,j)
              nre_allocveg_sr2l(i,j) = nre_allocveg_s2l(i,j) + nre_allocveg_r2l(i,j)
              nntchveg_r(i,j) = nallocveg_r(i,j) - nre_allocveg_r2l(i,j) + nresorpedveg_r(i,j) + ncrespveg_r(i,j)
              temp_ns(i,j) = nntchveg_r(i,j) * (nrootmass_ns(i,j) / nrootmass(i,j))
              temp_s(i,j) = nntchveg_r(i,j) * (nrootmass_s(i,j) / nrootmass(i,j))
          end if

       !! B) Preventing negative nrootmass_ns(i,j) when nntchveg_r(i,j) & nrootns2sveg(i,j)
       !! are both positive and nntchveg_r(i,j) < nrootns2sveg(i,j)
       else if (nntchveg_r(i,j) > 0.0 .and. nntchveg_r(i,j) < nrootns2sveg(i,j)) then

          nrootns2sveg(i,j) = nntchveg_r(i,j)
          temp_ns(i,j) = nntchveg_r(i,j)
          temp_s(i,j) = 0.0

       !! C) normal situation
       else

        temp_ns(i,j) = nntchveg_r(i,j)
        temp_s(i,j) = 0.0

       end if

       nrootmass_ns(i,j) = nrootmass_ns(i,j) - nrootns2sveg(i,j) + temp_ns(i,j)
       nrootmass_s(i,j) = nrootmass_s(i,j) + nrootns2sveg(i,j) + temp_s(i,j)
       nrootmass(i,j) = nrootmass_ns(i,j) + nrootmass_s(i,j)
       temp_ns(i,j) = 0.0
       temp_s(i,j) = 0.0

      if (nrootmass_ns(i,j) < 0.0 .and. abs(nrootmass_ns(i,j)) < 1.E-10) then
         nrootmass_ns(i,j) = 0.0
         nrootmass(i,j) = nrootmass_s(i,j)
      end if
      if (nrootmass_s(i,j) < 0.0 .and. abs(nrootmass_s(i,j)) < 1.E-10) then
         nrootmass_s(i,j) = 0.0
         nrootmass(i,j) = nrootmass_ns(i,j)
      end if

      if (nrootmass_ns(i,j) < 0.0 .or. nrootmass_s(i,j) < 0.0 .or. &
          nrootmass(i,j) < 0.0) then
         write(*,*)'nrootmass lt zero in nallocate.f90 at i=',i,' for pft=',j
         ! write(*,*)'nrootmass_ns(i,j)= ',nrootmass_ns(i,j)
         ! write(*,*)'nrootmass_s(i,j) = ',nrootmass_s(i,j)
         ! write(*,*)'nrootmass(i,j)   = ',nrootmass(i,j)
         call errorHandler('nallocate', - 12)
     end if

     !! Checking conservation for nrootmass(i,j)
     if ((nrootmass_in(i,j) - nrootmass(i,j) + nallocveg_r(i,j) &
         - nre_allocveg_r2l(i,j) + nresorpedveg_r(i,j) &
         + ncrespveg_r(i,j)) > ntolerance .and. spinfast == 1) then
          write(*,*)'imbalance in nrootmass pool in nallocate.f90 subroutine at (i)=',i,'pft=',j
          call errorHandler('nallocate', - 13)
     end if

     end do ! loop 250
  end do ! loop 240


  return
end subroutine nallocate
