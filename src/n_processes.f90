!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Biological Nitrogen Fixation Subroutine
!!
!!This subroutine includes all processes associated with Nitrogen cycle.
!!Nitrogen cycle subroutines will be called here.


subroutine n_processes(il1, il2, thliqg, zbotw, tbar, isand, iday,    & 
                       iyear, THFC, THLW, fcancmx, nfertil, ndeposit, &
                       !--- inputs above this line
                       bnf,bnf_anthrop,bnf_natural,bnfveg)
                       !--- outputs above this line 
!
!------------------------------------------------------------------
! 19 Jan 2018: A. Asaadi   



use ctem_params, only : ilg,ignd,icc

implicit none

!
!ignd - no. of soil layers (currently 3)
!icc  - no. of ctem plant function types, currently 9
!ilg  - no. of grid cells in latitude circle
!
!----- inputs
integer,intent(in) :: il1                          !<il1=1
integer,intent(in) :: il2                          !<il2=ilg (no. of grid cells in latitude circle)
integer,intent(in) :: iday                         !<day of year
integer,intent(in) :: iyear                        !<year of run
integer,dimension(ilg,ignd),intent(in) :: isand    !<flag for bedrock or ice in a soil layer 

real,dimension(ilg,ignd),intent(in)    :: tbar     !<soil temperature, k
real,dimension(ilg,ignd),intent(in)    :: thliqg   !<input: liquid soil moisture content in 3 soil layers
real,dimension(ilg,ignd),intent(in)    :: zbotw    !<input: bottom of soil layers
real,dimension(ilg,icc),intent(in)     :: fcancmx  !<max. fractional coverage of ctem's 9 pfts, but this can be
                                                   !<modified by land-use change, and competition between pfts.
real,dimension(ilg,ignd)               :: THFC     !<input: field capacity soil moisture content 
real,dimension(ilg,ignd)               :: THLW     !<input: wilting point soil moisture content 
real,dimension(ilg),intent(in)         :: nfertil  !<nitrogen fertilizer \f$(g N m^{-2} cropland yr^{-1}\f$
real,dimension(ilg),intent(in)         :: ndeposit !<nitrogen deposition \f$(g N m^{-2} yr^{-1}\f$

!----- outputs
real,dimension(ilg),intent(out)        :: bnf_anthrop !<grid avg. anthropogenic bnf (g N/m2 day)
real,dimension(ilg),intent(out)        :: bnf_natural !<grid avg. natural bnf (g N/m2 day)
real,dimension(ilg),intent(out)        :: bnf         !<grid avg. bnf (natural+anthropogenic; g N/m2 day) 
real,dimension(ilg,icc),intent(out)    :: bnfveg      !<bnf (natural+anthropogenic) for individual pfts (g N/m2 day)

!***************************************************************************************************************



call bnfix(il1,  il2,  thliqg,  zbotw, tbar, isand, iday, iyear, &
           THFC, THLW, fcancmx, bnf,   bnf_anthrop, bnf_natural, &
           bnfveg)




!if (iday.eq.365) then
! write(*,*)'in n_processes.f90---------------------'
! write(*,*) iyear, ndeposit(:)
!endif




end
