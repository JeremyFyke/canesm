!> \file
!! Calculates natural and anthropogenic biological nitrogen fixation (BNF)
!> @author A. Asaadi

!! This subroutine calculates natural and anthropogenic biological nitrogen fixation (BNF)
!! defined as a function of soil temperature and moisture: \f$BNF=coeff*f_{bnf,T}(i,j)*f_{bnf,sw}(i)\f$
!! (in g.N/m2.s; m2 of gridcell area) where \f$f_{bnf,sw}(i)=(thliq-THLW)/(THFC-THLW)\f$ and
!! \f$f_{bnf,T}(i,j)=Q10**((T-T_{opt,bnf})/10)\f$. Q10=2 and T indicates soil temperature in degree celsius,
!! relative to 25 C so that every 10 C above 25 doubles fbnf_t and every 10 C below that makes fbnf_t half.
!! soil temperature has been averaged over the upper soil layers above bnfdpth.
!! Field capacity and wilting point soil moisture contents are calculated in the allocate.f subroutine.
!! Wilting point corresponds to matric potential of 150 m. Field capacity corresponds to hydarulic
!! conductivity of 0.10 mm/day -> 1.157x1e-09 m/s
!! The soil moisture function has been also averaged over the upper soil layers above bnfdpth.



subroutine bnfix(il1, il2, spinfast, thliq, zbotw, tbar, isand, & ! In
                 delzw, iday, iyear, sort, THFC, THLW, fcancmx, & ! In
                 nh4_mass, & ! In/Out
                 bnf, bnf_anthrop, bnf_natural, bnfveg) !Out

  use classicParams, only : ilg, ignd, icc, ctempfts, iccp1, bnfdpth, &
                            alpha_a, alpha_n, topt_bnf, ntolerance, abar

  implicit none

  integer,intent(in) :: il1               !< il1=1
  integer,intent(in) :: il2               !< il2=ilg (no. of grid cells in latitude circle)
  integer,intent(in) :: iday              !< day of year
  integer,intent(in) :: iyear             !< year of run
  integer,intent(in) :: spinfast          !< spinup factor for soil carbon & nitrogen pools.
  integer,dimension(icc) :: sort          !< index for correspondence between 9 pfts and the 12 values in parameters vectors
  integer,dimension(ilg,ignd) :: isand    !< flag for bedrock or ice in a soil layer
  real,dimension(ilg,icc) :: fcancmx      !< max. fractional coverage of ctem's 9 pfts
  real,dimension(ilg,ignd) :: tbar        !< soil temperature, k
  real,dimension(ilg,ignd) :: thliq       !< liquid moisture content of soil layers \f$[m^3 m^{-3} ]\f$
  real,dimension(ilg,ignd) :: zbotw       !< bottom of soil layers
  real,dimension(ilg,ignd) :: THFC        !< field capacity soil moisture content
  real,dimension(ilg,ignd) :: THLW        !< wilting point soil moisture content
  real,dimension(ilg,ignd) :: delzw       !< thicknesses of the soil layers

  real,intent(out),dimension(ilg,iccp1) :: bnfveg     !< total bnf (natural+anthropogenic) for individual pfts (g N/m2 day; per m2 of PFT and bare area)
  real,intent(out),dimension(ilg) :: bnf_anthrop      !< grid avg. anthropogenic bnf (g.N/m2.day), per m2 grid cell area
  real,intent(out),dimension(ilg) :: bnf_natural      !< grid avg. natural bnf (g.N/m2.day), per m2 grid cell area
  real,intent(out),dimension(ilg) :: bnf              !< grid avg. total bnf (natural+anthropogenic; g.N/m2.day), per m2 grid cell area
  real,intent(inout),dimension(ilg,iccp1) :: nh4_mass !< ammonium (NH4+) pool for individual 9 pfts + bare (\f$g N/m^2\f$)

  ! local variables
  integer :: i, j, k
  character(8) :: pftkind
  integer,dimension(ignd)  :: ntsl           !< number of upper soil layers used to calculate avg. soil wetness and temperature
  real,dimension(ilg)      :: fbnf_swavg     !< fbnf_sw averaged over soil layers above bnfdpth
  real,dimension(ilg)      :: barefrac       !< bare fraction of grid cell
  real,dimension(ilg,iccp1):: fbnf_t         !< function of soil temperature: fbnf_t=2**(0.1*(T-25)) where soil temperature in C
  real,dimension(ilg,ignd) :: fbnf_sw        !< soil wetness: fbnf_sw = (thliq-THLW)/(THFC-THLW)
  real,dimension(ilg,iccp1):: nh4_mass_in    !< incoming ammonium (NH4+) pool before being updated (\f$g N/m^2\f$)
  real,dimension(ilg,iccp1):: solctempavg    !< soil carbon pool temperature (K) averaged over the soil layers above bnfdpth
  real,dimension(ilg,iccp1,ignd):: fracarb   !< fraction of carbon in each soil layer for individual pfts + bare ground
  real :: zcarbon
  real :: zcarb_g
  real :: fcoeff
  !
  do i = il1,il2
    bnf_anthrop(i) = 0.0
    bnf_natural(i) = 0.0
    bnf(i) = 0.0
    fbnf_swavg(i) = 0.0
    ntsl(i) = 0
    barefrac(i) = 1.0
    do j = 1,iccp1
       bnfveg(i,j) = 0.0
       nh4_mass_in(i,j) = 0.0
       solctempavg(i,j) = 0.0
       fbnf_t(i,j) = 0.0
       do k= 1,ignd
          fracarb(i,j,k) = 0.0
       end do ! loop 105
    end do ! loop 110
    do k = 1,ignd
       fbnf_sw(i,k) = 0.0
    end do ! loop 120
  end do ! loop 100

  !> Bare fraction of each grid cell
  do i = il1,il2
   do j = 1,icc
        barefrac(i) = barefrac(i) - fcancmx(i,j)
   end do ! loop 140
  end do ! loop 130

  !> Number of upper soil layers required to calculate avg fbnf_sw and tbar
  do k = 1,ignd-1
   do i = il1,il2
     if (bnfdpth > zbotw(i,k) .and. bnfdpth <= zbotw(i,k+1)) ntsl(i) = k
   end do ! loop 160
  end do ! loop 150

  !> soil moisture function averaged over the layers above bnfdpth
  do i = il1,il2
   do k = 1,ignd
    if (isand(i,k) /= -4 .and. isand(i,k) /= -3) then !exclude glacier & bedroc
       fbnf_sw(i,k) = (thliq(i,k) - THLW(i,k)) /(THFC(i,k) - THLW(i,k))
       fbnf_sw(i,k) = max(0.,min(1., fbnf_sw(i,k)))
    endif
   end do ! loop 180
    fbnf_swavg(i) = sum(fbnf_sw(i,1:ntsl(i))) / ntsl(i)
  end do ! loop 170

  !> soil temperature function averaged over the layers above bnfdpth
  do j = 1,icc
   do i = il1,il2
      if (fcancmx(i,j) > 0.0) then
        zcarbon = 3.0 / abar(sort(j))
        zcarb_g = 0.0
        do k = 1,ignd
          zcarb_g = zcarb_g + delzw(i,k)
        end do
        zcarbon = min(zcarbon,zcarb_g)
        fcoeff = exp(- abar(sort(j)) * zcarbon)
        fracarb(i,j,1) = 1.0 - (exp(- abar(sort(j)) * zbotw(i,1)) &
                         - fcoeff) / (1.0 - fcoeff)
        do k = 2,ignd
          if (zcarbon <= zbotw(i,k) - delzw(i,k)+0.0001) then
             fracarb(i,j,k) = 0.0
          else if (zcarbon <= zbotw(i,k)) then
             fracarb(i,j,k) = (exp(- abar(sort(j)) * zbotw(i,k) -delzw(i,k)) - &
                               exp(- abar(sort(j)) * zcarbon)) &
                               / (1. - exp(- abar(sort(j)) * zcarbon))
          else
             fracarb(i,j,k) = (exp(-abar(sort(j)) * zbotw(i,k)-delzw(i,k)) - &
                               exp(-abar(sort(j)) * zbotw(i,k))) &
                               / (1. - exp(-abar(sort(j)) * zcarbon))
          end if
        end do ! loop 210
        solctempavg(i,j) = sum(tbar(i,1:ntsl(i)) * fracarb(i,j,1:ntsl(i))) &
                           / sum(fracarb(i,j,1:ntsl(i)))
      else
        solctempavg(i,j) = sum(tbar(i,1:ntsl(i))) / ntsl(i)
      end if
   end do ! loop 200
  end do ! loop 190 

  do i = il1,il2
      solctempavg(i,iccp1) = sum(tbar(i,1:ntsl(i))) / ntsl(i)
      do j = 1,iccp1
         fbnf_t(i,j) = 2.**((solctempavg(i,j) - 273.16 - topt_bnf) / 10.)
      end do ! loop 230
  end do ! loop 220

  !> BNF = coeff.*f(Tsoil)*f(fbnf_sw)
  do j = 1,iccp1
   if (j <= icc) then
      pftkind = ctempfts(j)
   else
      pftkind = 'bare    '
   end if
   do i = il1,il2
 
      select case (pftkind)

      case ('CropC3  ','CropC4  ')   

         bnfveg(i,j) = alpha_a * fbnf_t(i,j) * fbnf_swavg(i)
         
      case ('NdlEvgTr','NdlDcdTr','BdlEvgTr','BdlDCoTr','BdlDDrTr','GrassC3 ','GrassC4 ','bare    ')

         bnfveg(i,j) = alpha_n * fbnf_t(i,j) * fbnf_swavg(i)

      case default
         print * ,'Unknown CTEM PFT in bnf ',pftkind
         call errorHandler('bnf', - 1)
         
      end select
   end do ! loop 250
  end do ! loop 240

  !> Grid averaged BNF
  do j = 1,icc
   do i = il1,il2
      pftkind = ctempfts(j)
      select case (pftkind)

      case ('CropC3  ','CropC4  ')
   
         bnf_anthrop(i) = bnf_anthrop(i) + fcancmx(i,j) * bnfveg(i,j)

      case ('NdlEvgTr','NdlDcdTr','BdlEvgTr','BdlDCoTr','BdlDDrTr','GrassC3 ','GrassC4 ')

         bnf_natural(i) = bnf_natural(i) + fcancmx(i,j) * bnfveg(i,j)

      case default
         print * ,'Unknown CTEM PFT in bnf ',pftkind
         call errorHandler('bnf', - 2)
         
      end select
   end do ! loop 270
end do ! loop 260

  ! bare ground
  do i = il1,il2
     bnf_natural(i) = bnf_natural(i) + barefrac(i) * bnfveg(i,iccp1)
     bnf(i) = bnf_anthrop(i) + bnf_natural(i)
     !write(*,500) iday,iyear,bnf_anthrop(i),bnf_natural(i),bnf_anthrop(i)+bnf_natural(i),bnf(i)
     !500 format(1x,2(i4,1x),3(f14.12,1x))
  end do ! loop 280

  !> Updating pools and checking the mass conservation
  do j = 1,iccp1
   do i = il1,il2

     nh4_mass_in(i,j) = nh4_mass(i,j) !to check the balance
     nh4_mass(i,j) = nh4_mass(i,j) + real(spinfast) * bnfveg(i,j)

     if (nh4_mass(i,j) < 0.0) then
        write(*,*)'nh4_mass lt zero in bnf.f90 at i = ',i,' for pft=',j
        write(*,*)'nh4_mass(i,j) = ',nh4_mass(i,j)
        write(*,*)'bnfveg(i,j)   = ',bnfveg(i,j)
        call errorHandler('bnf', - 3)
     end if

     !! Checking mass conservation for nh4_mass(i,j)
     if ((nh4_mass_in(i,j) - nh4_mass(i,j) + bnfveg(i,j)) > ntolerance &
         .and. spinfast == 1) then
        write(*,*)'imbalance in NH4+ pool in bnf.f90 subroutine at (i)=',i,'pft=',j !j=10 is bareground
        call errorHandler('bnf', - 4)
     end if

   end do ! loop 300
  end do ! loop 290

  return
end subroutine bnfix
