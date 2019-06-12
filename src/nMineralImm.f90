!>\file
!>Calculates the N mineralization and immobilization
!!@author Ali Asaadi
!!





subroutine nmineralimm(il1, il2, spinfast, soilcmas, nlitrmass, soilnmas, nh4_mass, &
                       no3_mass, c2nveg_litr, c2nveg_humus, ltrestep, screstep,     &
                       !--- input variables above this line
                       nmineralveg_litr, nmineralveg_humus, nimmobilveg_nh4,        &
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
real,dimension(ilg,iccp1)   :: nlitrmass       !<litter nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: soilnmas        !<soil organic nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: nh4_mass        !<ammonium (NH4+) mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: no3_mass        !<nitrate (NO3-) mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: ltrestep        !<litter c respiration rate for individual PFTs + bare (\f$kg C/m^2 day\f$)
real,dimension(ilg,iccp1)   :: screstep        !<soil c respiration rate for individual PFTs + bare (\f$kg C/m^2 day\f$)
real,dimension(ilg,iccp1)   :: c2nveg_litr     !<simulated C:N ratio for litter mass (\f$g C/g N\f$)
real,dimension(ilg,iccp1)   :: c2nveg_humus    !<simulated C:N ratio for humus mass (\f$g C/g N\f$)
real,dimension(ilg,iccp1)   :: soilcmas        !<soil carbon mass for individual PFTs + bare (\f$kg C/m^2\f$)

!----- outputs
real,intent(out),dimension(ilg,iccp1) :: nmineralveg_litr  !<N mineralization from litter pool (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,iccp1) :: nmineralveg_humus !<N mineralization from organic soil pool (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,iccp1) :: nimmobilveg_nh4   !<N immobilization from NH4+ pool to soilnmas (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,iccp1) :: nimmobilveg_no3   !<N immobilization from NO3- pool to soilnmas (\f$g N/m^2 day\f$)

!----- local variables
integer i,j
character(8) :: pftkind
real :: frac_of_nh4, frac_of_no3 !<fraction of NH4+ & NO3-
real,dimension(ilg,iccp1)   :: nlitrmass_in    !<incoming litter nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: nlitrmass_out   !<outgoing litter nitrogen mass after being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: soilnmas_in     !<incoming soil organic nitrogen mass before being uptaded (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: soilnmas_out    !<outgoing soil organic nitrogen mass after being uptaded (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: nh4_mass_in     !<incoming ammonium (NH4+) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: nh4_mass_out    !<outgoing ammonium (NH4+) pool after being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: no3_mass_in     !<incoming nitrate (NO3-) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)   :: no3_mass_out    !<outgoing nitrate (NO3-) pool after being updated (\f$g N/m^2\f$)

!------------------------------------------------------------------------------------------------------------------------

frac_of_nh4 = 0.0
frac_of_no3 = 0.0


do 100 i = il1, il2
   do 110 j = 1, iccp1
      nmineralveg_litr(i,j) = 0.0
      nmineralveg_humus(i,j)= 0.0
      nimmobilveg_nh4(i,j)  = 0.0
      nimmobilveg_no3(i,j)  = 0.0
      nlitrmass_in(i,j) = 0.0
      nlitrmass_out(i,j)= 0.0
      soilnmas_in(i,j)  = 0.0
      soilnmas_out(i,j) = 0.0
      nh4_mass_in(i,j)  = 0.0
      nh4_mass_out(i,j) = 0.0
      no3_mass_in(i,j)  = 0.0
      no3_mass_out(i,j) = 0.0
110 continue
100 continue

!----- Mineralization from N litter and humus pools to NH4+ pool is calculated using
!----  C loss through heterotrophic respiration.

do 120 i = il1, il2
   do 130 j = 1, iccp1

          if (c2nveg_litr(i,j).ne.0.0) then
              nmineralveg_litr(i,j) = 1000.*ltrestep(i,j)/c2nveg_litr(i,j)
          endif

          if (c2nveg_humus(i,j).ne.0.0) then
              nmineralveg_humus(i,j)= 1000.*screstep(i,j)/c2nveg_humus(i,j)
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

          if (nh4_mass(i,j)+no3_mass(i,j).ne.0.0) then
              frac_of_nh4=nh4_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j))
              frac_of_no3=no3_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j))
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


!--- Check mass conservation without actually updating the pools

do 160 j= 1, iccp1
   pftkind = pftlist(j)
   do 170 i = il1, il2

          if (nlitrmass(i,j).ne.0.0) then
              nlitrmass_in(i,j) = nlitrmass(i,j)
              nlitrmass_out(i,j)= nlitrmass_in(i,j)- nmineralveg_litr(i,j)
              if (abs(nlitrmass_in(i,j) - nlitrmass_out(i,j) - nmineralveg_litr(i,j)).gt.ntolerance) then
                 write(*,*)'imbalance in nlitrmass pool within the nmineralization subroutine at (i)=',i,'pft=',j
              endif
              if (nlitrmass_out(i,j).lt.0.0) then
                  write(*,*)'nlitrmass lt zero at i=',i,' for pft=',j
                  write(*,*)'nlitrmass_in      = ',nlitrmass_in(i,j)
                  write(*,*)'nlitrmas_out      = ',nlitrmass_out(i,j)
                  write(*,*)'nmineralveg_litr  = ',nmineralveg_litr(i,j)
                  call xit ('nmineralization',-300)
              endif
          endif

          if (soilnmas(i,j).ne.0.0 .and. spinfast.eq.1) then
              soilnmas_in(i,j)  =  soilnmas(i,j)
              soilnmas_out(i,j) =  soilnmas_in(i,j)+ nimmobilveg_nh4(i,j)   &
                                                   + nimmobilveg_no3(i,j)   &
                                                   - nmineralveg_humus(i,j)
              if (abs(soilnmas_in(i,j) - soilnmas_out(i,j) - nmineralveg_humus(i,j) &
                      + nimmobilveg_nh4(i,j) + nimmobilveg_no3(i,j)).gt.ntolerance) then
                 write(*,*)'imbalance in soilnmas pool within the nmineralization subroutine at (i)=',i,'pft=',j
              endif
              if (soilnmas_out(i,j).lt.0.0) then
                  write(*,*)'soilnmas lt zero at i=',i,' for pft=',j
                  write(*,*)'soilnmas_in      = ',soilnmas_in(i,j)
                  write(*,*)'soilnmas_out     = ',soilnmas_out(i,j)
                  write(*,*)'nmineralveg_humus= ',nmineralveg_humus(i,j)
                  write(*,*)'nimmobilveg_nh4  = ',nimmobilveg_nh4(i,j)
                  write(*,*)'nimmobilveg_no3  = ',nimmobilveg_no3(i,j)
                  call xit ('nmineralization',-400)
              endif
          endif

          if (nh4_mass(i,j).ne.0.0 .and. spinfast.eq.1) then
              nh4_mass_in(i,j) = nh4_mass(i,j)
              nh4_mass_out(i,j)= nh4_mass_in(i,j) + nmineralveg_litr(i,j)  &
                                                  + nmineralveg_humus(i,j) &
                                                  - nimmobilveg_nh4(i,j)
              if (abs(nh4_mass_in(i,j) - nh4_mass_out(i,j) + nmineralveg_litr(i,j)     &
                      + nmineralveg_humus(i,j) - nimmobilveg_nh4(i,j)).gt.ntolerance) then
                 write(*,*)'imbalance in nh4_mass pool within the nmineralization subroutine at (i)=',i,'pft=',j
              endif
              if (nh4_mass_out(i,j).lt.0.0) then
                  write(*,*)'nh4_mass lt zero at i=',i,' for pft=',j
                  write(*,*)'nh4_mass_in      = ',nh4_mass_in(i,j)
                  write(*,*)'nh4_mass_out     = ',nh4_mass_out(i,j)
                  write(*,*)'nmineralveg_litr = ',nmineralveg_litr(i,j)
                  write(*,*)'nmineralveg_humus= ',nmineralveg_humus(i,j)
                  write(*,*)'nimmobilveg_nh4  = ',nimmobilveg_nh4(i,j)
                  call xit ('nmineralization',-500)
              endif
          endif

          if (no3_mass(i,j).ne.0.0 .and. spinfast.eq.1) then
              no3_mass_in(i,j) = no3_mass(i,j)
              no3_mass_out(i,j)= no3_mass_in(i,j) - nimmobilveg_no3(i,j)
              if (abs(no3_mass_in(i,j) - no3_mass_out(i,j) - nimmobilveg_no3(i,j)).gt.ntolerance) then
                 write(*,*)'imbalance in no3_mass pool within the nmineralization subroutine at (i)=',i,'pft=',j
              endif
              if (no3_mass_out(i,j).lt.0.0) then
                  write(*,*)'no3_mass lt zero at i=',i,' for pft=',j
                  write(*,*)'no3_mass_in    = ',no3_mass_in(i,j)
                  write(*,*)'no3_mass_out   = ',no3_mass_out(i,j)
                  write(*,*)'nimmobilveg_no3= ',nimmobilveg_no3(i,j)
                  call xit ('nmineralization',-600)
              endif
          endif

170   continue
160   continue


end
