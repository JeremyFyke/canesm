!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Subroutine to calculate NH3 (ammonia) volatilization from the NH4+ (ammonium) pool.
!!
!!Following Behera et al. (2013) [Ammonia in the atmosphere: a review on emission sources, atmospheric chemistry and
!!deposition on terrestrial bodies. Environ Sci Pollut Res(2013)20:8092-8131], the instantaneous rate of NH3 loss is
!!calculated as \f$nvol(i,j)=K_b(\chi-NH3atm)\f$ (gN/m2s) where \f$K_b=1/(r_a+r_b)\f$ (ms^{-1}) is a bulk transfer coefficient,
!!\chi is concentration of NH3 in the air at the soil/plant-air interface and NH3atm is the concentration of NH3 in the free
!!atmosphere. \f$r_a (sm^{-1})\f$ is aerodynamic resistance in the turbulent boundary layer estimated as \f$1./CFLUX_GA\f$.
!!\f$r_b (sm^{-1})\f$ is the resistance of the laminar boundary layer calculated as \f$r_b=6.2*(ustar^-0.67)\f$ following
!!Eq. (10) in Sommer et al. (2004): Ammonia emission from mineral fertilizers and fertilized crops. Adv Agron 82:557-622.
!!Note: the above estimation of r_b is a bit old (dating back to 1972) and might need to be updated.
!!\f$\chi\f$ is calculated as \f$\chi=NH_{3L}*10^{1477.7/T-1.69}\f$ from Eq. (6) in Behera et al. (2013).
!!\f$NH_{3L}=TAN/(1+10^{0.09018+2729.92/T-PH})\f$ following Eq. (5) in Behera et al. (2013) where TAN indicates the
!!concentration of total ammoniacal nitrogen (TAN, here NH4+ pool) and NH3L is the concentration of NH3 in the solution.




subroutine volatilnh3(il1, il2, spinfast, tbar, CFLUX_GA,   &
                      USTARBS_GA, soilPH,                   &
                      !---input variables above this line
                      nh4_mass,                             &
                      !--- variables updated above this line
                      nvolveg)
                      !---output variables above this line
!------------------------------------------------------------------
! 27 Aug 2018: A. Asaadi


use ctem_params, only : ilg, ignd, icc, pftlist, iccp1, nh3atm, nvol_coeff, ntolerance

implicit none

!ignd: Number of soil layers
!icc : Number of ctem PFTs, currently 9
!ilg : Number of grid cells in each latitude circle

!----- inputs

integer,intent(in)                   :: il1         !<il1=1
integer,intent(in)                   :: il2         !<il2=ilg (no. of grid cells in latitude circle)
integer,intent(in)                   :: spinfast    !<spinup factor for soil carbon & nitrogen pools
real,dimension(ilg,ignd),intent(in)  :: tbar        !<soil temperature, k
real,dimension(ilg),intent(in)       :: soilPH      !<soil PH at its first 4.5 cm layer, should be multiplied by 0.1
real,dimension(ilg),intent(in)       :: CFLUX_GA    !<aerodynamic conductance (\f$[m s^{-1} ]\f$), inverse of boundary layer aerodynamic resistance (ra)
real,dimension(ilg),intent(in)       :: USTARBS_GA  !<friction velocity \f$[m s^{-1} ]\f$

!----- updated vars
real,dimension(ilg,iccp1),intent(inout) :: nh4_mass    !<ammonium (NH4+) pool for individual 9 pfts + bare (\f$g N/m^2\f$)

!----- outputs

real,dimension(ilg,iccp1),intent(out)   :: nvolveg   !<nitrogen volatilization loss from the nh4_mass (i.e., ammonium) pool (\f$g N/m^2s\f$)

!----- local variables
integer i,j,temp
character(8) :: pftkind
real,dimension(ilg,iccp1)  :: nh3l         !<concentration of NH3 at the soil surface (\f$g N m^{-3}\f$)
real,dimension(ilg,iccp1)  :: chi          !<concentration of NH3 at the soil/plant-air interface (\f$g N m^{-3}\f$)
real,dimension(ilg)        :: rb           !<resistance of the laminar boundary layer (\f$sm^-1\f$)
real,dimension(ilg)        :: ra           !<aerodynamic resistance of the turbulent boundary layer (\f$sm^-1\f$)
real,dimension(ilg,iccp1)  :: nh4_mass_in  !<incoming ammonium (NH4+) pool before getting updated (\f$g N/m^2\f$)

!-----
temp = 0.0

do 80 i = il1, il2
 do 90 j= 1, iccp1
     nvolveg(i,j)     = 0.0
     nh4_mass_in(i,j) = 0.0
90 continue
80 continue


do 100 j= 1, iccp1
   if (j.le.icc) then
     pftkind = pftlist(j)
   endif
   do 110 i = il1, il2
      rb(i)= 6.2*USTARBS_GA(i)**(-0.67)
      ra(i)= CFLUX_GA(i)**(-1.)
      nh3l(i,j) = nh4_mass(i,j)/(1.+10.**(0.09018+(2729.92/tbar(i,1))-soilPH(i)))
      chi(i,j)  = nh3l(i,j)*10.**((1477.7/tbar(i,1))-1.69)

      if (ra(i)+rb(i).gt.0.0) then
         nvolveg(i,j) = nvol_coeff*(1./(ra(i)+rb(i)))*(chi(i,j)-nh3atm)
         nvolveg(i,j) = min(max(nvolveg(i,j),0.),nh4_mass(i,j))

         !More N would be available for dcd-trees compare to other pfts, Decreasing N emissions for dcd-trees
         !will increase their associated inorganic pool sizes and therefore their nVeg pool sizes, leading to
         !higher gpp
         if (j.le.icc .and. (pftkind == 'BdlDCoTr' .or. pftkind == 'BdlDDrTr' .or. pftkind == 'NdlDcTr ')) then
           nvolveg(i,j) = 0.2*nvol_coeff*(1./(ra(i)+rb(i)))*(chi(i,j)-nh3atm)
           nvolveg(i,j) = min(max(nvolveg(i,j),0.),nh4_mass(i,j))
         endif

      else
         nvolveg(i,j) = 0.0
      endif

      !-----Updating pools and checking the mass conservation

      nh4_mass_in(i,j) = nh4_mass(i,j)  !to check the balance
      nh4_mass(i,j)    = nh4_mass(i,j) - real(spinfast)*nvolveg(i,j)

      !adjusting outfluxes to prevent -ve nh4_mass(i,j)
      if (nh4_mass(i,j) .lt. 0.0) then
          write(*,*)'nh4_mass lt zero in nvolatil.f90 at i=',i,' for pft=',j,''
          write(*,*)'nh4_mass(i,j) = ',nh4_mass(i,j)
          write(*,*)'nvolveg(i,j)  = ',nvolveg(i,j)
          write(*,*)'adjusting nvolveg(i,j) outflux to prevent -ve nh4_mass(i,j)'
          temp = real(spinfast)*nvolveg(i,j)
          nvolveg(i,j) = nvolveg(i,j) - nvolveg(i,j)*abs(nh4_mass(i,j))/temp
          nh4_mass(i,j)= 0.0
          temp = 0.0
      endif

      !checking mass conservation for nh4_mass(i,j)
      if ( (nh4_mass_in(i,j)-nh4_mass(i,j)-real(spinfast)*nvolveg(i,j)) .gt. ntolerance &
           .and. spinfast.eq.1) then
           write(*,*)'imbalance in NH4+ pool within the volatilization subroutine at (i)=',i,'pft=',j  !j=10 is bareground
           call xit ('nvolatil',-100)
      endif

110 continue
100 continue

end
