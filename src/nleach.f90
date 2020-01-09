!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Subroutine to calculate NH3 (ammonia) volatilization from the NH4+ (ammonium) pool.
!!@author Ali Asaadi
!!
!!Of the various forms of nitrogen in soil, only NO3- can be leached to deep layers, or out of the soil,
!!in appreciable amounts. Leaching occurs when the nitrogen in the soil solution percolates below the root zone.
!!Here, leaching has been calculated as \f$nleachveg(i,j)=nleach_coeff*ROFB(i)*no3_mass(i,j)\f$ (gN/m2s)
!!where ROFB is base flow from the bottom of soil column.



subroutine leaching(il1, il2, spinfast, ROFB,              &
                    !---input variables above this line    !
                    no3_mass,                              &
                    !--- variables updated above this line !
                    nleachveg)
                !---output variables above this line
!-------------------------------------------------
! 26 Nov 2018: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, pftlist, nleach_coeff, ntolerance

implicit none

!icc : Number of ctem PFTs, currently 9
!ilg : Number of grid cells in each latitude circle

!----- inputs
integer,intent(in)                      :: il1          !<il1=1
integer,intent(in)                      :: il2          !<il2=ilg (no. of grid cells in latitude circle)
integer,intent(in)                      :: spinfast     !<spinup factor for soil carbon & nitrogen pools.
real,dimension(ilg),intent(in)          :: ROFB         !<base flow from bottom of soil column \f$[kg m^{-2} s^{-1} ]\f$

!----- updated vars
real,dimension(ilg,iccp1),intent(inout) :: no3_mass     !<nitrate mass for individual 9 pfts + bare (\f$g N/m^2\f$)

!----- outputs
real,dimension(ilg,iccp1),intent(out)   :: nleachveg    !<nitrogen leaching from nitrate pool (\f$g N/m^2s\f$)

!----- local variables
integer :: i,j
character(8) :: pftkind
real :: temp
real,dimension(ilg,iccp1)               :: no3_mass_in  !<incoming nitarte (NO3-) pool before getting updated (\f$g N/m^2\f$)

!--------------------------

do 110 j= 1, iccp1
   do 120 i = il1, il2
     nleachveg(i,j)   = 0.0
     no3_mass_in(i,j) = 0.0
120 continue
110  continue

!--------------------------

do 130 j= 1, iccp1
   if (j.le.icc) then
     pftkind = pftlist(j)
   endif

   do 140 i = il1, il2

      nleachveg(i,j) = nleach_coeff*ROFB(i)*86400*no3_mass(i,j) !ROFB converted to Kg/m2.day

      !More N would be available for dcd-trees compare to other pfts, Decreasing N emissions for dcd-trees
      !will increase their associated inorganic pool sizes and therefore their nVeg pool sizes, leading to
      !higher gpp
      if (j.le.icc .and. (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' .or. pftkind == 'NdlDcTr ')) then
        nleachveg(i,j) = 0.2*nleach_coeff*ROFB(i)*86400*no3_mass(i,j) !ROFB converted to Kg/m2.day
      endif

      if(nleachveg(i,j).lt.0.0) then
         write(*,*)'nleachveg lt zero at i=',i,' for pft=',j
         write(*,*)'nleachveg = ',nleachveg(i,j)
         call xit ('nleach',-100)
      endif

      !---Updating pools and checking the mass conservation

      no3_mass_in(i,j) = no3_mass(i,j) !to check the balance
      no3_mass(i,j)= no3_mass(i,j) - real(spinfast)*nleachveg(i,j)

      !adjusting outfluxes to prevent -ve no3_mass(i,j)
      if (no3_mass(i,j) .lt. 0.0) then
          write(*,*)'no3_mass lt zero in nleach.f90 at i=',i,' for pft=',j
          write(*,*)'no3_mass(i,j)  = ',no3_mass(i,j)
          write(*,*)'nleachveg(i,j) = ',nleachveg(i,j)
          write(*,*)'adjusting outfluxes to prevent -ve no3_mass(i,j)'
          temp = real(spinfast)*nleachveg(i,j)
          nleachveg(i,j) = nleachveg(i,j) - nleachveg(i,j) *abs(no3_mass(i,j)/temp)
          no3_mass(i,j)  = 0.0
          temp = 0.0
      endif !for no3_mass(i,j)

      !checking mass conservation for no3_mass(i,j)
      if ( (no3_mass_in(i,j) - no3_mass(i,j) - nleachveg(i,j)) .gt.  ntolerance        &
                                                               .and. spinfast.eq.1) then
           write(*,*)'imbalance in nitrate pool in nitrogen leaching &
                      subroutine at (i)=',i,'pft=',j  !j=10 is bareground
           call xit ('nleach',-200)
      endif

140 continue
130 continue


end
