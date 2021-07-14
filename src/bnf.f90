!> \file
!! Calculates natural and anthropogenic biological nitrogen fixation (BNF)
!> @author A. Asaadi

subroutine bnfix(il1, il2, spinfast, thliq, zbotw, tbar, isand, & ! In
                 delzw, iday, sort, THFC, THLW, fcancmx, & ! In
                 nh4_mass, & ! In/Out
                 bnf, bnf_anthrop, bnf_natural, bnfveg) !Out

  use classicParams, only : ilg, ignd, icc, ctempfts, iccp1, bnfdpth, &
                            alpha_a, alpha_n, topt_bnf, ntolerance, abar

  implicit none

  integer,intent(in) :: il1               !< il1=1
  integer,intent(in) :: il2               !< il2=ilg (no. of grid cells in latitude circle)
  integer,intent(in) :: iday              !< day of year
  integer,intent(in) :: spinfast          !< spinup factor for soil carbon & nitrogen pools
  integer,intent(in),dimension(icc) :: sort          !< index for correspondence between PFTs and the 12 values in parameters vectors
  integer,intent(in),dimension(ilg,ignd) :: isand    !< flag for bedrock or ice in a soil layer
  real,intent(in),dimension(ilg,icc) :: fcancmx      !< max. fractional coverage of PFTs
  real,intent(in),dimension(ilg,ignd) :: tbar        !< soil temperature, K 
  real,intent(in),dimension(ilg,ignd) :: thliq       !< volumetric soil moisture, \f$m^3 m^{-3}\f$
  real,intent(in),dimension(ilg,ignd) :: zbotw       !< bottom of each soil layer, \f$m\f$ 
  real,intent(in),dimension(ilg,ignd) :: THFC        !< volumetric soil moisture at field capacity, \f$m^3 m^{-3}\f$
  real,intent(in),dimension(ilg,ignd) :: THLW        !< volumetric soil moisture at wilting point, \f$m^3 m^{-3}\f$
  real,intent(in),dimension(ilg,ignd) :: delzw       !< thickness of each soil layer, \f$m\f$

  real,intent(out),dimension(ilg,iccp1) :: bnfveg     !< total biological nitrogen fixation (natural+anthropogenic) for PFTs + bare soil, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg) :: bnf_anthrop      !< grid avg. anthropogenic biological nitrogen fixation, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg) :: bnf_natural      !< grid avg. natural biological nitrogen fixation, \f$g N m^{-2} day^{-1}\f$
  real,intent(out),dimension(ilg) :: bnf              !< grid avg. total biological nitrogen fixation (natural+anthropogenic), \f$g N m^{-2} day^{-1}\f$ 
  real,intent(inout),dimension(ilg,iccp1) :: nh4_mass !< NH4+ for PFTs + bare soil, \f$g N m^{-2}\f$

  ! local variables
  integer :: i, j, k
  character(8) :: pftkind
  integer,dimension(ilg)   :: ntsl           !< number of soil layers in which BNF occurs 
  real,dimension(ilg)      :: fbnf_swavg     !< average volumetric soil moisture dependence over soil layers in which BNF occurs 
  real,dimension(ilg)      :: barefrac       !< bare soil fractional coverage 
  real,dimension(ilg,iccp1):: fbnf_t         !< soil temperature dependence over soil layers in which BNF occurs 
  real,dimension(ilg,ignd) :: fbnf_sw        !< volumetric soil moisture dependence 
  real,dimension(ilg,iccp1):: nh4_mass_in    !< initial NH4+ for PFTs + bare soil, \f$g N m^{-2}\f$
  real,dimension(ilg,iccp1):: solctempavg    !< average soil temperature over soil layers in which BNF occurs, K
  real,dimension(ilg,iccp1,ignd):: fracarb   !< fraction of root in each soil layer for PFTs + bare soil
  real :: zcarbon !< min. between max. soil depth and rooting depth (contains 95% of root C), \f$m\f$
  real :: zcarb_g !< max. soil depth, \f$m\f$
  real :: fcoeff  !< cumulative root fraction for zcarbon
  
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

  !> **A.** Calculate bare soil fractional coverage of each grid cell: 
  !!
  do i = il1,il2
   do j = 1,icc
        barefrac(i) = barefrac(i) - fcancmx(i,j)
   end do ! loop 140
  end do ! loop 130

  !> **B.** Find number of soil layers in which BNF occurs: 
  !!
  do k = 1,ignd-1
   do i = il1,il2
     if (bnfdpth > zbotw(i,k) .and. bnfdpth <= zbotw(i,k+1)) ntsl(i) = k
   end do ! loop 160
  end do ! loop 150

  !> **C.** Calculate volumetric soil moisture dependence over soil layers in which BNF occurs: 
  !! The soil moisture function is given by
  !!
  !! \f$ f(\theta) =  max(0., min(1., \frac{\theta - \theta_{w}}{\theta_{fc} - \theta_{w}} ))      \f$ \n
  !!
  !! where \f$ \theta \f$ is the volumetric soil moisture, \f$ \theta_{fc} \f$ is the field capacity soil
  !! moisture content, and \f$ \theta_{w} \f$ is the wilting point soil moisture content.
  !! 
  do i = il1,il2
   do k = 1,ignd
    if (isand(i,k) /= -4 .and. isand(i,k) /= -3) then !exclude bedrock or ice
       fbnf_sw(i,k) = (thliq(i,k) - THLW(i,k)) /(THFC(i,k) - THLW(i,k))
       fbnf_sw(i,k) = max(0.,min(1., fbnf_sw(i,k)))
    endif
   end do ! loop 180
    fbnf_swavg(i) = sum(fbnf_sw(i,1:ntsl(i))) / ntsl(i)
  end do ! loop 170

  !> **D.** Calculate average temperature over soil layers in which BNF occurs by weighing
  !! each soil layer with the PFT-specific root distribution profile (exp(-abar*z), where z is depth): 
  !! 
  do j = 1,icc
   do i = il1,il2
      if (fcancmx(i,j) > 0.0) then
        zcarbon = 3.0 / abar(sort(j)) ! rooting depth (contains 95% of root C)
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
  ! Calculate average temperature over soil layers in which BNF for bare soil:
  do i = il1,il2
     solctempavg(i,iccp1) = sum(tbar(i,1:ntsl(i))) / ntsl(i)
  end do

  !> **E.** Calculate soil temperature dependence over soil layers in which BNF occurs: 
  !! \f$ f(T) =  2^{(T-T_{opt,BNF})/10. } \f$
  !!
  do i = il1,il2
      do j = 1,iccp1
         fbnf_t(i,j) = 2.**((solctempavg(i,j) - 273.16 - topt_bnf) / 10.)
      end do ! loop 230
  end do ! loop 220

  !> **F.** Find BNF over natural PFTs and crop PFTs separately using two different base rates 
  !! multiplied by the volumetric soil moisture dependence and soil temperature dependence: 
  !! \f$ B_{NH4} =  \alpha_{c} f_{\theta} f(T) \f$ over crop PFTs, and \n
  !! \f$ B_{NH4} =  \alpha_{n} f_{\theta} f(T) \f$ over natural PFTs, and \n
  !! The subscript NH4 implies that BNF contributes to the ammonium pool.
  !!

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

      case ('NdlEvgTr','NdlDcdTr','BdlEvgTr','BdlDCoTr','BdlDDrTr',&
            'GrassC3 ','GrassC4 ','bare    ','Sedge   ','BdlEvgSh','BdlDCoSh')

         bnfveg(i,j) = alpha_n * fbnf_t(i,j) * fbnf_swavg(i)

      case default
         print * ,'Unknown CTEM PFT in bnf ',pftkind
         call errorHandler('bnf', - 1)

      end select
   end do ! loop 250
  end do ! loop 240

  !> **G.** Find grid average anthropogenic (over crop PFTs) and natural (over natural PFTs) BNF: 
  !!
  do j = 1,icc
   do i = il1,il2
      pftkind = ctempfts(j)
      select case (pftkind)

      case ('CropC3  ','CropC4  ')

         bnf_anthrop(i) = bnf_anthrop(i) + fcancmx(i,j) * bnfveg(i,j)

      case ('NdlEvgTr','NdlDcdTr','BdlEvgTr','BdlDCoTr','BdlDDrTr',&
            'GrassC3 ','GrassC4 ','Sedge   ','BdlEvgSh','BdlDCoSh')

         bnf_natural(i) = bnf_natural(i) + fcancmx(i,j) * bnfveg(i,j)

      case default
         print * ,'Unknown CTEM PFT in bnf ',pftkind
         call errorHandler('bnf', - 2)

      end select
   end do ! loop 270
end do ! loop 260

  !> **H.** Add bare soil BNF (zero) to grid average natural BNF and find grid average total BNF: 
  !!
  do i = il1,il2
     bnf_natural(i) = bnf_natural(i) + barefrac(i) * bnfveg(i,iccp1)
     bnf(i) = bnf_anthrop(i) + bnf_natural(i)
  end do ! loop 280

  !> **I.** Update NH4+ for PFTs + bare soil and check conservation: 
  !!
  do j = 1,iccp1
   do i = il1,il2

     nh4_mass_in(i,j) = nh4_mass(i,j)
     nh4_mass(i,j) = nh4_mass(i,j) + real(spinfast) * bnfveg(i,j)

     if (nh4_mass(i,j) < 0.0) then
        write(*,*)'nh4_mass lt zero in bnf.f90 at i = ',i,' for pft=',j
        write(*,*)'nh4_mass(i,j) = ',nh4_mass(i,j)
        write(*,*)'bnfveg(i,j)   = ',bnfveg(i,j)
        call errorHandler('bnf', - 3)
     end if

     if ((nh4_mass_in(i,j) - nh4_mass(i,j) + bnfveg(i,j)) > ntolerance &
         .and. spinfast == 1) then
        write(*,*)'imbalance in NH4+ in bnf.f90 subroutine at (i)=',i,'pft=',j !j=10 is bare soil
        call errorHandler('bnf', - 4)
     end if

   end do ! loop 300
  end do ! loop 290

  return
end subroutine bnfix
