!>\file
!! Performs subsequent scatter operation on biogeochemical variables
!!
      subroutine ctems2 (fcancmxrow,rmatcrow,zolncrow,paicrow,
     1      ailcrow,     ailcgrow,    cmasvegcrow,  slaicrow,
     2      ailcgsrow,   fcancsrow,   fcancrow,     rmatctemrow,
     3      co2concrow,  co2i1cgrow,  co2i1csrow,   co2i2cgrow,
     4      co2i2csrow,  xdiffus,     slairow,      cfluxcgrow,
     5      cfluxcsrow,  ancsvegrow,  ancgvegrow,   rmlcsvegrow,
     6      rmlcgvegrow, canresrow,   sdeprow,      ch4concrow,
     7      sandrow,     clayrow,     orgmrow,
     8      anvegrow,    rmlvegrow,   tbaraccrow_m, prbfrhucgrd,
     a      extnprobgrd, pfcancmxrow,  nfcancmxrow,
     b      stemmassrow, stemmassnsrow,stemmasssrow,rootmassrow,
     +      rootmassnsrow, rootmasssrow,litrmassrow,gleafmasrow,
     +      gleafmasnsrow, gleafmassrow,
     c      bleafmasrow, soilcmasrow, ailcbrow,     flhrlossrow,
     d      pandaysrow,  lfstatusrow, grwtheffrow,  lystmmasrow,
     e      lyrotmasrow, lmaxtrow,    smaxtrow,     rmaxtrow,
     +      lygleafmasmaxrow,lystemmassmaxrow,lyrootmassmaxrow,
     +      tymaxlairow, vgbiomasrow, vgbiomasnsrow,
     +      vgbiomassrow,gavgltmsrow,
     f      stmhrlosrow, bmasvegrow,  colddaysrow,  rothrlosrow,
     g      alvsctmrow,  alirctmrow,  gavglairow,   npprow,
     h      neprow,      hetroresrow, autoresrow,   soilresprow,
     i      rmrow,       rgrow,       nbprow,       litresrow,
     j      socresrow,   gpprow,      dstcemlsrow,  litrfallrow,
     k      humiftrsrow, veghghtrow,  rootdpthrow,  rmlrow,
     1      litrfallvegrow, humiftrsvegrow,
     l      rmsrow,      rmrrow,      tltrleafrow,  tltrstemrow,
     m      tltrrootrow, leaflitrrow, roottemprow,  afrleafrow,
     n      afrstemrow,  afrrootrow,  wtstatusrow,  ltstatusrow,
     o      burnfracrow, smfuncvegrow,lucemcomrow,  lucltrinrow,
     p      lucsocinrow, nppvegrow,   dstcemls3row,
     q      farerow,     gavgscmsrow,
     &      rmlvegaccrow,rmsvegrow,   rmrvegrow,    rgvegrow,
     &      vgbiomas_vegrow,vgbiomasns_vegrow,vgbiomass_vegrow,
     +      gppvegrow,   vcmax0row,   nepvegrow,
     &      fcanrow,     pftexistrow,
     &      emit_co2row, emit_corow,  emit_ch4row,  emit_nmhcrow,
     &      emit_h2row,  emit_noxrow, emit_n2orow,  emit_pm25row,
     &      emit_tpmrow, emit_tcrow,  emit_ocrow,   emit_bcrow,
     &      btermrow,    ltermrow,    mtermrow,
     &      nbpvegrow,   hetroresvegrow, autoresvegrow,litresvegrow,
     &      soilcresvegrow, burnvegfrow, pstemmassrow, pgleafmassrow,
     &      ch4WetSpecrow, wetfdynrow,   ch4WetDynrow, ch4soillsrow,
     &      twarmmrow,   tcoldmrow,      gdd5row,
     1      aridityrow,  srplsmonrow,    defctmonrow, anndefctrow,
     2      annsrplsrow, annpcprow,      dry_season_lengthrow,
     +      leafns2srow, stemns2srow,    rootns2srow,
     &      re_alloc_s2lrow,  re_alloc_r2lrow,  re_alloc_sr2lrow,
     3      anmossrow,   rmlmossrow,     gppmossrow,  armossrow,
     4      nppmossrow,  peatdeprow,     litrmsmossrow,Cmossmasrow,
     5      dmossrow,    ipeatlandrow,   pddrow,      wetfrac_presrow,
     +      bnfrow,          bnfvegrow,      bnf_anthroprow,
     6      bnf_naturalrow,  nh4_massrow,    no3_massrow,
     7      nitrifrow,       nitrifvegrow,   soilPHrow,
     8      no_nitrow,       no_nitvegrow,   no_denitrow,
     9      no_denitvegrow,  no_nitdenitrow, no_nitdenitvegrow,
     +      n2o_nitrow,      n2o_nitvegrow,  n2o_denitrow,
     +      n2o_denitvegrow, n2o_nitdenitrow,n2o_nitdenitvegrow,
     +      n2_denitrow,     n2_denitvegrow, nvolrow,
     +      nvolvegrow,      nleachrow,      nleachvegrow,
     +      appl_fertrow,    ndep_nh4row,    ndep_no3row,
     +      ngleafmasrow,    ngleafmasnsrow, ngleafmassrow,
     +      nbleafmasrow,    nstemmassrow,   nstemmassnsrow,
     +      nstemmasssrow,   nrootmassrow,   nrootmassnsrow,
     +      nrootmasssrow,   nlitrmassrow,   soilnmasrow,
     +      nvgbiomas_vegrow,nvgbiomasrow,   ndemandveg_wprow,
     +      ndemandveg_wp_npprow, nuptake_p_nh4row,
     +      nuptakeveg_p_nh4row, nuptake_p_no3row,
     +      nuptakeveg_p_no3row, nuptake_a_actl_nh4row,
     +      nuptakeveg_a_actl_nh4row,        nuptake_a_actl_no3row,
     +      nuptakeveg_a_actl_no3row,        nalloc_lrow,
     +      nallocveg_lrow,   nalloc_srow,    nallocveg_srow,
     +      nalloc_rrow,      nallocveg_rrow, nresorped_srow,
     +      nresorpedveg_srow,nresorped_rrow, nresorpedveg_rrow,
     +      nre_alloc_s2lrow, nre_allocveg_s2lrow,
     +      nre_alloc_r2lrow, nre_allocveg_r2lrow, nleafns2srow,
     +      nleafns2svegrow,  nstemns2srow,   nstemns2svegrow,
     +      nrootns2srow,     nrootns2svegrow,nlitr_lrow,
     +      nlitrveg_lrow,    nlitr_srow,     nlitrveg_srow,
     +      nlitr_rrow,       nlitrveg_rrow,
     +      gl2bl_grass_nflux_gavgrow,        gl2bl_grass_nfluxrow,
     +      c2n_lrow,         c2nveg_lrow,    c2n_srow,
     +      c2nveg_srow,      c2n_rrow,       c2nveg_rrow,
     +      c2n_wprow,        c2nveg_wprow,   c2n_litrrow,
     +      c2nveg_litrrow,   c2n_humusrow,   c2nveg_humusrow,
     +      nhumtrsrow,       nhumtrsvegrow,  nmineral_litrrow,
     +      nmineralveg_litrrow, nmineral_humusrow,
     +      nmineralveg_humusrow, nimmobil_nh4row,
     +      nimmobilveg_nh4row, nimmobil_no3row,
     +      nimmobilveg_no3row, fNnetlandrow, fNnetlandvegrow,
c--
     r      ilmos,       jlmos,       iwmos,        jwmos,
     s      nml,   fcancmxgat,  rmatcgat,    zolncgat,     paicgat,
     v      ailcgat,     ailcggat,    cmasvegcgat,  slaicgat,
     w      ailcgsgat,   fcancsgat,   fcancgat,     rmatctemgat,
     x      co2concgat,  co2i1cggat,  co2i1csgat,   co2i2cggat,
     y      co2i2csgat,  xdiffusgat,  slaigat,      cfluxcggat,
     z      cfluxcsgat,  ancsveggat,  ancgveggat,   rmlcsveggat,
     1      rmlcgveggat, canresgat,   sdepgat,      ch4concgat,
     2      sandgat,     claygat,     orgmgat,
     3      anveggat,    rmlveggat,   tbaraccgat_m, prbfrhucgat,
     5      extnprobgat, pfcancmxgat,  nfcancmxgat,
     6      stemmassgat, stemmassgat_ns, stemmassgat_s,
     +      rootmassgat, rootmassgat_ns, rootmassgat_s,
     +      litrmassgat,  gleafmasgat,
     +      gleafmasgat_ns,gleafmasgat_s,
     7      bleafmasgat, soilcmasgat, ailcbgat,     flhrlossgat,
     8      pandaysgat,  lfstatusgat, grwtheffgat,  lystmmasgat,
     9      lyrotmasgat, lmaxtgat,    smaxtgat,     rmaxtgat,
     +      lygleafmasmaxgat,lystemmassmaxgat,lyrootmassmaxgat,
     +      tymaxlaigat, vgbiomasgat, vgbiomasgat_ns,
     +      vgbiomasgat_s,            gavgltmsgat,
     a      stmhrlosgat, bmasveggat,  colddaysgat,  rothrlosgat,
     b      alvsctmgat,  alirctmgat,  gavglaigat,   nppgat,
     c      nepgat,      hetroresgat, autoresgat,   soilrespgat,
     d      rmgat,       rggat,       nbpgat,       litresgat,
     e      socresgat,   gppgat,      dstcemlsgat,  litrfallgat,
     f      humiftrsgat, veghghtgat,  rootdpthgat,  rmlgat,
     1      litrfallveggat, humiftrsveggat,
     g      rmsgat,      rmrgat,      tltrleafgat,  tltrstemgat,
     h      tltrrootgat, leaflitrgat, roottempgat,  afrleafgat,
     i      afrstemgat,  afrrootgat,  wtstatusgat,  ltstatusgat,
     j      burnfracgat, smfuncveggat, lucemcomgat,  lucltringat,
     k      lucsocingat, nppveggat,   dstcemls3gat,
     l      faregat,     gavgscmsgat,
     &      rmlvegaccgat,rmsveggat,   rmrveggat,    rgveggat,
     &      vgbiomas_veggat,vgbiomasns_veggat, vgbiomass_veggat,
     &      gppveggat,    vcmax0gat,  nepveggat,
     &      fcangat,      pftexistgat,
     &      emit_co2gat,  emit_cogat, emit_ch4gat,  emit_nmhcgat,
     &      emit_h2gat,   emit_noxgat,emit_n2ogat,  emit_pm25gat,
     &      emit_tpmgat,  emit_tcgat, emit_ocgat,   emit_bcgat,
     &      btermgat,     ltermgat,   mtermgat,
     &      nbpveggat, hetroresveggat, autoresveggat,litresveggat,
     &      soilcresveggat, burnvegfgat, pstemmassgat, pgleafmassgat,
     &      ch4WetSpecgat, wetfdyngat, ch4WetDyngat, ch4soillsgat,
     &      twarmmgat,    tcoldmgat,     gdd5gat,
     1      ariditygat, srplsmongat,  defctmongat, anndefctgat,
     2      annsrplsgat,   annpcpgat,  dry_season_lengthgat,
     &      leafns2sgat,  stemns2sgat, rootns2sgat,
     &      re_alloc_s2lgat, re_alloc_r2lgat, re_alloc_sr2lgat,
     3      anmossgat, rmlmossgat, gppmossgat,armossgat,
     4      nppmossgat,peatdepgat,litrmsmossgat,Cmossmasgat,
     5      dmossgat,ipeatlandgat,pddgat,wetfrac_presgat,!thlqaccgat_m,thicaccgat_m)
     +      bnfgat,          bnfveggat,      bnf_anthropgat,
     6      bnf_naturalgat,  nh4_massgat,    no3_massgat,
     7      nitrifgat,       nitrifveggat,   soilPHgat,
     8      no_nitgat,       no_nitveggat,   no_denitgat,
     9      no_denitveggat,  no_nitdenitgat, no_nitdenitveggat,
     +      n2o_nitgat,      n2o_nitveggat,  n2o_denitgat,
     +      n2o_denitveggat, n2o_nitdenitgat,n2o_nitdenitveggat,
     +      n2_denitgat,     n2_denitveggat, nvolgat,
     +      nvolveggat,      nleachgat,      nleachveggat,
     +      appl_fertgat,    ndep_nh4gat,    ndep_no3gat,
     +      ngleafmasgat,    ngleafmasgat_ns,ngleafmasgat_s,
     +      nbleafmasgat,    nstemmassgat,   nstemmassgat_ns,
     +      nstemmassgat_s,  nrootmassgat,   nrootmassgat_ns,
     +      nrootmassgat_s,  nlitrmassgat,   soilnmasgat,
     +      nvgbiomas_veggat,nvgbiomasgat,   ndemandveg_wpgat,
     +      ndemandveg_wp_nppgat, nuptake_p_nh4gat,
     +      nuptakeveg_p_nh4gat, nuptake_p_no3gat,
     +      nuptakeveg_p_no3gat, nuptake_a_actl_nh4gat,
     +      nuptakeveg_a_actl_nh4gat, nuptake_a_actl_no3gat,
     +      nuptakeveg_a_actl_no3gat, nalloc_lgat,
     +      nallocveg_lgat,  nalloc_sgat,    nallocveg_sgat,
     +      nalloc_rgat,     nallocveg_rgat, nresorped_sgat,
     +      nresorpedveg_sgat,nresorped_rgat,nresorpedveg_rgat,
     +      nre_alloc_s2lgat,nre_allocveg_s2lgat,nre_alloc_r2lgat,
     +      nre_allocveg_r2lgat, nleafns2sgat,    nleafns2sveggat,
     +      nstemns2sgat,    nstemns2sveggat,nrootns2sgat,
     +      nrootns2sveggat, nlitr_lgat,     nlitrveg_lgat,
     +      nlitr_sgat,      nlitrveg_sgat,  nlitr_rgat,
     +      nlitrveg_rgat,   gl2bl_grass_nflux_gavggat,
     +      gl2bl_grass_nfluxgat, c2n_lgat,  c2nveg_lgat,
     +      c2n_sgat,        c2nveg_sgat,    c2n_rgat,
     +      c2nveg_rgat,     c2n_wpgat,      c2nveg_wpgat,
     +      c2n_litrgat,     c2nveg_litrgat, c2n_humusgat,
     +      c2nveg_humusgat, nhumtrsgat,     nhumtrsveggat,
     +      nmineral_litrgat, nmineralveg_litrgat,
     +      nmineral_humusgat,nmineralveg_humusgat,
     +      nimmobil_nh4gat,  nimmobilveg_nh4gat,
     +      nimmobil_no3gat,  nimmobilveg_no3gat,
     +      fNnetlandgat,     fNnetlandveggat)
c
c     Dec 23 2016     Remove thlqaccXXX_m/thicaccXXX_m
c     Ed Chan
c
C     July 12 2013    Bring in the ctem params use statement
c     J. Melton

c      August 4, 2009 scatter operation on CTEM variables.
c      Rong Li
c
      use ctem_params,        only : nlat, nmos, ilg, ignd, ican, icp1,
     1                               icc,iccp1

      implicit none
c
c     integer constants.
c
      integer  nml, k, l, m
c
c
c     gather-scatter index arrays.
c
      integer  ilmos (ilg),  jlmos  (ilg),  iwmos  (ilg),  jwmos (ilg)
c
c
      real  fcancmxrow(nlat,nmos,icc),  rmatcrow(nlat,nmos,ican,ignd),
     1      zolncrow(nlat,nmos,ican),   paicrow(nlat,nmos,ican),
     2      ailcrow(nlat,nmos,ican),    ailcgrow(nlat,nmos,icc),
     3      cmasvegcrow(nlat,nmos,ican),slaicrow(nlat,nmos,ican),
     4      ailcgsrow(nlat,nmos,icc),   fcancsrow(nlat,nmos,icc),
     5      fcancrow(nlat,nmos,icc),    rmatctemrow(nlat,nmos,icc,ignd),
     6      co2concrow(nlat,nmos),      co2i1cgrow(nlat,nmos,icc),
     7      co2i1csrow(nlat,nmos,icc),  co2i2cgrow(nlat,nmos,icc),
     8      co2i2csrow(nlat,nmos,icc),  xdiffus(nlat),
     9      slairow(nlat,nmos,icc),     cfluxcgrow(nlat,nmos),
     a      cfluxcsrow(nlat,nmos),      ancsvegrow(nlat,nmos,icc),
     b      ancgvegrow(nlat,nmos,icc),  rmlcsvegrow(nlat,nmos,icc),
     c      rmlcgvegrow(nlat,nmos,icc), canresrow(nlat,nmos),
     d      sdeprow(nlat,nmos),         fcanrow(nlat,nmos,icp1),
     e      ch4concrow(nlat,nmos),      wetfrac_presrow(nlat,nmos)
c
      real    sandrow(nlat,nmos,ignd),  clayrow(nlat,nmos,ignd),
     1        orgmrow(nlat,nmos,ignd)
c
      real  anvegrow(nlat,nmos,icc),    rmlvegrow(nlat,nmos,icc)
c
      real  prbfrhucgrd(nlat),       extnprobgrd(nlat),
     1      tbaraccrow_m(nlat,nmos,ignd),
     2      pfcancmxrow(nlat,nmos,icc),  nfcancmxrow(nlat,nmos,icc),
     3      stemmassrow(nlat,nmos,icc),  stemmassnsrow(nlat,nmos,icc),
     &      stemmasssrow(nlat,nmos,icc), rootmassrow(nlat,nmos,icc),
     &      rootmassnsrow(nlat,nmos,icc),rootmasssrow(nlat,nmos,icc),
     &      pstemmassrow(nlat,nmos,icc), pgleafmassrow(nlat,nmos,icc),
     4      litrmassrow(nlat,nmos,iccp1),gleafmasrow(nlat,nmos,icc),
     &      gleafmasnsrow(nlat,nmos,icc),gleafmassrow(nlat,nmos,icc),
     5      bleafmasrow(nlat,nmos,icc),  soilcmasrow(nlat,nmos,iccp1),
     6      ailcbrow(nlat,nmos,icc),     flhrlossrow(nlat,nmos,icc)
c
      integer  pandaysrow(nlat,nmos,icc), lfstatusrow(nlat,nmos,icc),
     1         colddaysrow(nlat,nmos,2)

      logical pftexistrow(nlat,nmos,icc)
c
      real  grwtheffrow(nlat,nmos,icc),  lystmmasrow(nlat,nmos,icc),
     9      lyrotmasrow(nlat,nmos,icc),  lmaxtrow(nlat,nmos,icc),
     +      smaxtrow(nlat,nmos,icc),     rmaxtrow(nlat,nmos,icc),
     +      lygleafmasmaxrow(nlat,nmos,icc),
     +      lystemmassmaxrow(nlat,nmos,icc),
     +      lyrootmassmaxrow(nlat,nmos,icc),
     +      tymaxlairow(nlat,nmos,icc),
     a      vgbiomasrow(nlat,nmos),      vgbiomasnsrow(nlat,nmos),
     +      vgbiomassrow(nlat,nmos),     gavgltmsrow(nlat,nmos),
     b      stmhrlosrow(nlat,nmos,icc),  bmasvegrow(nlat,nmos,icc),
     c      rothrlosrow(nlat,nmos,icc),
     d      alvsctmrow(nlat,nmos,ican),  alirctmrow(nlat,nmos,ican),
     e      gavglairow(nlat,nmos)
c
      real  npprow(nlat,nmos),            neprow(nlat,nmos),
     1      hetroresrow(nlat,nmos),       autoresrow(nlat,nmos),
     2      soilresprow(nlat,nmos),   rmrow(nlat,nmos),rgrow(nlat,nmos),
     3      nbprow(nlat,nmos),            litresrow(nlat,nmos),
     4      socresrow(nlat,nmos),         gpprow(nlat,nmos),
     5      dstcemlsrow(nlat,nmos),       litrfallrow(nlat,nmos),
     6      humiftrsrow(nlat,nmos),       veghghtrow(nlat,nmos,icc),
     7      litrfallvegrow(nlat,nmos,icc),
     &      humiftrsvegrow(nlat,nmos,iccp1),
     7      rootdpthrow(nlat,nmos,icc),   rmlrow(nlat,nmos),
     8      rmsrow(nlat,nmos),            rmrrow(nlat,nmos),
     9      tltrleafrow(nlat,nmos,icc),   tltrstemrow(nlat,nmos,icc),
     a      tltrrootrow(nlat,nmos,icc),   leaflitrrow(nlat,nmos,icc),
     b      roottemprow(nlat,nmos,icc),   afrleafrow(nlat,nmos,icc),
     c      afrstemrow(nlat,nmos,icc),    afrrootrow(nlat,nmos,icc),
     d      wtstatusrow(nlat,nmos,icc),   ltstatusrow(nlat,nmos,icc),
     e      burnfracrow(nlat,nmos),       smfuncvegrow(nlat,nmos,icc),
     f      lucemcomrow(nlat,nmos),       lucltrinrow(nlat,nmos),
     g      lucsocinrow(nlat,nmos),       nppvegrow(nlat,nmos,icc),
     h      dstcemls3row(nlat,nmos)
c
c     fire variables
c
      real emit_co2row(nlat,nmos,icc),    emit_corow(nlat,nmos,icc),
     1     emit_ch4row(nlat,nmos,icc),    emit_nmhcrow(nlat,nmos,icc),
     2     emit_h2row(nlat,nmos,icc),     emit_noxrow(nlat,nmos,icc),
     3     emit_n2orow(nlat,nmos,icc),    emit_pm25row(nlat,nmos,icc),
     4     emit_tpmrow(nlat,nmos,icc),    emit_tcrow(nlat,nmos,icc),
     5     emit_ocrow(nlat,nmos,icc),     emit_bcrow(nlat,nmos,icc),
     6     burnvegfrow(nlat,nmos,icc),    btermrow(nlat,nmos,icc),
     7     ltermrow(nlat,nmos),           mtermrow(nlat,nmos,icc)

      real  farerow(nlat,nmos)
      real  gavgscmsrow(nlat,nmos)
c
      real rmlvegaccrow(nlat,nmos,icc),  rmsvegrow(nlat,nmos,icc),
     1      rmrvegrow(nlat,nmos,icc),    rgvegrow(nlat,nmos,icc)
c
      real  vgbiomas_vegrow(nlat,nmos,icc),
     1      vgbiomasns_vegrow(nlat,nmos,icc),
     2      vgbiomass_vegrow(nlat,nmos,icc)
c
      real gppvegrow(nlat,nmos,icc),    nepvegrow(nlat,nmos,iccp1),
     1     nbpvegrow(nlat,nmos,iccp1),  hetroresvegrow(nlat,nmos,iccp1),
     2     autoresvegrow(nlat,nmos,icc),litresvegrow(nlat,nmos,iccp1),
     3     soilcresvegrow(nlat,nmos,iccp1),leafns2srow(nlat,nmos,iccp1),
     4     stemns2srow(nlat,nmos,iccp1), rootns2srow(nlat,nmos,iccp1),
     5     re_alloc_s2lrow(nlat,nmos,iccp1),vcmax0row(nlat,nmos,icc),
     6     re_alloc_r2lrow(nlat,nmos,iccp1),
     7     re_alloc_sr2lrow(nlat,nmos,iccp1)
c
      real  fcancmxgat(ilg,icc),        rmatcgat(ilg,ican,ignd),
     1      zolncgat(ilg,ican),         paicgat(ilg,ican),
     2      ailcgat(ilg,ican),          ailcggat(ilg,icc),
     3      cmasvegcgat(ilg,ican),      slaicgat(ilg,ican),
     4      ailcgsgat(ilg,icc),         fcancsgat(ilg,icc),
     5      fcancgat(ilg,icc),          rmatctemgat(ilg,icc,ignd),
     6      co2concgat(ilg),            co2i1cggat(ilg,icc),
     7      co2i1csgat(ilg,icc),        co2i2cggat(ilg,icc),
     8      co2i2csgat(ilg,icc),        xdiffusgat(ilg),
     9      slaigat(ilg,icc),           cfluxcggat(ilg),
     a      cfluxcsgat(ilg),
     +      ancsveggat(ilg,icc),
     b      ancgveggat(ilg,icc),        rmlcsveggat(ilg,icc),
     c      rmlcgveggat(ilg,icc),       canresgat(ilg),
     d      sdepgat(ilg),               fcangat(ilg,icp1),
     e      ch4concgat(ilg),            wetfrac_presgat(ilg)
c
      real    sandgat(ilg,ignd),        claygat(ilg,ignd),
     1        orgmgat(ilg,ignd)
c
      real  anveggat(ilg,icc),          rmlveggat(ilg,icc)
c
      real  prbfrhucgat(ilg),           extnprobgat(ilg),
     1      tbaraccgat_m(ilg,ignd),
     2      pfcancmxgat(ilg,icc),       nfcancmxgat(ilg,icc),
     3      stemmassgat(ilg,icc),       stemmassgat_ns(ilg,icc),
     &      stemmassgat_s(ilg,icc),     rootmassgat(ilg,icc),
     &      rootmassgat_ns(ilg,icc),    rootmassgat_s(ilg,icc),
     &      pstemmassgat(ilg,icc),      pgleafmassgat(ilg,icc),
     4      litrmassgat(ilg,iccp1),     gleafmasgat(ilg,icc),
     &      gleafmasgat_ns(ilg,icc),    gleafmasgat_s(ilg,icc),
     5      bleafmasgat(ilg,icc),       soilcmasgat(ilg,iccp1),
     6      ailcbgat(ilg,icc),          flhrlossgat(ilg,icc)
c
      integer pandaysgat(ilg,icc),      lfstatusgat(ilg,icc),
     1        colddaysgat(ilg,2)

      logical pftexistgat(ilg,icc)
c
      real  grwtheffgat(ilg,icc),       lystmmasgat(ilg,icc),
     9      lyrotmasgat(ilg,icc),       lmaxtgat(ilg,icc),
     +      smaxtgat(ilg,icc),          rmaxtgat(ilg,icc),
     +      lygleafmasmaxgat(ilg,icc),  lystemmassmaxgat(ilg,icc),
     +      lyrootmassmaxgat(ilg,icc),
     +      tymaxlaigat(ilg,icc),
     a      vgbiomasgat(ilg),           vgbiomasgat_ns(ilg),
     +      vgbiomasgat_s(ilg),         gavgltmsgat(ilg),
     b      stmhrlosgat(ilg,icc),       bmasveggat(ilg,icc),
     c      rothrlosgat(ilg,icc),       alvsctmgat(ilg,ican),
     d      alirctmgat(ilg,ican),       gavglaigat(ilg)
c
      real  nppgat(ilg),               nepgat(ilg),
     1      hetroresgat(ilg),          autoresgat(ilg),
     2      soilrespgat(ilg), rmgat(ilg),    rggat(ilg),
     3      nbpgat(ilg),               litresgat(ilg),
     4      socresgat(ilg),            gppgat(ilg),
     5      dstcemlsgat(ilg),          litrfallgat(ilg),
     6      humiftrsgat(ilg),          veghghtgat(ilg,icc),
     &      litrfallveggat(ilg,icc), humiftrsveggat(ilg,iccp1),
     7      rootdpthgat(ilg,icc),      rmlgat(ilg),
     8      rmsgat(ilg),               rmrgat(ilg),
     9      tltrleafgat(ilg,icc),      tltrstemgat(ilg,icc),
     a      tltrrootgat(ilg,icc),      leaflitrgat(ilg,icc),
     b      roottempgat(ilg,icc),      afrleafgat(ilg,icc),
     c      afrstemgat(ilg,icc),       afrrootgat(ilg,icc),
     d      wtstatusgat(ilg,icc),      ltstatusgat(ilg,icc),
     e      burnfracgat(ilg),          smfuncveggat(ilg,icc),
     f      lucemcomgat(ilg),          lucltringat(ilg),
     g      lucsocingat(ilg),          nppveggat(ilg,icc),
     h      dstcemls3gat(ilg)
c
c      fire variables
       real emit_co2gat(ilg,icc),      emit_cogat(ilg,icc),
     1      emit_ch4gat(ilg,icc),      emit_nmhcgat(ilg,icc),
     2      emit_h2gat(ilg,icc),       emit_noxgat(ilg,icc),
     3      emit_n2ogat(ilg,icc),      emit_pm25gat(ilg,icc),
     4      emit_tpmgat(ilg,icc),      emit_tcgat(ilg,icc),
     5      emit_ocgat(ilg,icc),       emit_bcgat(ilg,icc),
     6      burnvegfgat(ilg,icc),      btermgat(ilg,icc),
     7      ltermgat(ilg),             mtermgat(ilg,icc)

c
      real  faregat(ilg)
      real  gavgscmsgat(ilg)
c
      real rmlvegaccgat(ilg,icc),     rmsveggat(ilg,icc),
     1      rmrveggat(ilg,icc),       rgveggat(ilg,icc)
c
      real  vgbiomas_veggat(ilg,icc),
     1      vgbiomasns_veggat(ilg,icc),
     2      vgbiomass_veggat(ilg,icc)
c
      real  gppveggat(ilg,icc),       nepveggat(ilg,iccp1),
     1      nbpveggat(ilg,iccp1),     hetroresveggat(ilg,iccp1),
     2      autoresveggat(ilg,icc),   litresveggat(ilg,iccp1),
     3      soilcresveggat(ilg,iccp1),leafns2sgat(ilg,iccp1),
     4      stemns2sgat(ilg,iccp1),   rootns2sgat(ilg,iccp1),
     5      re_alloc_s2lgat(ilg,iccp1),vcmax0gat(ilg,icc),
     6      re_alloc_r2lgat(ilg,iccp1),
     7      re_alloc_sr2lgat(ilg,iccp1)

c   Methane related variables
       real  ch4WetSpecrow(nlat,nmos),     ch4WetSpecgat(ilg),
     4       wetfdynrow(nlat,nmos),        wetfdyngat(ilg),
     5       ch4WetDynrow(nlat,nmos),      ch4WetDyngat(ilg),
     7       ch4soillsrow(nlat,nmos),      ch4soillsgat(ilg)

       real  twarmmrow(nlat,nmos),          twarmmgat(ilg),
     1       tcoldmrow(nlat,nmos),          tcoldmgat(ilg),
     2       gdd5row(nlat,nmos),            gdd5gat(ilg),
     3       aridityrow(nlat,nmos),         ariditygat(ilg),
     4       srplsmonrow(nlat,nmos),        srplsmongat(ilg),
     5       defctmonrow(nlat,nmos),        defctmongat(ilg),
     6       anndefctrow(nlat,nmos),        anndefctgat(ilg),
     7       annsrplsrow(nlat,nmos),        annsrplsgat(ilg),
     8       annpcprow(nlat,nmos),          annpcpgat(ilg),
     9       dry_season_lengthrow(nlat,nmos),
     +       dry_season_lengthgat(ilg)


c--- Peatland variables
       real    anmossrow(nlat,nmos),     anmossgat(ilg),
     3         rmlmossrow(nlat,nmos),    rmlmossgat(ilg),
     4         gppmossrow(nlat,nmos),    gppmossgat(ilg),
     3         armossrow(nlat,nmos),     armossgat(ilg),
     4         nppmossrow(nlat,nmos),    nppmossgat(ilg),
     5         peatdeprow(nlat,nmos),    peatdepgat(ilg),
     6         litrmsmossrow(nlat,nmos),litrmsmossgat(ilg),
     7         Cmossmasrow(nlat,nmos),  Cmossmasgat(ilg),
     8         dmossrow(nlat,nmos) ,dmossgat(ilg),
!    9         thlqaccrow_m(nlat,nmos,ignd), thlqaccgat_m(ilg,ignd),
!    1         thicaccrow_m(nlat,nmos,ignd), thicaccgat_m(ilg,ignd),
     2         pddrow(nlat,nmos), pddgat(ilg)

      integer  ipeatlandrow(nlat,nmos), ipeatlandgat(ilg)

c--- Nitrogen related variables
      real     bnfgat(ilg), bnfveggat(ilg,iccp1), bnf_anthropgat(ilg),
     1         bnf_naturalgat(ilg), nh4_massgat(ilg,iccp1),
     2         no3_massgat(ilg,iccp1),    nitrifgat(ilg),
     +         nitrifveggat(ilg,iccp1),   no_nitgat(ilg),
     +         no_nitveggat(ilg,iccp1),   no_denitgat(ilg),
     +         no_denitveggat(ilg,iccp1), no_nitdenitgat(ilg),
     +         no_nitdenitveggat(ilg,iccp1), n2o_nitgat(ilg),
     +         n2o_nitveggat(ilg,iccp1),  n2o_denitgat(ilg),
     +         n2o_denitveggat(ilg,iccp1),n2o_nitdenitgat(ilg),
     +         n2o_nitdenitveggat(ilg,iccp1), n2_denitgat(ilg),
     +         n2_denitveggat(ilg,iccp1), soilPHgat(ilg),
     +         nvolgat(ilg), nvolveggat(ilg,iccp1),
     +         nleachgat(ilg), nleachveggat(ilg,iccp1),
     +         appl_fertgat(ilg,iccp1),  ndep_nh4gat(ilg,iccp1),
     +         ndep_no3gat(ilg,iccp1),   ngleafmasgat(ilg,icc),
     +         ngleafmasgat_ns(ilg,icc), ngleafmasgat_s(ilg,icc),
     +         nbleafmasgat(ilg,icc),
     +         nstemmassgat(ilg,icc),     nstemmassgat_ns(ilg,icc),
     +         nstemmassgat_s(ilg,icc),   nrootmassgat(ilg,icc),
     +         nrootmassgat_ns(ilg,icc),  nrootmassgat_s(ilg,icc),
     +         nlitrmassgat(ilg,iccp1),   soilnmasgat(ilg,iccp1),
     +         nvgbiomas_veggat(ilg,icc), nvgbiomasgat(ilg),
     +         ndemandveg_wpgat(ilg,icc), ndemandveg_wp_nppgat(ilg,icc),
     +         nuptake_p_nh4gat(ilg),     nuptakeveg_p_nh4gat(ilg,icc),
     +         nuptake_p_no3gat(ilg),     nuptakeveg_p_no3gat(ilg,icc),
     +         nuptake_a_actl_nh4gat(ilg),
     +         nuptakeveg_a_actl_nh4gat(ilg,icc),
     +         nuptake_a_actl_no3gat(ilg),
     +         nuptakeveg_a_actl_no3gat(ilg,icc),
     +         nalloc_lgat(ilg), nallocveg_lgat(ilg,icc),
     +         nalloc_sgat(ilg), nallocveg_sgat(ilg,icc),
     +         nalloc_rgat(ilg), nallocveg_rgat(ilg,icc),
     +         nresorped_sgat(ilg), nresorpedveg_sgat(ilg,icc),
     +         nresorped_rgat(ilg), nresorpedveg_rgat(ilg,icc),
     +         nre_alloc_s2lgat(ilg), nre_allocveg_s2lgat(ilg,icc),
     +         nre_alloc_r2lgat(ilg), nre_allocveg_r2lgat(ilg,icc),
     +         nleafns2sgat(ilg), nleafns2sveggat(ilg,icc),
     +         nstemns2sgat(ilg), nstemns2sveggat(ilg,icc),
     +         nrootns2sgat(ilg), nrootns2sveggat(ilg,icc),
     +         nlitr_lgat(ilg), nlitrveg_lgat(ilg,icc),
     +         nlitr_sgat(ilg), nlitrveg_sgat(ilg,icc),
     +         nlitr_rgat(ilg), nlitrveg_rgat(ilg,icc),
     +         gl2bl_grass_nflux_gavggat(ilg),
     +         gl2bl_grass_nfluxgat(ilg,icc),
     +         c2n_lgat(ilg), c2nveg_lgat(ilg,icc),
     +         c2n_sgat(ilg), c2nveg_sgat(ilg,icc),
     +         c2n_rgat(ilg), c2nveg_rgat(ilg,icc),
     +         c2n_wpgat(ilg),c2nveg_wpgat(ilg,icc),
     +         c2n_litrgat(ilg), c2nveg_litrgat(ilg,iccp1),
     +         c2n_humusgat(ilg), c2nveg_humusgat(ilg,iccp1),
     +         nhumtrsgat(ilg), nhumtrsveggat(ilg,iccp1),
     +         nmineral_litrgat(ilg), nmineralveg_litrgat(ilg,iccp1),
     +         nmineral_humusgat(ilg), nmineralveg_humusgat(ilg,iccp1),
     +         nimmobil_nh4gat(ilg), nimmobilveg_nh4gat(ilg,iccp1),
     +         nimmobil_no3gat(ilg), nimmobilveg_no3gat(ilg,iccp1),
     +         fNnetlandgat(ilg), fNnetlandveggat(ilg,iccp1),
     3         bnfrow(nlat,nmos), bnfvegrow(nlat,nmos,iccp1),
     4         bnf_anthroprow(nlat,nmos), bnf_naturalrow(nlat,nmos),
     5         nh4_massrow(nlat,nmos,iccp1),
     6         no3_massrow(nlat,nmos,iccp1), nitrifrow(nlat,nmos),
     7         nitrifvegrow(nlat,nmos,iccp1), soilPHrow(nlat,nmos),
     8         no_nitrow(nlat,nmos), no_denitrow(nlat,nmos),
     9         no_nitdenitrow(nlat,nmos),nvolrow(nlat,nmos),
     +         no_nitvegrow(nlat,nmos,iccp1),
     +         no_denitvegrow(nlat,nmos,iccp1),
     +         no_nitdenitvegrow(nlat,nmos,iccp1),
     +         n2o_nitrow(nlat,nmos), n2o_denitrow(nlat,nmos),
     +         n2o_nitdenitrow(nlat,nmos),nvolvegrow(nlat,nmos,iccp1),
     +         n2o_nitvegrow(nlat,nmos,iccp1),
     +         n2o_denitvegrow(nlat,nmos,iccp1),
     +         n2o_nitdenitvegrow(nlat,nmos,iccp1),
     +         n2_denitrow(nlat,nmos), n2_denitvegrow(nlat,nmos,iccp1),
     +         nleachrow(nlat,nmos), nleachvegrow(nlat,nmos,iccp1),
     +         appl_fertrow(nlat,nmos,iccp1),
     +         ndep_nh4row(nlat,nmos,iccp1),
     +         ndep_no3row(nlat,nmos,iccp1),
     +         ngleafmasrow(nlat,nmos,icc),
     +         ngleafmasnsrow(nlat,nmos,icc),
     +         ngleafmassrow(nlat,nmos,icc),nbleafmasrow(nlat,nmos,icc),
     +         nstemmassrow(nlat,nmos,icc),
     +         nstemmassnsrow(nlat,nmos,icc),
     +         nstemmasssrow(nlat,nmos,icc),
     +         nrootmassrow(nlat,nmos,icc),
     +         nrootmassnsrow(nlat,nmos,icc),
     +         nrootmasssrow(nlat,nmos,icc),
     +         nlitrmassrow(nlat,nmos,iccp1),
     +         soilnmasrow(nlat,nmos,iccp1),
     +         nvgbiomas_vegrow(nlat,nmos,icc),
     +         nvgbiomasrow(nlat,nmos),
     +         ndemandveg_wprow(nlat,nmos,icc),
     +         ndemandveg_wp_npprow(nlat,nmos,icc),
     +         nuptake_p_nh4row(nlat,nmos),
     +         nuptakeveg_p_nh4row(nlat,nmos,icc),
     +         nuptake_p_no3row(nlat,nmos),
     +         nuptakeveg_p_no3row(nlat,nmos,icc),
     +         nuptake_a_actl_nh4row(nlat,nmos),
     +         nuptakeveg_a_actl_nh4row(nlat,nmos,icc),
     +         nuptake_a_actl_no3row(nlat,nmos),
     +         nuptakeveg_a_actl_no3row(nlat,nmos,icc),
     +         nalloc_lrow(nlat,nmos), nallocveg_lrow(nlat,nmos,icc),
     +         nalloc_srow(nlat,nmos), nallocveg_srow(nlat,nmos,icc),
     +         nalloc_rrow(nlat,nmos), nallocveg_rrow(nlat,nmos,icc),
     +         nresorped_srow(nlat,nmos),
     +         nresorpedveg_srow(nlat,nmos,icc),
     +         nresorped_rrow(nlat,nmos),
     +         nresorpedveg_rrow(nlat,nmos,icc),
     +         nre_alloc_s2lrow(nlat,nmos),
     +         nre_allocveg_s2lrow(nlat,nmos,icc),
     +         nre_alloc_r2lrow(nlat,nmos),
     +         nre_allocveg_r2lrow(nlat,nmos,icc),
     +         nleafns2srow(nlat,nmos), nleafns2svegrow(nlat,nmos,icc),
     +         nstemns2srow(nlat,nmos), nstemns2svegrow(nlat,nmos,icc),
     +         nrootns2srow(nlat,nmos), nrootns2svegrow(nlat,nmos,icc),
     +         nlitr_lrow(nlat,nmos), nlitrveg_lrow(nlat,nmos,icc),
     +         nlitr_srow(nlat,nmos), nlitrveg_srow(nlat,nmos,icc),
     +         nlitr_rrow(nlat,nmos), nlitrveg_rrow(nlat,nmos,icc),
     +         gl2bl_grass_nflux_gavgrow(nlat,nmos),
     +         gl2bl_grass_nfluxrow(nlat,nmos,icc),
     +         c2n_lrow(nlat,nmos), c2nveg_lrow(nlat,nmos,icc),
     +         c2n_srow(nlat,nmos), c2nveg_srow(nlat,nmos,icc),
     +         c2n_rrow(nlat,nmos), c2nveg_rrow(nlat,nmos,icc),
     +         c2n_wprow(nlat,nmos),c2nveg_wprow(nlat,nmos,icc),
     +         c2n_litrrow(nlat,nmos), c2nveg_litrrow(nlat,nmos,iccp1),
     +        c2n_humusrow(nlat,nmos), c2nveg_humusrow(nlat,nmos,iccp1),
     +         nhumtrsrow(nlat,nmos), nhumtrsvegrow(nlat,nmos,iccp1),
     +         nmineral_litrrow(nlat,nmos),
     +         nmineralveg_litrrow(nlat,nmos,iccp1),
     +         nmineral_humusrow(nlat,nmos),
     +         nmineralveg_humusrow(nlat,nmos,iccp1),
     +         nimmobil_nh4row(nlat,nmos),
     +         nimmobilveg_nh4row(nlat,nmos,iccp1),
     +         nimmobil_no3row(nlat,nmos),
     +         nimmobilveg_no3row(nlat,nmos,iccp1),
     +         fNnetlandrow(nlat,nmos),fNnetlandvegrow(nlat,nmos,iccp1)

c----------------------------------------------------------------------
      do 100 k=1,nml
          sdeprow(ilmos(k),jlmos(k))        = sdepgat(k)
          co2concrow(ilmos(k),jlmos(k))     = co2concgat(k)
          ch4concrow(ilmos(k),jlmos(k))     = ch4concgat(k)
          cfluxcgrow(ilmos(k),jlmos(k))     = cfluxcggat(k)
          cfluxcsrow(ilmos(k),jlmos(k))     = cfluxcsgat(k)
          canresrow(ilmos(k),jlmos(k))      = canresgat(k)
          xdiffus(ilmos(k))                 = xdiffusgat(k)
          prbfrhucgrd(ilmos(k))             = prbfrhucgat(k)
          extnprobgrd(ilmos(k))             = extnprobgat(k)
          vgbiomasrow(ilmos(k),jlmos(k))    = vgbiomasgat(k)
          vgbiomasnsrow(ilmos(k),jlmos(k))  = vgbiomasgat_ns(k)
          vgbiomassrow(ilmos(k),jlmos(k))   = vgbiomasgat_s(k)
          gavgltmsrow(ilmos(k),jlmos(k))    = gavgltmsgat(k)
          gavglairow(ilmos(k),jlmos(k))     = gavglaigat(k)
          npprow(ilmos(k),jlmos(k))         = nppgat(k)
          neprow(ilmos(k),jlmos(k))         = nepgat(k)
          hetroresrow(ilmos(k),jlmos(k))    = hetroresgat(k)
          autoresrow(ilmos(k),jlmos(k))     = autoresgat(k)
          soilresprow(ilmos(k),jlmos(k))    = soilrespgat(k)
          rmrow(ilmos(k),jlmos(k))          = rmgat(k)
          rgrow(ilmos(k),jlmos(k))          = rggat(k)
          nbprow(ilmos(k),jlmos(k))         = nbpgat(k)
          litresrow(ilmos(k),jlmos(k))      = litresgat(k)
          socresrow(ilmos(k),jlmos(k))      = socresgat(k)
          gpprow(ilmos(k),jlmos(k))         = gppgat(k)
          dstcemlsrow(ilmos(k),jlmos(k))    = dstcemlsgat(k)
          litrfallrow(ilmos(k),jlmos(k))    = litrfallgat(k)
          humiftrsrow(ilmos(k),jlmos(k))    = humiftrsgat(k)
          rmlrow(ilmos(k),jlmos(k))         = rmlgat(k)
          rmsrow(ilmos(k),jlmos(k))         = rmsgat(k)
          rmrrow(ilmos(k),jlmos(k))         = rmrgat(k)
          burnfracrow(ilmos(k),jlmos(k))    = burnfracgat(k)
          ltermrow(ilmos(k),jlmos(k))       = ltermgat(k)
          lucemcomrow(ilmos(k),jlmos(k))    = lucemcomgat(k)
          lucltrinrow(ilmos(k),jlmos(k))    = lucltringat(k)
          lucsocinrow(ilmos(k),jlmos(k))    = lucsocingat(k)
          dstcemls3row(ilmos(k),jlmos(k))   = dstcemls3gat(k)
          farerow(ilmos(k),jlmos(k))        = faregat(k)
          gavgscmsrow(ilmos(k),jlmos(k))    = gavgscmsgat(k)
!          wetfracrow(ilmos(k))             = wetfracgat(k)
!          slopefrac_row(ilmos(k))          = slopefrac_gat(k)
          ch4WetSpecrow(ilmos(k),jlmos(k))  = ch4WetSpecgat(k)
          wetfdynrow(ilmos(k),jlmos(k))     = wetfdyngat(k)
          ch4WetDynrow(ilmos(k),jlmos(k))   = ch4WetDyngat(k)
          ch4soillsrow(ilmos(k),jlmos(k))   = ch4soillsgat(k)
          wetfrac_presrow(ilmos(k),jlmos(k))= wetfrac_presgat(k)

          twarmmrow(ilmos(k),jlmos(k))   = twarmmgat(k)
          tcoldmrow(ilmos(k),jlmos(k))   = tcoldmgat(k)
          gdd5row(ilmos(k),jlmos(k))     = gdd5gat(k)
          aridityrow(ilmos(k),jlmos(k))  = ariditygat(k)
          srplsmonrow(ilmos(k),jlmos(k)) = srplsmongat(k)
          defctmonrow(ilmos(k),jlmos(k)) = defctmongat(k)
          anndefctrow(ilmos(k),jlmos(k)) = anndefctgat(k)
          annsrplsrow(ilmos(k),jlmos(k)) = annsrplsgat(k)
          annpcprow(ilmos(k),jlmos(k))   = annpcpgat(k)
          dry_season_lengthrow(ilmos(k),jlmos(k)) =
     1                           dry_season_lengthgat(k)
          bnfrow(ilmos(k),jlmos(k))         = bnfgat(k)
          bnf_anthroprow(ilmos(k),jlmos(k)) = bnf_anthropgat(k)
          bnf_naturalrow(ilmos(k),jlmos(k)) = bnf_naturalgat(k)
          soilPHrow(ilmos(k),jlmos(k))      = soilPHgat(k)
          nitrifrow(ilmos(k),jlmos(k))      = nitrifgat(k)
          no_nitrow(ilmos(k),jlmos(k))      = no_nitgat(k)
          no_denitrow(ilmos(k),jlmos(k))    = no_denitgat(k)
          no_nitdenitrow(ilmos(k),jlmos(k)) = no_nitdenitgat(k)
          n2o_nitrow(ilmos(k),jlmos(k))     = n2o_nitgat(k)
          n2o_denitrow(ilmos(k),jlmos(k))   = n2o_denitgat(k)
          n2o_nitdenitrow(ilmos(k),jlmos(k))= n2o_nitdenitgat(k)
          n2_denitrow(ilmos(k),jlmos(k))    = n2_denitgat(k)
          nvolrow(ilmos(k),jlmos(k))        = nvolgat(k)
          nleachrow(ilmos(k),jlmos(k))      = nleachgat(k)
          nuptake_p_nh4row(ilmos(k),jlmos(k))= nuptake_p_nh4gat(k)
          nuptake_p_no3row(ilmos(k),jlmos(k))= nuptake_p_no3gat(k)
          nuptake_a_actl_nh4row(ilmos(k),jlmos(k))=
     1                                        nuptake_a_actl_nh4gat(k)
          nuptake_a_actl_no3row(ilmos(k),jlmos(k))=
     1                                        nuptake_a_actl_no3gat(k)
          nalloc_lrow(ilmos(k),jlmos(k))    = nalloc_lgat(k)
          nalloc_srow(ilmos(k),jlmos(k))    = nalloc_sgat(k)
          nalloc_rrow(ilmos(k),jlmos(k))    = nalloc_rgat(k)
          nresorped_srow(ilmos(k),jlmos(k)) = nresorped_sgat(k)
          nresorped_rrow(ilmos(k),jlmos(k)) = nresorped_rgat(k)
          nre_alloc_s2lrow(ilmos(k),jlmos(k))= nre_alloc_s2lgat(k)
          nre_alloc_r2lrow(ilmos(k),jlmos(k))= nre_alloc_r2lgat(k)
          nleafns2srow(ilmos(k),jlmos(k))   = nleafns2sgat(k)
          nstemns2srow(ilmos(k),jlmos(k))   = nstemns2sgat(k)
          nrootns2srow(ilmos(k),jlmos(k))   = nrootns2sgat(k)
          nlitr_lrow(ilmos(k),jlmos(k))     = nlitr_lgat(k)
          nlitr_srow(ilmos(k),jlmos(k))     = nlitr_sgat(k)
          nlitr_rrow(ilmos(k),jlmos(k))     = nlitr_rgat(k)
          gl2bl_grass_nflux_gavgrow(ilmos(k),jlmos(k))=
     1                                   gl2bl_grass_nflux_gavggat(k)
          nhumtrsrow(ilmos(k),jlmos(k))     = nhumtrsgat(k)
          nmineral_litrrow(ilmos(k),jlmos(k))= nmineral_litrgat(k)
          nmineral_humusrow(ilmos(k),jlmos(k))= nmineral_humusgat(k)
          nimmobil_nh4row(ilmos(k),jlmos(k))= nimmobil_nh4gat(k)
          nimmobil_no3row(ilmos(k),jlmos(k))= nimmobil_no3gat(k)
          fNnetlandrow(ilmos(k),jlmos(k))   = fNnetlandgat(k)
          nvgbiomasrow(ilmos(k),jlmos(k))   = nvgbiomasgat(k)

100   continue
c
      do 101 l=1,icc
       do 101 k=1,nml
          smfuncvegrow(ilmos(k),jlmos(k),l) = smfuncveggat(k,l)
          mtermrow(ilmos(k),jlmos(k),l)     = mtermgat(k,l)
          btermrow(ilmos(k),jlmos(k),l)     = btermgat(k,l)
          ailcgrow(ilmos(k),jlmos(k),l)     = ailcggat(k,l)
          ailcgsrow(ilmos(k),jlmos(k),l)    = ailcgsgat(k,l)
          co2i1cgrow(ilmos(k),jlmos(k),l)   = co2i1cggat(k,l)
          co2i1csrow(ilmos(k),jlmos(k),l)   = co2i1csgat(k,l)
          co2i2cgrow(ilmos(k),jlmos(k),l)   = co2i2cggat(k,l)
          co2i2csrow(ilmos(k),jlmos(k),l)   = co2i2csgat(k,l)
          slairow(ilmos(k),jlmos(k),l)      = slaigat(k,l)
          anvegrow(ilmos(k),jlmos(k),l)     = anveggat(k,l)
          rmlvegrow(ilmos(k),jlmos(k),l)    = rmlveggat(k,l)
          pfcancmxrow(ilmos(k),jlmos(k),l)  = pfcancmxgat(k,l)
          nfcancmxrow(ilmos(k),jlmos(k),l)  = nfcancmxgat(k,l)
          fcancmxrow(ilmos(k),jlmos(k),l)   = fcancmxgat(k,l)
          stemmassrow(ilmos(k),jlmos(k),l)  = stemmassgat(k,l)
          stemmassnsrow(ilmos(k),jlmos(k),l)= stemmassgat_ns(k,l)
          stemmasssrow(ilmos(k),jlmos(k),l) = stemmassgat_s(k,l)
          rootmassrow(ilmos(k),jlmos(k),l)  = rootmassgat(k,l)
          rootmassnsrow(ilmos(k),jlmos(k),l)= rootmassgat_ns(k,l)
          rootmasssrow(ilmos(k),jlmos(k),l) = rootmassgat_s(k,l)
          pstemmassrow(ilmos(k),jlmos(k),l) = pstemmassgat(k,l)
          pgleafmassrow(ilmos(k),jlmos(k),l)= pgleafmassgat(k,l)
          gleafmasrow(ilmos(k),jlmos(k),l)  = gleafmasgat(k,l)
          gleafmasnsrow(ilmos(k),jlmos(k),l)= gleafmasgat_ns(k,l)
          gleafmassrow(ilmos(k),jlmos(k),l) = gleafmasgat_s(k,l)
          bleafmasrow(ilmos(k),jlmos(k),l)  = bleafmasgat(k,l)
          ailcbrow(ilmos(k),jlmos(k),l)     = ailcbgat(k,l)
          flhrlossrow(ilmos(k),jlmos(k),l)  = flhrlossgat(k,l)
          pandaysrow(ilmos(k),jlmos(k),l)   = pandaysgat(k,l)
          lfstatusrow(ilmos(k),jlmos(k),l)  = lfstatusgat(k,l)
          grwtheffrow(ilmos(k),jlmos(k),l)  = grwtheffgat(k,l)
          lystmmasrow(ilmos(k),jlmos(k),l)  = lystmmasgat(k,l)
          lyrotmasrow(ilmos(k),jlmos(k),l)  = lyrotmasgat(k,l)
          lmaxtrow(ilmos(k),jlmos(k),l)     = lmaxtgat(k,l)
          smaxtrow(ilmos(k),jlmos(k),l)     = smaxtgat(k,l)
          rmaxtrow(ilmos(k),jlmos(k),l)     = rmaxtgat(k,l)
          lygleafmasmaxrow(ilmos(k),jlmos(k),l)= lygleafmasmaxgat(k,l)
          lystemmassmaxrow(ilmos(k),jlmos(k),l)= lystemmassmaxgat(k,l)
          lyrootmassmaxrow(ilmos(k),jlmos(k),l)= lyrootmassmaxgat(k,l)
          tymaxlairow(ilmos(k),jlmos(k),l)  = tymaxlaigat(k,l)
          stmhrlosrow(ilmos(k),jlmos(k),l)  = stmhrlosgat(k,l)
          bmasvegrow(ilmos(k),jlmos(k),l)   = bmasveggat(k,l)
          rothrlosrow(ilmos(k),jlmos(k),l)  = rothrlosgat(k,l)
          veghghtrow(ilmos(k),jlmos(k),l)   = veghghtgat(k,l)
          rootdpthrow(ilmos(k),jlmos(k),l)  = rootdpthgat(k,l)
          tltrleafrow(ilmos(k),jlmos(k),l)  = tltrleafgat(k,l)
          tltrstemrow(ilmos(k),jlmos(k),l)  = tltrstemgat(k,l)
          tltrrootrow(ilmos(k),jlmos(k),l)  = tltrrootgat(k,l)
          leaflitrrow(ilmos(k),jlmos(k),l)  = leaflitrgat(k,l)
          roottemprow(ilmos(k),jlmos(k),l)  = roottempgat(k,l)
          afrleafrow(ilmos(k),jlmos(k),l)   = afrleafgat(k,l)
          afrstemrow(ilmos(k),jlmos(k),l)   = afrstemgat(k,l)
          afrrootrow(ilmos(k),jlmos(k),l)   = afrrootgat(k,l)
          wtstatusrow(ilmos(k),jlmos(k),l)  = wtstatusgat(k,l)
          ltstatusrow(ilmos(k),jlmos(k),l)  = ltstatusgat(k,l)
          nppvegrow(ilmos(k),jlmos(k),l)    = nppveggat(k,l)
          rmlvegaccrow(ilmos(k),jlmos(k),l) = rmlvegaccgat(k,l)
          rmsvegrow(ilmos(k),jlmos(k),l)    = rmsveggat(k,l)
          rmrvegrow(ilmos(k),jlmos(k),l)    = rmrveggat(k,l)
          rgvegrow(ilmos(k),jlmos(k),l)     = rgveggat(k,l)
          gppvegrow(ilmos(k),jlmos(k),l)    = gppveggat(k,l)
          vcmax0row(ilmos(k),jlmos(k),l)    = vcmax0gat(k,l)
          leafns2srow(ilmos(k),jlmos(k),l)  = leafns2sgat(k,l)
          stemns2srow(ilmos(k),jlmos(k),l)  = stemns2sgat(k,l)
          rootns2srow(ilmos(k),jlmos(k),l)  = rootns2sgat(k,l)
          re_alloc_s2lrow(ilmos(k),jlmos(k),l)  = re_alloc_s2lgat(k,l)
          re_alloc_r2lrow(ilmos(k),jlmos(k),l)  = re_alloc_r2lgat(k,l)
          re_alloc_sr2lrow(ilmos(k),jlmos(k),l) = re_alloc_sr2lgat(k,l)
          vgbiomas_vegrow(ilmos(k),jlmos(k),l)  = vgbiomas_veggat(k,l)
          vgbiomasns_vegrow(ilmos(k),jlmos(k),l)= vgbiomasns_veggat(k,l)
          vgbiomass_vegrow(ilmos(k),jlmos(k),l) = vgbiomass_veggat(k,l)
          autoresvegrow(ilmos(k),jlmos(k),l)    = autoresveggat(k,l)
          pftexistrow(ilmos(k),jlmos(k),l)      = pftexistgat(k,l)
          ancsvegrow(ilmos(k),jlmos(k),l)       = ancsveggat(k,l)
          ancgvegrow(ilmos(k),jlmos(k),l)       = ancgveggat(k,l)
          rmlcsvegrow(ilmos(k),jlmos(k),l)      = rmlcsveggat(k,l)
          rmlcgvegrow(ilmos(k),jlmos(k),l)      = rmlcgveggat(k,l)
          litrfallvegrow(ilmos(k),jlmos(k),l)   = litrfallveggat(k,l)
c
          ngleafmasrow(ilmos(k),jlmos(k),l)     = ngleafmasgat(k,l)
          ngleafmasnsrow(ilmos(k),jlmos(k),l)   = ngleafmasgat_ns(k,l)
          ngleafmassrow(ilmos(k),jlmos(k),l)    = ngleafmasgat_s(k,l)
          nbleafmasrow(ilmos(k),jlmos(k),l)     = nbleafmasgat(k,l)
          nstemmassrow(ilmos(k),jlmos(k),l)     = nstemmassgat(k,l)
          nstemmassnsrow(ilmos(k),jlmos(k),l)   = nstemmassgat_ns(k,l)
          nstemmasssrow(ilmos(k),jlmos(k),l)    = nstemmassgat_s(k,l)
          nrootmassrow(ilmos(k),jlmos(k),l)     = nrootmassgat(k,l)
          nrootmassnsrow(ilmos(k),jlmos(k),l)   = nrootmassgat_ns(k,l)
          nrootmasssrow(ilmos(k),jlmos(k),l)    = nrootmassgat_s(k,l)
          nvgbiomas_vegrow(ilmos(k),jlmos(k),l) = nvgbiomas_veggat(k,l)
          ndemandveg_wprow(ilmos(k),jlmos(k),l) = ndemandveg_wpgat(k,l)
          ndemandveg_wp_npprow(ilmos(k),jlmos(k),l)=
     1                                        ndemandveg_wp_nppgat(k,l)
          c2nveg_lrow(ilmos(k),jlmos(k),l)      = c2nveg_lgat(k,l)
          c2nveg_srow(ilmos(k),jlmos(k),l)      = c2nveg_sgat(k,l)
          c2nveg_rrow(ilmos(k),jlmos(k),l)      = c2nveg_rgat(k,l)
          c2nveg_wprow(ilmos(k),jlmos(k),l)     = c2nveg_wpgat(k,l)
          nuptakeveg_p_nh4row(ilmos(k),jlmos(k),l)=
     1                                          nuptakeveg_p_nh4gat(k,l)
          nuptakeveg_p_no3row(ilmos(k),jlmos(k),l)=
     1                                          nuptakeveg_p_no3gat(k,l)
          nuptakeveg_a_actl_nh4row(ilmos(k),jlmos(k),l)=
     1                                     nuptakeveg_a_actl_nh4gat(k,l)
          nuptakeveg_a_actl_no3row(ilmos(k),jlmos(k),l)=
     1                                     nuptakeveg_a_actl_no3gat(k,l)

          nallocveg_lrow(ilmos(k),jlmos(k),l)  = nallocveg_lgat(k,l)
          nallocveg_srow(ilmos(k),jlmos(k),l)  = nallocveg_sgat(k,l)
          nallocveg_rrow(ilmos(k),jlmos(k),l)  = nallocveg_rgat(k,l)
          nresorpedveg_srow(ilmos(k),jlmos(k),l)= nresorpedveg_sgat(k,l)
          nresorpedveg_rrow(ilmos(k),jlmos(k),l)= nresorpedveg_rgat(k,l)
          nre_allocveg_s2lrow(ilmos(k),jlmos(k),l)=
     1                                          nre_allocveg_s2lgat(k,l)
          nre_allocveg_r2lrow(ilmos(k),jlmos(k),l)=
     1                                          nre_allocveg_r2lgat(k,l)
          nleafns2svegrow(ilmos(k),jlmos(k),l) = nleafns2sveggat(k,l)
          nstemns2svegrow(ilmos(k),jlmos(k),l) = nstemns2sveggat(k,l)
          nrootns2svegrow(ilmos(k),jlmos(k),l) = nrootns2sveggat(k,l)
          nlitrveg_lrow(ilmos(k),jlmos(k),l)   = nlitrveg_lgat(k,l)
          nlitrveg_srow(ilmos(k),jlmos(k),l)   = nlitrveg_sgat(k,l)
          nlitrveg_rrow(ilmos(k),jlmos(k),l)   = nlitrveg_rgat(k,l)
          gl2bl_grass_nfluxrow(ilmos(k),jlmos(k),l)=
     1                                        gl2bl_grass_nfluxgat(k,l)

c         fire variables
          emit_co2row(ilmos(k),jlmos(k),l)    = emit_co2gat(k,l)
          emit_corow(ilmos(k),jlmos(k),l)     = emit_cogat(k,l)
          emit_ch4row(ilmos(k),jlmos(k),l)    = emit_ch4gat(k,l)
          emit_nmhcrow(ilmos(k),jlmos(k),l)   = emit_nmhcgat(k,l)
          emit_h2row(ilmos(k),jlmos(k),l)     = emit_h2gat(k,l)
          emit_noxrow(ilmos(k),jlmos(k),l)    = emit_noxgat(k,l)
          emit_n2orow(ilmos(k),jlmos(k),l)    = emit_n2ogat(k,l)
          emit_pm25row(ilmos(k),jlmos(k),l)   = emit_pm25gat(k,l)
          emit_tpmrow(ilmos(k),jlmos(k),l)    = emit_tpmgat(k,l)
          emit_tcrow(ilmos(k),jlmos(k),l)     = emit_tcgat(k,l)
          emit_ocrow(ilmos(k),jlmos(k),l)     = emit_ocgat(k,l)
          emit_bcrow(ilmos(k),jlmos(k),l)     = emit_bcgat(k,l)
          burnvegfrow(ilmos(k),jlmos(k),l)    = burnvegfgat(k,l)
c
101   continue
c
      do 102 l=1,iccp1
       do 102 k=1,nml
          litrmassrow(ilmos(k),jlmos(k),l)    = litrmassgat(k,l)
          soilcmasrow(ilmos(k),jlmos(k),l)    = soilcmasgat(k,l)
          hetroresvegrow(ilmos(k),jlmos(k),l) = hetroresveggat(k,l)
          litresvegrow(ilmos(k),jlmos(k),l)   = litresveggat(k,l)
          soilcresvegrow(ilmos(k),jlmos(k),l) = soilcresveggat(k,l)
          nepvegrow(ilmos(k),jlmos(k),l)      = nepveggat(k,l)
          nbpvegrow(ilmos(k),jlmos(k),l)      = nbpveggat(k,l)
          humiftrsvegrow(ilmos(k),jlmos(k),l) = humiftrsveggat(k,l)
          bnfvegrow(ilmos(k),jlmos(k),l)      = bnfveggat(k,l)
          nh4_massrow(ilmos(k),jlmos(k),l)    = nh4_massgat(k,l)
          no3_massrow(ilmos(k),jlmos(k),l)    = no3_massgat(k,l)
          nitrifvegrow(ilmos(k),jlmos(k),l)   = nitrifveggat(k,l)
          no_nitvegrow(ilmos(k),jlmos(k),l)   = no_nitveggat(k,l)
          no_denitvegrow(ilmos(k),jlmos(k),l) = no_denitveggat(k,l)
          no_nitdenitvegrow(ilmos(k),jlmos(k),l)= no_nitdenitveggat(k,l)
          n2o_nitvegrow(ilmos(k),jlmos(k),l)  = n2o_nitveggat(k,l)
          n2o_denitvegrow(ilmos(k),jlmos(k),l)= n2o_denitveggat(k,l)
          n2o_nitdenitvegrow(ilmos(k),jlmos(k),l)=
     1                                          n2o_nitdenitveggat(k,l)
          n2_denitvegrow(ilmos(k),jlmos(k),l) = n2_denitveggat(k,l)
          nvolvegrow(ilmos(k),jlmos(k),l)     = nvolveggat(k,l)
          nleachvegrow(ilmos(k),jlmos(k),l)   = nleachveggat(k,l)
          appl_fertrow(ilmos(k),jlmos(k),l)   = appl_fertgat(k,l)
          ndep_nh4row(ilmos(k),jlmos(k),l)    = ndep_nh4gat(k,l)
          ndep_no3row(ilmos(k),jlmos(k),l)    = ndep_no3gat(k,l)
          nlitrmassrow(ilmos(k),jlmos(k),l)   = nlitrmassgat(k,l)
          soilnmasrow(ilmos(k),jlmos(k),l)    = soilnmasgat(k,l)
          c2nveg_litrrow(ilmos(k),jlmos(k),l) = c2nveg_litrgat(k,l)
          c2nveg_humusrow(ilmos(k),jlmos(k),l)= c2nveg_humusgat(k,l)
          nhumtrsvegrow(ilmos(k),jlmos(k),l)  = nhumtrsveggat(k,l)
          nmineralveg_litrrow(ilmos(k),jlmos(k),l) =
     +                                        nmineralveg_litrgat(k,l)
          nmineralveg_humusrow(ilmos(k),jlmos(k),l)=
     +                                        nmineralveg_humusgat(k,l)
          nimmobilveg_nh4row(ilmos(k),jlmos(k),l)  =
     +                                        nimmobilveg_nh4gat(k,l)
          nimmobilveg_no3row(ilmos(k),jlmos(k),l)  =
     +                                        nimmobilveg_no3gat(k,l)
          fNnetlandvegrow(ilmos(k),jlmos(k),l)     =
     +                                        fNnetlandveggat(k,l)
102   continue
c
      do 106 l=1,2     !2 pfts (ndl dcd & crops)
       do 106 k=1,nml
          colddaysrow(ilmos(k),jlmos(k),l)=colddaysgat(k,l)
106   continue
c
      do 201 l=1,ican
       do 201 k=1,nml
          ailcrow(ilmos(k),jlmos(k),l)    = ailcgat(k,l)
          zolncrow(ilmos(k),jlmos(k),l)   = zolncgat(k,l)
          cmasvegcrow(ilmos(k),jlmos(k),l)= cmasvegcgat(k,l)
          paicrow(ilmos(k),jlmos(k),l)    = paicgat(k,l)
          slaicrow(ilmos(k),jlmos(k),l)   = slaicgat(k,l)
          alvsctmrow(ilmos(k),jlmos(k),l) = alvsctmgat(k,l)
          alirctmrow(ilmos(k),jlmos(k),l) = alirctmgat(k,l)
201   continue
c
      do 250 l=1,ignd
       do 250 k=1,nml
          sandrow(ilmos(k),jlmos(k),l)     = sandgat(k,l)
          clayrow(ilmos(k),jlmos(k),l)     = claygat(k,l)
          orgmrow(ilmos(k),jlmos(k),l)     = orgmgat(k,l)
          tbaraccrow_m(ilmos(k),jlmos(k),l)= tbaraccgat_m(k,l)
          !thlqaccrow_m(ilmos(k),jlmos(k),l)= thlqaccgat_m(k,l)
          !thicaccrow_m(ilmos(k),jlmos(k),l)= thicaccgat_m(k,l)

250   continue
c
      do 280 l=1,icc
       do 280 m=1,ignd
        do 280 k=1,nml
          rmatctemrow(ilmos(k),jlmos(k),l,m) = rmatctemgat(k,l,m)
280   continue
c
      do 290 l=1,ican
       do 290 m=1,ignd
        do 290 k=1,nml
          rmatcrow(ilmos(k),jlmos(k),l,m) = rmatcgat(k,l,m)
290   continue
c

c     this class variable is scattered here, but it gathered in classg,
c     not in ctemg2. jm jan 8 2013.
      do 300 l=1,icp1
       do 300 k=1,nml
          fcanrow(ilmos(k),jlmos(k),l)     = fcangat(k,l)
300   continue

c    scatter peatland variables----------------------------------------\
      do 400 k=1,nml
          anmossrow(ilmos(k),jlmos(k)) = anmossgat(k)
          rmlmossrow(ilmos(k),jlmos(k))= rmlmossgat(k)
          gppmossrow(ilmos(k),jlmos(k))= gppmossgat(k)
          armossrow(ilmos(k),jlmos(k)) = armossgat(k)
          nppmossrow(ilmos(k),jlmos(k))= nppmossgat(k)
          peatdeprow (ilmos(k),jlmos(k))   = peatdepgat(k)
          litrmsmossrow(ilmos(k),jlmos(k)) = litrmsmossgat(k)
          Cmossmasrow(ilmos(k),jlmos(k))   = Cmossmasgat(k)
          dmossrow(ilmos(k),jlmos(k))      = dmossgat(k)
          ipeatlandrow(ilmos(k),jlmos(k))  = ipeatlandgat(k)
          pddrow(ilmos(k),jlmos(k))        = pddgat(k)
400   continue

      return
      end
