!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Subroutine to calculate NH3 (ammonia) volatilization from the NH4+ (ammonium) pool.
!!@author Ali Asaadi
!!
!!Of the various forms of nitrogen in soil, only NO3- can be leached to deep layers, or out of the soil,
!!in appreciable amounts. Leaching occurs when the nitrogen in the soil solution percolates below the root zone.
!!Here, leaching has been calculated as \f$nleachveg(i,j)=nleach_coeff*ROFB(i)*no3_mass(i,j)\f$ (gN/m2s)
!!where ROFB is base flow from the bottom of soil column.




subroutine leaching(il1, il2, spinfast, fcancmx, ROFB, no3_mass, &
                !---input variables above this lin
                    nleachveg, nleach)
                !---output variables above this line
!-------------------------------------------------
! 26 Nov 2018: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, nleach_coeff, ntolerance

implicit none

!icc : Number of ctem PFTs, currently 9
!ilg : Number of grid cells in each latitude circle

!----- inputs
integer,intent(in)                   :: il1       !<il1=1
integer,intent(in)                   :: il2       !<il2=ilg (no. of grid cells in latitude circle)
integer,intent(in)                   :: spinfast  !<spinup factor for soil carbon & nitrogen pools.
real,dimension(ilg,icc),intent(in)   :: fcancmx   !<max. fractional coverage of ctem's 9 pfts
real,dimension(ilg),intent(in)       :: ROFB      !<base flow from bottom of soil column \f$[kg m^{-2} s^{-1} ]\f$
real,dimension(ilg,iccp1),intent(in) :: no3_mass  !<nitrate mass for individual 9 pfts + bare (\f$g N/m^2\f$)

!----- outputs
real,dimension(ilg,iccp1),intent(out)   :: nleachveg !<nitrogen leaching from nitrate pool (\f$g N/m^2s\f$)
real,dimension(ilg),intent(out)         :: nleach    !<grid avg. nitrogen leaching from nitrate pool (\f$g N/m^2s\f$)

!----- local variables
integer i,j
real,dimension(ilg)       :: barefrac     !<bare fraction of grid cell
real,dimension(ilg,iccp1) :: no3_mass_in  !<incoming nitarte (NO3-) pool before getting updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: no3_mass_out !<outgoing nitarte (NO3-) pool after getting updated (\f$g N/m^2\f$)

!--------------------------

do 100 i = il1, il2
   barefrac(i)= 1.0
   nleach(i)  = 0.0
100 continue

do 110 j= 1, iccp1
   do 120 i = il1, il2
     nleachveg(i,j)   = 0.0
     no3_mass_in(i,j) = 0.0
     no3_mass_out(i,j)= 0.0
120 continue
110  continue

!--------------------------

do 130 j= 1, iccp1
   do 140 i = il1, il2

      nleachveg(i,j) = nleach_coeff*ROFB(i)*86400*no3_mass(i,j) !ROFB converted to Kg/m2.day

      if(nleachveg(i,j).lt.0.0) then
         write(*,*)'nleachveg lt zero at i=',i,' for pft=',j
         write(*,*)'nleachveg = ',nleachveg(i,j)
         call xit ('nleach',-100)
      endif

      !---checking the mass conservation
      if (spinfast.eq.1) then
          no3_mass_in(i,j) = no3_mass(i,j) !to check the balance
          no3_mass_out(i,j)= no3_mass(i,j) - nleachveg(i,j)

          if (no3_mass_out(i,j) .lt. 0.0) then
              write(*,*)'no3_mass lt zero at i=',i,' for pft=',j,''
              write(*,*)'no3_mass = ',no3_mass_out(i,j)
              call xit ('nleaching',-200)
          endif

          if (abs(no3_mass_in(i,j)-no3_mass_out(i,j)-nleachveg(i,j)).gt.ntolerance) then
              write(*,*)'imbalance in nitrate pool within the nitrogen leaching &
                         subroutine at (i)=',i,'pft=',j  !Note: j=10 is bareground
          endif
      endif

140 continue
130 continue


!--- grid avg. nitrate  leaching
do 150 i = il1, il2
    do 160 j= 1, icc
       nleach(i)  = nleach(i)  + nleachveg(i,j)*fcancmx(i,j)
       barefrac(i)= barefrac(i)- fcancmx(i,j)
160 continue
       nleach(i)= nleach(i) + nleachveg(i,iccp1)*barefrac(i)
150 continue






end
