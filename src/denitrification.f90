!> \file
!! Calculate nitrification.
!> @author A. Asaadi
!!
!! Denitrification has been formulated as \f$Denitveg(i,j)=mu_{denit}*f_{denit,sw}(i)*f_{denit,T}(i,j)*no3_mass(i,j)\f$.
!! Other studies (e.g., Lin et al. (2000) [Modelling a global biogeochemical nitrogen cycle...,Ecological Modelling, p89-110],
!! and Huang et al. (2011) [Analysis of nitrogen controls on carbon and water exchanges...,Ecological Modelling, p3743-3760])
!! have been also used a similar approach though with different forms of functions.
!! Here, (\f$f_{denit,T}(i,j)\f$) is a Q10 temperature function, (\f$f_{denit,sw}(i)\f$) is a function of soil water content,
!! and \f$no3_mass(i,j)\f$ is available nitrate concentration (i.e., NO3- pool).

!! The parameter \f$mu_{denit}(day^{-1})\f$ represents the constant rate of denitrification which is determined by model
!! calibration.
!!
!! Similar to what has been done before in the subroutine "hetres_mod.f90", \f$f_{denit,T}=Q10**((T-T_{opt,denit})/10)\f$
!! as a Q10 function where \f$ Q10=1.44+0.56*tanh[0.075(46.0-T)]\f$ [see Eq. (6) in Melton, Shrestha, and Arora, 2015:
!! The influence of soils on heterotrophic respiration ...]. Soil temperature has been averaged over the upper soil
!! layers above nitdenitdpth.
!! As in Xu-Ri and Prentice (2008) [Terrestrial nitrogen cycle simulation with a dynamic global vegetation model],
!! denitrification is assumed to only occur in anaerobic microsites within the top 50 cm soil layer.
!! The optimum temperature for denitrification (\f$T_{opt,denit}\f$) is set to 22.5 C following Li et al. (2000) [A process
!! -oriented model of N2O and NO emissions from forest soils:1.Model development. J. of Geophysical Res., p4369-4384].
!!
!! The function \f$f_{nit,sw}(i) = 1.-tanh(2.5*((1-soilwavg(i))/(1.-denitswthrsh))**2)\f$ has been chosen to resemble Fig. (5)
!! in Porporato et al. (2003) [Hydrologic controls on soil carbon and nitrogen cycles. I. Modeling scheme. Adv. in Water
!! Resources, p45-58]. soilwavg has been also averaged over the upper soil layers above nitdenitdpth.
!!


subroutine denitrific(il1, il2, spinfast, zbotw, isand, tbar, thliq, & ! In
                      THFC, THLW, solctempavg, no_nitveg, n2o_nitveg, & ! In
                      no3_mass, & ! In/Out
                      no_denitveg, n2o_denitveg, n2_denitveg, denitveg) ! Out


  use classicParams, only : ilg, ignd, icc, iccp1, mu_denit, &
                            topt_denit, ntolerance, tanhq10, &
                            denitswthrsh, nitdenitdpth, &
                            mu_no_denit, mu_n2o_denit, ctempfts

  implicit none

  integer,intent(in) :: il1        !< il1=1
  integer,intent(in) :: il2        !< il2=ilg (no. of grid cells in latitude circle)
  integer,intent(in) :: spinfast   !< spinup factor for soil carbon & nitrogen pools.
  integer,intent(in),dimension(ilg,ignd) :: isand        !< flag for bedrock or ice in a soil layer
  integer,dimension(icc) :: sort                         !< index for correspondence between 9 pfts and the 12 values in parameters vectors
  real,intent(in),dimension(ilg,ignd) :: tbar            !< soil temperature, k
  real,intent(in),dimension(ilg,ignd) :: thliq           !< liquid moisture content of soil layers \f$[m^3 m^{-3} ]\f$
  real,intent(in),dimension(ilg,ignd) :: zbotw           !< bottom of soil layers
  real,intent(in),dimension(ilg,ignd) :: THLW            !< wilting point soil moisture content
  real,intent(in),dimension(ilg,ignd) :: THFC            !< field capacity soil moisture content
  real,intent(in),dimension(ilg,iccp1) :: no_nitveg      !< nitrification-induced NO loss for individual pfts + bare (\f$g N/m^2 day\f$)
  real,intent(in),dimension(ilg,iccp1) :: n2o_nitveg     !< nitrification-induced N2O loss for individual pfts + bare (\f$g N/m^2 day\f$)
  real,intent(in),dimension(ilg,iccp1) :: solctempavg    !< soil carbon pool temperature (K) averaged over the soil layers above nitdenitdpth
  real,intent(inout),dimension(ilg,iccp1) :: no3_mass    !< nitrate (NO3-) pool for individual pfts + bare (\f$g N/m^2\f$)
  real,intent(out),dimension(ilg,iccp1) :: n2_denitveg   !< N2 loss through denitrification (\f$g N/m^2 day\f$) for individual PFTs + bareground
  real,intent(out),dimension(ilg,iccp1) :: denitveg      !< denitrification outflux from no3_mass pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
  real,intent(out),dimension(ilg,iccp1) :: no_denitveg   !< NO loss (for individual pfts + bare) through denitrification (\f$g N/m^2 day\f$)
  real,intent(out),dimension(ilg,iccp1) :: n2o_denitveg  !< N2O loss (for individual pfts + bare) through denitrification (\f$g N/m^2 day\f$)

  ! local variables
  integer :: i, j, k
  integer,dimension(ignd) :: ntsl           !< number of upper soil layers to be averaged
  real,dimension(ilg,iccp1) :: soilcq10     !< temperature dependent Q10 function in the form of a hyperbolic tan function
  real,dimension(ilg,iccp1) :: tempq10s     !< soil temperature used in the Q10 function (C)
  real,dimension(ilg,iccp1) :: fdenit_t     !< function of avg. (over the soil layers above nitdenitdpth) soil temperature: fdenit(T)=Q10**((T-22.5)/10)
  real,dimension(ilg) :: fdenit_sw          !< function of avg. (over the soil layers above nitdenitdpth) soil water content
  real,dimension(ilg,ignd) :: soilw         !< soil wetness: soilw=(thliq-THLW)/(THFC-THLW)
  real,dimension(ilg) :: soilwavg           !< soilw averaged over soil layers above nitdenitdpth
  real,dimension(ilg,iccp1) :: no3_mass_in  !< incoming nitrate (NO3-) pool before being updated (\f$g N/m^2\f$)
  real :: temp

  !
  temp = 0.0

  do i = il1,il2
       fdenit_sw(i) = 0.0
       ntsl(i) = 0
       soilwavg(i) = 0.0
    do k = 1,ignd
       soilw(i,k) = 0.0
    end do ! loop 110 
    do j = 1,iccp1
       denitveg(i,j) = 0.0
       no_denitveg(i,j) = 0.0
       n2o_denitveg(i,j) = 0.0
       n2_denitveg(i,j) = 0.0
       fdenit_t(i,j) = 0.0
       no3_mass_in(i,j) = 0.0
       tempq10s(i,j) = 0.0
       soilcq10(i,j) = 0.0
    end do ! loop 120
  end do ! loop 100


  !> Number of top soil layers used to calculate averaged tbar.
  do k = 1,ignd-1
   do i = il1,il2
      if (nitdenitdpth > zbotw(i,k) .and. nitdenitdpth <= zbotw(i,k+1)) ntsl(i) = k
   end do ! loop 140
  end do ! loop 130

  !> Temperature function averaged over the soil layers above nitdenitdpth
  ! same soil depth (nitdenitdpth) is used in the nitrification subroutine,
  ! so no need to recalculate the solctempavg.
  do j = 1,iccp1
   do i = il1,il2
      tempq10s(i,j) = solctempavg(i,j) - 273.16
      soilcq10(i,j) = tanhq10(1) + tanhq10(2) * &
                      (tanh(tanhq10(3) * (tanhq10(4) - tempq10s(i,j))))
      fdenit_t(i,j) = soilcq10(i,j)**((solctempavg(i,j) - 273.16 - topt_denit) / 10.)
   end do ! loop 160
  end do ! loop 150

  !> Soil moisture function averaged over the soil layers above nitdenitdpth
  do i = il1,il2
    do k = 1,ignd
      if (isand(i,k) /= -4 .and. isand(i,k) /= -3) then !exclude glacier & bedrock
         soilw(i,k) = (thliq(i,k) - THLW(i,k)) / (THFC(i,k) - THLW(i,k))
         soilw(i,k) = max(0.,min(1., soilw(i,k)))
      endif
    end do ! loop 180
       soilwavg(i) = sum(soilw(i,1:ntsl(i))) / ntsl(i)
       fdenit_sw(i) = 1.-tanh(2.5* ((1 - soilwavg(i)) / (1. - denitswthrsh))**2)
  end do ! loop 170

  !> Denitrification losses (N2, N2O, and NO)
  do i = il1,il2
    do j = 1,icc
      ! individual PTFs
      denitveg(i,j) = mu_denit * fdenit_t(i,j) * fdenit_sw(i) * no3_mass(i,j) ! total denitrifcation

      if (denitveg(i,j) < 0.0) then
         write(*,*)'denitveg lt zero at i=',i,' for pft=',j
         write(*,*)'denitveg = ',denitveg(i,j)
         call errorHandler('denitrification', - 1)
      end if
      no_denitveg(i,j) = mu_no_denit * denitveg(i,j)   ! NO loss
      n2o_denitveg(i,j) = mu_n2o_denit * denitveg(i,j) ! N2O loss
      n2_denitveg(i,j) = denitveg(i,j) - no_denitveg(i,j) - n2o_denitveg(i,j)  ! N2 loss

    end do ! loop 200
    ! bare gorund
    denitveg(i,iccp1) = mu_denit * fdenit_t(i,iccp1) * fdenit_sw(i) * no3_mass(i,iccp1)

    if (denitveg(i,iccp1) < 0.0) then
       write(*,*)'denitveg lt zero at i=',i,' for pft=',iccp1
       write(*,*)'denitveg = ',denitveg(i,iccp1)
       call errorHandler('denitrification', - 2)
    end if

    no_denitveg(i,iccp1) = mu_no_denit * denitveg(i,iccp1)
    n2o_denitveg(i,iccp1) = mu_n2o_denit * denitveg(i,iccp1)
    n2_denitveg(i,iccp1) = denitveg(i,iccp1) - no_denitveg(i,iccp1) - n2o_denitveg(i,iccp1) !subtracting NO & N2O losses

  end do ! loop 190

  !> Updating pools and checking the mass conservation
  do j = 1,iccp1
     do i = il1,il2

        no3_mass_in(i,j) = no3_mass(i,j)  !to check the balance
        no3_mass(i,j) = no3_mass_in(i,j) - real(spinfast) * denitveg(i,j)

        !! Adjusting outfluxes to prevent negative no3_mass(i,j)
        if (no3_mass(i,j) < 0.0) then
           write(*,*)'no3_mass lt zero in denitrification.f90 at i=',i,' for pft=',j
           write(*,*)'no3_mass(i,j) = ',no3_mass(i,j)
           write(*,*)'denitveg(i,j) = ',denitveg(i,j)
           write(*,*)'adjusting outfluxes to prevent negative no3_mass(i,j)'
           temp = real(spinfast) * denitveg(i,j)
           denitveg(i,j) = denitveg(i,j) - denitveg(i,j) * abs(no3_mass(i,j) / temp)
           no3_mass(i,j) = 0.0
           temp = 0.0
        end if

        !! Checking mass conservation for no3_mass(i,j)
        if ( (no3_mass_in(i,j) - no3_mass(i,j) - real(spinfast) * denitveg(i,j)) &
                                          >  ntolerance .and. spinfast == 1 ) then
           write(*,*)'imbalance in nitrate pool in denitrification  &
                      subroutine at (i)=',i,'pft=',j  !j=10 is bareground
           call errorHandler('denitrification', - 3)
        end if

     end do ! loop 220
  end do ! loop 210

  return
end subroutine denitrific
