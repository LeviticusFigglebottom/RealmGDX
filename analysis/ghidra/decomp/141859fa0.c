
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

longlong *
FUN_141859fa0(longlong *param_1,longlong param_2,int *param_3,float param_4,float *param_5,
             int param_6)

{
  int iVar1;
  bool bVar2;
  code *pcVar3;
  float fVar4;
  float fVar5;
  float fVar6;
  char cVar7;
  int iVar8;
  longlong lVar9;
  longlong lVar10;
  longlong *plVar11;
  uint uVar12;
  int iVar13;
  ulonglong uVar14;
  float *pfVar15;
  int iVar16;
  undefined8 uVar17;
  int iVar18;
  int iVar19;
  uint uVar20;
  int iVar21;
  uint uVar22;
  float fVar23;
  float fVar24;
  float fVar25;
  float fVar26;
  float fVar27;
  int iStackX_18;
  ulonglong in_stack_fffffffffffffc30;
  ulonglong in_stack_fffffffffffffc38;
  uint uStack_3a8;
  undefined8 uStack_398;
  undefined8 uStack_390;
  longlong lStack_388;
  ulonglong uStack_380;
  longlong lStack_378;
  int iStack_370;
  uint uStack_36c;
  longlong lStack_368;
  longlong lStack_360;
  undefined8 uStack_358;
  undefined8 uStack_350;
  undefined8 uStack_348;
  undefined8 uStack_340;
  undefined8 uStack_338;
  undefined8 uStack_330;
  undefined8 uStack_328;
  longlong lStack_320;
  undefined8 uStack_318;
  longlong lStack_310;
  undefined8 uStack_308;
  undefined8 uStack_300;
  float fStack_2f8;
  float fStack_2f4;
  float fStack_2f0;
  float fStack_2ec;
  float fStack_2e8;
  float fStack_2e4;
  float fStack_2e0;
  float fStack_2dc;
  longlong lStack_2d8;
  ulonglong uStack_2d0;
  longlong lStack_2c8;
  float fStack_2c0;
  float fStack_2bc;
  float fStack_2b8;
  float fStack_2b4;
  float fStack_2b0;
  float fStack_2ac;
  float fStack_2a8;
  float fStack_2a4;
  float fStack_2a0;
  float fStack_29c;
  float fStack_298;
  float fStack_294;
  float fStack_290;
  float fStack_28c;
  float fStack_288;
  float fStack_284;
  float fStack_280;
  float fStack_27c;
  float fStack_278;
  float fStack_274;
  float fStack_270;
  float fStack_26c;
  float fStack_268;
  float fStack_264;
  float fStack_260;
  float fStack_25c;
  float fStack_258;
  float fStack_254;
  float fStack_250;
  float fStack_24c;
  float fStack_248;
  float fStack_244;
  float fStack_240;
  float fStack_23c;
  float fStack_238;
  float fStack_234;
  undefined8 uStack_230;
  undefined4 uStack_228;
  float fStack_224;
  float fStack_220;
  float fStack_21c;
  float fStack_218;
  float fStack_214;
  float fStack_210;
  float fStack_20c;
  float fStack_208;
  float fStack_204;
  float fStack_200;
  float fStack_1fc;
  float fStack_1f8;
  undefined4 uStack_1f4;
  undefined8 uStack_1f0;
  float fStack_1e8;
  float fStack_1e4;
  float fStack_1e0;
  float fStack_1dc;
  float fStack_1d8;
  float fStack_1d4;
  float fStack_1d0;
  float fStack_1cc;
  float fStack_1c8;
  float fStack_1c4;
  float fStack_1c0;
  float fStack_1bc;
  undefined8 uStack_1b8;
  undefined4 uStack_1b0;
  float fStack_1ac;
  float fStack_1a8;
  float fStack_1a4;
  float fStack_1a0;
  float fStack_19c;
  float fStack_198;
  float fStack_194;
  float fStack_190;
  float fStack_18c;
  float fStack_188;
  float fStack_184;
  float fStack_180;
  undefined8 uStack_17c;
  undefined4 uStack_174;
  float fStack_170;
  float fStack_16c;
  float fStack_168;
  float fStack_164;
  float fStack_160;
  float fStack_15c;
  float fStack_158;
  float fStack_154;
  float fStack_150;
  float fStack_14c;
  float fStack_148;
  float fStack_144;
  undefined4 uStack_140;
  undefined8 uStack_13c;
  float fStack_134;
  float fStack_130;
  float fStack_12c;
  float fStack_128;
  float fStack_124;
  float fStack_120;
  undefined8 uStack_118;
  undefined8 uStack_110;
  undefined8 uStack_108;
  undefined8 uStack_100;
  undefined8 uStack_f8;
  undefined8 uStack_f0;
  undefined8 uStack_e8;
  undefined8 uStack_e0;
  undefined8 uStack_d8;
  undefined8 uStack_d0;
  undefined8 uStack_c8;
  undefined8 uStack_c0;
  
  iVar19 = 0;
  *param_1 = 0;
  lVar9 = FUN_144d5e2b0(0x2e0);
  if (lVar9 != 0) {
    lVar10 = FUN_142fddd80(lVar9);
    lVar9 = 0;
    if ((lVar10 == 0) || (cVar7 = FUN_144de8880(lVar10), lVar9 = lVar10, cVar7 != '\0'))
    goto code_r0x00014185a013;
  }
  lVar9 = 0;
code_r0x00014185a013:
  FUN_144dde580(lVar9);
  plVar11 = (longlong *)*param_1;
  *param_1 = lVar9;
  if (((plVar11 != (longlong *)0x0) && (cVar7 = FUN_144de8da0(plVar11), cVar7 != '\0')) &&
     (cVar7 = FUN_144dde600(plVar11), cVar7 != '\0')) {
    (**(code **)(*plVar11 + 0x148))(plVar11);
    FUN_144d5e390(plVar11);
  }
  lVar9 = *(longlong *)(param_2 + 8);
  lVar10 = 0;
  if (lVar9 != 0) {
    lVar10 = *(longlong *)(lVar9 + -8);
  }
  iVar16 = *param_3;
  iVar1 = param_3[1];
  uVar20 = iVar1 * iVar16;
  iStack_370 = iVar16;
  if (lVar10 == (int)uVar20) {
    if (param_6 < 1) {
      param_6 = 1;
    }
    uStack_380 = 0;
    lStack_378 = 0;
    uStack_3a8 = 0;
    uStack_2d0 = 0;
    lStack_2c8 = 0;
    lStack_2d8 = 0;
    if (uVar20 == 0) {
      lStack_368 = 0;
    }
    else {
      FUN_14027e2f0(&uStack_380,uVar20);
      FUN_1458e1290(lStack_378 + (uStack_380 & 0xffffffff) * 8,0,
                    (ulonglong)(uVar20 - (uint)uStack_380) << 3);
      uStack_380 = CONCAT44(uStack_380._4_4_,uVar20);
      FUN_14027e2f0(&uStack_2d0,uVar20);
      FUN_1458e1290(lStack_2c8 + (uStack_2d0 & 0xffffffff) * 8,0,
                    (ulonglong)(uVar20 - (int)uStack_2d0) << 3);
      uVar14 = 2;
      if (2 < uVar20) {
        uVar14 = (ulonglong)uVar20;
      }
      lStack_368 = FUN_144d5e4c0(0,uVar14 << 2,0);
      if (lStack_368 == 0) {
        FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848,
                      in_stack_fffffffffffffc30 & 0xffffffffffffff00,
                      in_stack_fffffffffffffc38 & 0xffffffff00000000);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        plVar11 = (longlong *)(*pcVar3)();
        return plVar11;
      }
      uVar14 = 2;
      if (2 < uVar20) {
        uVar14 = (ulonglong)uVar20;
      }
      lStack_2d8 = FUN_144d5e4c0(0,uVar14 << 2,0);
      uStack_3a8 = uVar20;
      if (lStack_2d8 == 0) {
        FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848,
                      in_stack_fffffffffffffc30 & 0xffffffffffffff00,
                      in_stack_fffffffffffffc38 & 0xffffffff00000000);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        plVar11 = (longlong *)(*pcVar3)();
        return plVar11;
      }
    }
    fVar6 = _DAT_145d947c4;
    fVar24 = _DAT_145d9473c;
    fVar25 = _DAT_145937014;
    if (0 < iVar1) {
      do {
        iVar18 = 0;
        if (0 < iVar16) {
          iVar13 = iVar19 * iVar16;
          uStack_36c = -1;
          do {
            uVar20 = iVar13 + iVar18;
            uStack_390 = 0;
            fVar26 = *(float *)(lVar9 + (longlong)(int)uVar20 * 4);
            if (0.0 <= fVar26) {
              fVar27 = fVar6;
              if (iVar19 + 1 < iVar1) {
                fVar27 = *(float *)(lVar9 + (longlong)((iVar19 + 1) * iVar16 + iVar18) * 4);
              }
              iVar8 = iVar19 + -1;
              if (fVar27 < 0.0) {
                fVar27 = fVar26;
              }
              fVar23 = fVar6;
              if ((-1 < iVar8) && (iVar8 < iVar1)) {
                fVar23 = *(float *)(lVar9 + (longlong)(iVar8 * iVar16 + iVar18) * 4);
              }
              if (fVar23 < 0.0) {
                fVar23 = fVar26;
              }
              fVar4 = fVar6;
              if ((-1 < (int)(uStack_36c + 2)) && (iVar18 + 1 < iVar16)) {
                fVar4 = *(float *)(lVar9 + (longlong)(iVar18 + 1 + iVar13) * 4);
              }
              iVar8 = iVar18 + -1;
              if (fVar4 < 0.0) {
                fVar4 = fVar26;
              }
              fVar5 = fVar6;
              if ((-1 < iVar8) && (iVar8 < iVar16)) {
                fVar5 = *(float *)(lVar9 + (longlong)(iVar8 + iVar13) * 4);
              }
              if (fVar5 < 0.0) {
                fVar5 = fVar26;
              }
              uStack_390 = CONCAT44((fVar23 - fVar27) * fVar24,(fVar5 - fVar4) * fVar24);
            }
            if ((uint)uStack_380 <= uVar20) {
              FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar20,uStack_380 & 0xffffffff,
                            &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              plVar11 = (longlong *)(*pcVar3)();
              return plVar11;
            }
            *(longlong *)(lStack_378 + (ulonglong)uVar20 * 8) = uStack_390;
            if (fVar26 < 0.0) {
              fVar26 = 0.0;
            }
            else {
              fVar26 = fVar25;
            }
            if (uStack_3a8 <= uVar20) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar20,uStack_3a8,&UNK_14592f1f8,
                            &UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              plVar11 = (longlong *)(*pcVar3)();
              return plVar11;
            }
            iVar18 = iVar18 + 1;
            uStack_36c = uStack_36c + 1;
            *(float *)(lStack_368 + (ulonglong)uVar20 * 4) = fVar26;
          } while (iVar18 < iVar16);
        }
        iVar19 = iVar19 + 1;
      } while (iVar19 < iVar1);
    }
    uStack_390 = 2;
    do {
      iVar19 = 0;
      if (0 < iVar1) {
        do {
          iVar18 = -8;
          uStack_398 = 0;
          fVar24 = 0.0;
          fVar26 = 0.0;
          fVar27 = 0.0;
          if (-8 < iVar16) {
            do {
              if (iVar18 + 8 < iVar16) {
                uVar20 = iVar19 * iVar16 + 8 + iVar18;
                uVar14 = (ulonglong)uVar20;
                if ((uint)uStack_380 <= uVar20) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar20,uStack_380 & 0xffffffff,
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar24 = fVar24 + *(float *)(lStack_378 + uVar14 * 8);
                fVar26 = fVar26 + *(float *)(lStack_378 + 4 + uVar14 * 8);
                uStack_398 = CONCAT44(fVar26,fVar24);
                if (uStack_3a8 <= uVar20) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar14,uStack_3a8,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar27 = fVar27 + *(float *)(lStack_368 + uVar14 * 4);
              }
              if (iVar18 + -9 < 0) {
                if (-1 < iVar18) goto LAB_14185a768;
              }
              else {
                uVar20 = iVar19 * iVar16 + -9 + iVar18;
                uVar14 = (ulonglong)uVar20;
                if ((uint)uStack_380 <= uVar20) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar20,uStack_380 & 0xffffffff,
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar24 = fVar24 - *(float *)(lStack_378 + uVar14 * 8);
                fVar26 = fVar26 - *(float *)(lStack_378 + 4 + uVar14 * 8);
                uStack_398 = CONCAT44(fVar26,fVar24);
                if (uStack_3a8 <= uVar20) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar14,uStack_3a8,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar27 = fVar27 - *(float *)(lStack_368 + uVar14 * 4);
LAB_14185a768:
                uVar20 = iVar19 * iVar16 + iVar18;
                uVar14 = (ulonglong)uVar20;
                if (uStack_3a8 <= uVar20) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar20,uStack_3a8,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                *(longlong *)(lStack_2c8 + uVar14 * 8) = uStack_398;
                if (uStack_3a8 <= uVar20) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar14,uStack_3a8,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                *(float *)(lStack_2d8 + uVar14 * 4) = fVar27;
              }
              iVar18 = iVar18 + 1;
            } while (iVar18 < iVar16);
          }
          iVar19 = iVar19 + 1;
        } while (iVar19 < iVar1);
      }
      iVar19 = 0;
      if (0 < iVar16) {
        do {
          iVar18 = -8;
          fVar26 = 0.0;
          fVar27 = 0.0;
          fVar24 = 0.0;
          if (-8 < iVar1) {
            do {
              if (iVar18 + 8 < iVar1) {
                uVar20 = (iVar18 + 8) * iVar16 + iVar19;
                uVar14 = (ulonglong)uVar20;
                if (uStack_3a8 <= uVar20) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar20,uStack_3a8,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar26 = fVar26 + *(float *)(lStack_2c8 + uVar14 * 8);
                fVar27 = fVar27 + *(float *)(lStack_2c8 + 4 + uVar14 * 8);
                if (uStack_3a8 <= uVar20) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar14,uStack_3a8,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar24 = fVar24 + *(float *)(lStack_2d8 + uVar14 * 4);
              }
              if (-1 < iVar18 + -9) {
                uVar20 = (iVar18 + -9) * iVar16 + iVar19;
                uVar14 = (ulonglong)uVar20;
                if (uStack_3a8 <= uVar20) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar20,uStack_3a8,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar26 = fVar26 - *(float *)(lStack_2c8 + uVar14 * 8);
                fVar27 = fVar27 - *(float *)(lStack_2c8 + 4 + uVar14 * 8);
                if (uStack_3a8 <= uVar20) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar14,uStack_3a8,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar24 = fVar24 - *(float *)(lStack_2d8 + uVar14 * 4);
              }
              if (-1 < iVar18) {
                uVar20 = iVar18 * iVar16 + iVar19;
                bVar2 = *(float *)(lVar9 + (longlong)(int)uVar20 * 4) < 0.0;
                if ((bVar2) || (fVar24 <= 0.0)) {
                  lStack_360 = 0;
                  uVar17 = 0;
                }
                else {
                  fStack_2bc = fVar27 / fVar24;
                  fStack_2c0 = fVar26 / fVar24;
                  uVar17 = CONCAT44(fStack_2bc,fStack_2c0);
                }
                uVar14 = (ulonglong)uVar20;
                if ((uint)uStack_380 <= uVar20) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar20,uStack_380 & 0xffffffff,
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                *(undefined8 *)(lStack_378 + uVar14 * 8) = uVar17;
                if (bVar2) {
                  fVar23 = 0.0;
                }
                else {
                  fVar23 = fVar25;
                }
                if (uStack_3a8 <= (uint)(iVar18 * iVar16 + iVar19)) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar14,uStack_3a8,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                *(float *)(lStack_368 + uVar14 * 4) = fVar23;
              }
              iVar18 = iVar18 + 1;
            } while (iVar18 < iVar1);
          }
          iVar19 = iVar19 + 1;
        } while (iVar19 < iVar16);
      }
      fVar24 = _DAT_145d947ac;
      uStack_390 = uStack_390 + -1;
    } while (uStack_390 != 0);
    uStack_36c = 0;
    uVar20 = iVar1 * iVar16;
    uStack_398 = 0;
    if (uVar20 != 0) {
      uVar14 = 2;
      if (2 < uVar20) {
        uVar14 = (ulonglong)uVar20;
      }
      uStack_398 = FUN_144d5e4c0(0,uVar14 << 2,0);
      if (uStack_398 == 0) {
        FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848,
                      in_stack_fffffffffffffc30 & 0xffffffffffffff00,
                      in_stack_fffffffffffffc38 & 0xffffffff00000000);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        plVar11 = (longlong *)(*pcVar3)();
        return plVar11;
      }
      uStack_36c = uVar20;
    }
    uVar14 = 0;
    if (0 < iVar1 * iVar16) {
      lVar10 = 0;
      do {
        if (0.0 < *(float *)(lVar10 + lVar9) || *(float *)(lVar10 + lVar9) == 0.0) {
          fVar26 = fVar24;
        }
        else {
          fVar26 = 0.0;
        }
        if (uStack_36c <= (uint)uVar14) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar14,uStack_36c,&UNK_14592f1f8,
                        &UNK_14592f2a0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          plVar11 = (longlong *)(*pcVar3)();
          return plVar11;
        }
        *(float *)(uStack_398 + uVar14 * 4) = fVar26;
        lVar10 = lVar10 + 4;
        uVar20 = (uint)uVar14 + 1;
        uVar14 = (ulonglong)uVar20;
      } while ((int)uVar20 < iVar16 * iVar1);
      iVar16 = iStack_370;
    }
    fVar26 = _DAT_14619f2c0;
    iStackX_18 = 0;
    if (0 < iVar1) {
      do {
        iVar19 = 0;
        if (0 < iVar16) {
          iStack_370 = iVar16 * iStackX_18;
          do {
            uVar20 = iVar19 + iStack_370;
            uVar14 = (ulonglong)uVar20;
            if (uStack_36c <= uVar20) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar20,uStack_36c,&UNK_14592f1f8,
                            &UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              plVar11 = (longlong *)(*pcVar3)();
              return plVar11;
            }
            if (iVar19 != 0) {
              uVar20 = uVar20 - 1;
              if (uStack_36c <= uVar20) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar20,uStack_36c,
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                plVar11 = (longlong *)(*pcVar3)();
                return plVar11;
              }
              fVar27 = *(float *)(uStack_398 + uVar14 * 4);
              fVar23 = *(float *)(uStack_398 + (ulonglong)uVar20 * 4) + fVar25;
              if (fVar23 <= fVar27) {
                fVar27 = fVar23;
              }
              *(float *)(uStack_398 + uVar14 * 4) = fVar27;
            }
            if (iStackX_18 != 0) {
              iVar18 = (iStackX_18 + -1) * iVar16;
              uVar20 = iVar18 + iVar19;
              if (uStack_36c <= uVar20) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar20,uStack_36c,
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                plVar11 = (longlong *)(*pcVar3)();
                return plVar11;
              }
              fVar27 = *(float *)(uStack_398 + uVar14 * 4);
              fVar23 = *(float *)(uStack_398 + (ulonglong)uVar20 * 4) + fVar25;
              if (fVar23 <= fVar27) {
                fVar27 = fVar23;
              }
              *(float *)(uStack_398 + uVar14 * 4) = fVar27;
              if (iVar19 != 0) {
                uVar20 = uVar20 - 1;
                if (uStack_36c <= uVar20) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar20,uStack_36c,
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar27 = *(float *)(uStack_398 + uVar14 * 4);
                fVar23 = *(float *)(uStack_398 + (ulonglong)uVar20 * 4) + fVar26;
                if (fVar23 <= fVar27) {
                  fVar27 = fVar23;
                }
                *(float *)(uStack_398 + uVar14 * 4) = fVar27;
              }
              if (iVar19 < iVar16 + -1) {
                uVar20 = iVar19 + 1 + iVar18;
                if (uStack_36c <= uVar20) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar20,uStack_36c,
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar27 = *(float *)(uStack_398 + uVar14 * 4);
                fVar23 = *(float *)(uStack_398 + (ulonglong)uVar20 * 4) + fVar26;
                if (fVar23 <= fVar27) {
                  fVar27 = fVar23;
                }
                *(float *)(uStack_398 + uVar14 * 4) = fVar27;
              }
            }
            iVar19 = iVar19 + 1;
          } while (iVar19 < iVar16);
        }
        iStackX_18 = iStackX_18 + 1;
      } while (iStackX_18 < iVar1);
    }
    lStack_388._0_4_ = iVar1 + -1;
    if (-1 < (int)lStack_388) {
      uStack_3a8 = iVar1;
      do {
        uVar20 = iVar16 - 1;
        if (-1 < (int)uVar20) {
          iStack_370 = iVar16 * (int)lStack_388;
          do {
            uVar22 = uVar20 + iStack_370;
            uVar14 = (ulonglong)uVar22;
            if (uStack_36c <= uVar22) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar22,uStack_36c,&UNK_14592f1f8,
                            &UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              plVar11 = (longlong *)(*pcVar3)();
              return plVar11;
            }
            if (uVar20 < iVar16 - 1U) {
              uVar22 = uVar22 + 1;
              if (uStack_36c <= uVar22) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar22,uStack_36c,
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                plVar11 = (longlong *)(*pcVar3)();
                return plVar11;
              }
              fVar27 = *(float *)(uStack_398 + uVar14 * 4);
              fVar23 = *(float *)(uStack_398 + (ulonglong)uVar22 * 4) + fVar25;
              if (fVar23 <= fVar27) {
                fVar27 = fVar23;
              }
              *(float *)(uStack_398 + uVar14 * 4) = fVar27;
            }
            if ((int)lStack_388 < iVar1 + -1) {
              uVar22 = uVar20 + uStack_3a8 * iVar16;
              if (uStack_36c <= uVar22) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar22,uStack_36c,
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                plVar11 = (longlong *)(*pcVar3)();
                return plVar11;
              }
              fVar27 = *(float *)(uStack_398 + uVar14 * 4);
              fVar23 = *(float *)(uStack_398 + (ulonglong)uVar22 * 4) + fVar25;
              if (fVar23 <= fVar27) {
                fVar27 = fVar23;
              }
              *(float *)(uStack_398 + uVar14 * 4) = fVar27;
              if (uVar20 < iVar16 - 1U) {
                uVar22 = uVar22 + 1;
                if (uStack_36c <= uVar22) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar22,uStack_36c,
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar27 = *(float *)(uStack_398 + uVar14 * 4);
                fVar23 = *(float *)(uStack_398 + (ulonglong)uVar22 * 4) + fVar26;
                if (fVar23 <= fVar27) {
                  fVar27 = fVar23;
                }
                *(float *)(uStack_398 + uVar14 * 4) = fVar27;
              }
              if (uVar20 != 0) {
                uVar22 = (uVar20 - 1) + uStack_3a8 * iVar16;
                if (uStack_36c <= uVar22) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar22,uStack_36c,
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  plVar11 = (longlong *)(*pcVar3)();
                  return plVar11;
                }
                fVar27 = *(float *)(uStack_398 + uVar14 * 4);
                fVar23 = *(float *)(uStack_398 + (ulonglong)uVar22 * 4) + fVar26;
                if (fVar23 <= fVar27) {
                  fVar27 = fVar23;
                }
                *(float *)(uStack_398 + uVar14 * 4) = fVar27;
              }
            }
            uVar20 = uVar20 - 1;
          } while (-1 < (int)uVar20);
        }
        lStack_388._0_4_ = (int)lStack_388 + -1;
        uStack_3a8 = uStack_3a8 + -1;
      } while (-1 < (int)lStack_388);
    }
    uStack_358 = 0;
    uStack_350 = 0;
    uStack_348 = 0;
    uStack_340 = 0;
    uStack_338 = 0;
    uStack_330 = 0;
    uStack_328 = 0;
    lStack_320 = 0;
    uStack_318 = 0;
    lStack_310 = 0;
    uStack_308 = 0;
    uStack_300 = 0;
    uStack_118 = 0;
    uStack_110 = 0;
    uStack_108 = 0;
    uStack_100 = 0;
    uStack_f8 = 0;
    uStack_f0 = 0;
    uStack_e8 = 0;
    uStack_e0 = 0;
    uStack_d8 = 0;
    uStack_d0 = 0;
    uStack_c8 = 0;
    uStack_c0 = 0;
    uStack_3a8 = 0;
    uVar20 = uStack_36c;
    if (0 < iVar1) {
      do {
        lStack_388._0_4_ = 0;
        if (0 < iVar16) {
          iStack_370 = iVar16 * uStack_3a8;
          do {
            iVar19 = (int)lStack_388;
            iVar18 = (int)lStack_388 + 1;
            fVar25 = *(float *)(lVar9 + (longlong)(iStack_370 + (int)lStack_388) * 4);
            if (0.0 <= fVar25) {
              lVar10 = 1;
              iStackX_18 = 1;
              iVar13 = 1;
              if (iVar18 < iVar16) {
                pfVar15 = (float *)(lVar9 + ((longlong)(iStack_370 + (int)lStack_388) + 1) * 4);
                do {
                  if ((param_6 <= lVar10) || (*pfVar15 != fVar25)) break;
                  iVar13 = iVar13 + 1;
                  iVar18 = iVar18 + 1;
                  lVar10 = lVar10 + 1;
                  pfVar15 = pfVar15 + 1;
                } while (iVar18 < iVar16);
                iStackX_18 = iVar13;
              }
              iVar13 = iStackX_18 + (int)lStack_388;
              iVar18 = uStack_3a8 + 1;
              fStack_2b8 = (float)iVar13;
              uStack_140 = 0;
              uStack_13c = 0x3f800000;
              fStack_2b4 = (float)iVar18;
              fStack_2ac = (float)(int)uStack_3a8;
              fStack_2b0 = (float)(int)lStack_388;
              fStack_134 = ((float)iVar13 + *param_5) * param_4;
              fStack_130 = (fVar25 + param_5[1]) * param_4;
              fStack_12c = ((float)(int)uStack_3a8 + param_5[2]) * param_4;
              fStack_128 = ((float)iVar13 + *param_5) * param_4;
              fStack_124 = (fVar25 + param_5[1]) * param_4;
              fStack_244 = (fVar25 + param_5[1]) * param_4;
              fStack_248 = ((float)(int)lStack_388 + *param_5) * param_4;
              fStack_120 = ((float)iVar18 + param_5[2]) * param_4;
              fStack_240 = ((float)iVar18 + param_5[2]) * param_4;
              fStack_234 = ((float)(int)uStack_3a8 + param_5[2]) * param_4;
              fStack_23c = ((float)(int)lStack_388 + *param_5) * param_4;
              fStack_238 = (fVar25 + param_5[1]) * param_4;
              FUN_14185e1f0(&uStack_358,&fStack_23c,&fStack_248,&fStack_128,&fStack_134,&uStack_140,
                            &fStack_2b0,&fStack_2b8);
              iVar13 = (int)lStack_388 + -1;
              uStack_390 = 2;
              iVar18 = uStack_3a8 + -1;
              fVar25 = fVar24;
              do {
                if ((((iVar13 < 0) || (iVar18 < 0)) || (iVar16 <= iVar13)) || (iVar1 <= iVar18)) {
                  fVar26 = 0.0;
                }
                else {
                  uVar22 = iVar18 * iVar16 + iVar13;
                  if (uVar20 <= uVar22) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar22,uVar20,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  fVar26 = *(float *)(uStack_398 + (ulonglong)uVar22 * 4);
                }
                if (fVar26 <= fVar25) {
                  fVar25 = fVar26;
                }
                if ((((int)lStack_388 < 0) || (iVar18 < 0)) ||
                   ((iVar16 <= (int)lStack_388 || (iVar1 <= iVar18)))) {
                  fVar26 = 0.0;
                }
                else {
                  uVar22 = iVar18 * iVar16 + (int)lStack_388;
                  if (uVar20 <= uVar22) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar22,uVar20,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  fVar26 = *(float *)(uStack_398 + (ulonglong)uVar22 * 4);
                }
                iVar18 = iVar18 + 1;
                if (fVar26 <= fVar25) {
                  fVar25 = fVar26;
                }
                uStack_390 = uStack_390 + -1;
              } while (uStack_390 != 0);
              uVar14 = uStack_318 & 0xffffffff;
              if (fVar25 <= 0.0) {
                fVar25 = 0.0;
              }
              if ((int)uStack_318 == uStack_318._4_4_) {
                FUN_14133f350(&uStack_318,(int)uStack_318 + 1);
                uVar14 = uStack_318 & 0xffffffff;
                uStack_318 = CONCAT44(uStack_318._4_4_,(int)uStack_318 + 1);
                *(float *)(lStack_310 + uVar14 * 0x10) = fVar25 / fVar24;
                *(undefined8 *)(lStack_310 + 4 + uVar14 * 0x10) = 0;
                *(undefined4 *)(lStack_310 + 0xc + uVar14 * 0x10) = 0x3f800000;
              }
              else {
                uStack_318 = CONCAT44(uStack_318._4_4_,(int)uStack_318 + 1);
                *(float *)(lStack_310 + uVar14 * 0x10) = fVar25 / fVar24;
                *(undefined8 *)(lStack_310 + 4 + uVar14 * 0x10) = 0;
                *(undefined4 *)(lStack_310 + 0xc + uVar14 * 0x10) = 0x3f800000;
              }
              iVar18 = (int)lStack_388 + -1;
              uStack_390 = 2;
              fVar25 = fVar24;
              uVar22 = uStack_3a8;
              do {
                if (((iVar18 < 0) || ((int)uVar22 < 0)) ||
                   ((iVar16 <= iVar18 || (iVar1 <= (int)uVar22)))) {
                  fVar26 = 0.0;
                }
                else {
                  uVar12 = uVar22 * iVar16 + iVar18;
                  if (uVar20 <= uVar12) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar12,uVar20,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  fVar26 = *(float *)(uStack_398 + (ulonglong)uVar12 * 4);
                }
                if (fVar26 <= fVar25) {
                  fVar25 = fVar26;
                }
                if (((((int)lStack_388 < 0) || ((int)uVar22 < 0)) || (iVar16 <= (int)lStack_388)) ||
                   (iVar1 <= (int)uVar22)) {
                  fVar26 = 0.0;
                }
                else {
                  uVar12 = uVar22 * iVar16 + (int)lStack_388;
                  if (uVar20 <= uVar12) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar12,uVar20,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  fVar26 = *(float *)(uStack_398 + (ulonglong)uVar12 * 4);
                }
                uVar22 = uVar22 + 1;
                if (fVar26 <= fVar25) {
                  fVar25 = fVar26;
                }
                uStack_390 = uStack_390 + -1;
              } while (uStack_390 != 0);
              uVar14 = uStack_318 & 0xffffffff;
              if (fVar25 <= 0.0) {
                fVar25 = 0.0;
              }
              if ((int)uStack_318 == uStack_318._4_4_) {
                FUN_14133f350(&uStack_318,(int)uStack_318 + 1);
                uVar14 = uStack_318 & 0xffffffff;
                uStack_318 = CONCAT44(uStack_318._4_4_,(int)uStack_318 + 1);
                *(float *)(lStack_310 + uVar14 * 0x10) = fVar25 / fVar24;
                *(undefined8 *)(lStack_310 + 4 + uVar14 * 0x10) = 0;
                *(undefined4 *)(lStack_310 + 0xc + uVar14 * 0x10) = 0x3f800000;
              }
              else {
                uStack_318 = CONCAT44(uStack_318._4_4_,(int)uStack_318 + 1);
                *(float *)(lStack_310 + uVar14 * 0x10) = fVar25 / fVar24;
                *(undefined8 *)(lStack_310 + 4 + uVar14 * 0x10) = 0;
                *(undefined4 *)(lStack_310 + 0xc + uVar14 * 0x10) = 0x3f800000;
              }
              iVar13 = iStackX_18 + (int)lStack_388;
              iVar18 = iStackX_18 + -1 + (int)lStack_388;
              uStack_390 = 2;
              fVar25 = fVar24;
              uVar22 = uStack_3a8;
              do {
                if (((iVar18 < 0) || ((int)uVar22 < 0)) ||
                   ((iVar16 <= iVar18 || (iVar1 <= (int)uVar22)))) {
                  fVar26 = 0.0;
                }
                else {
                  uVar12 = uVar22 * iVar16 + iVar18;
                  if (uVar20 <= uVar12) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar12,uVar20,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  fVar26 = *(float *)(uStack_398 + (ulonglong)uVar12 * 4);
                }
                if (fVar26 <= fVar25) {
                  fVar25 = fVar26;
                }
                if (((iVar13 < 0) || ((int)uVar22 < 0)) ||
                   ((iVar16 <= iVar13 || (iVar1 <= (int)uVar22)))) {
                  fVar26 = 0.0;
                }
                else {
                  uVar12 = uVar22 * iVar16 + iVar13;
                  if (uVar20 <= uVar12) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar12,uVar20,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  fVar26 = *(float *)(uStack_398 + (ulonglong)uVar12 * 4);
                }
                uVar22 = uVar22 + 1;
                if (fVar26 <= fVar25) {
                  fVar25 = fVar26;
                }
                uStack_390 = uStack_390 + -1;
              } while (uStack_390 != 0);
              uVar14 = uStack_318 & 0xffffffff;
              if (fVar25 <= 0.0) {
                fVar25 = 0.0;
              }
              if ((int)uStack_318 == uStack_318._4_4_) {
                FUN_14133f350(&uStack_318,(int)uStack_318 + 1);
                uVar14 = uStack_318 & 0xffffffff;
                uStack_318 = CONCAT44(uStack_318._4_4_,(int)uStack_318 + 1);
                *(float *)(lStack_310 + uVar14 * 0x10) = fVar25 / fVar24;
                *(undefined8 *)(lStack_310 + 4 + uVar14 * 0x10) = 0;
                *(undefined4 *)(lStack_310 + 0xc + uVar14 * 0x10) = 0x3f800000;
              }
              else {
                uStack_318 = CONCAT44(uStack_318._4_4_,(int)uStack_318 + 1);
                *(float *)(lStack_310 + uVar14 * 0x10) = fVar25 / fVar24;
                *(undefined8 *)(lStack_310 + 4 + uVar14 * 0x10) = 0;
                *(undefined4 *)(lStack_310 + 0xc + uVar14 * 0x10) = 0x3f800000;
              }
              iVar8 = (int)lStack_388 + -1 + iStackX_18;
              iVar18 = iStackX_18 + (int)lStack_388;
              uStack_390 = 2;
              iVar13 = uStack_3a8 + -1;
              fVar25 = fVar24;
              do {
                if ((((iVar8 < 0) || (iVar13 < 0)) || (iVar16 <= iVar8)) || (iVar1 <= iVar13)) {
                  fVar26 = 0.0;
                }
                else {
                  uVar22 = iVar13 * iVar16 + iVar8;
                  if (uVar20 <= uVar22) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar22,uVar20,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  fVar26 = *(float *)(uStack_398 + (ulonglong)uVar22 * 4);
                }
                if (fVar26 <= fVar25) {
                  fVar25 = fVar26;
                }
                if (((iVar18 < 0) || (iVar13 < 0)) || ((iVar16 <= iVar18 || (iVar1 <= iVar13)))) {
                  fVar26 = 0.0;
                }
                else {
                  uVar22 = iVar13 * iVar16 + iVar18;
                  if (uVar20 <= uVar22) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)uVar22,uVar20,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  fVar26 = *(float *)(uStack_398 + (ulonglong)uVar22 * 4);
                }
                iVar13 = iVar13 + 1;
                if (fVar26 <= fVar25) {
                  fVar25 = fVar26;
                }
                uStack_390 = uStack_390 + -1;
              } while (uStack_390 != 0);
              uVar14 = uStack_318 & 0xffffffff;
              if (fVar25 <= 0.0) {
                fVar25 = 0.0;
              }
              if ((int)uStack_318 == uStack_318._4_4_) {
                FUN_14133f350(&uStack_318,(int)uStack_318 + 1);
                uVar14 = uStack_318 & 0xffffffff;
                uStack_318 = CONCAT44(uStack_318._4_4_,(int)uStack_318 + 1);
                *(float *)(lStack_310 + uVar14 * 0x10) = fVar25 / fVar24;
                *(undefined8 *)(lStack_310 + 4 + uVar14 * 0x10) = 0;
                *(undefined4 *)(lStack_310 + 0xc + uVar14 * 0x10) = 0x3f800000;
              }
              else {
                uStack_318 = CONCAT44(uStack_318._4_4_,(int)uStack_318 + 1);
                *(float *)(lStack_310 + uVar14 * 0x10) = fVar25 / fVar24;
                *(undefined8 *)(lStack_310 + 4 + uVar14 * 0x10) = 0;
                *(undefined4 *)(lStack_310 + 0xc + uVar14 * 0x10) = 0x3f800000;
              }
              iVar13 = 0;
              fVar25 = 0.0;
              fVar26 = 0.0;
              fStack_2e0 = 0.0;
              iVar18 = uStack_3a8 + -1;
              iVar8 = (int)lStack_388 + -1;
              fStack_2dc = 0.0;
              lStack_360 = 2;
              do {
                if (((-1 < iVar8) && (-1 < iVar18)) &&
                   ((iVar8 < iVar16 &&
                    ((iVar18 < iVar1 &&
                     (0.0 <= *(float *)(lVar9 + (longlong)((int)lStack_388 + -1 + iVar18 * iVar16) *
                                                4))))))) {
                  uVar20 = iVar18 * iVar16 + iVar8;
                  uVar14 = (ulonglong)uVar20;
                  if ((uint)uStack_380 <= uVar20) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,uStack_380 & 0xffffffff,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  iVar13 = iVar13 + 1;
                  fVar25 = fVar25 + *(float *)(lStack_378 + uVar14 * 8);
                  fVar26 = fVar26 + *(float *)(lStack_378 + 4 + uVar14 * 8);
                  fStack_2e0 = fVar25;
                  fStack_2dc = fVar26;
                }
                if ((((-1 < (int)lStack_388) && (-1 < iVar18)) && ((int)lStack_388 < iVar16)) &&
                   ((iVar18 < iVar1 &&
                    (uVar20 = iVar18 * iVar16 + (int)lStack_388,
                    0.0 <= *(float *)(lVar9 + (longlong)(int)uVar20 * 4))))) {
                  uVar14 = (ulonglong)uVar20;
                  if ((uint)uStack_380 <= uVar20) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,uStack_380 & 0xffffffff,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  iVar13 = iVar13 + 1;
                  fVar25 = fVar25 + *(float *)(lStack_378 + uVar14 * 8);
                  fVar26 = fVar26 + *(float *)(lStack_378 + 4 + uVar14 * 8);
                  fStack_2e0 = fVar25;
                  fStack_2dc = fVar26;
                }
                iVar18 = iVar18 + 1;
                lStack_360 = lStack_360 + -1;
              } while (lStack_360 != 0);
              if (iVar13 == 0) {
                uVar17 = CONCAT44(fStack_2dc,fStack_2e0);
              }
              else {
                fStack_2a4 = fVar26 / (float)iVar13;
                fStack_2a8 = fVar25 / (float)iVar13;
                uVar17 = CONCAT44(fStack_2a4,fStack_2a8);
              }
              if ((uint)uStack_328 == uStack_328._4_4_) {
                FUN_14027e2f0(&uStack_328,(uint)uStack_328 + 1);
              }
              iVar13 = (int)lStack_388 + -1;
              fStack_2f8 = 0.0;
              uVar20 = (uint)uStack_328 + 1;
              fStack_2f4 = 0.0;
              fVar25 = 0.0;
              fVar26 = 0.0;
              *(undefined8 *)(lStack_320 + (ulonglong)(uint)uStack_328 * 8) = uVar17;
              iVar18 = 0;
              lStack_388 = 2;
              uVar22 = uStack_3a8;
              do {
                if (((-1 < iVar13) && (-1 < (int)uVar22)) &&
                   ((iVar13 < iVar16 &&
                    (((int)uVar22 < iVar1 &&
                     (0.0 <= *(float *)(lVar9 + -4 + (longlong)(int)(uVar22 * iVar16 + iVar19) * 4))
                     ))))) {
                  uVar12 = uVar22 * iVar16 + iVar13;
                  uVar14 = (ulonglong)uVar12;
                  if ((uint)uStack_380 <= uVar12) {
                    uStack_328._0_4_ = uVar20;
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,uStack_380 & 0xffffffff,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  iVar18 = iVar18 + 1;
                  fVar25 = fVar25 + *(float *)(lStack_378 + uVar14 * 8);
                  fVar26 = fVar26 + *(float *)(lStack_378 + 4 + uVar14 * 8);
                  fStack_2f8 = fVar25;
                  fStack_2f4 = fVar26;
                }
                if ((((-1 < iVar19) && (-1 < (int)uVar22)) && (iVar19 < iVar16)) &&
                   (((int)uVar22 < iVar1 &&
                    (uVar12 = uVar22 * iVar16 + iVar19,
                    0.0 <= *(float *)(lVar9 + (longlong)(int)uVar12 * 4))))) {
                  uVar14 = (ulonglong)uVar12;
                  if ((uint)uStack_380 <= uVar12) {
                    uStack_328._0_4_ = uVar20;
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,uStack_380 & 0xffffffff,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  iVar18 = iVar18 + 1;
                  fVar25 = fVar25 + *(float *)(lStack_378 + uVar14 * 8);
                  fVar26 = fVar26 + *(float *)(lStack_378 + 4 + uVar14 * 8);
                  fStack_2f8 = fVar25;
                  fStack_2f4 = fVar26;
                }
                uVar22 = uVar22 + 1;
                lStack_388 = lStack_388 + -1;
              } while (lStack_388 != 0);
              if (iVar18 == 0) {
                uVar17 = CONCAT44(fStack_2f4,fStack_2f8);
              }
              else {
                fStack_29c = fVar26 / (float)iVar18;
                fStack_2a0 = fVar25 / (float)iVar18;
                uVar17 = CONCAT44(fStack_29c,fStack_2a0);
              }
              if (uVar20 == uStack_328._4_4_) {
                iVar18 = (uint)uStack_328 + 2;
                uStack_328._0_4_ = uVar20;
                FUN_14027e2f0(&uStack_328,iVar18);
                uVar20 = (uint)uStack_328;
              }
              uStack_328._0_4_ = uVar20 + 1;
              iVar13 = 0;
              fStack_2f0 = 0.0;
              fVar25 = 0.0;
              fStack_2ec = 0.0;
              *(undefined8 *)(lStack_320 + (ulonglong)uVar20 * 8) = uVar17;
              iVar18 = iStackX_18 + iVar19;
              iVar8 = iStackX_18 + -1 + iVar19;
              fVar26 = 0.0;
              lStack_360 = 2;
              uVar22 = uStack_3a8;
              do {
                if (((-1 < iVar8) && (-1 < (int)uVar22)) &&
                   ((iVar8 < iVar16 &&
                    (((int)uVar22 < iVar1 &&
                     (0.0 <= *(float *)(lVar9 + (longlong)
                                                (int)(uVar22 * iVar16 + -1 + iStackX_18 + iVar19) *
                                                4))))))) {
                  uVar12 = uVar22 * iVar16 + iVar8;
                  uVar14 = (ulonglong)uVar12;
                  if ((uint)uStack_380 <= uVar12) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,uStack_380 & 0xffffffff,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  iVar13 = iVar13 + 1;
                  fVar25 = fVar25 + *(float *)(lStack_378 + uVar14 * 8);
                  fVar26 = fVar26 + *(float *)(lStack_378 + 4 + uVar14 * 8);
                  fStack_2f0 = fVar25;
                  fStack_2ec = fVar26;
                }
                if ((((-1 < iVar18) && (-1 < (int)uVar22)) && (iVar18 < iVar16)) &&
                   (((int)uVar22 < iVar1 &&
                    (0.0 <= *(float *)(lVar9 + (longlong)
                                               (int)(uVar22 * iVar16 + iStackX_18 + iVar19) * 4)))))
                {
                  uVar12 = uVar22 * iVar16 + iVar18;
                  uVar14 = (ulonglong)uVar12;
                  if ((uint)uStack_380 <= uVar12) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,uStack_380 & 0xffffffff,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  iVar13 = iVar13 + 1;
                  fVar25 = fVar25 + *(float *)(lStack_378 + uVar14 * 8);
                  fVar26 = fVar26 + *(float *)(lStack_378 + 4 + uVar14 * 8);
                  fStack_2f0 = fVar25;
                  fStack_2ec = fVar26;
                }
                uVar22 = uVar22 + 1;
                lStack_360 = lStack_360 + -1;
              } while (lStack_360 != 0);
              if (iVar13 == 0) {
                uVar17 = CONCAT44(fStack_2ec,fStack_2f0);
              }
              else {
                fStack_294 = fVar26 / (float)iVar13;
                fStack_298 = fVar25 / (float)iVar13;
                uVar17 = CONCAT44(fStack_294,fStack_298);
              }
              uVar22 = (uint)uStack_328;
              if ((uint)uStack_328 == uStack_328._4_4_) {
                FUN_14027e2f0(&uStack_328,uVar20 + 2);
                uVar22 = (uint)uStack_328;
              }
              uVar20 = uVar22 + 1;
              iVar8 = 0;
              uStack_328 = CONCAT44(uStack_328._4_4_,uVar20);
              fVar25 = 0.0;
              fStack_2e8 = 0.0;
              *(undefined8 *)(lStack_320 + (ulonglong)uVar22 * 8) = uVar17;
              iVar13 = iStackX_18 + iVar19;
              iVar21 = iStackX_18 + -1 + iVar19;
              iVar18 = uStack_3a8 + -1;
              fStack_2e4 = 0.0;
              fVar26 = 0.0;
              uStack_390 = 2;
              do {
                if (((-1 < iVar21) && (-1 < iVar18)) &&
                   ((iVar21 < iVar16 &&
                    ((iVar18 < iVar1 &&
                     (0.0 <= *(float *)(lVar9 + (longlong)
                                                (iVar18 * iVar16 + -1 + iStackX_18 + iVar19) * 4))))
                    ))) {
                  uVar12 = iVar21 + iVar18 * iVar16;
                  uVar14 = (ulonglong)uVar12;
                  if ((uint)uStack_380 <= uVar12) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,uStack_380 & 0xffffffff,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  iVar8 = iVar8 + 1;
                  fVar25 = fVar25 + *(float *)(lStack_378 + uVar14 * 8);
                  fVar26 = fVar26 + *(float *)(lStack_378 + 4 + uVar14 * 8);
                  fStack_2e8 = fVar25;
                  fStack_2e4 = fVar26;
                }
                if ((((-1 < iVar13) && (-1 < iVar18)) && (iVar13 < iVar16)) &&
                   ((iVar18 < iVar1 &&
                    (0.0 <= *(float *)(lVar9 + (longlong)(iVar18 * iVar16 + iStackX_18 + iVar19) * 4
                                      ))))) {
                  uVar12 = iVar18 * iVar16 + iVar13;
                  uVar14 = (ulonglong)uVar12;
                  if ((uint)uStack_380 <= uVar12) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,uStack_380 & 0xffffffff,
                                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    plVar11 = (longlong *)(*pcVar3)();
                    return plVar11;
                  }
                  iVar8 = iVar8 + 1;
                  fVar25 = fVar25 + *(float *)(lStack_378 + uVar14 * 8);
                  fVar26 = fVar26 + *(float *)(lStack_378 + 4 + uVar14 * 8);
                  fStack_2e8 = fVar25;
                  fStack_2e4 = fVar26;
                }
                iVar18 = iVar18 + 1;
                uStack_390 = uStack_390 + -1;
              } while (uStack_390 != 0);
              if (iVar8 == 0) {
                uVar17 = CONCAT44(fStack_2e4,fStack_2e8);
              }
              else {
                fStack_28c = fVar26 / (float)iVar8;
                fStack_290 = fVar25 / (float)iVar8;
                uVar17 = CONCAT44(fStack_28c,fStack_290);
              }
              if (uVar20 == uStack_328._4_4_) {
                FUN_14027e2f0(&uStack_328,uVar22 + 2);
                uVar14 = uStack_328 & 0xffffffff;
                uStack_328 = CONCAT44(uStack_328._4_4_,(uint)uStack_328 + 1);
                *(undefined8 *)(lStack_320 + uVar14 * 8) = uVar17;
              }
              else {
                uStack_328 = CONCAT44(uStack_328._4_4_,uVar22 + 2);
                *(undefined8 *)(lStack_320 + (ulonglong)uVar20 * 8) = uVar17;
              }
              lStack_388._0_4_ = iVar19 + iStackX_18;
              uVar20 = uStack_36c;
            }
            else {
              lStack_388._0_4_ = iVar18;
            }
          } while ((int)lStack_388 < iVar16);
        }
        uStack_3a8 = uStack_3a8 + 1;
      } while ((int)uStack_3a8 < iVar1);
      iVar19 = 0;
      do {
        iVar18 = 0;
        if (0 < iVar16) {
          iVar13 = 1;
          do {
            fVar25 = *(float *)(lVar9 + (longlong)(iVar19 * iVar16 + iVar18) * 4);
            if (0.0 <= fVar25) {
              fVar24 = fVar6;
              if ((-1 < iVar13) && (iVar18 + 1 < iVar16)) {
                fVar24 = *(float *)(lVar9 + (longlong)(iVar19 * iVar16 + iVar18 + 1) * 4);
              }
              iVar8 = iVar18 + -1;
              if ((iVar8 < 0) || (iVar16 <= iVar8)) {
                fVar26 = fVar6;
              }
              else {
                fVar26 = *(float *)(lVar9 + (longlong)(iVar19 * iVar16 + iVar8) * 4);
              }
              iVar8 = iVar19 + 1;
              if ((iVar8 < 0) || (iVar1 <= iVar8)) {
                fVar27 = fVar6;
              }
              else {
                fVar27 = *(float *)(lVar9 + (longlong)(iVar8 * iVar16 + iVar18) * 4);
              }
              iVar8 = iVar19 + -1;
              if ((iVar8 < 0) || (iVar1 <= iVar8)) {
                fVar23 = fVar6;
              }
              else {
                fVar23 = *(float *)(lVar9 + (longlong)(iVar8 * iVar16 + iVar18) * 4);
              }
              if ((0.0 <= fVar24) && (fVar24 < fVar25)) {
                fStack_280 = (float)iVar19;
                uStack_230 = 0x3f800000;
                uStack_228 = 0;
                fStack_288 = (float)(iVar19 + 1);
                fStack_224 = ((float)(iVar18 + 1) + *param_5) * param_4;
                fStack_220 = (fVar24 + param_5[1]) * param_4;
                fStack_21c = ((float)(iVar19 + 1) + param_5[2]) * param_4;
                fStack_218 = ((float)(iVar18 + 1) + *param_5) * param_4;
                fStack_214 = (fVar25 + param_5[1]) * param_4;
                fStack_208 = (fVar25 + param_5[1]) * param_4;
                fStack_1fc = (fVar24 + param_5[1]) * param_4;
                fStack_20c = ((float)(iVar18 + 1) + *param_5) * param_4;
                fStack_210 = ((float)(iVar19 + 1) + param_5[2]) * param_4;
                fStack_1f8 = ((float)iVar19 + param_5[2]) * param_4;
                fStack_200 = ((float)(iVar18 + 1) + *param_5) * param_4;
                fStack_204 = ((float)iVar19 + param_5[2]) * param_4;
                fStack_284 = fVar25;
                fStack_27c = fVar24;
                FUN_14185e1f0(&uStack_118,&fStack_200,&fStack_20c,&fStack_218,&fStack_224,
                              &uStack_230,&fStack_280,&fStack_288);
              }
              if ((0.0 <= fVar26) && (fVar26 < fVar25)) {
                fStack_270 = (float)iVar19;
                uStack_1f4 = 0xbf800000;
                uStack_1f0 = 0;
                fStack_278 = (float)(iVar19 + 1);
                fStack_1e8 = ((float)iVar18 + *param_5) * param_4;
                fStack_1e4 = (fVar26 + param_5[1]) * param_4;
                fStack_1e0 = ((float)iVar19 + param_5[2]) * param_4;
                fStack_1dc = ((float)iVar18 + *param_5) * param_4;
                fStack_1d8 = (fVar25 + param_5[1]) * param_4;
                fStack_1cc = (fVar25 + param_5[1]) * param_4;
                fStack_1d4 = ((float)iVar19 + param_5[2]) * param_4;
                fStack_1d0 = ((float)iVar18 + *param_5) * param_4;
                fStack_1c8 = ((float)(iVar19 + 1) + param_5[2]) * param_4;
                fStack_1bc = ((float)(iVar19 + 1) + param_5[2]) * param_4;
                fStack_1c0 = (fVar26 + param_5[1]) * param_4;
                fStack_1c4 = ((float)iVar18 + *param_5) * param_4;
                fStack_274 = fVar25;
                fStack_26c = fVar26;
                FUN_14185e1f0(&uStack_118,&fStack_1c4,&fStack_1d0,&fStack_1dc,&fStack_1e8,
                              &uStack_1f4,&fStack_270,&fStack_278);
              }
              if ((0.0 <= fVar27) && (fVar27 < fVar25)) {
                fStack_260 = (float)iVar18;
                uStack_1b8 = 0;
                uStack_1b0 = 0x3f800000;
                fStack_268 = (float)(iVar18 + 1);
                fStack_1a8 = (fVar27 + param_5[1]) * param_4;
                fStack_1a4 = ((float)(iVar19 + 1) + param_5[2]) * param_4;
                fStack_1ac = ((float)iVar18 + *param_5) * param_4;
                fStack_19c = (fVar25 + param_5[1]) * param_4;
                fStack_198 = ((float)(iVar19 + 1) + param_5[2]) * param_4;
                fStack_190 = (fVar25 + param_5[1]) * param_4;
                fStack_184 = (fVar27 + param_5[1]) * param_4;
                fStack_1a0 = ((float)iVar18 + *param_5) * param_4;
                fStack_194 = ((float)(iVar18 + 1) + *param_5) * param_4;
                fStack_18c = ((float)(iVar19 + 1) + param_5[2]) * param_4;
                fStack_188 = ((float)(iVar18 + 1) + *param_5) * param_4;
                fStack_180 = ((float)(iVar19 + 1) + param_5[2]) * param_4;
                fStack_264 = fVar25;
                fStack_25c = fVar27;
                FUN_14185e1f0(&uStack_118,&fStack_188,&fStack_194,&fStack_1a0,&fStack_1ac,
                              &uStack_1b8,&fStack_260,&fStack_268);
              }
              if ((0.0 <= fVar23) && (fVar23 < fVar25)) {
                fStack_250 = (float)iVar18;
                uStack_17c = 0;
                uStack_174 = 0xbf800000;
                fStack_258 = (float)(iVar18 + 1);
                fStack_170 = ((float)(iVar18 + 1) + *param_5) * param_4;
                fStack_16c = (fVar23 + param_5[1]) * param_4;
                fStack_160 = (fVar25 + param_5[1]) * param_4;
                fStack_164 = ((float)(iVar18 + 1) + *param_5) * param_4;
                fStack_168 = ((float)iVar19 + param_5[2]) * param_4;
                fStack_150 = ((float)iVar19 + param_5[2]) * param_4;
                fStack_158 = ((float)iVar18 + *param_5) * param_4;
                fStack_15c = ((float)iVar19 + param_5[2]) * param_4;
                fStack_154 = (fVar25 + param_5[1]) * param_4;
                fStack_148 = (fVar23 + param_5[1]) * param_4;
                fStack_144 = ((float)iVar19 + param_5[2]) * param_4;
                fStack_14c = ((float)iVar18 + *param_5) * param_4;
                fStack_254 = fVar25;
                fStack_24c = fVar23;
                FUN_14185e1f0(&uStack_118,&fStack_14c,&fStack_158,&fStack_164,&fStack_170,
                              &uStack_17c,&fStack_250,&fStack_258);
              }
            }
            iVar18 = iVar18 + 1;
            iVar13 = iVar13 + 1;
          } while (iVar18 < iVar16);
        }
        iVar19 = iVar19 + 1;
      } while (iVar19 < iVar1);
    }
    lVar9 = lStack_368;
    FUN_14185d100(&uStack_358,param_1,&UNK_14619f248);
    FUN_14185d100(&uStack_118,param_1,&UNK_14619f24c);
    FUN_141859af0(&uStack_118);
    FUN_141859af0(&uStack_358);
    if (uStack_398 != 0) {
      FUN_144d5e390(uStack_398,0);
    }
    if (lStack_2d8 != 0) {
      FUN_144d5e390(lStack_2d8,0);
    }
    if (lVar9 != 0) {
      FUN_144d5e390(lVar9,0);
    }
    if (lStack_2c8 != 0) {
      FUN_144d5e390(lStack_2c8,0);
    }
    if (lStack_378 != 0) {
      uStack_380 = uStack_380 & 0xffffffff00000000;
      FUN_144d5e390(lStack_378,0);
    }
  }
  else {
    FUN_144d5cf20(&UNK_14619f230,&UNK_14619f1e0,0x4f,&UNK_14619f190,&UNK_14619f158,
                  in_stack_fffffffffffffc30 & 0xffffffffffffff00,
                  in_stack_fffffffffffffc38 & 0xffffffff00000000);
  }
  return param_1;
}


