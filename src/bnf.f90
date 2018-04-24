!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Biological Nitrogen Fixation Subroutine
!!
!!This subroutine calculates natural and anthropogenic biological nitrogen fixation (BNF) 
!!as a function of soil temperature and moisture: \f$BNF=coeff*f(Tsoil)*soilw\f$ (in g.N/m2.s 
!!; m2 of gridcell area) where \f$soilw=(thliqg-THLW)/(THFC-THLW)\f$ and 
!!\f$f(Tsoil)=Q10**(0.1*(T-25))\f$. Q10=2 and T indicates soil temperature in degree celsius, 
!!relative to 25C so that every 10C above 25 doubles fTsoil and every 10C below that makes fTsoil half.
!!Field capacity and wilting point soil moisture contents are calculated in the allocate.f subroutine.
!!Wilting point corresponds to matric potential of 150 m.
!!field capacity corresponds to hydarulic conductivity of 0.10 mm/day -> 1.157x1e-09 m/s



subroutine bnf(il1, il2, thliqg, zbotw, tbar, isand, iday, iyear, THFC, THLW, fcancmx, &
!------------- inputs above this line
     &         bnfg)
!------------- outputs above this line 
!
!
!
!********************************************************************************************
!     10  Jan 2018   -This subroutine calculates natural and anthropogenic BNF.
!     A. Asaadi   


use ctem_params, only : ilg,ignd,icc 

implicit none

!ignd: Number of soil layers (currently 3)
!icc : Number ctem plant function types, currently 9
!ilg : Number grid cells in latitude circle

!----- inputs

integer, intent(in) :: il1                         !<il1=1
integer, intent(in) :: il2                         !<il2=ilg (no. of grid cells in latitude circle)
integer, intent(in) :: iday                        !<day of year
integer, intent(in) :: iyear                       !<year of run
integer, intent(in), dimension(ilg,ignd) :: isand  !<flag for bedrock or ice in a soil layer 

real, dimension(ilg,icc)              :: fcancmx   !<max. fractional coverage of ctem's 9 pfts, but this can be                              
                                                   !<modified by land-use change, and competition between pft
real, dimension(ilg,ignd), intent(in) :: tbar      !<soil temperature, k
real, dimension(ilg,ignd)             :: THFC      !<input: field capacity soil moisture content
real, dimension(ilg,ignd)             :: THLW      !<input: wilting point soil moisture content
real, dimension(ilg,ignd), intent(in) :: thliqg    !<input: liquid soil moisture content in 3 soil layers
real, dimension(ilg,ignd), intent(in) :: zbotw     !<input: bottom of soil layers

!-----
real, dimension(ilg,ignd) :: fTsoil          !<function of soil temperature: f(Tsoil)=Q10**(0.1*(T-25)) where Q10=2, T is soil temperature in C
real, dimension(ilg)      :: fTsoilavg       !<fTsoil averaged over soil layers above bnfdpth
real, dimension(ilg,ignd) :: soilw           !<soil wetness: soilw=(thliq-THLW)/(THFC-THLW)
real, dimension(ilg)      :: soilwavg        !<soilw averaged over soil layers above bnfdpth
real, dimension(ilg)      :: fcancmx_crop    !<fractional coverage of crops in each grid cell
real, dimension(ilg)      :: fcancmx_noncrop !<fractional coverage of non-crop pfts in each grid cell
real, dimension(ilg)      :: bnfg_anthrop    !<anthropogenic (unnatural) biological nitrogen fixation in each grid cell (g.N/m2.s; m2 of gridcell area)  
real, dimension(ilg)      :: bnfg_natural    !<natural biological nitrogen fixation in each grid cell (g.N/m2.s; m2 of gridcell area)

integer, dimension(ignd) :: nslavg           !< number of soil layers used to calculate avg. soil wetness and temperature
integer i,j

!----- outputs

real, dimension(ilg),intent(out) :: bnfg !<biological nitrogen fixation (natural+anthropogenic) in each grid cell (g.N/m2.s; m2 of gridcell area)


!----- parameters
real, parameter :: bnfdpth = 0.2        !<max possible depth (m) for biological nitrogen fixation
real, parameter :: alpha_a = 4.3638E-7  !<coeff. to be used in anthropogenic bnf; alpha_a is relative to 25 C
real, parameter :: alpha_n = 6.9690E-8  !<coeff. to be used in natural bnf; alpha_n is relative to 25 C

!-----------------------------------------------------------------------------------------------------------------------
!-----initialize required arrays to 0 

do 10 i = il1, il2
    bnfg_anthrop(i)    = 0.0
    bnfg_natural(i)    = 0.0
    soilwavg(i)        = 0.0
    fTsoilavg(i)       = 0.0
    fcancmx_crop(i)    = 0.0
    fcancmx_noncrop(i) = 0.0
    nslavg(i)          = 0
do 11 j = 1, ignd
    soilw(i,j)  = 0.0
    fTsoil(i,j) = 0.0
11 continue
10 continue

!crop-covered and non-crop-covered fractions
do 20 j=1, icc
do 21 i=il1, il2
     fcancmx_crop(i)   = fcancmx(i,6)+fcancmx(i,7)
     fcancmx_noncrop(i)= 1.0-fcancmx_crop(i)
21 continue
20 continue

!find number of soil layers to be averaged over for soilw and tbar
do 30 j = 1, ignd
do 31 i = il1, il2
    if (bnfdpth.gt.zbotw(i,j) .and. bnfdpth.lt.zbotw(i,j+1)) then
        nslavg(i)= j
    endif
31 continue
30 continue

!calculate soil wetness and temperature averaged over layers above bnfdpth
do 40 i = il1, il2
do 41 j = 1,nslavg(i) !NOTE: unlike this case, for CLASS-CTEM parallel programming, traditionally we use i loops inside the j ones
     if (isand(i,j).ne.-4 .and. isand(i,j).ne.-3) then !exclude glacier & bedrock
        soilw(i,j) = (thliqg(i,j)-THLW(i,j))/(THFC(i,j)-THLW(i,j)) 
        soilw(i,j) = max(0.,min(1., soilw(i,j)))
        !>f(Tsoil) = Q10**(0.1*(T-25))
        fTsoil(i,j)= 2.**(0.1*(tbar(i,j)-273.16-25.)) 
        soilwavg(i) = soilwavg(i) + soilw(i,j)
        fTsoilavg(i)= fTsoilavg(i)+ fTsoil(i,j)
     endif
41 continue
40 continue
do 42 i = il1, il2
   soilwavg(i) = soilwavg(i)/nslavg(i)
   fTsoilavg(i)= fTsoilavg(i)/nslavg(i)
42 continue

!
!>Natural and non-natural (i.e., anthropogenic) bnf; bnf = coeff*f(Tsoil)*f(soilw) 
do 60 i = il1, il2
    bnfg_anthrop(i)= fcancmx_crop(i)*alpha_a*fTsoilavg(i)*soilwavg(i)     !bnf(non-natural) in g.N/m2.s; (m2 of gridcell area)
    bnfg_natural(i)= fcancmx_noncrop(i)*alpha_n*fTsoilavg(i)*soilwavg(i)  !bnf(natural) in g.N/m2.s; (m2 of gridcell area)
    bnfg(i)        = bnfg_anthrop(i) + bnfg_natural(i)
60 continue

!--- 
!write(*,120) iday,iyear,bnfg_anthrop(1),bnfg_natural(1),bnfg(1)
!120 format(1x,2(i4,1x),3(f14.12,1x))

end
