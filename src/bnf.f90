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
!--------------- inputs above this line
                 bnf,bnf_anthrop,bnf_natural,bnfveg,bnfveg_anthrop,bnfveg_natural)
!--------------- outputs above this line 
!
!
!
!********************************************************************************************
! 10 Jan. 2018 --- A. Asaadi   


use ctem_params, only : ilg,ignd,icc 

implicit none

!ignd: Number of soil layers
!icc : Number of ctem PFTs, currently 9
!ilg : Number of grid cells in each latitude circle

!----- inputs

integer, intent(in) :: il1                         !<il1=1
integer, intent(in) :: il2                         !<il2=ilg (no. of grid cells in latitude circle)
integer, intent(in) :: iday                        !<day of year
integer, intent(in) :: iyear                       !<year of run
integer, intent(in), dimension(ilg,ignd) :: isand  !<flag for bedrock or ice in a soil layer 

real, dimension(ilg,icc),intent(in)   :: fcancmx   !<max. fractional coverage of ctem's 9 pfts, but this can be 
                                                   !<modified by land-use change, and competition between pft
real, dimension(ilg,ignd), intent(in) :: tbar      !<soil temperature, k
real, dimension(ilg,ignd)             :: THFC      !<input: field capacity soil moisture content
real, dimension(ilg,ignd)             :: THLW      !<input: wilting point soil moisture content
real, dimension(ilg,ignd), intent(in) :: thliqg    !<input: liquid soil moisture content in 3 soil layers
real, dimension(ilg,ignd), intent(in) :: zbotw     !<input: bottom of soil layers

!-----
integer i,j,k
integer, dimension(ignd)  :: nslavg          !< number of soil layers used to calculate avg. soil wetness and temperature
real, dimension(ilg,ignd) :: fTsoil          !<function of soil temperature: f(Tsoil)=Q10**(0.1*(T-25)) where Q10=2, T is soil temperature in C
real, dimension(ilg)      :: fTsoilavg       !<fTsoil averaged over soil layers above bnfdpth
real, dimension(ilg,ignd) :: soilw           !<soil wetness: soilw=(thliq-THLW)/(THFC-THLW)
real, dimension(ilg)      :: soilwavg        !<soilw averaged over soil layers above bnfdpth
real, dimension(ilg)      :: fcancmx_crop    !<fractional coverage of crops in each grid cell
real, dimension(ilg)      :: fcancmx_noncrop !<fractional coverage of non-crop pfts in each grid cell

!----- outputs
real, dimension(ilg,icc),intent(out) :: bnfveg_anthrop  !<anthropogenic (non-natural) bnf for individual pfts (g.N/m2.s; m2 of gridcell area)
real, dimension(ilg,icc),intent(out) :: bnfveg_natural  !<natural bnf for individual pfts (g.N/m2.s; m2 of gridcell area)
real, dimension(ilg,icc),intent(out) :: bnfveg          !<total bnf (natural+anthropogenic) for individual pfts (g.N/m2.s; m2 of gridcell area) 
real, dimension(ilg),intent(out)     :: bnf_anthrop     !<grid avg. anthropogenic bnf (g.N/m2.s)  
real, dimension(ilg),intent(out)     :: bnf_natural     !<grid avg. natural bnf (g.N/m2.s)
real, dimension(ilg),intent(out)     :: bnf             !<grid avg. total bnf (natural+anthropogenic; g.N/m2.s)


!----- parameters
real, parameter :: bnfdpth = 0.2        !<max possible depth (m) for biological nitrogen fixation
real, parameter :: alpha_a = 4.3638E-7  !<coeff. used in anthropogenic bnf; alpha_a is relative to 25 C
real, parameter :: alpha_n = 6.9690E-8  !<coeff. used in natural bnf; alpha_n is relative to 25 C

!----- 

do 10 i = il1, il2
 do 11 j= 1, icc
    bnfveg_anthrop(i,j)= 0.0
    bnfveg_natural(i,j)= 0.0
    bnfveg(i,j)        = 0.0
11 continue
    bnf_anthrop(i)     = 0.0
    bnf_natural(i)     = 0.0
    bnf(i)             = 0.0
    soilwavg(i)        = 0.0
    fTsoilavg(i)       = 0.0
    fcancmx_crop(i)    = 0.0
    fcancmx_noncrop(i) = 0.0
    nslavg(i)          = 0
 do 12 k = 1, ignd
    soilw(i,k)  = 0.0
    fTsoil(i,k) = 0.0
12 continue
10 continue

!crop-covered and non-crop-covered fractions
do 20 i=il1, il2
     fcancmx_crop(i)   = fcancmx(i,6)+fcancmx(i,7)
     fcancmx_noncrop(i)= 1.0-fcancmx_crop(i)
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
        !>f(Tsoil) is equal to Q10**(0.1*(T-25))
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

!
!>Natural and non-natural (i.e., anthropogenic) bnf [BNF = coeff.*f(Tsoil)*f(soilw)] 

do 60 j=1, icc
 do 61 i =il1, il2
    bnfveg_anthrop(i,j)= fcancmx_crop(i)*alpha_a*fTsoilavg(i)*soilwavg(i)     !bnf(non-natural) in g.N/m2.s; (m2 of gridcell area)
    bnfveg_natural(i,j)= fcancmx_noncrop(i)*alpha_n*fTsoilavg(i)*soilwavg(i)  !bnf(natural) in g.N/m2.s; (m2 of gridcell area)
    bnfveg(i,j) = bnfveg_anthrop(i,j) + bnfveg_natural(i,j)
61 continue
60 continue

!--- 
!write(*,120) iday,iyear,bnfveg_anthrop(1,1),bnfveg_natural(1,1),bnfveg(1,1)
!120 format(1x,2(i4,1x),3(f14.12,1x))

!>Calculate grid/tile-averaged rates

do 70 j = 1,icc
  do 71 i = il1, il2 

    bnf_anthrop(i)= bnf_anthrop(i) + fcancmx(i,j)*bnfveg_anthrop(i,j)
    bnf_natural(i)= bnf_natural(i) + fcancmx(i,j)*bnfveg_natural(i,j)
    bnf(i)        = bnf(i)         + fcancmx(i,j)*bnfveg(i,j)

71 continue
70 continue


end
