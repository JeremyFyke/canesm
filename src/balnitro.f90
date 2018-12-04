!>\file
!!Checks nitrogen pools for conservation
!!
!!unless mentioned all pools are in g.N/m2
!!unless mentioned all fluxes are in units of g.N/m2.day
!!
subroutine  balnit (il1, il2, iday, radj, nfertil, appl_fert, appl_fert_g, ndeposit, bnfveg, bnf, nh4_mass, pnh4_mass, &
                    nh4_mass_g, pnh4_mass_g, no3_mass, pno3_mass, no3_mass_g, pno3_mass_g,nleachveg, nleach,           &
                    nvolveg, nvol, nitrifveg, nitrif, denitveg, denit, no_nitveg, no_nit, n2o_nitveg, n2o_nit)
!--------------------------------------------------------------------------
!08 Nov 2018   - this subroutine checks if the various N fluxes
!A. Asaadi       between the different pools balance properly to
!                make sure that conservation of mass is achieved
!                within a specified tolerance.         
!
use ctem_params, only : ilg, ntolerance, icc, deltat, iccp1, pftlist, pi, fertstd, fertend
!
implicit none
!
character(8) :: pftkind
integer,intent(in) :: il1  !<il1=1
integer,intent(in) :: il2  !<il2=ilg
integer,intent(in) :: iday !<day of year
integer i, j, k

real,dimension(ilg,iccp1),intent(in)    :: nh4_mass    !<pools (after being updated): ammonium mass for each pft + bareground (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(in)    :: no3_mass    !<pools (after being updated): nitrate mass for each pft + bareground (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(inout) :: pnh4_mass   !<pools (before being updated): nitrate mass for each pft + bareground (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(inout) :: pno3_mass   !<pools (before being updated): nitrate mass for each pft + bareground (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: nh4_mass_g  !<grid average NH4 pool after being updated within n_processes (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: no3_mass_g  !<grid average NO3 pool after being updated within n_processes (\f$g N/m^2\f$)
real,dimension(ilg)                     :: pnh4_mass_g !<previous grid average NH4 pool coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg)                     :: pno3_mass_g !<previous grid average NO3 pool coming into n_processes (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(in)    :: nitrifveg   !<nitrification flux from nh4_mass to no3_mass pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg),intent(in)          :: nitrif      !<grid avg. nitrification flux from nh4_mass to no3_mass pool (\f$g N/m^2 day\f$
real,dimension(ilg,iccp1),intent(in)    :: denitveg    !<total denitrification outflux from no3_mass pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg),intent(in)          :: denit       !<grid avg. total denitrification outflux from no3_mass pool (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(in)    :: bnfveg      !<biological nitrogen fixation (natural+anthropogenic) for individual pfts (\f$g N/m2 day\f$)
real,dimension(ilg),intent(in)          :: bnf         !<grid avg. total bnf (natural+anthropogenic; g.N/m2.day), per m2 grid cell are
real,dimension(ilg),intent(in)          :: ndeposit    !<nitrogen deposition \f$(g N m^{-2} yr^{-1}\f$
real,dimension(ilg),intent(in)          :: radj        !<latitude in radians
real,dimension(ilg),intent(in)          :: nfertil     !<nitrogen fertilizer \f$(g N m^{-2} cropland yr^{-1}\f$
real,dimension(ilg,iccp1)               :: appl_fert   !<applied nitrogen fertilizer \f$(g N /m^2 cropland day\f$
real,dimension(ilg)                     :: appl_fert_g !<grid avg. applied nitrogen fertilizer \f$(g N /m^2 day\f$
real,dimension(ilg,iccp1),intent(in)    :: nvolveg     !<nitrogen volatilization loss from the nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(in)          :: nvol        !<grid avg. nitrogen volatilization loss from the nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(in)    :: nleachveg   !<nitrogen leaching from nitrate pool (\f$g N/m^2s\f$)
real,dimension(ilg),intent(in)          :: nleach      !<grid avg. nitrogen leaching from nitrate pool (\f$g N/m^2s\f$)
real,dimension(ilg,iccp1),intent(in)    :: no_nitveg   !<nitrification-induced NO loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(in)          :: no_nit      !<grid avg. nitrification-induced NO loss (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(in)    :: n2o_nitveg  !<nitrification-induced N2O loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(in)          :: n2o_nit     !<grid avg. nitrification-induced N2O loss (\f$g N/m^2 day\f$

real diff1,diff2,diff3,diff4


!-------------------------------------------------------------------
!to check N budget we go through each pool for each vegetation type.
!
!
!---------- NO3- (i.e., nitrate) pool
do 100 j = 1, iccp1
    do 110 i = il1, il2
       
       diff1 = abs( no3_mass(i,j) - ( pno3_mass(i,j)         + &
                                      (0.5*ndeposit(i)/365.) + &
                                      nitrifveg(i,j)         - &
                                      denitveg(i,j)          - &
                                      nleachveg(i,j)))
       if(diff1 .gt. ntolerance)then
          write(*,*)''
          write(*,*)'no3_mass  = ',no3_mass(i,j)
          write(*,*)'pno3_mass = ',pno3_mass(i,j)
          write(*,*)'ndeposit  = ',ndeposit(i)
          write(*,*)'nitrifveg = ',nitrifveg(i,j)
          write(*,*)'denitveg  = ',denitveg(i,j)
          write(*,*)'nleachveg = ',nleachveg(i,j)
          write(*,*)''
          write(*,*)'imbalance in nitrate pool at (i)=',&
                     i,'pft=',j  !Note: j=10 is bareground
          write(*,*)''
          call xit('balnit',-1)
       endif
       pno3_mass(i,j) = no3_mass(i,j)
        
110 continue
100 continue
!>
!!----------NH4+ (i.e., ammonium) pool
        
do 120 j = 1, iccp1
   do 130 i = il1, il2

          diff2 = abs( nh4_mass(i,j) - ( pnh4_mass(i,j) +         &
                                         (0.5*ndeposit(i)/365.) + &
                                         bnfveg(i,j) +            &
                                         appl_fert(i,j) -         &
                                         nvolveg(i,j) -           &
                                         nitrifveg(i,j)-          &
                                         no_nitveg(i,j) -         &
                                         n2o_nitveg(i,j)))
          if(diff2 .gt. ntolerance)then
           write(*,*)''
           write(*,*)'nh4_mass  = ',nh4_mass(i,j)
           write(*,*)'pnh4_mass = ',pnh4_mass(i,j)
           write(*,*)'bnfveg    = ',bnfveg(i,j)
           write(*,*)'ndeposit  = ',ndeposit(i)
           write(*,*)'appl_fert = ',appl_fert(i,j)
           write(*,*)'nvolveg   = ',nvolveg(i,j)
           write(*,*)'nitrifveg = ',nitrifveg(i,j)
           write(*,*)'no_nitveg = ',no_nitveg(i,j)
           write(*,*)'n2o_nitveg= ',n2o_nitveg(i,j)
  
           write(*,*)''     
           write(*,*)'imbalance in ammonium pool at (i)=',&
                      i,'pft=',j  !Note: j=10 is bareground
           write(*,*)''
           call xit('balnit',-2)
        endif
        pnh4_mass(i,j) = nh4_mass(i,j)
        
130 continue
120 continue



!Now the grid averaged pools
        
do 140 i = il1, il2
        !--- NH4+ (i.e., ammonium) pool
        diff3 = abs(nh4_mass_g(i) - (pnh4_mass_g(i)+ bnf(i)   + &
                                     (0.5*ndeposit(i)/365.)   + &
                                     appl_fert_g(i) - nvol(i) - &
                                     nitrif(i)-	no_nit(i) - n2o_nit(i)))

        if(diff3 .gt. ntolerance)then
           write(*,*)''
           write(*,*)'nh4_mass_g  = ',nh4_mass_g(i)
           write(*,*)'pnh4_mass_g = ',pnh4_mass_g(i)
           write(*,*)'bnf         = ',bnf(i)
           write(*,*)'ndeposit    = ',ndeposit(i)
           write(*,*)'appl_fert_g = ',appl_fert_g(i)
           write(*,*)'nvol        = ',nvol(i)
           write(*,*)'nitrif      = ',nitrif(i)
           write(*,*)'no_nit      = ',no_nit(i)
           write(*,*)'n2o_nit     = ',n2o_nit(i)
           write(*,*)''
           write(*,*)'imbalance in grid averaged ammonium pool at (i)=',i
           write(*,*)''
           call xit('balnit',-3)
        endif
!        pnh4_mass_g(i) = nh4_mass_g(i) 



      	!--- NO3- (i.e., nitrate) pool
        diff4 = abs(no3_mass_g(i) - (pno3_mass_g(i)        + &
                                     (0.5*ndeposit(i)/365.)+ &
                                     nitrif(i) - denit(i)  - &
                                     nleach(i)))

        if(diff4 .gt. ntolerance)then
           write(*,*)''
           write(*,*)'no3_mass_g  = ',no3_mass_g(i)
           write(*,*)'pno3_mass_g = ',pno3_mass_g(i)
           write(*,*)'ndeposit    = ',ndeposit(i)
           write(*,*)'nitrif      = ',nitrif(i)
           write(*,*)'denit       = ',denit(i)
           write(*,*)'nleach      = ',nleach(i)
           write(*,*)''
           write(*,*)'imbalance in grid averaged ammonium pool at (i)=',i
           write(*,*)''
           call xit('balnit',-4)
        endif
!        pno3_mass_g(i) = no3_mass_g(i)


        
140 continue





        
      
end
