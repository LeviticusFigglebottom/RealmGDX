
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_14183ad3c(undefined8 param_1,int param_2,float param_3,float param_4)

{
  int iVar1;
  int iVar2;
  int iVar3;
  code *pcVar4;
  undefined1 auVar5 [12];
  undefined1 auVar6 [12];
  undefined1 auVar7 [12];
  float fVar8;
  float fVar9;
  uint uVar10;
  char cVar11;
  undefined8 uVar12;
  float *pfVar13;
  int *piVar14;
  int in_ECX;
  longlong lVar15;
  uint uVar16;
  int unaff_EBX;
  uint uVar17;
  ulonglong uVar18;
  int *unaff_RBP;
  longlong unaff_RSI;
  uint uVar19;
  int iVar20;
  int in_R10D;
  int in_R11D;
  int iVar21;
  int iVar22;
  int iVar23;
  undefined8 *puVar24;
  int iVar25;
  float fVar26;
  float fVar27;
  undefined1 auVar28 [12];
  float fVar33;
  float in_XMM0_Dc;
  float in_XMM0_Dd;
  undefined8 uVar34;
  float fVar35;
  undefined1 auVar29 [16];
  undefined1 auVar30 [16];
  undefined1 auVar31 [16];
  undefined1 auVar32 [16];
  float fVar36;
  float fVar37;
  undefined8 in_XMM1_Qa;
  undefined8 in_XMM1_Qb;
  float fVar38;
  float fVar39;
  float in_XMM4_Da;
  float in_XMM5_Da;
  float fVar40;
  float fVar41;
  float fVar42;
  float fVar43;
  float fVar44;
  float fVar45;
  float fVar46;
  float fVar47;
  int iStack0000000000000050;
  int iStack0000000000000054;
  int in_stack_00000058;
  undefined8 uStack0000000000000060;
  longlong in_stack_00000068;
  undefined8 uStack0000000000000070;
  longlong in_stack_00000078;
  
  uVar10 = _DAT_145937090;
  fVar9 = _DAT_14593704c;
  fVar8 = _DAT_145937014;
  fVar27 = (float)((ulonglong)param_1 >> 0x20);
  fVar37 = (float)param_1;
  do {
    iStack0000000000000054 = unaff_EBX;
    if (unaff_EBX < in_ECX) {
      do {
        iStack0000000000000050 = in_R11D;
        if (in_R11D < param_2) {
          do {
            *(undefined8 *)(unaff_RBP + -0x10) = in_XMM1_Qa;
            *(undefined8 *)(unaff_RBP + -0xe) = in_XMM1_Qb;
            *(undefined1 *)(unaff_RBP + 0x48) = 0;
            fVar46 = (float)unaff_RBP[-0xe];
            fVar41 = 0.0;
            fVar47 = (float)unaff_RBP[-0xf];
            fVar42 = (float)unaff_RBP[-0x10];
            fVar43 = 0.0;
            fVar44 = 0.0;
            fVar45 = 0.0;
            unaff_RBP[-0xc] = 0;
            iVar22 = in_R10D;
            iVar20 = iStack0000000000000054;
            do {
              iVar25 = 0;
              do {
                iVar23 = 0;
                iVar21 = iVar25 + iVar20;
                do {
                  if (iVar23 + iStack0000000000000050 < 0) {
LAB_14183b570:
                    cVar11 = (char)unaff_RBP[0x48];
                  }
                  else {
                    if (iVar22 < 0) goto LAB_14183b570;
                    if (iVar21 < 0) goto LAB_14183b570;
                    iVar1 = *(int *)(unaff_RSI + 0x150);
                    if (iVar1 <= iVar23 + iStack0000000000000050) goto LAB_14183b570;
                    if (*(int *)(unaff_RSI + 0x154) <= iVar22) goto LAB_14183b570;
                    iVar2 = *(int *)(unaff_RSI + 0x158);
                    if (iVar2 <= iVar21) goto LAB_14183b570;
                    fVar40 = 0.0;
                    *(undefined8 *)(unaff_RBP + -10) = in_XMM1_Qa;
                    *(undefined8 *)(unaff_RBP + -8) = in_XMM1_Qb;
                    iVar3 = unaff_RBP[0x4a];
                    uVar17 = (iVar2 * iVar22 + iVar25 + iVar20) * iVar1 + iVar23 +
                             iStack0000000000000050;
                    uVar18 = (ulonglong)uVar17;
                    if (iVar3 == 0) {
                      if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar17) {
                        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uVar18,
                                      *(uint *)(unaff_RSI + 0xd1d8));
                        FUN_144d5cf00();
                        pcVar4 = (code *)swi(3);
                        uVar12 = (*pcVar4)();
                        return uVar12;
                      }
                      fVar37 = *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + uVar18 * 4) -
                               *(float *)(unaff_RSI + 0x16c);
                      if (fVar37 == 0.0) {
                        fVar27 = 0.0;
                      }
                      else {
                        fVar27 = (float)((uint)fVar37 & uVar10);
                      }
                      if (fVar27 <= in_XMM5_Da) {
                        fVar40 = 0.0;
                      }
                      else {
                        if (fVar37 == 0.0) {
                          fVar37 = 0.0;
                        }
                        else {
                          fVar37 = (float)((uint)fVar37 & uVar10);
                        }
                        fVar40 = fVar37 / _DAT_1461800cc + param_3;
                        if (fVar8 <= fVar40) {
                          fVar40 = fVar8;
                        }
                      }
                      pfVar13 = (float *)func_0x000141845770(unaff_RBP + 3);
                      fVar26 = *pfVar13;
                      fVar39 = pfVar13[1];
                      in_XMM0_Dc = pfVar13[2];
                      fVar36 = pfVar13[3];
                      fVar33 = fVar39;
                      fVar35 = fVar36;
                      fVar38 = in_XMM0_Dc;
                    }
                    else if (iVar3 == 1) {
                      if (*(uint *)(unaff_RSI + 0xd248) <= uVar17) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,
                                      *(uint *)(unaff_RSI + 0xd248));
                        FUN_144d5cf00();
                        pcVar4 = (code *)swi(3);
                        uVar12 = (*pcVar4)();
                        return uVar12;
                      }
                      fVar40 = (float)*(byte *)(*(longlong *)(unaff_RSI + 0xd250) + uVar18) / fVar9;
                      fVar26 = (fVar8 - param_4) * fVar40 + param_4;
                      in_XMM0_Dc = 0.0;
                      fVar38 = (fVar8 - fVar8) * fVar40 + fVar8;
                      fVar36 = (fVar8 - fVar8) * fVar40 + fVar8;
                      fVar39 = (fVar8 - _DAT_145d9e328) * fVar40 + _DAT_145d9e328;
                      fVar33 = 0.0;
                      fVar35 = 0.0;
                    }
                    else if (iVar3 == 2) {
                      if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar17) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,
                                      *(uint *)(unaff_RSI + 0xd1e8));
                        FUN_144d5cf00();
                        pcVar4 = (code *)swi(3);
                        uVar12 = (*pcVar4)();
                        return uVar12;
                      }
                      fVar40 = (float)*(byte *)(uVar18 + *(longlong *)(unaff_RSI + 0xd1f0)) / fVar9;
                      if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar17) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,
                                      *(uint *)(unaff_RSI + 0xd1e8));
                        FUN_144d5cf00();
                        pcVar4 = (code *)swi(3);
                        uVar12 = (*pcVar4)();
                        return uVar12;
                      }
                      if (*(char *)(uVar18 + *(longlong *)(unaff_RSI + 0xd1f0)) == '\0') {
                        uVar12 = _DAT_145937070;
                        uVar34 = _UNK_145937078;
                      }
                      else {
                        if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar17) {
                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,
                                        *(uint *)(unaff_RSI + 0xd1f8));
                          FUN_144d5cf00();
                          pcVar4 = (code *)swi(3);
                          uVar12 = (*pcVar4)();
                          return uVar12;
                        }
                        puVar24 = (undefined8 *)
                                  ((ulonglong)*(byte *)(*(longlong *)(unaff_RSI + 0xd200) + uVar18)
                                   * 0xd0 + 0x230 + unaff_RSI);
                        uVar12 = *puVar24;
                        uVar34 = puVar24[1];
                      }
                      *(undefined8 *)(unaff_RBP + -10) = uVar12;
                      *(undefined8 *)(unaff_RBP + -8) = uVar34;
                      fVar38 = (float)unaff_RBP[-8];
                      fVar39 = (float)unaff_RBP[-9];
                      fVar26 = (float)unaff_RBP[-10];
                      in_XMM0_Dc = 0.0;
                      fVar36 = fVar8;
                      fVar33 = 0.0;
                      fVar35 = 0.0;
                    }
                    else if (iVar3 == 3) {
                      if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar17) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,
                                      *(uint *)(unaff_RSI + 0xd1b8));
                        FUN_144d5cf00();
                        pcVar4 = (code *)swi(3);
                        uVar12 = (*pcVar4)();
                        return uVar12;
                      }
                      if (*(char *)(uVar18 + *(longlong *)(unaff_RSI + 0xd1c0)) == '\0') {
LAB_14183b14f:
                        fVar40 = 0.0;
                      }
                      else {
                        if (*(uint *)(unaff_RSI + 0xd208) <= uVar17) {
                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,
                                        *(uint *)(unaff_RSI + 0xd208));
                          FUN_144d5cf00();
                          pcVar4 = (code *)swi(3);
                          uVar12 = (*pcVar4)();
                          return uVar12;
                        }
                        if (*(char *)(uVar18 + *(longlong *)(unaff_RSI + 0xd210)) == -1)
                        goto LAB_14183b14f;
                        if (*(uint *)(unaff_RSI + 0xd208) <= uVar17) {
                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,
                                        *(uint *)(unaff_RSI + 0xd208));
                          FUN_144d5cf00();
                          pcVar4 = (code *)swi(3);
                          uVar12 = (*pcVar4)();
                          return uVar12;
                        }
                        fVar40 = (fVar8 - (float)*(byte *)(*(longlong *)(unaff_RSI + 0xd210) +
                                                          uVar18) / fVar9) + _DAT_145fb90c4;
                      }
                      in_XMM0_Dc = 0.0;
                      fVar39 = _DAT_145e72bbc;
                      fVar36 = (float)unaff_RBP[-7];
                      fVar26 = fVar8;
                      fVar33 = 0.0;
                      fVar35 = 0.0;
                      fVar38 = _DAT_146008c34;
                    }
                    else {
                      if (iVar3 != 4) {
                        fVar38 = (float)unaff_RBP[-8];
                        in_XMM0_Dc = 0.0;
                        fVar39 = (float)unaff_RBP[-9];
                        fVar36 = (float)unaff_RBP[-7];
                        fVar26 = (float)unaff_RBP[-10];
                        fVar33 = 0.0;
                        fVar35 = 0.0;
                        goto LAB_14183b4e7;
                      }
                      if (*(char *)((longlong)
                                    ((((int)((in_R10D >> 0x1f & 0xfU) + in_R10D) >> 4) *
                                      *(int *)(unaff_RSI + 0x164) +
                                     ((int)(iVar20 + (iVar20 >> 0x1f & 0xfU)) >> 4)) *
                                     *(int *)(unaff_RSI + 0x15c) +
                                    ((int)(iStack0000000000000050 +
                                          (iStack0000000000000050 >> 0x1f & 0xfU)) >> 4)) +
                                   *(longlong *)(unaff_RSI + 0xd2f8)) == '\0') {
LAB_14183afb3:
                        in_XMM4_Da = 0.0;
                      }
                      else {
                        if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar17) {
                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17,
                                        *(uint *)(unaff_RSI + 0xd1b8));
                          FUN_144d5cf00();
                          pcVar4 = (code *)swi(3);
                          uVar12 = (*pcVar4)();
                          return uVar12;
                        }
                        if (*(char *)(uVar18 + *(longlong *)(unaff_RSI + 0xd1c0)) != '\0')
                        goto LAB_14183afb3;
                        uVar17 = iStack0000000000000050 + iVar20 + in_R10D & 0x8000000f;
                        if ((int)uVar17 < 0) {
                          uVar17 = (uVar17 - 1 | 0xfffffff0) + 1;
                        }
                        if (uVar17 != 0) goto LAB_14183afb3;
                      }
                      fVar39 = fVar8;
                      fVar36 = (float)unaff_RBP[-7];
                      fVar26 = fVar37;
                      fVar33 = fVar27;
                      fVar35 = in_XMM0_Dd;
                      fVar38 = _DAT_145fa2414;
                      fVar40 = in_XMM4_Da;
                    }
LAB_14183b4e7:
                    in_XMM5_Da = _DAT_145dd4194;
                    in_XMM4_Da = _DAT_145dd1948;
                    iVar20 = iStack0000000000000054;
                    if (fVar40 <= fVar41) {
                      fVar27 = 0.0;
                      in_XMM0_Dc = 0.0;
                      in_XMM0_Dd = 0.0;
                      param_4 = _DAT_145d9473c;
                      in_R10D = in_stack_00000058;
                      fVar37 = _DAT_145e72bbc;
                      param_3 = _DAT_145fb90c4;
                      in_XMM1_Qa = _DAT_145937070;
                      in_XMM1_Qb = _UNK_145937078;
                      goto LAB_14183b570;
                    }
                    cVar11 = '\x01';
                    unaff_RBP[-0x10] = (int)fVar26;
                    unaff_RBP[-0xd] = (int)fVar36;
                    param_3 = _DAT_145fb90c4;
                    fVar37 = _DAT_145e72bbc;
                    param_4 = _DAT_145d9473c;
                    in_XMM1_Qb = _UNK_145937078;
                    in_XMM1_Qa = _DAT_145937070;
                    fVar27 = 0.0;
                    in_XMM0_Dd = 0.0;
                    *(undefined1 *)(unaff_RBP + 0x48) = 1;
                    fVar41 = fVar40;
                    fVar42 = fVar26;
                    fVar43 = fVar33;
                    fVar44 = in_XMM0_Dc;
                    fVar45 = fVar35;
                    fVar46 = fVar38;
                    fVar47 = fVar39;
                    in_R10D = in_stack_00000058;
                    in_XMM0_Dc = 0.0;
                  }
                  iVar23 = iVar23 + 1;
                } while (iVar23 < 2);
                iVar25 = iVar25 + 1;
                unaff_RBP[-0xe] = (int)fVar46;
                unaff_RBP[-0xf] = (int)fVar47;
              } while (iVar25 < 2);
              iVar25 = unaff_RBP[-0xc];
              iVar22 = iVar22 + 1;
              unaff_RBP[-0xc] = iVar25 + 1;
            } while (iVar25 + 1 < 2);
            if ((cVar11 != '\0') && (_DAT_145d9e2f0 < fVar41)) {
              fVar37 = (float)unaff_RBP[0x4c];
              puVar24 = (undefined8 *)0x149289b60;
              pfVar13 = *(float **)(unaff_RBP + 0x4e);
              fVar27 = fVar37 * _DAT_145ee2d18;
              unaff_RBP[2] = 0x3f800000;
              unaff_RBP[0x48] = (uint)uStack0000000000000060;
              unaff_RBP[1] = (int)fVar27;
              uVar12 = *(undefined8 *)(unaff_RBP + 1);
              fVar27 = *pfVar13;
              fVar40 = pfVar13[2];
              unaff_RBP[-0xd] = (int)fVar41;
              iVar22 = unaff_RBP[-0x10];
              iVar25 = unaff_RBP[-0xf];
              iVar21 = unaff_RBP[-0xe];
              iVar23 = unaff_RBP[-0xd];
              fVar38 = pfVar13[1];
              unaff_RBP[-6] = (int)(((float)iStack0000000000000050 + fVar8 + fVar27) * fVar37);
              unaff_RBP[-4] = (int)(((float)iVar20 + fVar8 + fVar40) * fVar37);
              unaff_RBP[-5] = (int)(((float)in_R10D + fVar8 + fVar38) * fVar37);
              do {
                if ((uint)uStack0000000000000060 == uStack0000000000000060._4_4_) {
                  FUN_14055c1c0(&uStack0000000000000060,(uint)uStack0000000000000060 + 1);
                  iVar20 = unaff_RBP[-4];
                  *(undefined8 *)(in_stack_00000068 + (ulonglong)(uint)uStack0000000000000060 * 0xc)
                       = *(undefined8 *)(unaff_RBP + -6);
                  *(int *)(in_stack_00000068 + 8 + (ulonglong)(uint)uStack0000000000000060 * 0xc) =
                       iVar20;
                }
                else {
                  iVar20 = unaff_RBP[-4];
                  *(undefined8 *)(in_stack_00000068 + (ulonglong)(uint)uStack0000000000000060 * 0xc)
                       = *(undefined8 *)(unaff_RBP + -6);
                  *(int *)(in_stack_00000068 + 8 + (ulonglong)(uint)uStack0000000000000060 * 0xc) =
                       iVar20;
                }
                uStack0000000000000060._0_4_ = (uint)uStack0000000000000060 + 1;
                if ((uint)uStack0000000000000070 == uStack0000000000000070._4_4_) {
                  FUN_14055c1c0(&uStack0000000000000070,(uint)uStack0000000000000070 + 1);
                  *(undefined4 *)(in_stack_00000078 + (ulonglong)(uint)uStack0000000000000070 * 0xc)
                       = 0;
                  *(undefined8 *)
                   (in_stack_00000078 + 4 + (ulonglong)(uint)uStack0000000000000070 * 0xc) =
                       0x3f800000;
                }
                else {
                  *(undefined4 *)(in_stack_00000078 + (ulonglong)(uint)uStack0000000000000070 * 0xc)
                       = 0;
                  *(undefined8 *)
                   (in_stack_00000078 + 4 + (ulonglong)(uint)uStack0000000000000070 * 0xc) =
                       0x3f800000;
                }
                uStack0000000000000070._0_4_ = (uint)uStack0000000000000070 + 1;
                uVar17 = unaff_RBP[-0x20];
                if (uVar17 == unaff_RBP[-0x1f]) {
                  FUN_14133f350(unaff_RBP + -0x20,uVar17 + 1);
                  uVar17 = unaff_RBP[-0x20];
                  auVar29._4_4_ = fVar43;
                  auVar29._0_4_ = fVar42;
                  auVar29._8_4_ = fVar44;
                  auVar29._12_4_ = fVar45;
                  auVar5._4_8_ = auVar29._8_8_;
                  auVar5._0_4_ = fVar42;
                  auVar30._0_8_ = auVar5._0_8_ << 0x20;
                  auVar30._8_4_ = fVar44;
                  auVar30._12_4_ = fVar45;
                  auVar6._4_8_ = auVar30._8_8_;
                  auVar6._0_4_ = fVar42;
                  auVar31._0_8_ = auVar6._0_8_ << 0x20;
                  auVar31._8_4_ = fVar47;
                  auVar31._12_4_ = fVar45;
                  unaff_RBP[-0x20] = uVar17 + 1;
                  auVar7._4_8_ = auVar31._8_8_;
                  auVar7._0_4_ = fVar42;
                  auVar28._0_8_ = auVar7._0_8_ << 0x20;
                  auVar28._8_4_ = fVar47;
                  auVar32._0_8_ = auVar28._4_8_;
                  auVar32._8_4_ = fVar46;
                  auVar32._12_4_ = fVar41;
                  *(undefined1 (*) [16])(unaff_RBP + -0x10) = auVar32;
                  *(undefined1 (*) [16])
                   ((ulonglong)uVar17 * 0x10 + *(longlong *)(unaff_RBP + -0x1e)) = auVar32;
                }
                else {
                  piVar14 = (int *)((ulonglong)uVar17 * 0x10 + *(longlong *)(unaff_RBP + -0x1e));
                  unaff_RBP[-0x20] = uVar17 + 1;
                  *piVar14 = iVar22;
                  piVar14[1] = iVar25;
                  piVar14[2] = iVar21;
                  piVar14[3] = iVar23;
                }
                uVar17 = unaff_RBP[-0x1c];
                uVar34 = *puVar24;
                if (uVar17 == unaff_RBP[-0x1b]) {
                  FUN_14027e2f0(unaff_RBP + -0x1c,uVar17 + 1);
                  uVar17 = unaff_RBP[-0x1c];
                  unaff_RBP[-0x1c] = uVar17 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -0x1a) + (ulonglong)uVar17 * 8) = uVar34
                  ;
                }
                else {
                  unaff_RBP[-0x1c] = uVar17 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -0x1a) + (ulonglong)uVar17 * 8) = uVar34
                  ;
                }
                uVar17 = unaff_RBP[-0x18];
                if (uVar17 == unaff_RBP[-0x17]) {
                  FUN_14027e2f0(unaff_RBP + -0x18,uVar17 + 1);
                  uVar17 = unaff_RBP[-0x18];
                  unaff_RBP[-0x18] = uVar17 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -0x16) + (ulonglong)uVar17 * 8) = uVar12
                  ;
                }
                else {
                  unaff_RBP[-0x18] = uVar17 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -0x16) + (ulonglong)uVar17 * 8) = uVar12
                  ;
                }
                puVar24 = puVar24 + 1;
              } while ((longlong)puVar24 < 0x149289b80);
              uVar17 = unaff_RBP[-0x14];
              uVar19 = unaff_RBP[-0x13];
              iVar22 = unaff_RBP[0x48];
              if (uVar17 == uVar19) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar17 + 1);
                uVar17 = unaff_RBP[-0x14];
                uVar19 = unaff_RBP[-0x13];
              }
              lVar15 = *(longlong *)(unaff_RBP + -0x12);
              uVar16 = uVar17 + 1;
              unaff_RBP[-0x14] = uVar16;
              *(int *)(lVar15 + (ulonglong)uVar17 * 4) = iVar22;
              if (uVar16 == uVar19) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar17 + 2);
                uVar16 = unaff_RBP[-0x14];
                lVar15 = *(longlong *)(unaff_RBP + -0x12);
                uVar19 = unaff_RBP[-0x13];
                uVar17 = uVar16 + 1;
              }
              else {
                uVar17 = uVar17 + 2;
              }
              *(int *)(lVar15 + (ulonglong)uVar16 * 4) = iVar22 + 2;
              unaff_RBP[-0x14] = uVar17;
              if (uVar17 == uVar19) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar17 + 1);
                uVar17 = unaff_RBP[-0x14];
                lVar15 = *(longlong *)(unaff_RBP + -0x12);
                uVar19 = unaff_RBP[-0x13];
              }
              uVar16 = uVar17 + 1;
              *(int *)(lVar15 + (ulonglong)uVar17 * 4) = iVar22 + 1;
              unaff_RBP[-0x14] = uVar16;
              if (uVar16 == uVar19) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar17 + 2);
                uVar16 = unaff_RBP[-0x14];
                lVar15 = *(longlong *)(unaff_RBP + -0x12);
                uVar19 = unaff_RBP[-0x13];
                uVar17 = uVar16 + 1;
              }
              else {
                uVar17 = uVar17 + 2;
              }
              *(int *)(lVar15 + (ulonglong)uVar16 * 4) = iVar22;
              unaff_RBP[-0x14] = uVar17;
              if (uVar17 == uVar19) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar17 + 1);
                uVar17 = unaff_RBP[-0x14];
                lVar15 = *(longlong *)(unaff_RBP + -0x12);
                uVar19 = unaff_RBP[-0x13];
              }
              uVar16 = uVar17 + 1;
              unaff_RSI = *(longlong *)(unaff_RBP + 0x44);
              *(int *)(lVar15 + (ulonglong)uVar17 * 4) = iVar22 + 3;
              unaff_RBP[-0x14] = uVar16;
              if (uVar16 == uVar19) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar17 + 2);
                uVar17 = unaff_RBP[-0x14];
                unaff_RBP[-0x14] = uVar17 + 1;
                *(int *)(*(longlong *)(unaff_RBP + -0x12) + (ulonglong)uVar17 * 4) = iVar22 + 2;
              }
              else {
                unaff_RBP[-0x14] = uVar17 + 2;
                *(int *)(lVar15 + (ulonglong)uVar16 * 4) = iVar22 + 2;
              }
            }
            param_2 = unaff_RBP[-3];
            fVar27 = 0.0;
            in_XMM0_Dc = 0.0;
            in_XMM0_Dd = 0.0;
            iStack0000000000000050 = iStack0000000000000050 + 2;
            param_4 = _DAT_145d9473c;
            in_XMM4_Da = _DAT_145dd1948;
            in_XMM5_Da = _DAT_145dd4194;
            in_R10D = in_stack_00000058;
            fVar37 = _DAT_145e72bbc;
            param_3 = _DAT_145fb90c4;
            in_XMM1_Qa = _DAT_145937070;
            in_XMM1_Qb = _UNK_145937078;
          } while (iStack0000000000000050 < param_2);
          in_R11D = unaff_RBP[-2];
          in_ECX = unaff_RBP[-1];
        }
        iStack0000000000000054 = iStack0000000000000054 + 2;
      } while (iStack0000000000000054 < in_ECX);
      unaff_EBX = *unaff_RBP;
    }
    in_R10D = in_R10D + 2;
    in_stack_00000058 = in_R10D;
    if (*(int *)(unaff_RSI + 0x154) <= in_R10D) {
      uVar12 = *(undefined8 *)(unaff_RBP + 0x46);
      FUN_141839a40(&uStack0000000000000060,uVar12,&UNK_14619b654);
      FUN_14182ba40(&uStack0000000000000060);
      return uVar12;
    }
  } while( true );
}


