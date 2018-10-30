!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Nitrogen Cycle Subroutine
!!
!!This subroutine includes/calls all the processes/subroutines related to the Nitrogen cycle.



subroutine n_processes(il1, il2, thliq, thice, thpor, zbotw, tbar, isand, iday, iyear, radj, daylngth, lfstatus, & 
                       THFC, THLW, fcancmx, delzw, sort, ipeatland, CFLUX_GA, USTARBS_GA, soilPH,                &
                       nfertil, ndeposit,                                                                        &
!-------------------- inputs above this line
!-------------------- variables updated above this line 
                       bnf, bnf_anthrop, bnf_natural, bnfveg, nh4_mass,no3_mass,nitrif,nitrifveg)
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
integer,dimension(ilg),intent(in)      :: ipeatland   !<Peatland flag: 0 = not a peatland, 1= bog, 2 = fen
integer,dimension(ilg,ignd),intent(in) :: isand       !<flag for bedrock or ice in a soil layer 
integer,dimension(ilg,icc),intent(in)  :: lfstatus    !<integer indicating leaf status or mode 
                                                      !<1 - max. growth or onset, when all npp is allocated to leaves
                                                      !<2 - normal growth, when npp is allocated to leaves, stem, and root
                                                      !<3 - fall for dcd trees/harvest for crops, when allocation to leaves is zero.
                                                      !<4 - no leaves
real,dimension(ilg)         :: radj         !<latitude in radians
real,dimension(ilg),intent(in) :: daylngth  !<day length as a function of latitude 
real,dimension(ilg,ignd)     :: tbar        !<soil temperature, k
real,dimension(ilg,ignd)     :: thliq       !<liquid moisture content of soil layers \f$[m^3 m^{-3} ]\f$
real,dimension(ilg,ignd)     :: thice       !<frozen soil moisture content of soil layers
real,dimension(ilg,ignd)     :: thpor       !<soil total porosity \f$(cm^3 cm^{-3})\f$ - daily average 
real,dimension(ilg,ignd)     :: zbotw       !<bottom of soil layers
real,dimension(ilg,icc)      :: fcancmx     !<max. fractional coverage of ctem's 9 pfts, but this can be
                                                      !<modified by land-use change, and competition between pfts.
real,dimension(ilg,ignd)               :: THFC        !<input: field capacity soil moisture content 
real,dimension(ilg,ignd)               :: THLW        !<input: wilting point soil moisture content
real,dimension(ilg)                    :: soilPH      !<soil PH
real,dimension(ilg),intent(in)         :: nfertil     !<nitrogen fertilizer \f$(g N m^{-2} cropland yr^{-1}\f$
real,dimension(ilg),intent(in)         :: ndeposit    !<nitrogen deposition \f$(g N m^{-2} yr^{-1}\f$
real,dimension(ilg)                    :: CFLUX_GA    !<aerodynamic conductance (\f$[m s^{-1} ]\f$), inverse of boundary layer aerodynamic resistance (ra)
real,dimension(ilg)                    :: USTARBS_GA  !<Friction velocity to be used in nitrogen volatilization  \f$[m s^{-1} ]\f$
!real,dimension(ilg,icc),intent(in)     :: fcan        !<fractional coverage of ctem's 9 pfts
integer,dimension(icc),intent(in)      :: sort        !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real,dimension(ilg,ignd),intent(in)    :: delzw       !<thicknesses of the soil layers

!----- outputs
real,dimension(ilg),intent(out)        :: bnf_anthrop !<grid avg. anthropogenic biological nitrogen fixation (\f$g N/m2 day\f$)
real,dimension(ilg),intent(out)        :: bnf_natural !<grid avg. natural biological nitrogen fixation (\f$g N/m2 day\f$)
real,dimension(ilg),intent(out)        :: bnf         !<grid avg. biological nitrogen fixation (natural+anthropogenic; \f$g N/m2 day\f$) 
real,dimension(ilg,iccp1),intent(out)  :: bnfveg      !<biological nitrogen fixation (natural+anthropogenic) for individual pfts (\f$g N/m2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: nh4_mass    !<ammonium mass (i.e., pool) for individual 9 pfts + bare (\f$g N/m^2\f$) 
real,dimension(ilg,iccp1),intent(out)  :: no3_mass    !<nitrate mass (i.e., pool) for individual 9 pfts + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(out)  :: nitrifveg   !<nitrification flux from ammonium pool to nitrate pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg),intent(out)        :: nitrif      !<grid avg. nitrification flux (\f$g N/m^2 day\f$)

!----- variables updated

!----- local variables
integer,dimension(ilg) :: start_fert_day !<start day of applying fertilizer
integer,dimension(ilg) :: end_fert_day   !<end day of applying fertilizer
real,dimension(ilg)    :: nh4_mass_g     !<grid average NH4 pool, used only for checking in/out-fluxes of N to/from the pool.
real,dimension(ilg)    :: no3_mass_g     !<grid average NO3 pool, used only for checking in/out-fluxes of N to/from the pool.
real,dimension(ilg)    :: barefrac       !<bare fraction of each grid cell
real,dimension(ilg)    :: no_nit         !<grid avg. nitrification-induced NO loss (\f$g N/m^2 day\f$)
real,dimension(ilg)    :: n2o_nit        !<grid avg. nitrification-induced N2O loss (\f$g N/m^2 day\f$)


!***************************************************************************************************************
barefrac(:)   = 1.0
nh4_mass_g(:) = 0.0
no3_mass_g(:) = 0.0

!--- Biological Nitrogen Fixation (BNF)

call bnfix(il1,  il2,  thliq,  zbotw, tbar, isand, iday, iyear, &
           THFC, THLW, fcancmx, bnf,   bnf_anthrop, bnf_natural, &
           bnfveg)

 

!---Updating nh4_mass for BNF, Fertilizer, and Deposition

do 10 j = 1, icc
   do 20 i = il1, il2
    pftkind = pftlist(j)
    !---BNF
     nh4_mass(i,j) = nh4_mass(i,j) + bnfveg(i,j) 
     
    !---Fertilizer 
     start_fert_day(i)= 80
     end_fert_day(i)  = 265
     
     !Non-tropical: fertilizer will be applied during spring and autumn equinoxes for > 30 degrees N/S
     if ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. radj(i).gt.pi/6. .and. &
                     iday.ge.start_fert_day(i) .and. iday.lt.end_fert_day(i)) then !Northern hemisphere
      
       nh4_mass(i,j) = nh4_mass(i,j) + nfertil(i)/abs(end_fert_day(i)-start_fert_day(i))

     elseif ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. radj(i).lt.-pi/6. .and. &
                     (iday.ge.end_fert_day(i) .or. iday.lt.start_fert_day(i))) then !Southern hemisphere
       
       nh4_mass(i,j) = nh4_mass(i,j) + nfertil(i)/abs(end_fert_day(i)-start_fert_day(i))

     !for tropics: fertilizer is applied all year round
     elseif ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. abs(radj(i)).le. pi/6.) then
 
        nh4_mass(i,j) = nh4_mass(i,j) + nfertil(i)/365.
 
     endif

    !---Deposition
     nh4_mass(i,j) = nh4_mass(i,j) + 0.5*ndeposit(i)/365.
     no3_mass(i,j) = no3_mass(i,j) + 0.5*ndeposit(i)/365.
     
    !---just to test the outflux from nh4_mass
!    nh4_mass(i,j)=nh4_mass(i,j) - nh4_mass(i,j)*(1/1000.)


20 continue
10 continue

!--- Do the bare ground as well as grid averaged pools
!pftkind = 'bare    '
do 30 i = il1, il2
   nh4_mass(i,iccp1) = nh4_mass(i,iccp1) + bnfveg(i,iccp1) + 0.5*ndeposit(i)/365.
   no3_mass(i,iccp1) = no3_mass(i,iccp1) + 0.5*ndeposit(i)/365.
   
   do 40 j = 1, icc
      nh4_mass_g(i) = nh4_mass_g(i)+ nh4_mass(i,j)*fcancmx(i,j)
      no3_mass_g(i) = no3_mass_g(i)+ no3_mass(i,j)*fcancmx(i,j)
      barefrac(i)   = barefrac(i)-fcancmx(i,j)
40 continue
    nh4_mass_g(i) = nh4_mass_g(i)+ nh4_mass(i,iccp1)*barefrac(i)
    no3_mass_g(i) = no3_mass_g(i)+ no3_mass(i,iccp1)*barefrac(i)
    

!write(*,*)'iday, nh4_mass_g, nfertil= ',iday,nh4_mass_g(i),(nh4_mass(i,6)*fcancmx(i,6)+nh4_mass(i,7)*fcancmx(i,7))         !to check fertilizer influx
!write(*,*)'iday, nh4_mass_g, bnf/ndeposit= ',iday,nh4_mass_g(i),sum(nh4_mass(i,1:9)*fcancmx(i,1:9))+nh4_mass(i,10)*barefrac(i) !to check bnf/deposition influx
!write(*,*)'iday, nh4_mass_g= ',iday,nh4_mass_g(i)

!write(*,*)'iday, no3_mass_g, ndeposit= ',iday,no3_mass_g(i),sum(no3_mass(i,1:9)*fcancmx(i,1:9))+no3_mass(i,10)*barefrac(i) !to check deposition influx
    
30  continue



!--- NH3 volatilization from the NH4+ (i.e., ammonium) pool
call volatilnh3(il1,  il2, tbar, CFLUX_GA, USTARBS_GA, soilPH, nh4_mass)
    
!write(*,*)'in n_processes, CFLUX_GA= ',CFLUX_GA(:)


!--- Nitrification
call nitrific(il1, il2, zbotw, tbar, thliq, thice, thpor, THFC, fcancmx, delzw, sort, &
              isand, ipeatland, nh4_mass, no3_mass, nitrif, nitrifveg, no_nit, n2o_nit)


!do  i = il1, il2
!    write(*,*) 'in n_processes: no_nit,n2o_nit,nitrif= ',no_nit(i),n2o_nit(i),nitrif(i)
!enddo



!--- Denitrification







!if (iday.eq.365) then
! write(*,*)'in n_processes.f90---------------------'
! write(*,*) iyear, ndeposit(:)
!endif


end
