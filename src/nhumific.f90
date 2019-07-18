!>\file
!>Calculates the N humification flux N litter pool to N humus pool.
!!
!!@author Ali Asaadi
!!
!!N humification is simply calculated as C humification divided by the C:N ratio of the N litter pool.




subroutine nhumific(il1,       il2,      sort,       fcancmx,   &
                    spinfast,  deltat,   humtrsvg, c2nveg_litr, &
                   !--- input variables above this line         !
                    nlitrmass, soilnmas,                        &
                   !--- variables updated above this line
                    nhumtrsveg)
                   !--- output variables above this line

!-------------------------------------------------
! 26 April 2019: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, pftlist, ntolerance

implicit none

!ignd: number of soil layers
!icc : number of ctem pfts, currently 9
!ilg : number of grid cells in each latitude circle
!ican: number of class pfts, currently 4

!----- inputs
integer                                 :: il1            !<il1=1
integer                                 :: il2            !<il2=ilg (no. of grid cells in latitude circle)
integer                                 :: iday           !<day of year
integer,intent(in)                      :: spinfast       !<spinup factor for soil carbon & nitrogen pools
integer,dimension(icc)                  :: sort           !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real,intent(in)                         :: deltat         !<CTEM timestep in days
real,dimension(ilg,icc)                 :: fcancmx        !<max. fractional coverage of ctem's 9 pfts
real,intent(in),dimension(ilg,iccp1)    :: humtrsvg       !<c humification rate individual PFTs + bare (\f$kg c/m^2\f$)
real,intent(in),dimension(ilg,iccp1)    :: c2nveg_litr    !<simulated C:N ratio for litter mass (\f$g C/g N\f$)

!----- outputs
real,intent(out),dimension(ilg,iccp1)   :: nhumtrsveg     !<N humification for individual PFTs + bare (\f$g N/m^2 day\f$)

!----- updated vars
real,intent(inout),dimension(ilg,iccp1) :: nlitrmass      !<N litter mass for individual PFTs + bare (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,iccp1) :: soilnmas       !<N soil organic mass for individual PFTs + bare (\f$g N/m^2\f$)

!----- local variables
integer      :: i, j, use_spinfast
real         :: temp
character(8) :: pftkind
real,dimension(ilg,iccp1)  :: nlitrmass_in    !<incoming N litter mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)  :: soilnmas_in     !<incoming N soil organic mass before being updated (\f$g N/m^2\f$)

!-----
temp = 0.0
use_spinfast = 1

do 100 i = il1, il2
   do 110 j = 1, iccp1
      nhumtrsveg(i,j)   = 0.0
      nlitrmass_in(i,j) = 0.0
      soilnmas_in(i,j)  = 0.0
110 continue
100 continue

!N humification is simply calculated based on its counterpart in carbon cycle.
do 120 j= 1,icc
   do 130 i = il1, il2

      if (nlitrmass(i,j).ne.0.0 .and. fcancmx(i,j).gt.0.0 .and. c2nveg_litr(i,j).ne.0.0) then
         nhumtrsveg(i,j) = humtrsvg(i,j)*(deltat/963.62)*1000./c2nveg_litr(i,j)
         !nhumtrsveg(i,j) = max(0.0,min(nhumtrsveg(i,j) , nlitrmass(i,j)/real(spinfast)))
         nhumtrsveg(i,j) = max(0.0,min(nhumtrsveg(i,j) , nlitrmass(i,j)))
      endif

130 continue
120 continue

!do the bare ground, too
do 135 i = il1, il2
   if (nlitrmass(i,iccp1).ne.0.0 .and. c2nveg_litr(i,iccp1).ne.0.0) then
      nhumtrsveg(i,iccp1) = humtrsvg(i,iccp1)/c2nveg_litr(i,iccp1)
      !nhumtrsveg(i,iccp1) = max(0.0,min(nhumtrsveg(i,iccp1) , nlitrmass(i,iccp1)/real(spinfast)))
      nhumtrsveg(i,iccp1) = max(0.0,min(nhumtrsveg(i,iccp1) , nlitrmass(i,iccp1)))
   endif
135 continue



!-------------------------------------------------------------
!



!--- Updating pools and checking the mass conservation

do 140 j= 1, iccp1
   !---- Crops get harvested and spinfast>1 does not work for them. Therefore we make spinfast=1
   if (j.le.icc) then
     pftkind = pftlist(j)
     if (pftkind == 'CropC3 ' .or. pftkind == 'CropC4 ') then
        use_spinfast = 1
     else
        use_spinfast = spinfast
     endif
   endif

   do 150 i = il1, il2

      nlitrmass_in(i,j)= nlitrmass(i,j) !to check the balance
      soilnmas_in(i,j) = soilnmas(i,j)  !to check the balance

      !--- 1) nlitrmass

      nlitrmass(i,j)= nlitrmass(i,j) - real(use_spinfast)*nhumtrsveg(i,j)

      !adjusting outfluxes to prevent -ve nlitrmass(i,j)
      if (nlitrmass(i,j) .lt. 0.0) then
         write(*,*)'nlitrmass lt zero in nhumific.f90 at i=',i,' for pft=',j
         write(*,*)'nlitrmass(i,j)  = ',nlitrmass(i,j)
         write(*,*)'nhumtrsveg(i,j) = ',nhumtrsveg(i,j)
         write(*,*)'adjusting outfluxes to prevent -ve nlitrmass(i,j)'
         temp = real(use_spinfast)*nhumtrsveg(i,j)
         nhumtrsveg(i,j) = nhumtrsveg(i,j) - nhumtrsveg(i,j)*abs(nlitrmass(i,j)/temp)
         nlitrmass(i,j)  = 0.0
         temp = 0.0
      endif

      !checking mass conservation for nlitrmass(i,j)
      if ( (nlitrmass_in(i,j) - nlitrmass(i,j) - nhumtrsveg(i,j))    &
                                               .gt.  ntolerance      &
                                               .and. spinfast.eq.1) then
         write(*,*)'imbalance in nlitrmass pool within the nhumific subroutine &
                    at (i)=',i,'pft=',j
         call xit ('nhumific',-100)
      endif


      !--- 2) soilnmas

      soilnmas(i,j)= soilnmas(i,j) + real(spinfast)*nhumtrsveg(i,j)

      if (soilnmas(i,j) .lt. 0.0) then
         write(*,*)'soilnmas lt zero in nhumific.f90 at i=',i,' for pft=',j
         write(*,*)'soilnmas(i,j)  = ',soilnmas(i,j)
         write(*,*)'nhumtrsveg(i,j) = ',nhumtrsveg(i,j)
         call xit ('nhumific',-200)
      endif

      !checking mass conservation for soilnmas(i,j)
      if ( (soilnmas_in(i,j) - soilnmas(i,j) + nhumtrsveg(i,j)) &
                                      .gt.  ntolerance          &
                                      .and. spinfast.eq.1 ) then
         write(*,*)'imbalance in soilnmas pool within the nhumific subroutine &
                    at (i)=',i,'pft=',j
         call xit ('nhumific',-300)
      endif


! !if (j.eq.6 .and. nlitrmass(i,j).gt.10000) then
! write(*,*)'output from litter pool in nhumific.f90 -------------------- j= ',j
! write(*,*)'nlitrmass(i,j)  = ',nlitrmass(i,j)
! write(*,*)'nhumtrsveg(i,j) = ',nhumtrsveg(i,j)
! write(*,*)''
! !endif

150   continue
140   continue


end
