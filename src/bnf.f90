!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Biological Nitrogen Fixation Subroutine
!!
!!This subroutine calculates natural and anthropogenic biological nitrogen fixation (BNF) 
!!defined as a function of soil temperature and moisture: \f$BNF=coeff*f(Tsoil)*soilw\f$ 
!!(in g.N/m2.s; m2 of gridcell area) where \f$soilw=(thliqg-THLW)/(THFC-THLW)\f$ and 
!!\f$f(Tsoil)=Q10**(0.1*(T-25))\f$. Q10=2 and T indicates soil temperature in degree celsius, 
!!relative to 25 C so that every 10 C above 25 doubles fTsoil and every 10 C below that makes fTsoil half.
!!Field capacity and wilting point soil moisture contents are calculated in the allocate.f subroutine.
!!Wilting point corresponds to matric potential of 150 m. Field capacity corresponds to hydarulic 
!!conductivity of 0.10 mm/day -> 1.157x1e-09 m/s



subroutine bnfix(il1, il2, thliqg, zbotw, tbar, isand, iday, iyear, THFC, THLW, fcancmx, &
                 !--- inputs above this line
                 bnf,bnf_anthrop,bnf_natural,bnfveg)
                 !--- outputs above this line 
!
!-------------------------------------------------
! 08 May 2018: A. Asaadi   


use ctem_params, only : ilg,ignd,icc,pftlist,iccp1

implicit none

!ignd: Number of soil layers
!icc : Number of ctem PFTs, currently 9
!ilg : Number of grid cells in each latitude circle

!----- inputs

integer,intent(in) :: il1                         !<il1=1
integer,intent(in) :: il2                         !<il2=ilg (no. of grid cells in latitude circle)
integer,intent(in) :: iday                        !<day of year
integer,intent(in) :: iyear                       !<year of run
integer,intent(in),dimension(ilg,ignd) :: isand   !<flag for bedrock or ice in a soil layer 
real,intent(in),dimension(ilg,icc)     :: fcancmx !<max. fractional coverage of ctem's 9 pfts, but this can be  
                                                  !<modified by land-use change, and competition between pft
real,intent(in),dimension(ilg,ignd)    :: tbar    !<soil temperature, k
real,intent(in),dimension(ilg,ignd)    :: thliqg  !<input: liquid soil moisture content in 3 soil layers
real,intent(in),dimension(ilg,ignd)    :: zbotw   !<input: bottom of soil layers
real,dimension(ilg,ignd)               :: THFC    !<input: field capacity soil moisture content
real,dimension(ilg,ignd)               :: THLW    !<input: wilting point soil moisture content 

!---
integer i,j,k
integer,dimension(ignd)  :: nslavg           !<number of soil layers used to calculate avg. soil wetness and temperature
real,dimension(ilg)      :: fTsoilavg        !<fTsoil averaged over soil layers above bnfdpth
real,dimension(ilg)      :: soilwavg         !<soilw averaged over soil layers above bnfdpth 
real,dimension(ilg)      :: barefrac         !<bare fraction of grid cell
real,dimension(ilg,ignd) :: fTsoil           !<function of soil temperature: f(Tsoil)=Q10**(0.1*(T-25)) 
                                             !<where Q10=2 and T is soil temperature in C
real,dimension(ilg,ignd) :: soilw            !<soil wetness: soilw=(thliq-THLW)/(THFC-THLW)
character(8) :: pftkind

!----- outputs
real,intent(out),dimension(ilg,iccp1) :: bnfveg       !<total bnf (natural+anthropogenic) for individual pfts (g N/m2 day; per m2 of PFT and bare area) 
real,intent(out),dimension(ilg)       :: bnf_anthrop  !<grid avg. anthropogenic bnf (g.N/m2.day), per m2 grid cell area 
real,intent(out),dimension(ilg)       :: bnf_natural  !<grid avg. natural bnf (g.N/m2.day), per m2 grid cell area 
real,intent(out),dimension(ilg)       :: bnf          !<grid avg. total bnf (natural+anthropogenic; g.N/m2.day), per m2 grid cell area 


!----- parameters
real, parameter :: bnfdpth = 0.2       !<max possible depth (m) for biological nitrogen fixation
real, parameter :: alpha_a = 2.934E-2  !3.159E-2  !<coeff. used in anthropogenic bnf; alpha_a is relative to 25 C
real, parameter :: alpha_n = 4.685E-3  !5.044E-3  !<coeff. used in natural bnf; alpha_n is relative to 25 C

!----- 

do 10 i = il1, il2
 do 11 j= 1, iccp1
    bnfveg(i,j) = 0.0
11 continue
    bnf_anthrop(i) = 0.0
    bnf_natural(i) = 0.0
    bnf(i)         = 0.0
    soilwavg(i)    = 0.0
    fTsoilavg(i)   = 0.0
    !fcancmx_crop(i)    = 0.0
    !fcancmx_noncrop(i) = 0.0
    nslavg(i)      = 0
    barefrac(i)    = 1.0
 do 12 k = 1, ignd
    soilw(i,k)  = 0.0
    fTsoil(i,k) = 0.0
12 continue
10 continue

!bare fraction of grid cell
do 20 i=il1, il2
 do 21 j = 1, icc
     barefrac(i) = barefrac(i)-fcancmx(i,j)
21 continue
20 continue


!No. of soil layers to be averaged over for soilw and tbar
do 30 k = 1, ignd-1
 do 31 i = il1, il2
    if (bnfdpth.gt.zbotw(i,k) .and. bnfdpth.lt.zbotw(i,k+1)) then
        nslavg(i)= k
    endif
31 continue
30 continue

!soil wetness and temperature averaged over layers above bnfdpth
do 40 i = il1, il2
 do 41 k = 1,nslavg(i) !Note that unlike here, for CLASS-CTEM parallel programming, traditionally we use i loops inside the j ones
     if (isand(i,k).ne.-4 .and. isand(i,k).ne.-3) then !exclude glacier & bedrock
        soilw(i,k)  = (thliqg(i,k)-THLW(i,k))/(THFC(i,k)-THLW(i,k)) 
        soilw(i,k)  = max(0.,min(1., soilw(i,k)))
        fTsoil(i,k) = 2.**(0.1*(tbar(i,k)-273.16-25.)) 
        soilwavg(i) = soilwavg(i) + soilw(i,k)
        fTsoilavg(i)= fTsoilavg(i)+ fTsoil(i,k)
     endif
41 continue
40 continue

do 42 i = il1, il2
   soilwavg(i) = soilwavg(i)/nslavg(i)
   fTsoilavg(i)= fTsoilavg(i)/nslavg(i)
42 continue
!--- BNF = coeff.*f(Tsoil)*f(soilw) 
do 60 j=1, iccp1
 do 61 i =il1, il2
    if (j.le.icc) then
      pftkind = pftlist(j)
    else
      pftkind = 'bare    '
    endif 
    if (pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ')then
       bnfveg(i,j)= alpha_a*fTsoilavg(i)*soilwavg(i) 
    else
       bnfveg(i,j)= alpha_n*fTsoilavg(i)*soilwavg(i)
    endif
61 continue
60 continue

!--- grid averaged BNF
do 71 j = 1,icc
do 70 i = il1, il2
    pftkind = pftlist(j)
    if (pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') then
       bnf_anthrop(i)= bnf_anthrop(i) + fcancmx(i,j)*bnfveg(i,j)
    else
       bnf_natural(i)= bnf_natural(i) + fcancmx(i,j)*bnfveg(i,j)
    endif
70 continue
71 continue

do 80 i = il1, il2
    bnf_natural(i)= bnf_natural(i) + barefrac(i)*bnfveg(i,iccp1)
    bnf(i) = bnf_anthrop(i)+ bnf_natural(i)
80 continue

!write(*,120) iday,iyear,bnfveg_anthrop(1,1),bnfveg_natural(1,1),bnfveg(1,1)
!120 format(1x,2(i4,1x),3(f14.12,1x)) 

!write(*,*)'++++++++++++++++++ iday = ',iday
!write(*,*)'bnf(1)         = ',bnf(1)
!write(*,*)'bnf_anthrop(1) = ',bnf_anthrop(1)
!write(*,*)'bnf_natural(1) = ',bnf_natural(1)
!write(*,*)'soilwavg(1)    = ',soilwavg(1)
!write(*,*)'fTsoilavg(1)   = ',fTsoilavg(1)
!write(*,*)'barefrac(1)    = ',barefrac(1)
!write(*,*)'bnfveg(1,10)   = ',bnfveg(1,10)
!write(*,*)'bnfveg(1,4)    = ',bnfveg(1,4)





end
