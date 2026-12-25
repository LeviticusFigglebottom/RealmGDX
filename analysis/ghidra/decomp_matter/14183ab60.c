
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

longlong *
FUN_14183ab60(longlong param_1,longlong *param_2,int param_3,int param_4,float param_5,
             float *param_6)

{
  code *pcVar1;
  undefined1 auVar2 [12];
  undefined1 auVar3 [12];
  undefined1 auVar4 [12];
  bool bVar5;
  float fVar6;
  float fVar7;
  uint uVar8;
  undefined4 uVar9;
  char cVar10;
  longlong lVar11;
  longlong lVar12;
  longlong *plVar13;
  float *pfVar14;
  undefined4 *puVar15;
  ulonglong uVar16;
  uint uVar17;
  uint uVar18;
  uint uVar19;
  int iVar20;
  int iVar21;
  undefined8 *puVar22;
  int iVar23;
  float fVar24;
  float fVar25;
  undefined1 auVar26 [12];
  float fVar30;
  float fVar31;
  float fVar32;
  undefined1 auVar27 [16];
  undefined1 auVar28 [16];
  undefined1 auVar29 [16];
  float fVar33;
  undefined8 uVar34;
  undefined8 uVar35;
  float fVar36;
  float fVar37;
  float fVar38;
  float fVar39;
  float fVar40;
  float fVar41;
  float fVar42;
  float fVar43;
  float fVar44;
  float fVar45;
  float fVar46;
  float fVar47;
  float fVar48;
  ulonglong in_stack_fffffffffffffe18;
  undefined8 in_stack_fffffffffffffe20;
  int iStack_1b8;
  int iStack_1b4;
  int iStack_1b0;
  undefined8 uStack_1a8;
  longlong lStack_1a0;
  undefined8 uStack_198;
  longlong lStack_190;
  undefined8 uStack_188;
  longlong lStack_180;
  undefined8 uStack_178;
  longlong lStack_170;
  undefined8 uStack_168;
  longlong lStack_160;
  undefined8 uStack_158;
  longlong lStack_150;
  undefined1 auStack_148 [8];
  undefined8 uStack_140;
  int iStack_138;
  undefined8 uStack_130;
  undefined8 uStack_128;
  float fStack_120;
  float fStack_11c;
  float fStack_118;
  int iStack_114;
  int iStack_110;
  int iStack_10c;
  int iStack_108;
  float fStack_104;
  undefined4 uStack_100;
  undefined1 auStack_fc [188];
  
  uVar18 = (uint)((ulonglong)in_stack_fffffffffffffe20 >> 0x20);
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  *param_2 = 0;
  lVar11 = FUN_144d5e2b0(0x2e0,0);
  if (lVar11 != 0) {
    lVar12 = FUN_142fddd80(lVar11);
    lVar11 = 0;
    if (lVar12 == 0) goto code_r0x00014183abe3;
    cVar10 = FUN_144de8880(lVar12);
    lVar11 = lVar12;
    if (cVar10 != '\0') goto code_r0x00014183abe3;
  }
  lVar11 = 0;
code_r0x00014183abe3:
  FUN_144dde580(lVar11);
  plVar13 = (longlong *)*param_2;
  *param_2 = lVar11;
  if (((plVar13 != (longlong *)0x0) && (cVar10 = FUN_144de8da0(plVar13), cVar10 != '\0')) &&
     (cVar10 = FUN_144dde600(plVar13), cVar10 != '\0')) {
    (**(code **)(*plVar13 + 0x148))(plVar13,0);
    FUN_144d5e390(plVar13,0);
  }
  uVar8 = _DAT_145937090;
  fVar7 = _DAT_14593704c;
  fVar6 = _DAT_145937014;
  if ((param_3 < 0) ||
     (iVar20 = *(int *)(param_1 + 0xd32c), iVar20 * *(int *)(param_1 + 0xd330) <= param_3)) {
    FUN_144d5d2d0(&UNK_14619b638,&UNK_14619ae60,0x62a,&UNK_14619b5a0,
                  in_stack_fffffffffffffe18 & 0xffffffffffffff00,(ulonglong)uVar18 << 0x20);
  }
  else {
    iVar23 = *(int *)(param_1 + 0xd328);
    uStack_1a8 = 0;
    lStack_1a0 = 0;
    uStack_198 = 0;
    iStack_1b8 = (param_3 % iVar20) * iVar23;
    iStack_1b4 = (param_3 / iVar20) * iVar23;
    lStack_190 = 0;
    uStack_188 = 0;
    lStack_180 = 0;
    uStack_178 = 0;
    lStack_170 = 0;
    uStack_168 = 0;
    lStack_160 = 0;
    iVar20 = *(int *)(param_1 + 0x150);
    if (iVar23 + iStack_1b8 < *(int *)(param_1 + 0x150)) {
      iVar20 = iVar23 + iStack_1b8;
    }
    uStack_158 = 0;
    iVar21 = *(int *)(param_1 + 0x158);
    if (iVar23 + iStack_1b4 < *(int *)(param_1 + 0x158)) {
      iVar21 = iVar23 + iStack_1b4;
    }
    lStack_150 = 0;
    iStack_1b0 = 0;
    iStack_114 = iVar20;
    iStack_110 = iStack_1b8;
    iStack_10c = iVar21;
    iStack_108 = iStack_1b4;
    if (0 < *(int *)(param_1 + 0x154)) {
      fVar25 = _DAT_145d9473c;
      fVar39 = _DAT_145dd1948;
      fVar40 = _DAT_145dd4194;
      fVar24 = _DAT_145e72bbc;
      uVar34 = _DAT_145937070;
      uVar35 = _UNK_145937078;
      fVar36 = _DAT_145fb90c4;
      do {
        if (iStack_1b4 < iVar21) {
          do {
            if (iStack_1b8 < iVar20) {
              do {
                uStack_140 = uVar35;
                auStack_148 = (undefined1  [8])uVar34;
                auVar27 = _auStack_148;
                bVar5 = false;
                uStack_140._0_4_ = (float)uVar35;
                fVar42 = 0.0;
                auStack_148._4_4_ = SUB84((ulonglong)uVar34 >> 0x20,0);
                auStack_148._0_4_ = SUB84(uVar34,0);
                fVar44 = 0.0;
                fVar45 = 0.0;
                fVar46 = 0.0;
                iStack_138 = 0;
                fVar43 = (float)auStack_148._0_4_;
                fVar47 = (float)uStack_140;
                fVar48 = (float)auStack_148._4_4_;
                iVar20 = iStack_1b0;
                _auStack_148 = auVar27;
                do {
                  iVar23 = 0;
                  do {
                    iVar21 = 0;
                    do {
                      fVar31 = 0.0;
                      if (-1 < iVar21 + iStack_1b8) {
                        if (-1 < iVar20) {
                          if (-1 < iVar23 + iStack_1b4) {
                            if (iVar21 + iStack_1b8 < *(int *)(param_1 + 0x150)) {
                              if (iVar20 < *(int *)(param_1 + 0x154)) {
                                if (iVar23 + iStack_1b4 < *(int *)(param_1 + 0x158)) {
                                  fVar41 = 0.0;
                                  uVar18 = (*(int *)(param_1 + 0x158) * iVar20 + iVar23 + iStack_1b4
                                           ) * *(int *)(param_1 + 0x150) + iVar21 + iStack_1b8;
                                  uVar16 = (ulonglong)uVar18;
                                  uStack_128 = uVar35;
                                  uStack_130 = uVar34;
                                  if (param_4 == 0) {
                                    if (*(uint *)(param_1 + 0xd1d8) <= uVar18) {
                                      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uVar16,
                                                    *(uint *)(param_1 + 0xd1d8),&UNK_14592f1f8,
                                                    &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                      FUN_144d5cf00();
                                      pcVar1 = (code *)swi(3);
                                      plVar13 = (longlong *)(*pcVar1)();
                                      return plVar13;
                                    }
                                    fVar24 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4
                                                       ) - *(float *)(param_1 + 0x16c);
                                    if (fVar24 == 0.0) {
                                      fVar25 = 0.0;
                                    }
                                    else {
                                      fVar25 = (float)((uint)fVar24 & uVar8);
                                    }
                                    if (fVar25 <= fVar40) {
                                      fVar41 = 0.0;
                                    }
                                    else {
                                      if (fVar24 == 0.0) {
                                        fVar24 = 0.0;
                                      }
                                      else {
                                        fVar24 = (float)((uint)fVar24 & uVar8);
                                      }
                                      fVar41 = fVar24 / _DAT_1461800cc + fVar36;
                                      if (fVar6 <= fVar41) {
                                        fVar41 = fVar6;
                                      }
                                    }
                                    pfVar14 = (float *)func_0x000141845770(auStack_fc);
                                    fVar24 = *pfVar14;
                                    fVar38 = pfVar14[1];
                                    fVar31 = pfVar14[2];
                                    fVar33 = pfVar14[3];
                                    fVar30 = fVar38;
                                    fVar32 = fVar33;
                                    fVar37 = fVar31;
                                  }
                                  else if (param_4 == 1) {
                                    if (*(uint *)(param_1 + 0xd248) <= uVar18) {
                                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,
                                                    *(uint *)(param_1 + 0xd248),&UNK_14592f1f8,
                                                    &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                      FUN_144d5cf00();
                                      pcVar1 = (code *)swi(3);
                                      plVar13 = (longlong *)(*pcVar1)();
                                      return plVar13;
                                    }
                                    fVar41 = (float)*(byte *)(*(longlong *)(param_1 + 0xd250) +
                                                             uVar16) / fVar7;
                                    fVar24 = (fVar6 - fVar25) * fVar41 + fVar25;
                                    fVar31 = 0.0;
                                    fVar33 = (fVar6 - fVar6) * fVar41 + fVar6;
                                    fVar38 = (fVar6 - _DAT_145d9e328) * fVar41 + _DAT_145d9e328;
                                    fVar30 = 0.0;
                                    fVar32 = 0.0;
                                    fVar37 = (fVar6 - fVar6) * fVar41 + fVar6;
                                  }
                                  else if (param_4 == 2) {
                                    if (*(uint *)(param_1 + 0xd1e8) <= uVar18) {
                                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,
                                                    *(uint *)(param_1 + 0xd1e8),&UNK_14592f1f8,
                                                    &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                      FUN_144d5cf00();
                                      pcVar1 = (code *)swi(3);
                                      plVar13 = (longlong *)(*pcVar1)();
                                      return plVar13;
                                    }
                                    fVar41 = (float)*(byte *)(uVar16 + *(longlong *)
                                                                        (param_1 + 0xd1f0)) / fVar7;
                                    if (*(uint *)(param_1 + 0xd1e8) <= uVar18) {
                                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,
                                                    *(uint *)(param_1 + 0xd1e8),&UNK_14592f1f8,
                                                    &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                      FUN_144d5cf00();
                                      pcVar1 = (code *)swi(3);
                                      plVar13 = (longlong *)(*pcVar1)();
                                      return plVar13;
                                    }
                                    if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd1f0)) == '\0')
                                    {
                                      uVar34 = _DAT_145937070;
                                      uStack_128 = _UNK_145937078;
                                    }
                                    else {
                                      if (*(uint *)(param_1 + 0xd1f8) <= uVar18) {
                                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,
                                                      *(uint *)(param_1 + 0xd1f8),&UNK_14592f1f8,
                                                      &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                        FUN_144d5cf00();
                                        pcVar1 = (code *)swi(3);
                                        plVar13 = (longlong *)(*pcVar1)();
                                        return plVar13;
                                      }
                                      puVar22 = (undefined8 *)
                                                ((ulonglong)
                                                 *(byte *)(*(longlong *)(param_1 + 0xd200) + uVar16)
                                                 * 0xd0 + 0x230 + param_1);
                                      uVar34 = *puVar22;
                                      uStack_128 = puVar22[1];
                                    }
                                    uStack_130._4_4_ = (float)((ulonglong)uVar34 >> 0x20);
                                    uStack_130._0_4_ = (float)uVar34;
                                    fVar31 = 0.0;
                                    fVar38 = uStack_130._4_4_;
                                    fVar33 = fVar6;
                                    fVar24 = (float)uStack_130;
                                    fVar30 = 0.0;
                                    fVar32 = 0.0;
                                    fVar37 = (float)uStack_128;
                                    uStack_130 = uVar34;
                                  }
                                  else {
                                    uStack_128._4_4_ = (float)((ulonglong)uVar35 >> 0x20);
                                    fVar33 = uStack_128._4_4_;
                                    if (param_4 == 3) {
                                      if (*(uint *)(param_1 + 0xd1b8) <= uVar18) {
                                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,
                                                      *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,
                                                      &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                        FUN_144d5cf00();
                                        pcVar1 = (code *)swi(3);
                                        plVar13 = (longlong *)(*pcVar1)();
                                        return plVar13;
                                      }
                                      if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd1c0)) ==
                                          '\0') {
LAB_14183b14f:
                                        fVar41 = 0.0;
                                      }
                                      else {
                                        if (*(uint *)(param_1 + 0xd208) <= uVar18) {
                                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,
                                                        *(uint *)(param_1 + 0xd208),&UNK_14592f1f8,
                                                        &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                          FUN_144d5cf00();
                                          pcVar1 = (code *)swi(3);
                                          plVar13 = (longlong *)(*pcVar1)();
                                          return plVar13;
                                        }
                                        if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd210)) ==
                                            -1) goto LAB_14183b14f;
                                        if (*(uint *)(param_1 + 0xd208) <= uVar18) {
                                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,
                                                        *(uint *)(param_1 + 0xd208),&UNK_14592f1f8,
                                                        &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                          FUN_144d5cf00();
                                          pcVar1 = (code *)swi(3);
                                          plVar13 = (longlong *)(*pcVar1)();
                                          return plVar13;
                                        }
                                        fVar41 = (fVar6 - (float)*(byte *)(*(longlong *)
                                                                            (param_1 + 0xd210) +
                                                                          uVar16) / fVar7) +
                                                 _DAT_145fb90c4;
                                      }
                                      fVar31 = 0.0;
                                      fVar38 = _DAT_145e72bbc;
                                      fVar24 = fVar6;
                                      fVar30 = 0.0;
                                      fVar32 = 0.0;
                                      fVar37 = _DAT_146008c34;
                                    }
                                    else {
                                      if (param_4 != 4) {
                                        uStack_128._0_4_ = (float)uVar35;
                                        uStack_130._4_4_ = (float)((ulonglong)uVar34 >> 0x20);
                                        uStack_130._0_4_ = (float)uVar34;
                                        fVar31 = 0.0;
                                        fVar38 = uStack_130._4_4_;
                                        fVar24 = (float)uStack_130;
                                        fVar30 = 0.0;
                                        fVar32 = 0.0;
                                        fVar37 = (float)uStack_128;
                                        goto LAB_14183b4e7;
                                      }
                                      if (*(char *)((longlong)
                                                    ((((int)((iStack_1b0 >> 0x1f & 0xfU) +
                                                            iStack_1b0) >> 4) *
                                                      *(int *)(param_1 + 0x164) +
                                                     ((int)(iStack_1b4 + (iStack_1b4 >> 0x1f & 0xfU)
                                                           ) >> 4)) * *(int *)(param_1 + 0x15c) +
                                                    ((int)(iStack_1b8 + (iStack_1b8 >> 0x1f & 0xfU))
                                                    >> 4)) + *(longlong *)(param_1 + 0xd2f8)) ==
                                          '\0') {
LAB_14183afb3:
                                        fVar41 = 0.0;
                                      }
                                      else {
                                        if (*(uint *)(param_1 + 0xd1b8) <= uVar18) {
                                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,
                                                        *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,
                                                        &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                          FUN_144d5cf00();
                                          pcVar1 = (code *)swi(3);
                                          plVar13 = (longlong *)(*pcVar1)();
                                          return plVar13;
                                        }
                                        if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd1c0)) !=
                                            '\0') goto LAB_14183afb3;
                                        uVar18 = iStack_1b8 + iStack_1b4 + iStack_1b0 & 0x8000000f;
                                        if ((int)uVar18 < 0) {
                                          uVar18 = (uVar18 - 1 | 0xfffffff0) + 1;
                                        }
                                        if (uVar18 != 0) goto LAB_14183afb3;
                                        fVar41 = fVar39;
                                      }
                                      fVar38 = fVar6;
                                      fVar30 = 0.0;
                                      fVar32 = 0.0;
                                      fVar37 = _DAT_145fa2414;
                                    }
                                  }
LAB_14183b4e7:
                                  fVar25 = _DAT_145d9473c;
                                  fVar39 = _DAT_145dd1948;
                                  fVar40 = _DAT_145dd4194;
                                  uVar34 = _DAT_145937070;
                                  uVar35 = _UNK_145937078;
                                  fVar36 = _DAT_145fb90c4;
                                  if (fVar41 <= fVar42) {
                                    fVar24 = _DAT_145e72bbc;
                                  }
                                  else {
                                    auStack_148._0_4_ = fVar24;
                                    uStack_140._4_4_ = fVar33;
                                    bVar5 = true;
                                    fVar42 = fVar41;
                                    fVar43 = fVar24;
                                    fVar44 = fVar30;
                                    fVar45 = fVar31;
                                    fVar46 = fVar32;
                                    fVar47 = fVar37;
                                    fVar48 = fVar38;
                                    fVar24 = _DAT_145e72bbc;
                                  }
                                }
                              }
                            }
                          }
                        }
                      }
                      auVar27 = _auStack_148;
                      iVar21 = iVar21 + 1;
                    } while (iVar21 < 2);
                    iVar23 = iVar23 + 1;
                    uStack_140._0_4_ = fVar47;
                    auStack_148._0_4_ = auVar27._0_4_;
                    uVar9 = auStack_148._0_4_;
                    auStack_148._4_4_ = fVar48;
                  } while (iVar23 < 2);
                  iStack_138 = iStack_138 + 1;
                  iVar20 = iVar20 + 1;
                } while (iStack_138 < 2);
                if ((bVar5) && (_DAT_145d9e2f0 < fVar42)) {
                  puVar22 = (undefined8 *)0x149289b60;
                  fStack_104 = param_5 * _DAT_145ee2d18;
                  iVar20 = (int)uStack_1a8;
                  uStack_100 = 0x3f800000;
                  uVar34 = CONCAT44(0x3f800000,fStack_104);
                  fStack_120 = ((float)iStack_1b8 + fVar6 + *param_6) * param_5;
                  uStack_140._4_4_ = fVar42;
                  fStack_118 = ((float)iStack_1b4 + fVar6 + param_6[2]) * param_5;
                  fStack_11c = ((float)iStack_1b0 + fVar6 + param_6[1]) * param_5;
                  do {
                    uVar16 = uStack_1a8 & 0xffffffff;
                    if ((int)uStack_1a8 == uStack_1a8._4_4_) {
                      FUN_14055c1c0(&uStack_1a8,(int)uStack_1a8 + 1);
                      uVar16 = uStack_1a8 & 0xffffffff;
                      *(ulonglong *)(lStack_1a0 + uVar16 * 0xc) = CONCAT44(fStack_11c,fStack_120);
                      uStack_1a8 = CONCAT44(uStack_1a8._4_4_,(int)uStack_1a8 + 1);
                      *(float *)(lStack_1a0 + 8 + uVar16 * 0xc) = fStack_118;
                    }
                    else {
                      uStack_1a8 = CONCAT44(uStack_1a8._4_4_,(int)uStack_1a8 + 1);
                      *(ulonglong *)(lStack_1a0 + uVar16 * 0xc) = CONCAT44(fStack_11c,fStack_120);
                      *(float *)(lStack_1a0 + 8 + uVar16 * 0xc) = fStack_118;
                    }
                    uVar16 = uStack_198 & 0xffffffff;
                    if ((int)uStack_198 == uStack_198._4_4_) {
                      FUN_14055c1c0(&uStack_198,(int)uStack_198 + 1);
                      uVar16 = uStack_198 & 0xffffffff;
                      uStack_198 = CONCAT44(uStack_198._4_4_,(int)uStack_198 + 1);
                      *(undefined4 *)(lStack_190 + uVar16 * 0xc) = 0;
                      *(undefined8 *)(lStack_190 + 4 + uVar16 * 0xc) = 0x3f800000;
                    }
                    else {
                      uStack_198 = CONCAT44(uStack_198._4_4_,(int)uStack_198 + 1);
                      *(undefined4 *)(lStack_190 + uVar16 * 0xc) = 0;
                      *(undefined8 *)(lStack_190 + 4 + uVar16 * 0xc) = 0x3f800000;
                    }
                    if ((int)uStack_188 == uStack_188._4_4_) {
                      FUN_14133f350(&uStack_188,(int)uStack_188 + 1);
                      auVar27._4_4_ = fVar44;
                      auVar27._0_4_ = fVar43;
                      auVar27._8_4_ = fVar45;
                      auVar27._12_4_ = fVar46;
                      auVar2._4_8_ = auVar27._8_8_;
                      auVar2._0_4_ = fVar43;
                      auVar28._0_8_ = auVar2._0_8_ << 0x20;
                      auVar28._8_4_ = fVar45;
                      auVar28._12_4_ = fVar46;
                      uVar16 = uStack_188 & 0xffffffff;
                      auVar3._4_8_ = auVar28._8_8_;
                      auVar3._0_4_ = fVar43;
                      auVar29._0_8_ = auVar3._0_8_ << 0x20;
                      auVar29._8_4_ = fVar48;
                      auVar29._12_4_ = fVar46;
                      uStack_188 = CONCAT44(uStack_188._4_4_,(int)uStack_188 + 1);
                      auVar4._4_8_ = auVar29._8_8_;
                      auVar4._0_4_ = fVar43;
                      auVar26._0_8_ = auVar4._0_8_ << 0x20;
                      auVar26._8_4_ = fVar48;
                      auStack_148 = auVar26._4_8_;
                      *(undefined1 (*) [16])(uVar16 * 0x10 + lStack_180) = _auStack_148;
                    }
                    else {
                      puVar15 = (undefined4 *)((uStack_188 & 0xffffffff) * 0x10 + lStack_180);
                      uStack_188 = CONCAT44(uStack_188._4_4_,(int)uStack_188 + 1);
                      *puVar15 = uVar9;
                      puVar15[1] = fVar48;
                      puVar15[2] = fVar47;
                      puVar15[3] = fVar42;
                    }
                    uVar16 = uStack_178 & 0xffffffff;
                    uVar35 = *puVar22;
                    if ((int)uStack_178 == uStack_178._4_4_) {
                      FUN_14027e2f0(&uStack_178,(int)uStack_178 + 1);
                      uVar16 = uStack_178 & 0xffffffff;
                      uStack_178 = CONCAT44(uStack_178._4_4_,(int)uStack_178 + 1);
                      *(undefined8 *)(lStack_170 + uVar16 * 8) = uVar35;
                    }
                    else {
                      uStack_178 = CONCAT44(uStack_178._4_4_,(int)uStack_178 + 1);
                      *(undefined8 *)(lStack_170 + uVar16 * 8) = uVar35;
                    }
                    uVar16 = uStack_168 & 0xffffffff;
                    if ((int)uStack_168 == uStack_168._4_4_) {
                      FUN_14027e2f0(&uStack_168,(int)uStack_168 + 1);
                      uVar16 = uStack_168 & 0xffffffff;
                      uStack_168 = CONCAT44(uStack_168._4_4_,(int)uStack_168 + 1);
                      *(undefined8 *)(lStack_160 + uVar16 * 8) = uVar34;
                    }
                    else {
                      uStack_168 = CONCAT44(uStack_168._4_4_,(int)uStack_168 + 1);
                      *(undefined8 *)(lStack_160 + uVar16 * 8) = uVar34;
                    }
                    puVar22 = puVar22 + 1;
                  } while ((longlong)puVar22 < 0x149289b80);
                  uVar18 = (uint)uStack_158;
                  uVar19 = uStack_158._4_4_;
                  if ((uint)uStack_158 == uStack_158._4_4_) {
                    FUN_1401b2620(&uStack_158,(uint)uStack_158 + 1);
                    uVar18 = (uint)uStack_158;
                    uVar19 = uStack_158._4_4_;
                  }
                  uVar17 = uVar18 + 1;
                  uStack_158 = CONCAT44(uStack_158._4_4_,uVar17);
                  uVar16 = (ulonglong)uVar17;
                  *(int *)(lStack_150 + (ulonglong)uVar18 * 4) = iVar20;
                  if (uVar17 == uVar19) {
                    FUN_1401b2620(&uStack_158,uVar18 + 2);
                    uVar16 = uStack_158 & 0xffffffff;
                    uVar18 = (uint)uStack_158 + 1;
                    uVar19 = uStack_158._4_4_;
                  }
                  else {
                    uVar18 = uVar18 + 2;
                  }
                  *(int *)(lStack_150 + uVar16 * 4) = iVar20 + 2;
                  if (uVar18 == uVar19) {
                    uStack_158._0_4_ = uVar18;
                    FUN_1401b2620(&uStack_158,uVar18 + 1);
                    uVar18 = (uint)uStack_158;
                    uVar19 = uStack_158._4_4_;
                  }
                  uStack_158._0_4_ = uVar18 + 1;
                  *(int *)(lStack_150 + (ulonglong)uVar18 * 4) = iVar20 + 1;
                  if ((uint)uStack_158 == uVar19) {
                    FUN_1401b2620(&uStack_158,uVar18 + 2);
                    uVar18 = (uint)uStack_158 + 1;
                    uVar19 = uStack_158._4_4_;
                  }
                  else {
                    uVar18 = uVar18 + 2;
                  }
                  *(int *)(lStack_150 + (ulonglong)(uint)uStack_158 * 4) = iVar20;
                  if (uVar18 == uVar19) {
                    uStack_158._0_4_ = uVar18;
                    FUN_1401b2620(&uStack_158,uVar18 + 1);
                    uVar18 = (uint)uStack_158;
                    uVar19 = uStack_158._4_4_;
                  }
                  uVar17 = uVar18 + 1;
                  *(int *)(lStack_150 + (ulonglong)uVar18 * 4) = iVar20 + 3;
                  uStack_158 = CONCAT44(uStack_158._4_4_,uVar17);
                  if (uVar17 == uVar19) {
                    FUN_1401b2620(&uStack_158,uVar18 + 2);
                    uVar16 = uStack_158 & 0xffffffff;
                    uStack_158 = CONCAT44(uStack_158._4_4_,(uint)uStack_158 + 1);
                    *(int *)(lStack_150 + uVar16 * 4) = iVar20 + 2;
                  }
                  else {
                    uStack_158 = CONCAT44(uStack_158._4_4_,uVar18 + 2);
                    *(int *)(lStack_150 + (ulonglong)uVar17 * 4) = iVar20 + 2;
                  }
                }
                iStack_1b8 = iStack_1b8 + 2;
                fVar25 = _DAT_145d9473c;
                fVar39 = _DAT_145dd1948;
                fVar40 = _DAT_145dd4194;
                fVar24 = _DAT_145e72bbc;
                uVar34 = _DAT_145937070;
                uVar35 = _UNK_145937078;
                fVar36 = _DAT_145fb90c4;
              } while (iStack_1b8 < iStack_114);
              iStack_1b8 = iStack_110;
              iVar20 = iStack_114;
              iVar21 = iStack_10c;
            }
            iStack_1b4 = iStack_1b4 + 2;
          } while (iStack_1b4 < iVar21);
          iStack_1b4 = iStack_108;
        }
        iStack_1b0 = iStack_1b0 + 2;
      } while (iStack_1b0 < *(int *)(param_1 + 0x154));
    }
    FUN_141839a40(&uStack_1a8,param_2,&UNK_14619b654);
    FUN_14182ba40(&uStack_1a8);
  }
  return param_2;
}


