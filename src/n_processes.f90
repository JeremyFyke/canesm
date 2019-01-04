!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Nitrogen Cycle Subroutine
!!
!!This subroutine includes/calls all the processes/subroutines related to the Nitrogen cycle.



subroutine n_processes(il1, il2, spinfast, thliq, thice, thpor, zbotw, tbar, isand, iday, iyear, radj, daylngth, &
                       lfstatus, THFC, THLW, fcancmx, delzw, sort, ipeatland, ROFB, CFLUX_GA, USTARBS_GA, soilPH,&
                       nfertil, ndeposit,                                                                        &
!-------------------- inputs above this line
!-------------------- variables updated above this line 
                       bnf, bnf_anthrop, bnf_natural, bnfveg, nh4_mass, nh4_mass_g, no3_mass, no3_mass_g, nvol,  &
                       nvolveg, nleach, nleachveg, nitrif, nitrifveg,  no_nit, no_nitveg, no_denit, no_denitveg, &
                       no_nitdenit, no_nitdenitveg, n2o_nit, n2o_nitveg, n2o_denit, n2o_denitveg, n2o_nitdenit,  &
                       n2o_nitdenitveg, n2_denit, n2_denitveg)
!-------------------- outputs above this line 
!
!----------------------------------------------------------------------
! 20 July 2018: A. Asaadi   



use ctem_params, only : ilg, ignd, icc, iccp1, pftlist, pi, fertstd, fertend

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
integer,intent(in) :: spinfast                        !<spinup factor for soil carbon & nitrogen pools.
integer,dimension(ilg),intent(in)      :: ipeatland   !<Peatland flag: 0 = not a peatland, 1= bog, 2 = fen
integer,dimension(ilg,ignd),intent(in) :: isand       !<flag for bedrock or ice in a soil layer
integer,dimension(ilg,icc),intent(in)  :: lfstatus    !<integer indicating leaf status or mode 
                                                      !<1 - max. growth or onset, when all npp is allocated to leaves
                                                      !<2 - normal growth, when npp is allocated to leaves, stem, and root
                                                      !<3 - fall for dcd trees/harvest for crops, when allocation to leaves is zero.
                                                      !<4 - no leaves
real,dimension(ilg),intent(in) :: radj      !<latitude in radians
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
real, dimension(ilg)                   :: ROFB        !<Base flow from bottom of soil column \f$[kg m^{-2} s^{-1} ]\f$
integer,dimension(icc),intent(in)      :: sort        !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real,dimension(ilg,ignd),intent(in)    :: delzw       !<thicknesses of the soil layers

!----- outputs

real,dimension(ilg),intent(out)        :: bnf_anthrop    !<grid avg. anthropogenic biological nitrogen fixation (\f$g N/m2 day\f$)
real,dimension(ilg),intent(out)        :: bnf_natural    !<grid avg. natural biological nitrogen fixation (\f$g N/m2 day\f$)
real,dimension(ilg),intent(out)        :: bnf            !<grid avg. biological nitrogen fixation (natural+anthropogenic; \f$g N/m2 day\f$) 
real,dimension(ilg,iccp1),intent(out)  :: bnfveg         !<biological nitrogen fixation (natural+anthropogenic) for individual pfts (\f$g N/m2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: nh4_mass       !<ammonium mass (i.e., pool) for individual 9 pfts + bare (\f$g N/m^2\f$) 
real,dimension(ilg,iccp1),intent(out)  :: no3_mass       !<nitrate mass (i.e., pool) for individual 9 pfts + bare (\f$g N/m^2\f$)
real,dimension(ilg),intent(out)        :: nh4_mass_g     !<grid average NH4 pool after being updated within n_processes (\f$g N/m^2\f$)
real,dimension(ilg),intent(out)        :: no3_mass_g     !<grid average NO3 pool after being updated within n_processes (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(out)  :: nitrifveg      !<nitrification flux from ammonium pool to nitrate pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg),intent(out)        :: nitrif         !<grid avg. nitrification flux (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(out)        :: no_nit         !<grid avg. nitrification-induced NO loss (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: no_nitveg      !<nitrification-induced NO loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(out)        :: no_denit       !<grid avg. NO loss through denitrification (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: no_denitveg    !<NO loss (for individual 9 pfts + bare) through denitrification (\f$g N/m^2 day\f$
real,dimension(ilg),intent(out)        :: no_nitdenit    !<grid avg. total NO loss from denitrification and nitrification (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: no_nitdenitveg !<total NO loss from denitrification and nitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg),intent(out)        :: n2o_nit        !<grid avg. nitrification-induced N2O loss (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: n2o_nitveg     !<nitrification-induced N2O loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(out)        :: n2o_denit      !<grid avg. N2O loss through denitrification (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: n2o_denitveg   !<N2O loss (for individual 9 pfts + bare) through denitrification (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(out)        :: n2o_nitdenit   !<grid avg. total N2O loss from denitrification and nitrification (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: n2o_nitdenitveg!<total N2O loss from denitrification and nitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg),intent(out)        :: n2_denit       !<grid avg. N2 loss from denitrification (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: n2_denitveg    !<N2 loss from denitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg,iccp1),intent(out)  :: nvolveg        !<nitrogen volatilization loss from nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(out)        :: nvol           !<grid avg. nitrogen volatilization loss from nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(out)  :: nleachveg      !<nitrogen leaching from nitrate pool (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(out)        :: nleach         !<grid avg. nitrogen leaching from nitrate pool (\f$g N/m^2 day\f$)


!----- variables updated

!----- local variables
real,dimension(ilg)       :: pnh4_mass_g    !<previous grid average NH4 pool coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: pno3_mass_g    !<previous grid average NO3 pool coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)       :: barefrac       !<bare fraction of each grid cell
real,dimension(ilg,iccp1) :: solctempavg    !<soil carbon pool temperature (K) averaged over the soil layers above nitdenitdpth
real,dimension(ilg,iccp1) :: pno3_mass      !<previous nitrate pool before being updated (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1) :: pnh4_mass      !<previous ammonium pool before being updated (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1) :: denitveg       !<total denitrification outflux from no3_mass pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg)       :: denit          !<grid avg. total denitrification outflux from no3_mass pool (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1) :: appl_fert      !<applied nitrogen fertilizer \f$(g N /m^2 cropland day\f$
real,dimension(ilg)       :: appl_fert_g    !<grid avg. applied nitrogen fertilizer \f$(g N /m^2 day\f$


!***************************************************************************************************************
do 80 i= il1, il2
   barefrac(i)   = 1.0
   nh4_mass_g(i) = 0.0
   no3_mass_g(i) = 0.0
   pnh4_mass_g(i)= 0.0
   pno3_mass_g(i)= 0.0
   appl_fert_g(i)= 0.0
   do 90 j= 1, iccp1
      appl_fert(i,j)= 0.0
90 continue
80 continue
      
!!Store Nitrogen pools to check the conservation of mass within balnit.f90,
!!knowing initial sizes of all pools and final sizes at the end of this subroutine.
!
do 100 j = 1, iccp1
    do 110 i = il1, il2
       pno3_mass(i,j) = no3_mass(i,j)  !<nitrate mass before being updated
       pnh4_mass(i,j) = nh4_mass(i,j)  !<ammonium mass before being updated
110 continue
100 continue

!--- Calculate and store grid average of the initial pools
       
do 120 i = il1, il2
    do 130 j = 1, icc
       pnh4_mass_g(i) = pnh4_mass_g(i)+ nh4_mass(i,j)*fcancmx(i,j)
       pno3_mass_g(i) = pno3_mass_g(i)+ no3_mass(i,j)*fcancmx(i,j)
       barefrac(i)    = barefrac(i)-fcancmx(i,j)
130 continue
       pnh4_mass_g(i) = pnh4_mass_g(i)+ nh4_mass(i,iccp1)*barefrac(i)
       pno3_mass_g(i) = pno3_mass_g(i)+ no3_mass(i,iccp1)*barefrac(i)
120 continue


!--- Biological Nitrogen Fixation (BNF) influx into nh4_mass pool

     call bnfix(il1,  il2, spinfast, thliq,  zbotw, tbar, isand, delzw, iday, iyear, sort, &
                THFC, THLW, fcancmx, nh4_mass, bnf, bnf_anthrop, bnf_natural, bnfveg)

 
!--- Fertilizer influx to nh4_mass pool ONLY and nitrogen deposition influx
!--- into BOTH nh4_mass and no3_mass pools

     do 140 j = 1, icc
        do 150 i = il1, il2
         pftkind = pftlist(j)
!
         !---Fertilizer
         !Non-tropical: fertilizer will be applied during spring and autumn equinoxes for > 30 degrees N/S
!            if (fcancmx(i,j).gt.0.0) then         
               !Northern hemisphere
               if (pftkind == 'CropC3  ' .and. radj(i).gt.pi/6. .and. &
                   iday.ge.fertstd .and. iday.lt.fertend) then
                  
                  appl_fert(i,j)= nfertil(i)/abs(fertend-fertstd)

               elseif (pftkind == 'CropC4  ' .and. radj(i).gt.pi/6. .and. &
                       iday.ge.fertstd .and. iday.lt.fertend) then
                  
                  appl_fert(i,j)= nfertil(i)/abs(fertend-fertstd)

               !Southern hemisphere
               elseif (pftkind == 'CropC3  ' .and. radj(i).lt.-pi/6. .and. &
                       (iday.ge.fertend .or. iday.lt.fertstd)) then
                  
                  appl_fert(i,j)= nfertil(i)/abs(fertend-fertstd)

               elseif (pftkind == 'CropC4  ' .and. radj(i).lt.-pi/6. .and. &
                      (iday.ge.fertend .or. iday.lt.fertstd)) then
                  
                  appl_fert(i,j)= nfertil(i)/abs(fertend-fertstd)

               !Tropics: fertilizer is applied all year round
               elseif ((pftkind == 'CropC3  ' .or. pftkind == 'CropC4  ') .and. abs(radj(i)).le. pi/6.) then
                  
                  appl_fert(i,j)= nfertil(i)/365.
                  
               endif
!            endif !for fcancmx
               
             appl_fert_g(i)= appl_fert_g(i) + appl_fert(i,j)*fcancmx(i,j)        !grid avg. daily applied fertilizer

             
             !---Upodating NH4+ & NO3- pools for frtilizer and deposition
             
             nh4_mass(i,j) = nh4_mass(i,j) + real(spinfast)*appl_fert(i,j)
             nh4_mass(i,j) = nh4_mass(i,j) + real(spinfast)*0.5*ndeposit(i)/365.
             no3_mass(i,j) = no3_mass(i,j) + real(spinfast)*0.5*ndeposit(i)/365.
             
150     continue
140  continue

!--- do the bare ground, too
     do 160 i = il1, il2
         nh4_mass(i,iccp1) = nh4_mass(i,iccp1) + real(spinfast)*0.5*ndeposit(i)/365.
         no3_mass(i,iccp1) = no3_mass(i,iccp1) + real(spinfast)*0.5*ndeposit(i)/365.
160  continue

         
!--- NH3 volatilization from the NH4+ (i.e., ammonium) pool

     call volatilnh3(il1, il2, spinfast, fcancmx, tbar, CFLUX_GA, USTARBS_GA, soilPH, nh4_mass, nvolveg, nvol)
    

!--- Nitrification

     call nitrific(il1, il2, spinfast, zbotw, tbar, thliq, thice, thpor, THFC, fcancmx, delzw, sort, &
                   isand, ipeatland, nh4_mass, no3_mass, solctempavg, nitrif, nitrifveg, no_nit,     &
                   no_nitveg, n2o_nit, n2o_nitveg)

!--- Denitrification
   
     call denitrific(il1, il2, spinfast, zbotw, isand, fcancmx, tbar, thliq, THFC, THLW, solctempavg,&
                     no_nit, no_nitveg, n2o_nit, n2o_nitveg, no3_mass, no_denit, no_denitveg,        &
                     n2o_denit, n2o_denitveg, no_nitdenit, no_nitdenitveg, n2o_nitdenit,             &
                     n2o_nitdenitveg, n2_denit, n2_denitveg, denitveg, denit)     
     
!--- Leaching
     
    call leaching(il1, il2, spinfast, fcancmx, ROFB, no3_mass, nleachveg, nleach)

    
!--- Calculate grid averaged pools
     
     do 170 i = il1, il2
        barefrac(i)   = 1.0
       do 180 j = 1, icc
          nh4_mass_g(i) = nh4_mass_g(i)+ nh4_mass(i,j)*fcancmx(i,j)
          no3_mass_g(i) = no3_mass_g(i)+ no3_mass(i,j)*fcancmx(i,j)
          barefrac(i)   = barefrac(i)-fcancmx(i,j)
180    continue
       nh4_mass_g(i) = nh4_mass_g(i)+ nh4_mass(i,iccp1)*barefrac(i)
       no3_mass_g(i) = no3_mass_g(i)+ no3_mass(i,iccp1)*barefrac(i)
170  continue


!>--- At this stage we have all required N fluxes and updated sizes of all pools. Now we call the balnit subroutine to make sure
!that N in leaves, stem, root, litter, soil organic nitrogen, ammonium, and nitrate pools balances within a certain tolerance.

if (spinfast.eq.1) then  

   call balnit(il1, il2, iday, radj, nfertil, appl_fert, appl_fert_g, ndeposit, bnfveg, bnf,      &
       nh4_mass, pnh4_mass, nh4_mass_g, pnh4_mass_g, no3_mass, pno3_mass, no3_mass_g, pno3_mass_g,&
       nleachveg, nleach, nvolveg, nvol, nitrifveg, nitrif, denitveg, denit, no_nitveg, no_nit,   &
       n2o_nitveg, n2o_nit)
endif
       

end
