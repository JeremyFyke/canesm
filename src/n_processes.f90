!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Nitrogen Cycle Subroutine
!!
!!This subroutine includes and calls all the processes and parts of the code related to the Nitrogen cycle.



subroutine n_processes(il1, il2, thliqg, zbotw, tbar, isand, iday, iyear, radj, daylngth, & 
                       lfstatus, THFC, THLW, fcancmx, nfertil, ndeposit,  &
!-------------------- inputs above this line
                       start_fert_day, end_fert_day,  &
!-------------------- variables updated above this line 
                       bnf, bnf_anthrop, bnf_natural, bnfveg, nh4_mass)
!-------------------- outputs above this line 
!
!----------------------------------------------------------------------
! 20 July 2018: A. Asaadi   



use ctem_params, only : ilg, ignd, icc, iccp1, pftlist, pi

!use ctem_statevars, only : c_switch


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
real,dimension(ilg),intent(in)         :: radj        !<latitude in radians 
real,dimension(ilg),intent(in)         :: daylngth    !<day length as a function of latitude 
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

!----- variables updated
integer,dimension(ilg),intent(inout)      :: start_fert_day !<start day of applying fertilizer
integer,dimension(ilg),intent(inout)      :: end_fert_day   !<end day of applying fertilizer 

!***************************************************************************************************************

!biological nitrogen fixation

call bnfix(il1,  il2,  thliqg,  zbotw, tbar, isand, iday, iyear, &
           THFC, THLW, fcancmx, bnf,   bnf_anthrop, bnf_natural, &
           bnfveg)

!start and end date for applying fertilizer

do 09 i = il1, il2
  if (start_fert_day(i).eq.0) then
     start_fert_day(i)= 365 !because of the "min" below
  endif
  if (daylngth(i).gt.14) then
    start_fert_day(i) = int(min(real(iday),real(start_fert_day(i)))) !first DOY with daylength > 13h
    end_fert_day(i)   = int(max(real(iday),real(end_fert_day(i))))   !last  DOY with daylenth > 13h
    write(*,*)'start_fert_day = ',start_fert_day(i)
    write(*,*)'end_fert_day = ',end_fert_day(i)
  endif
09 continue

!---Updating nh4_mass for fertilizer and deposition

do 10 j = 1, icc
   do 11 i = il1, il2
       pftkind = pftlist(j)

    !Non-tropical: fertilizer is applied during abs(end_fert_day(i)-start_fert_day(i))
     if ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. start_fert_day(i).ne.365 .and. &
                    iday.ge.start_fert_day(i) .and. iday.lt.end_fert_day(i) .and.                &
                    (end_fert_day(i)-start_fert_day(i)).ne.0 .and. abs(radj(i)).gt.pi/6.) then

       nh4_mass(i,j) = nh4_mass(i,j) + 0.5*nfertil(i)/abs(end_fert_day(i)-start_fert_day(i))
       write(*,*)'growing season = ',(end_fert_day(i)-start_fert_day(i))

    !for tropics: fertilizer is applied all year round
     elseif ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. abs(radj(i)).le. pi/6.) then
       nh4_mass(i,j) = nh4_mass(i,j) + nfertil(i)/365.
     endif


!!!    nh4_mass(i,j) = nh4_mass(i,j) + ndeposit(i)/365.

    ! just to test the outflux from nh4_mass
!!!    nh4_mass(i,j)=nh4_mass(i,j) - nh4_mass(i,j)*(1/1000.)


11 continue
10 continue

!--- Do the bare ground, too.
!pftkind = 'bare    '
do 12 i = il1, il2
!!!    nh4_mass(i,iccp1) = nh4_mass(i,iccp1) + ndeposit(i)/365.
!!!    nh4_mass(i,iccp1) = nh4_mass(i,iccp1) - nh4_mass(i,iccp1)*(1/1000.)
write(*,*)'nh4_mass , nfertil= ',nh4_mass(i,6)+nh4_mass(i,7),nfertil(i)
12 continue


! if abs(lat) > 30
!    if ddaylength >= 13 hrs and doy < June 21
!       then start_fert_day=iday
!    end if
!    if ddaylength <= 13 hrs and doy > June 21
!       then end_fert_day=iday
!    end if
!endif







!if (iday.eq.365) then
! write(*,*)'in n_processes.f90---------------------'
! write(*,*) iyear, ndeposit(:)
!endif


end
