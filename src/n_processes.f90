!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Biological Nitrogen Fixation Subroutine
!!
!!All Nitrogen Cycle subroutines will be called here.


subroutine n_processes(il1, il2, thliqg, zbotw, tbar, isand, iday, iyear, THFC, THLW, fcancmx, &
!--------------------- inputs are above this line
                       bnf,bnf_anthrop,bnf_natural,bnfveg,bnfveg_anthrop,bnfveg_natural)
!--------------------- outputs are above this line 
!
!
!*******************************************************************************************
!     19 Jan 2018   -This subroutine includes all processes related to the Nitrogen cycle.
!     A. Asaadi   



use ctem_params, only : ilg,ignd,icc

implicit none

!
!ignd - no. of soil layers (currently 3)
!icc  - no. of ctem plant function types, currently 9
!ilg  - no. of grid cells in latitude circle
!
!----- inputs
integer, intent(in) :: il1                         !<il1=1
integer, intent(in) :: il2                         !<il2=ilg (no. of grid cells in latitude circle)
integer, intent(in) :: iday                        !<day of year
integer, intent(in) :: iyear                       !<year of run
integer, intent(in), dimension(ilg,ignd) :: isand  !<flag for bedrock or ice in a soil layer 

real, dimension(ilg,ignd), intent(in) :: tbar      !<soil temperature, k
real, dimension(ilg,ignd)             :: THFC      !<input: field capacity soil moisture content
real, dimension(ilg,ignd)             :: THLW      !<input: wilting point soil moisture content
real, dimension(ilg,ignd), intent(in) :: thliqg    !<input: liquid soil moisture content in 3 soil layers
real, dimension(ilg,ignd), intent(in) :: zbotw     !<input: bottom of soil layers
real, dimension(ilg,icc), intent(in)  :: fcancmx   !<max. fractional coverage of ctem's 9 pfts, but this can be
                                                   !<modified by land-use change, and competition between pfts.
!----- outputs
real, dimension(ilg),intent(out)     :: bnf_anthrop     !<grid avg. anthropogenic bnf (g.N/m2.s)
real, dimension(ilg),intent(out)     :: bnf_natural     !<grid avg. natural bnf (g.N/m2.s)
real, dimension(ilg),intent(out)     :: bnf             !<grid avg. total bnf (natural+anthropogenic; g.N/m2.s)
real, dimension(ilg,icc),intent(out) :: bnfveg_anthrop  !<anthropogenic (non-natural) bnf for individual pfts (g.N/m2.s; m2 of gridcell area)
real, dimension(ilg,icc),intent(out) :: bnfveg_natural  !<natural bnf for individual pfts (g.N/m2.s; m2 of gridcell area) 
real, dimension(ilg,icc),intent(out) :: bnfveg          !<total bnf (natural+anthropogenic) for individual pfts (g.N/m2.s; m2 of gridcell are

!***************************************************************************************************************



call bnfix(il1,il2,thliqg,zbotw,tbar,isand,iday,iyear,THFC,THLW,fcancmx,bnf,bnf_anthrop,bnf_natural,bnfveg,bnfveg_anthrop,bnfveg_natural)



end
