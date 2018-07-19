!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Nitrogen Cycle Subroutine
!!
!!This subroutine includes and calls all the processes and parts of the code related to the Nitrogen cycle.



subroutine n_processes(il1, il2, thliqg, zbotw, tbar, isand, iday, iyear, & 
                       lfstatus, THFC, THLW, fcancmx, nfertil, ndeposit,  &
!-------------------- inputs above this line
                       bnf, bnf_anthrop, bnf_natural, bnfveg, nh4_mass)
!-------------------- outputs above this line 
!
!----------------------------------------------------------------------
! 19 Jan 2018: A. Asaadi   



use ctem_params, only : ilg, ignd, icc, iccp1, pftlist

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
integer,dimension(ilg,ignd),intent(in) :: isand       !<flag for bedrock or ice in a soil layer 
integer,dimension(ilg,icc),intent(in)  :: lfstatus    !<integer indicating leaf status or mode 
                                                      !<1 - max. growth or onset, when all npp is allocated to leaves
                                                      !<2 - normal growth, when npp is allocated to leaves, stem, and root
                                                      !<3 - fall for dcd trees/harvest for crops, when allocation to leaves is zero.
                                                      !<4 - no leaves
real,dimension(ilg,ignd),intent(in)    :: tbar        !<soil temperature, k
real,dimension(ilg,ignd),intent(in)    :: thliqg      !<input: liquid soil moisture content in 3 soil layers
real,dimension(ilg,ignd),intent(in)    :: zbotw       !<input: bottom of soil layers
real,dimension(ilg,icc),intent(in)     :: fcancmx     !<max. fractional coverage of ctem's 9 pfts, but this can be
                                                      !<modified by land-use change, and competition between pfts.
real,dimension(ilg,ignd)               :: THFC        !<input: field capacity soil moisture content 
real,dimension(ilg,ignd)               :: THLW        !<input: wilting point soil moisture content 
real,dimension(ilg),intent(in)         :: nfertil     !<nitrogen fertilizer \f$(g N m^{-2} cropland yr^{-1}\f$
real,dimension(ilg),intent(in)         :: ndeposit    !<nitrogen deposition \f$(g N m^{-2} yr^{-1}\f$

!----- outputs
real,dimension(ilg),intent(out)        :: bnf_anthrop !<grid avg. anthropogenic biological nitrogen fixation (\f$g N/m2 day\f$)
real,dimension(ilg),intent(out)        :: bnf_natural !<grid avg. natural biological nitrogen fixation (\f$g N/m2 day\f$)
real,dimension(ilg),intent(out)        :: bnf         !<grid avg. biological nitrogen fixation (natural+anthropogenic; \f$g N/m2 day\f$) 
real,dimension(ilg,icc),intent(out)    :: bnfveg      !<biological nitrogen fixation (natural+anthropogenic) for individual pfts (\f$g N/m2 day\f$)
real,dimension(ilg,iccp1), intent(out) :: nh4_mass   !<ammonium mass for each of the 9 ctem pfts + bare (\f$g N/m^2\f$) 

!***************************************************************************************************************



call bnfix(il1,  il2,  thliqg,  zbotw, tbar, isand, iday, iyear, &
           THFC, THLW, fcancmx, bnf,   bnf_anthrop, bnf_natural, &
           bnfveg)


! updating nh4_mass for fertilizer and deposition

do 10 j = 1, icc
   do 11 i = il1, il2
!     if (j.le.icc) then
       pftkind = pftlist(j)
!     else
!       pftkind = 'bare    '
!     endif

    if ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') ) then !.and. (lfstatus(i,j).eq.1 .or. lfstatus(i,j).eq.2) ) then
      nh4_mass(i,j) = nh4_mass(i,j) + nfertil(i)/365. !this has to be modified probably as a function latitude
    endif
    nh4_mass(i,j) = nh4_mass(i,j) + ndeposit(i)/365.

    ! just to test the outflux from nh4_mass
    nh4_mass(i,j)=nh4_mass(i,j) - nh4_mass(i,j)*(1/1000.)


11 continue
10 continue

! do the bare ground too
!pftkind = 'bare    '

do 12 i = il1, il2
    nh4_mass(i,iccp1) = nh4_mass(i,iccp1) + ndeposit(i)/365.
    nh4_mass(i,iccp1) = nh4_mass(i,iccp1) - nh4_mass(i,iccp1)*(1/100.)
12 continue

















!if (iday.eq.365) then
! write(*,*)'in n_processes.f90---------------------'
! write(*,*) iyear, ndeposit(:)
!endif


end
