!>\file
!>Calculates the N mineralization and immobilization
!!@author Ali Asaadi
!!





subroutine nmineralimm(il1, il2, spinfast,  soilcmas,  c2nveg_litr, c2nveg_humus, &
                       ltrestep, screstep, litrmass,                              &
                       !--- input variables above this line                       !
                       nlitrmass, soilnmas, nh4_mass, no3_mass,                   &
                       !--- variables updated above this line                     !
                       nmineralveg_litr, nmineralveg_humus, nimmobilveg_nh4,      &
                       nimmobilveg_no3)
                       !--- output variables above this line

!-------------------------------------------------
! 04 March 2019: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, pftlist, ntolerance, const_c2n_humus

implicit none

!ignd: number of soil layers
!icc : number of ctem pfts, currently 9
!ilg : number of grid cells in each latitude circle
!ican: number of class pfts, currently 4

!----- inputs
integer                     :: il1             !<il1=1
integer                     :: il2             !<il2=ilg (no. of grid cells in latitude circle)
integer,intent(in)          :: spinfast        !<spinup factor for soil carbon & nitrogen pools
real,dimension(ilg,iccp1)   :: ltrestep        !<litter c respiration rate for individual PFTs + bare (\f$kg C/m^2 day\f$)
real,dimension(ilg,iccp1)   :: screstep        !<soil c respiration rate for individual PFTs + bare (\f$kg C/m^2 day\f$)
real,dimension(ilg,iccp1)   :: c2nveg_litr     !<simulated C:N ratio for litter mass (\f$g C/g N\f$)
real,dimension(ilg,iccp1)   :: c2nveg_humus    !<simulated C:N ratio for humus mass (\f$g C/g N\f$)
real,dimension(ilg,iccp1)   :: soilcmas        !<soil carbon mass for individual PFTs + bare (\f$kg C/m^2\f$)
real,dimension(ilg,iccp1)   :: litrmass        !<litter carbon mass for individual PFTs + bare (\f$kg c/m^2\f$)

!----- outputs
real,intent(out),dimension(ilg,iccp1)   :: nmineralveg_litr  !<N mineralization from litter pool (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,iccp1)   :: nmineralveg_humus !<N mineralization from organic soil pool (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,iccp1)   :: nimmobilveg_nh4   !<N immobilization from NH4+ pool to soilnmas (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,iccp1)   :: nimmobilveg_no3   !<N immobilization from NO3- pool to soilnmas (\f$g N/m^2 day\f$)

!----- updated vars
real,intent(inout),dimension(ilg,iccp1) :: nlitrmass         !<litter nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,iccp1) :: soilnmas          !<soil organic nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,iccp1) :: nh4_mass          !<ammonium (NH4+) mass for individual PFTs + bare (\f$g N/m^2\f$)
real,intent(inout),dimension(ilg,iccp1) :: no3_mass          !<nitrate (NO3-) mass for individual PFTs + bare (\f$g N/m^2\f$)

!----- local variables
integer i, j, use_spinfast
character(8) :: pftkind
real :: frac_of_nh4, frac_of_no3 !<fractions of NH4+ & NO3-
real :: temp
real,dimension(ilg,iccp1)   :: nlitrmass_in    !<incoming litter nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: soilnmas_in     !<incoming soil organic nitrogen mass before being uptaded (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: nh4_mass_in     !<incoming ammonium (NH4+) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: no3_mass_in     !<incoming nitrate (NO3-) pool before being updated (\f$g N/m^2\f$)

!------------------------------------------------------------------------------------------------------------------------
temp = 0.0
frac_of_nh4 = 0.0
frac_of_no3 = 0.0
use_spinfast= 1

do 100 i = il1, il2
   do 110 j = 1, iccp1
      nmineralveg_litr(i,j) = 0.0
      nmineralveg_humus(i,j)= 0.0
      nimmobilveg_nh4(i,j)  = 0.0
      nimmobilveg_no3(i,j)  = 0.0
      nlitrmass_in(i,j) = 0.0
      soilnmas_in(i,j)  = 0.0
      nh4_mass_in(i,j)  = 0.0
      no3_mass_in(i,j)  = 0.0
110 continue
100 continue

!----- Mineralization from N litter and humus pools to NH4+ pool is calculated using
!----  C loss through heterotrophic respiration.

do 120 i = il1, il2
   do 130 j = 1, iccp1

          if (c2nveg_litr(i,j).ne.0.0) then
              nmineralveg_litr(i,j) = 1000.*ltrestep(i,j)/c2nveg_litr(i,j)
              ! write(*,*)'in nmineral--------------------------- j= ',j
              ! write(*,*)'nmineralveg_litr(i,j)= ',nmineralveg_litr(i,j)
              ! write(*,*)'c2nveg_litr1(i,j)    = ',c2nveg_litr(i,j)
              ! write(*,*)'ltrestep(i,j)        = ',ltrestep(i,j)
          endif

          if (c2nveg_humus(i,j).ne.0.0) then
              nmineralveg_humus(i,j)= 1000.*screstep(i,j)/c2nveg_humus(i,j)
              ! write(*,*)'nmineralveg_humus(i,j)= ',nmineralveg_humus(i,j)
              ! write(*,*)'c2nveg_humus1(i,j)    = ',c2nveg_humus(i,j)
              ! write(*,*)'screstep(i,j)         = ',screstep(i,j)
              ! write(*,*)''
          endif

          !we may not need the following two lines when we complete the N cycle and adjust all the fluxes/pools
          nmineralveg_litr(i,j) = min(nmineralveg_litr(i,j),nlitrmass(i,j))
          nmineralveg_humus(i,j)= min(nmineralveg_humus(i,j),soilnmas(i,j))

          if (nmineralveg_litr(i,j).lt.0.0)then
              write(*,*)'nmineralveg_litr lt zero at i=',i,' for pft=',j
              write(*,*)'nmineralveg_litr(i,j) = ',nmineralveg_litr(i,j)
              call xit ('nmineralization',-100)
          endif
          if (nmineralveg_humus(i,j).lt.0.0)then
              write(*,*)'nmineralveg_humus lt zero at i=',i,' for pft=',j
              write(*,*)'nmineralveg_humus(i,j) = ',nmineralveg_humus(i,j)
              call xit ('nmineralization',-200)
          endif

130 continue
120 continue

!----- N immobilization from NH4+ & NO3- pools to soil organic pool is calculated using
!----  organic soil C mass.

do 140 i = il1, il2
   do 150 j = 1, iccp1
          if (j.le.icc) pftkind = pftlist(j)
          if (nh4_mass(i,j)+no3_mass(i,j).ne.0.0) then
              frac_of_nh4 = nh4_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j))
              frac_of_no3 = no3_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j))
              nimmobilveg_nh4(i,j) = ( (1000.*soilcmas(i,j)/const_c2n_humus)-soilnmas(i,j) ) *frac_of_nh4
              nimmobilveg_no3(i,j) = ( (1000.*soilcmas(i,j)/const_c2n_humus)-soilnmas(i,j) ) *frac_of_no3
              nimmobilveg_nh4(i,j) = max (nimmobilveg_nh4(i,j), 0.0)
              nimmobilveg_no3(i,j) = max (nimmobilveg_no3(i,j), 0.0)

              !we may not need the following two lines when we complete the N cycle and adjust all the fluxes/pools
              nimmobilveg_nh4(i,j) = min(nimmobilveg_nh4(i,j),0.5*nh4_mass(i,j))
              nimmobilveg_no3(i,j) = min(nimmobilveg_no3(i,j),0.5*no3_mass(i,j))

          endif

150 continue
140 continue


!--- Updating pools and checking the mass conservation

do 160 j= 1, iccp1
   !---- Crops get harvested and spinfast>1 does not work for them. Therefore we make spinfast=1
   if (j.le.icc) then
     pftkind = pftlist(j)
     if (pftkind == 'CropC3 ' .or. pftkind == 'CropC4 ') then
        use_spinfast = 1
     else
        use_spinfast = spinfast
     endif
   endif



   do 170 i = il1, il2

     nh4_mass_in(i,j) = nh4_mass(i,j)  !to check the balance
     no3_mass_in(i,j) = no3_mass(i,j)  !to check the balance
     nlitrmass_in(i,j)= nlitrmass(i,j) !to check the balance
     soilnmas_in(i,j) = soilnmas(i,j)  !to check the balance

     !--- 1) nh4_mass

     nh4_mass(i,j)= nh4_mass(i,j) + real(spinfast)*(  nmineralveg_litr(i,j)  &
                                                    + nmineralveg_humus(i,j) &
                                                    - nimmobilveg_nh4(i,j))

     !adjusting outfluxes to prevent -ve nh4_mass(i,j)
     if (nh4_mass(i,j) .lt. 0.0) then
        ! write(*,*)'nh4_mass lt zero in nMineralImm.f90 at i=',i,' for pft=',j
        ! write(*,*)'nh4_mass(i,j)         = ',nh4_mass(i,j)
        ! write(*,*)'nmineralveg_litr(i,j) = ',nmineralveg_litr(i,j)
        ! write(*,*)'nmineralveg_humus(i,j)= ',nmineralveg_humus(i,j)
        ! write(*,*)'nimmobilveg_nh4(i,j)  = ',nimmobilveg_nh4(i,j)
        ! write(*,*)'adjusting outfluxes to prevent -ve nh4_mass(i,j)'
        temp = real(spinfast)*nimmobilveg_nh4(i,j)
        nimmobilveg_nh4(i,j) = nimmobilveg_nh4(i,j) - nimmobilveg_nh4(i,j)*abs(nh4_mass(i,j)/temp)
        nh4_mass(i,j) = 0.0
        temp = 0.0
     endif

    !checking mass conservation for nh4_mass(i,j)
     if ( (nh4_mass_in(i,j) - nh4_mass(i,j) + nmineralveg_litr(i,j)   &
                                            + nmineralveg_humus(i,j)  &
                                            - nimmobilveg_nh4(i,j))   &
                                            .gt.  ntolerance          &
                                            .and. spinfast.eq.1 ) then
        write(*,*)'imbalance in nh4_mass pool within the nMineralImm subroutine at (i)=',i,'pft=',j
        call xit ('nmineralization',-300)
     endif


     !--- 2) no3_mass

     no3_mass(i,j)= no3_mass(i,j) - real(spinfast)*nimmobilveg_no3(i,j)

     !adjusting outfluxes to prevent -ve no3_mass(i,j)
     if (no3_mass(i,j) .lt. 0.0) then
        ! write(*,*)'no3_mass lt zero in nMineralImm.f90 at i=',i,' for pft=',j
        ! write(*,*)'no3_mass(i,j)         = ',no3_mass(i,j)
        ! write(*,*)'nimmobilveg_no3(i,j)  = ',nimmobilveg_no3(i,j)
        ! write(*,*)'adjusting outfluxes to prevent -ve no3_mass(i,j)'
        temp = real(spinfast)*nimmobilveg_no3(i,j)
        nimmobilveg_no3(i,j) = nimmobilveg_no3(i,j) - nimmobilveg_no3(i,j)*abs(no3_mass(i,j)/temp)
        no3_mass(i,j) = 0.0
        temp = 0.0
     endif

     !checking mass conservation for no3_mass(i,j)
     if ( (no3_mass_in(i,j) - no3_mass(i,j) - nimmobilveg_no3(i,j))  &
                                            .gt.  ntolerance         &
                                            .and. spinfast.eq.1) then
        write(*,*)'imbalance in no3_mass pool within the nMineralImm subroutine at (i)=',i,'pft=',j
        call xit ('nmineralization',-400)
     endif


     !--- 3) nlitrmass

     nlitrmass(i,j)= nlitrmass(i,j) - real(use_spinfast)*nmineralveg_litr(i,j)

     ! if (spinfast.gt.1 .and. nlitrmass(i,j).lt.0.0 .and. abs(nlitrmass(i,j)).lt.1.E-15) then
     !    nlitrmass(i,j)= 0.0
     ! endif

     !adjusting outfluxes to prevent -ve nlitrmass(i,j)
     if (nlitrmass(i,j) .lt. 0.0) then
        ! write(*,*)'nlitrmass lt zero in nMineralImm.f90 at i=',i,' for pft=',j
        ! write(*,*)'nlitrmass(i,j)        = ',nlitrmass(i,j)
        ! write(*,*)'nmineralveg_litr(i,j) = ',nmineralveg_litr(i,j)
        ! write(*,*)'adjusting outfluxes to prevent -ve nlitrmass(i,j)'
        temp = real(use_spinfast)*nmineralveg_litr(i,j)
        nmineralveg_litr(i,j) = nmineralveg_litr(i,j) - nmineralveg_litr(i,j)*abs(nlitrmass(i,j)/temp)
        nlitrmass(i,j) = 0.0
        temp = 0.0
     endif

     !checking mass conservation for nlitrmass(i,j)
     if ( (nlitrmass_in(i,j) - nlitrmass(i,j) - nmineralveg_litr(i,j))  &
                                              .gt.  ntolerance          &
                                              .and. spinfast.eq.1 ) then
        write(*,*)'imbalance in nlitrmass pool within the nMineralImm subroutine at (i)=',i,'pft=',j
        call xit ('nmineralization',-500)
     endif


     !--- 4) soilnmas

     soilnmas(i,j)= soilnmas(i,j) + real(spinfast)*(- nmineralveg_humus(i,j) &
                                                    + nimmobilveg_nh4(i,j)   &
                                                    + nimmobilveg_no3(i,j))

     !adjusting outfluxes to prevent -ve soilnmas(i,j)
     if (soilnmas(i,j) .lt. 0.0) then
        ! write(*,*)'soilnmas lt zero in nMineralImm.f90 at i=',i,' for pft=',j
        ! write(*,*)'soilnmas(i,j)         = ',soilnmas(i,j)
        ! write(*,*)'nmineralveg_humus(i,j)= ',nmineralveg_humus(i,j)
        ! write(*,*)'nimmobilveg_nh4(i,j)  = ',nimmobilveg_nh4(i,j)
        ! write(*,*)'nimmobilveg_no3(i,j)  = ',nimmobilveg_no3(i,j)
        ! write(*,*)'adjusting outfluxes to prevent -ve soilnmas(i,j)'
        temp = real(spinfast)*nmineralveg_humus(i,j)
        nmineralveg_humus(i,j) = nmineralveg_humus(i,j) - nmineralveg_humus(i,j)*abs(soilnmas(i,j)/temp)
        soilnmas(i,j) = 0.0
        temp = 0.0
     endif

     !checking mass conservation for soilnmas(i,j)
     if ( (soilnmas_in(i,j) - soilnmas(i,j) - nmineralveg_humus(i,j) &
                                            + nimmobilveg_nh4(i,j)   &
                                            + nimmobilveg_no3(i,j))  &
                                            .gt. ntolerance          &
                                            .and. spinfast.eq.1 ) then
        write(*,*)'imbalance in soilnmas pool within the nMineralImm subroutine &
                   at (i)=',i,'pft=',j
        call xit ('nmineralization',-600)
     endif



! !if (j.eq.6 .and. nlitrmass(i,j).gt.10000) then
! write(*,*)'output from litter pool in nMineralImm.f90 -------------------- j= ',j
! write(*,*)'nlitrmass(i,j)        = ',nlitrmass(i,j)
! write(*,*)'nmineralveg_litr(i,j) = ',nmineralveg_litr(i,j)
! write(*,*)''
! !read(*,*)
! !endif



170   continue
160   continue


end
