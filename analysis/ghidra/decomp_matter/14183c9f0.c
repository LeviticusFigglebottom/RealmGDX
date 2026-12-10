
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

longlong *
FUN_14183c9f0(longlong param_1,longlong *param_2,int param_3,float param_4,float *param_5)

{
  code *pcVar1;
  undefined8 uVar2;
  undefined8 uVar3;
  undefined8 uVar4;
  undefined8 uVar5;
  float fVar6;
  float fVar7;
  uint uVar8;
  char cVar9;
  uint uVar10;
  longlong lVar11;
  longlong lVar12;
  longlong *plVar13;
  ulonglong uVar14;
  int iVar15;
  undefined8 *puVar16;
  int iVar17;
  uint uVar18;
  uint uVar19;
  int iVar20;
  int *piVar21;
  int *piVar22;
  float fVar23;
  float fVar24;
  float fVar25;
  float fVar26;
  int iStackX_18;
  ulonglong in_stack_fffffffffffffe48;
  undefined8 in_stack_fffffffffffffe50;
  int iStack_188;
  int iStack_184;
  undefined8 uStack_178;
  longlong lStack_170;
  undefined8 uStack_168;
  longlong lStack_160;
  undefined8 uStack_158;
  longlong lStack_150;
  undefined8 uStack_148;
  longlong lStack_140;
  undefined8 uStack_138;
  longlong lStack_130;
  undefined8 uStack_128;
  longlong lStack_120;
  longlong lStack_118;
  uint uStack_110;
  int iStack_10c;
  uint uStack_108;
  int iStack_104;
  int iStack_100;
  int iStack_fc;
  undefined4 uStack_f8;
  float fStack_f4;
  float fStack_f0;
  float fStack_ec;
  ulonglong uStack_e8;
  
  uVar19 = (uint)((ulonglong)in_stack_fffffffffffffe50 >> 0x20);
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  *param_2 = 0;
  lVar11 = FUN_144d5e2b0(0x2e0,0);
  if (lVar11 != 0) {
    lVar12 = FUN_142fddd80(lVar11);
    lVar11 = 0;
    if (lVar12 == 0) goto code_r0x00014183ca7e;
    cVar9 = FUN_144de8880(lVar12);
    lVar11 = lVar12;
    if (cVar9 != '\0') goto code_r0x00014183ca7e;
  }
  lVar11 = 0;
code_r0x00014183ca7e:
  FUN_144dde580(lVar11);
  plVar13 = (longlong *)*param_2;
  *param_2 = lVar11;
  if (((plVar13 != (longlong *)0x0) && (cVar9 = FUN_144de8da0(plVar13), cVar9 != '\0')) &&
     (cVar9 = FUN_144dde600(plVar13), cVar9 != '\0')) {
    (**(code **)(*plVar13 + 0x148))(plVar13,0);
    FUN_144d5e390(plVar13,0);
  }
  fVar7 = _DAT_14619e420;
  fVar6 = _DAT_145937014;
  if ((param_3 < 0) ||
     (iVar15 = *(int *)(param_1 + 0xd32c), iVar15 * *(int *)(param_1 + 0xd330) <= param_3)) {
    FUN_144d5d2d0(&UNK_14619b5f8,&UNK_14619ae60,0x5b2,&UNK_14619b5a0,
                  in_stack_fffffffffffffe48 & 0xffffffffffffff00,(ulonglong)uVar19 << 0x20);
  }
  else {
    iVar17 = *(int *)(param_1 + 0xd328);
    iStack_104 = iVar17 * (param_3 % iVar15);
    iStack_184 = iVar17 * (param_3 / iVar15);
    uVar19 = 0;
    uStack_178 = 0;
    lStack_170 = 0;
    uStack_168 = 0;
    lStack_160 = 0;
    uStack_158 = 0;
    lStack_150 = 0;
    uStack_148 = 0;
    iVar15 = *(int *)(param_1 + 0x150);
    if (iVar17 + iStack_104 < *(int *)(param_1 + 0x150)) {
      iVar15 = iVar17 + iStack_104;
    }
    lStack_140 = 0;
    uStack_138 = 0;
    lStack_130 = 0;
    iStack_100 = *(int *)(param_1 + 0x158);
    if (iVar17 + iStack_184 < *(int *)(param_1 + 0x158)) {
      iStack_100 = iVar17 + iStack_184;
    }
    uStack_128 = 0;
    lStack_120 = 0;
    iStack_188 = 0;
    iStack_10c = iVar15;
    iStack_fc = iStack_184;
    if (0 < *(int *)(param_1 + 0x154)) {
      fVar23 = _DAT_14619e434;
      fVar24 = _DAT_14593704c;
      iStackX_18 = iStack_104;
      iVar17 = iStack_100;
      do {
        if (iStack_184 < iVar17) {
          do {
            if (iStackX_18 < iVar15) {
              do {
                uStack_108 = (iStack_188 * *(int *)(param_1 + 0x158) + iStack_184) *
                             *(int *)(param_1 + 0x150) + iStackX_18;
                uStack_e8 = (ulonglong)uStack_108;
                if (*(uint *)(param_1 + 0xd1b8) <= uStack_108) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uStack_108,
                                *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,&UNK_14592f2a0,
                                &UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar1 = (code *)swi(3);
                  plVar13 = (longlong *)(*pcVar1)();
                  return plVar13;
                }
                lVar11 = (ulonglong)*(byte *)(uStack_e8 + *(longlong *)(param_1 + 0xd1c0)) * 0xd0;
                if (*(char *)(lVar11 + 0x180 + param_1) == '\x02') {
                  iVar15 = iStack_188 + 1;
                  if (((iStackX_18 < 0) || (iVar15 < 0)) ||
                     ((iStack_184 < 0 ||
                      (((*(int *)(param_1 + 0x150) <= iStackX_18 ||
                        (*(int *)(param_1 + 0x154) <= iVar15)) ||
                       (*(int *)(param_1 + 0x158) <= iStack_184)))))) {
LAB_14183cdae:
                    fVar26 = fVar7;
                  }
                  else {
                    uVar10 = (iVar15 * *(int *)(param_1 + 0x158) + iStack_184) *
                             *(int *)(param_1 + 0x150) + iStackX_18;
                    if (*(uint *)(param_1 + 0xd1b8) <= uVar10) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10,
                                    *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,&UNK_14592f2a0,
                                    &UNK_14592c57b,0,1);
                      FUN_144d5cf00();
                      pcVar1 = (code *)swi(3);
                      plVar13 = (longlong *)(*pcVar1)();
                      return plVar13;
                    }
                    if (*(char *)((ulonglong)
                                  *(byte *)(*(longlong *)(param_1 + 0xd1c0) + (ulonglong)uVar10) *
                                  0xd0 + 0x180 + param_1) != '\x02') goto LAB_14183cdae;
                    fVar26 = fVar6;
                  }
                  if (*(uint *)(param_1 + 0xd1d8) <= uStack_108) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uStack_e8,
                                  *(uint *)(param_1 + 0xd1d8),&UNK_14592f1f8,&UNK_14592f2a0,
                                  &UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar1 = (code *)swi(3);
                    plVar13 = (longlong *)(*pcVar1)();
                    return plVar13;
                  }
                  fVar23 = (*(float *)(*(longlong *)(param_1 + 0xd1e0) + uStack_e8 * 4) -
                           *(float *)(param_1 + 0x16c)) / fVar23;
                  if (0.0 <= fVar23) {
                    fStack_f4 = fVar6;
                    if (fVar23 <= fVar6) {
                      fStack_f4 = fVar23;
                    }
                  }
                  else {
                    fStack_f4 = 0.0;
                  }
                  uStack_f8 = *(undefined4 *)(lVar11 + 0x240 + param_1);
                  puVar16 = (undefined8 *)(lVar11 + 0x230 + param_1);
                  uVar2 = *puVar16;
                  uVar3 = puVar16[1];
                  if (*(uint *)(param_1 + 0xd248) <= uStack_108) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uStack_e8,
                                  *(uint *)(param_1 + 0xd248),&UNK_14592f1f8,&UNK_14592f2a0,
                                  &UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar1 = (code *)swi(3);
                    plVar13 = (longlong *)(*pcVar1)();
                    return plVar13;
                  }
                  piVar21 = (int *)&UNK_14619ac74;
                  uVar4 = CONCAT44(fStack_f4,uStack_f8);
                  fStack_f0 = (float)*(int *)(lVar11 + 0x244 + param_1);
                  lStack_118 = 0;
                  fStack_ec = (float)*(byte *)(*(longlong *)(param_1 + 0xd250) + uStack_e8) / fVar24
                  ;
                  uVar5 = CONCAT44(fStack_ec,fStack_f0);
                  do {
                    iVar15 = iStack_188 + *piVar21;
                    iVar17 = iStack_184 + piVar21[1];
                    iVar20 = piVar21[-1] + iStackX_18;
                    if (((-1 < iVar20) && (-1 < iVar15)) && (-1 < iVar17)) {
                      if ((iVar20 < *(int *)(param_1 + 0x150)) &&
                         (iVar15 < *(int *)(param_1 + 0x154))) {
                        if (iVar17 < *(int *)(param_1 + 0x158)) {
                          uVar10 = (iVar17 + *(int *)(param_1 + 0x158) * iVar15) *
                                   *(int *)(param_1 + 0x150) + iVar20;
                          uVar14 = (ulonglong)uVar10;
                          if (*(uint *)(param_1 + 0xd1b8) <= uVar10) {
                            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10,
                                          *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,&UNK_14592f2a0,
                                          &UNK_14592c57b,0,1);
                            FUN_144d5cf00();
                            pcVar1 = (code *)swi(3);
                            plVar13 = (longlong *)(*pcVar1)();
                            return plVar13;
                          }
                          cVar9 = *(char *)((ulonglong)
                                            *(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar14) *
                                            0xd0 + 0x180 + param_1);
                          if (cVar9 == '\x03') {
LAB_14183d0f0:
                            piVar22 = piVar21 + 4;
                            lVar11 = 4;
                            uStack_110 = uVar19;
                            while( true ) {
                              if (piVar22[-1] == 0) {
                                fVar23 = 0.0;
                              }
                              else {
                                fVar23 = fVar26;
                              }
                              fVar25 = ((float)(piVar22[-2] + iStackX_18) + *param_5) * param_4;
                              fVar23 = (fVar23 + (float)iStack_188 + param_5[1]) * param_4;
                              fVar24 = ((float)(iStack_184 + *piVar22) + param_5[2]) * param_4;
                              if (uVar19 == uStack_178._4_4_) {
                                FUN_14055c1c0(&uStack_178,uVar19 + 1);
                                uVar14 = uStack_178 & 0xffffffff;
                                uStack_178 = CONCAT44(uStack_178._4_4_,(uint)uStack_178 + 1);
                                *(float *)(lStack_170 + uVar14 * 0xc) = fVar25;
                                *(float *)(lStack_170 + 4 + uVar14 * 0xc) = fVar23;
                                *(float *)(lStack_170 + 8 + uVar14 * 0xc) = fVar24;
                              }
                              else {
                                uVar14 = (ulonglong)uVar19;
                                uStack_178 = CONCAT44(uStack_178._4_4_,uVar19 + 1);
                                *(float *)(lStack_170 + uVar14 * 0xc) = fVar25;
                                *(float *)(lStack_170 + 4 + uVar14 * 0xc) = fVar23;
                                *(float *)(lStack_170 + 8 + uVar14 * 0xc) = fVar24;
                              }
                              uVar14 = uStack_168 & 0xffffffff;
                              iVar15 = piVar21[1];
                              iVar17 = *piVar21;
                              iVar20 = piVar21[-1];
                              if ((int)uStack_168 == uStack_168._4_4_) {
                                FUN_14055c1c0(&uStack_168,(int)uStack_168 + 1);
                                uVar14 = uStack_168 & 0xffffffff;
                                uStack_168 = CONCAT44(uStack_168._4_4_,(int)uStack_168 + 1);
                                *(float *)(lStack_160 + uVar14 * 0xc) = (float)iVar20;
                                *(float *)(lStack_160 + 4 + uVar14 * 0xc) = (float)iVar17;
                                *(float *)(lStack_160 + 8 + uVar14 * 0xc) = (float)iVar15;
                              }
                              else {
                                uStack_168 = CONCAT44(uStack_168._4_4_,(int)uStack_168 + 1);
                                *(float *)(lStack_160 + uVar14 * 0xc) = (float)iVar20;
                                *(float *)(lStack_160 + 4 + uVar14 * 0xc) = (float)iVar17;
                                *(float *)(lStack_160 + 8 + uVar14 * 0xc) = (float)iVar15;
                              }
                              if ((int)uStack_158 == uStack_158._4_4_) {
                                FUN_14133f350(&uStack_158,(int)uStack_158 + 1);
                                puVar16 = (undefined8 *)
                                          ((uStack_158 & 0xffffffff) * 0x10 + lStack_150);
                                uStack_158 = CONCAT44(uStack_158._4_4_,(int)uStack_158 + 1);
                                *puVar16 = uVar2;
                                puVar16[1] = uVar3;
                              }
                              else {
                                puVar16 = (undefined8 *)
                                          ((uStack_158 & 0xffffffff) * 0x10 + lStack_150);
                                uStack_158 = CONCAT44(uStack_158._4_4_,(int)uStack_158 + 1);
                                *puVar16 = uVar2;
                                puVar16[1] = uVar3;
                              }
                              uVar14 = uStack_148 & 0xffffffff;
                              if ((int)uStack_148 == uStack_148._4_4_) {
                                FUN_14027e2f0(&uStack_148,(int)uStack_148 + 1);
                                uVar14 = uStack_148 & 0xffffffff;
                                uStack_148 = CONCAT44(uStack_148._4_4_,(int)uStack_148 + 1);
                                *(undefined8 *)(lStack_140 + uVar14 * 8) = uVar4;
                              }
                              else {
                                uStack_148 = CONCAT44(uStack_148._4_4_,(int)uStack_148 + 1);
                                *(undefined8 *)(lStack_140 + uVar14 * 8) = uVar4;
                              }
                              uVar14 = uStack_138 & 0xffffffff;
                              if ((int)uStack_138 == uStack_138._4_4_) {
                                FUN_14027e2f0(&uStack_138,(int)uStack_138 + 1);
                                uVar14 = uStack_138 & 0xffffffff;
                                uStack_138 = CONCAT44(uStack_138._4_4_,(int)uStack_138 + 1);
                                *(undefined8 *)(lStack_130 + uVar14 * 8) = uVar5;
                              }
                              else {
                                uStack_138 = CONCAT44(uStack_138._4_4_,(int)uStack_138 + 1);
                                *(undefined8 *)(lStack_130 + uVar14 * 8) = uVar5;
                              }
                              piVar22 = piVar22 + 3;
                              lVar11 = lVar11 + -1;
                              if (lVar11 == 0) break;
                              uVar19 = (uint)uStack_178;
                            }
                            uVar19 = (uint)uStack_128;
                            uVar10 = uStack_128._4_4_;
                            if ((uint)uStack_128 == uStack_128._4_4_) {
                              FUN_1401b2620(&uStack_128,(uint)uStack_128 + 1);
                              uVar19 = (uint)uStack_128;
                              uVar10 = uStack_128._4_4_;
                            }
                            uVar8 = uStack_110;
                            uVar18 = uVar19 + 1;
                            uStack_128 = CONCAT44(uStack_128._4_4_,uVar18);
                            uVar14 = (ulonglong)uVar18;
                            iVar15 = uStack_110 + 2;
                            *(uint *)(lStack_120 + (ulonglong)uVar19 * 4) = uStack_110;
                            if (uVar18 == uVar10) {
                              FUN_1401b2620(&uStack_128,uVar19 + 2);
                              uVar14 = uStack_128 & 0xffffffff;
                              uVar19 = (uint)uStack_128 + 1;
                              uVar10 = uStack_128._4_4_;
                            }
                            else {
                              uVar19 = uVar19 + 2;
                            }
                            *(int *)(lStack_120 + uVar14 * 4) = iVar15;
                            if (uVar19 == uVar10) {
                              uStack_128._0_4_ = uVar19;
                              FUN_1401b2620(&uStack_128,uVar19 + 1);
                              uVar19 = (uint)uStack_128;
                              uVar10 = uStack_128._4_4_;
                            }
                            uStack_128._0_4_ = uVar19 + 1;
                            *(uint *)(lStack_120 + (ulonglong)uVar19 * 4) = uVar8 + 1;
                            if ((uint)uStack_128 == uVar10) {
                              FUN_1401b2620(&uStack_128,uVar19 + 2);
                              uVar19 = (uint)uStack_128 + 1;
                              uVar10 = uStack_128._4_4_;
                            }
                            else {
                              uVar19 = uVar19 + 2;
                            }
                            *(uint *)(lStack_120 + (ulonglong)(uint)uStack_128 * 4) = uVar8;
                            if (uVar19 == uVar10) {
                              uStack_128._0_4_ = uVar19;
                              FUN_1401b2620(&uStack_128,uVar19 + 1);
                              uVar19 = (uint)uStack_128;
                              uVar10 = uStack_128._4_4_;
                            }
                            uVar18 = uVar19 + 1;
                            *(uint *)(lStack_120 + (ulonglong)uVar19 * 4) = uVar8 + 3;
                            uStack_128 = CONCAT44(uStack_128._4_4_,uVar18);
                            if (uVar18 == uVar10) {
                              FUN_1401b2620(&uStack_128,uVar19 + 2);
                              uVar14 = uStack_128 & 0xffffffff;
                              uStack_128 = CONCAT44(uStack_128._4_4_,(uint)uStack_128 + 1);
                              *(int *)(lStack_120 + uVar14 * 4) = iVar15;
                            }
                            else {
                              uStack_128 = CONCAT44(uStack_128._4_4_,uVar19 + 2);
                              *(int *)(lStack_120 + (ulonglong)uVar18 * 4) = iVar15;
                            }
                            uVar19 = (uint)uStack_178;
                          }
                          else if (cVar9 == '\x02') {
                            if (*(uint *)(param_1 + 0xd1b8) <= uVar10) {
                              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar14,
                                            *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,
                                            &UNK_14592f2a0,&UNK_14592c57b,0,1);
                              FUN_144d5cf00();
                              pcVar1 = (code *)swi(3);
                              plVar13 = (longlong *)(*pcVar1)();
                              return plVar13;
                            }
                            if (*(uint *)(param_1 + 0xd1b8) <= uStack_108) {
                              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uStack_e8,
                                            *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,
                                            &UNK_14592f2a0,&UNK_14592c57b,0,1);
                              FUN_144d5cf00();
                              pcVar1 = (code *)swi(3);
                              plVar13 = (longlong *)(*pcVar1)();
                              return plVar13;
                            }
                            if ((*(char *)(uVar14 + *(longlong *)(param_1 + 0xd1c0)) !=
                                 *(char *)(uStack_e8 + *(longlong *)(param_1 + 0xd1c0))) &&
                               (lStack_118 == 2)) goto LAB_14183d0f0;
                          }
                        }
                      }
                    }
                    lStack_118 = lStack_118 + 1;
                    piVar21 = piVar21 + 0xf;
                  } while ((longlong)piVar21 < 0x14619addc);
                  iVar15 = iStack_10c;
                  fVar23 = _DAT_14619e434;
                  fVar24 = _DAT_14593704c;
                }
                iStackX_18 = iStackX_18 + 1;
              } while (iStackX_18 < iVar15);
              iStackX_18 = iStack_104;
              iVar17 = iStack_100;
            }
            iStack_184 = iStack_184 + 1;
          } while (iStack_184 < iVar17);
          iStack_184 = iStack_fc;
        }
        iStack_188 = iStack_188 + 1;
      } while (iStack_188 < *(int *)(param_1 + 0x154));
    }
    FUN_141839a40(&uStack_178,param_2,&UNK_14619afcc);
    FUN_14182ba40(&uStack_178);
  }
  return param_2;
}


