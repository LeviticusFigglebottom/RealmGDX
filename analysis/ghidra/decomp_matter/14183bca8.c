
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_14183bca8(uint param_1,undefined8 param_2,undefined8 param_3,uint param_4)

{
  uint *puVar1;
  uint uVar2;
  float *pfVar3;
  undefined8 uVar4;
  code *pcVar5;
  undefined1 auVar6 [12];
  undefined1 auVar7 [12];
  undefined1 auVar8 [12];
  undefined8 uVar9;
  undefined8 uVar10;
  uint in_EAX;
  undefined8 uVar11;
  undefined8 *puVar12;
  uint uVar13;
  uint uVar14;
  uint uVar15;
  longlong lVar16;
  uint *unaff_RBP;
  longlong unaff_RDI;
  uint in_R10D;
  uint in_R11D;
  int iVar17;
  uint uVar18;
  ulonglong uVar19;
  undefined8 *puVar20;
  int iVar21;
  undefined1 auVar22 [12];
  undefined1 auVar23 [16];
  undefined1 auVar24 [16];
  undefined1 auVar25 [16];
  undefined1 auVar26 [16];
  undefined1 auVar27 [16];
  float fVar28;
  float fVar29;
  float fVar30;
  float fVar31;
  float fVar32;
  float fVar33;
  float fVar34;
  float fVar35;
  float fVar36;
  float fVar37;
  float fVar38;
  float fVar39;
  float fVar40;
  float fVar41;
  float fVar42;
  uint uStack0000000000000050;
  uint uStack0000000000000054;
  undefined8 uStack0000000000000060;
  longlong in_stack_00000068;
  undefined8 uStack0000000000000070;
  longlong in_stack_00000078;
  
  fVar39 = _DAT_145937014;
  do {
    uStack0000000000000050 = in_R11D;
    if ((int)in_R11D < (int)param_1) {
      do {
        unaff_RBP[0x68] = in_R10D;
        if ((int)in_R10D < (int)param_4) {
          unaff_RBP[0x13] = uStack0000000000000050 * 0x4f9ffb7;
          unaff_RBP[0x12] = in_EAX * 0x127409f;
          unaff_RBP[0x11] = (uint)((float)(int)in_EAX + fVar39);
          unaff_RBP[0x10] = (uint)((float)(int)uStack0000000000000050 + fVar39);
          do {
            fVar32 = 0.0;
            unaff_RBP[0x24] = 0;
            unaff_RBP[10] = 0;
            unaff_RBP[9] = 0;
            unaff_RBP[0xc] = 2;
            unaff_RBP[0xd] = 0;
            fVar34 = fVar32;
            fVar36 = fVar32;
            fVar33 = fVar32;
            fVar35 = fVar32;
            fVar38 = fVar32;
            fVar40 = fVar32;
            fVar42 = fVar32;
            fVar41 = fVar32;
            uStack0000000000000054 = in_EAX;
            do {
              iVar17 = 0;
              do {
                iVar21 = 0;
                do {
                  if ((((-1 < (int)(iVar21 + in_R10D)) && (-1 < (int)uStack0000000000000054)) &&
                      (-1 < (int)(iVar17 + uStack0000000000000050))) &&
                     ((((int)(iVar21 + in_R10D) < *(int *)(unaff_RDI + 0x150) &&
                       ((int)uStack0000000000000054 < *(int *)(unaff_RDI + 0x154))) &&
                      ((int)(iVar17 + uStack0000000000000050) < *(int *)(unaff_RDI + 0x158))))) {
                    uVar18 = (iVar17 + *(int *)(unaff_RDI + 0x158) * uStack0000000000000054 +
                             uStack0000000000000050) * *(int *)(unaff_RDI + 0x150) + iVar21 +
                             in_R10D;
                    uVar19 = (ulonglong)uVar18;
                    if (*(uint *)(unaff_RDI + 0xd1b8) <= uVar18) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar19,
                                    *(uint *)(unaff_RDI + 0xd1b8));
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      uVar11 = (*pcVar5)();
                      return uVar11;
                    }
                    if (*(char *)(uVar19 + *(longlong *)(unaff_RDI + 0xd1c0)) != '\0') {
                      if (*(uint *)(unaff_RDI + 0xd1b8) <= uVar18) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar19,
                                      *(uint *)(unaff_RDI + 0xd1b8));
                        FUN_144d5cf00();
                        pcVar5 = (code *)swi(3);
                        uVar11 = (*pcVar5)();
                        return uVar11;
                      }
                      lVar16 = (ulonglong)*(byte *)(uVar19 + *(longlong *)(unaff_RDI + 0xd1c0)) *
                               0xd0;
                      if (*(char *)(lVar16 + 0x180 + unaff_RDI) == '\x03') {
                        if (*(float *)(lVar16 + 0x210 + unaff_RDI) <= _DAT_145faaa40) {
                          fVar31 = fVar39;
                        }
                        else {
                          if (*(uint *)(unaff_RDI + 0xd218) <= uVar18) {
                            FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xee,uVar19,
                                          *(uint *)(unaff_RDI + 0xd218));
                            FUN_144d5cf00();
                            pcVar5 = (code *)swi(3);
                            uVar11 = (*pcVar5)();
                            return uVar11;
                          }
                          fVar28 = ((float)*(ushort *)
                                            (*(longlong *)(unaff_RDI + 0xd220) + uVar19 * 2) /
                                   (*(float *)(lVar16 + 0x210 + unaff_RDI) * _DAT_145dd42f0)) *
                                   _DAT_145ed20e0;
                          fVar31 = _DAT_14619e40c;
                          if (_DAT_14619e40c <= fVar28) {
                            fVar31 = fVar39;
                            if (fVar28 <= fVar39) {
                              fVar31 = fVar28;
                            }
                          }
                        }
                        fVar28 = *(float *)(lVar16 + 0x238 + unaff_RDI);
                        fVar30 = *(float *)(lVar16 + 0x234 + unaff_RDI);
                        fVar37 = *(float *)(lVar16 + 0x230 + unaff_RDI);
                        in_R10D = unaff_RBP[0x68];
                        fVar29 = *(float *)(lVar16 + 0x23c + unaff_RDI) * fVar31;
                        fVar31 = *(float *)(lVar16 + 0x240 + unaff_RDI) * fVar31;
                        if (*(int *)(lVar16 + 0x244 + unaff_RDI) == 1) {
                          fVar34 = fVar34 + fVar29;
                          fVar36 = fVar36 + fVar31;
                          unaff_RBP[0x24] = (uint)((float)unaff_RBP[0x24] + fVar37);
                          unaff_RBP[0x25] = unaff_RBP[0x25];
                          unaff_RBP[0x26] = unaff_RBP[0x26];
                          unaff_RBP[0x27] = unaff_RBP[0x27];
                          fVar39 = _DAT_145937014;
                          unaff_RBP[9] = (uint)((float)unaff_RBP[9] + fVar28);
                          fVar41 = fVar41 + fVar39;
                          unaff_RBP[10] = (uint)((float)unaff_RBP[10] + fVar30);
                        }
                        else {
                          fVar38 = fVar38 + fVar37;
                          fVar42 = fVar42 + fVar30;
                          fVar40 = fVar40 + fVar28;
                          fVar33 = fVar33 + fVar29;
                          fVar35 = fVar35 + fVar31;
                          fVar32 = fVar32 + fVar39;
                        }
                        goto LAB_14183c0b7;
                      }
                    }
                    in_R10D = unaff_RBP[0x68];
                  }
LAB_14183c0b7:
                  iVar21 = iVar21 + 1;
                } while (iVar21 < 2);
                iVar17 = iVar17 + 1;
                unaff_RBP[8] = (uint)fVar34;
              } while (iVar17 < 2);
              uStack0000000000000054 = uStack0000000000000054 + 1;
              puVar1 = unaff_RBP + 0xc;
              *(longlong *)puVar1 = *(longlong *)puVar1 + -1;
            } while (*(longlong *)puVar1 != 0);
            pfVar3 = *(float **)(unaff_RBP + 0x6c);
            fVar31 = (float)unaff_RBP[0x6a];
            uVar18 = in_R10D * 0x466f45d ^ unaff_RBP[0x12] ^ unaff_RBP[0x13];
            fVar28 = ((float)unaff_RBP[0x10] + pfVar3[2]) * fVar31;
            fVar30 = ((float)unaff_RBP[0x11] + pfVar3[1]) * fVar31;
            uVar18 = (uVar18 >> 0xd ^ uVar18) * 0x5bd1e995;
            fVar37 = ((float)(int)in_R10D + fVar39 + *pfVar3) * fVar31;
            uVar18 = uVar18 >> 0xf ^ uVar18;
            if (_DAT_145faaa40 < fVar32) {
              puVar20 = (undefined8 *)0x149289b60;
              uVar2 = unaff_RBP[-0x10];
              fVar29 = (fVar33 / _DAT_145dd4194) * _DAT_145ed20e0;
              fVar33 = fVar32 / _DAT_145dd4194;
              unaff_RBP[0x1c] = (uint)(fVar38 / fVar32);
              fVar34 = fVar39;
              if (fVar29 <= fVar39) {
                fVar34 = fVar29;
              }
              unaff_RBP[0x1d] = (uint)(fVar42 / fVar32);
              fVar29 = (float)(uVar18 & 0xff) / _DAT_14619e438;
              unaff_RBP[0x1e] = (uint)(fVar40 / fVar32);
              unaff_RBP[0x1f] = (uint)fVar34;
              fVar33 = (fVar33 + fVar39) * fVar31 * _DAT_145ed20e0;
              unaff_RBP[0x19] = (uint)(fVar29 + fVar35 / fVar32);
              unaff_RBP[0x18] = (uint)fVar33;
              uVar11 = *(undefined8 *)(unaff_RBP + 0x18);
              uVar9 = *(undefined8 *)(unaff_RBP + 0x1c);
              uVar10 = *(undefined8 *)(unaff_RBP + 0x1e);
              uVar14 = uVar2;
              while( true ) {
                if (uVar14 == unaff_RBP[-0xf]) {
                  FUN_14055c1c0(unaff_RBP + -0x10,uVar14 + 1);
                  uVar14 = unaff_RBP[-0x10];
                  lVar16 = *(longlong *)(unaff_RBP + -0xe);
                  *(ulonglong *)(lVar16 + (ulonglong)uVar14 * 0xc) = CONCAT44(fVar30,fVar37);
                  unaff_RBP[-0x10] = uVar14 + 1;
                  *(float *)(lVar16 + 8 + (ulonglong)uVar14 * 0xc) = fVar28;
                }
                else {
                  unaff_RBP[-0x10] = uVar14 + 1;
                  lVar16 = *(longlong *)(unaff_RBP + -0xe);
                  *(ulonglong *)(lVar16 + (ulonglong)uVar14 * 0xc) = CONCAT44(fVar30,fVar37);
                  *(float *)(lVar16 + 8 + (ulonglong)uVar14 * 0xc) = fVar28;
                }
                uVar14 = unaff_RBP[-0xc];
                if (uVar14 == unaff_RBP[-0xb]) {
                  FUN_14055c1c0(unaff_RBP + -0xc,uVar14 + 1);
                  uVar14 = unaff_RBP[-0xc];
                  lVar16 = *(longlong *)(unaff_RBP + -10);
                  unaff_RBP[-0xc] = uVar14 + 1;
                  *(undefined4 *)(lVar16 + (ulonglong)uVar14 * 0xc) = 0;
                  *(undefined8 *)(lVar16 + 4 + (ulonglong)uVar14 * 0xc) = 0x3f800000;
                }
                else {
                  lVar16 = *(longlong *)(unaff_RBP + -10);
                  unaff_RBP[-0xc] = uVar14 + 1;
                  *(undefined4 *)(lVar16 + (ulonglong)uVar14 * 0xc) = 0;
                  *(undefined8 *)(lVar16 + 4 + (ulonglong)uVar14 * 0xc) = 0x3f800000;
                }
                uVar14 = unaff_RBP[-8];
                if (uVar14 == unaff_RBP[-7]) {
                  FUN_14133f350(unaff_RBP + -8,uVar14 + 1);
                  uVar14 = unaff_RBP[-8];
                  unaff_RBP[-8] = uVar14 + 1;
                  auVar23._4_4_ = fVar42 / fVar32;
                  auVar23._0_4_ = fVar38 / fVar32;
                  auVar23._8_4_ = fVar40 / fVar32;
                  auVar23._12_4_ = fVar34;
                  *(undefined1 (*) [16])(unaff_RBP + 0xc) = auVar23;
                  *(undefined1 (*) [16])((ulonglong)uVar14 * 0x10 + *(longlong *)(unaff_RBP + -6)) =
                       auVar23;
                }
                else {
                  puVar12 = (undefined8 *)((ulonglong)uVar14 * 0x10 + *(longlong *)(unaff_RBP + -6))
                  ;
                  unaff_RBP[-8] = uVar14 + 1;
                  *puVar12 = uVar9;
                  puVar12[1] = uVar10;
                }
                uVar14 = unaff_RBP[-4];
                uVar4 = *puVar20;
                if (uVar14 == unaff_RBP[-3]) {
                  FUN_14027e2f0(unaff_RBP + -4,uVar14 + 1);
                  uVar14 = unaff_RBP[-4];
                  unaff_RBP[-4] = uVar14 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -2) + (ulonglong)uVar14 * 8) = uVar4;
                }
                else {
                  unaff_RBP[-4] = uVar14 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -2) + (ulonglong)uVar14 * 8) = uVar4;
                }
                uVar14 = *unaff_RBP;
                if (uVar14 == unaff_RBP[1]) {
                  FUN_14027e2f0();
                  uVar14 = *unaff_RBP;
                  *unaff_RBP = uVar14 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + 2) + (ulonglong)uVar14 * 8) = uVar11;
                }
                else {
                  *unaff_RBP = uVar14 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + 2) + (ulonglong)uVar14 * 8) = uVar11;
                }
                puVar20 = puVar20 + 1;
                if (0x149289b7f < (longlong)puVar20) break;
                uVar14 = unaff_RBP[-0x10];
              }
              uVar14 = unaff_RBP[4];
              uVar15 = unaff_RBP[5];
              if (uVar14 == uVar15) {
                FUN_1401b2620(unaff_RBP + 4,uVar14 + 1);
                uVar14 = unaff_RBP[4];
                uVar15 = unaff_RBP[5];
              }
              lVar16 = *(longlong *)(unaff_RBP + 6);
              iVar17 = uVar2 + 2;
              uVar13 = uVar14 + 1;
              unaff_RBP[4] = uVar13;
              *(uint *)(lVar16 + (ulonglong)uVar14 * 4) = uVar2;
              if (uVar13 == uVar15) {
                FUN_1401b2620(unaff_RBP + 4,uVar14 + 2);
                uVar13 = unaff_RBP[4];
                lVar16 = *(longlong *)(unaff_RBP + 6);
                uVar15 = unaff_RBP[5];
                uVar14 = uVar13 + 1;
              }
              else {
                uVar14 = uVar14 + 2;
              }
              *(int *)(lVar16 + (ulonglong)uVar13 * 4) = iVar17;
              unaff_RBP[4] = uVar14;
              if (uVar14 == uVar15) {
                FUN_1401b2620(unaff_RBP + 4,uVar14 + 1);
                uVar14 = unaff_RBP[4];
                lVar16 = *(longlong *)(unaff_RBP + 6);
                uVar15 = unaff_RBP[5];
              }
              uVar13 = uVar14 + 1;
              *(uint *)(lVar16 + (ulonglong)uVar14 * 4) = uVar2 + 1;
              unaff_RBP[4] = uVar13;
              if (uVar13 == uVar15) {
                FUN_1401b2620(unaff_RBP + 4,uVar14 + 2);
                uVar13 = unaff_RBP[4];
                lVar16 = *(longlong *)(unaff_RBP + 6);
                uVar15 = unaff_RBP[5];
                uVar14 = uVar13 + 1;
              }
              else {
                uVar14 = uVar14 + 2;
              }
              *(uint *)(lVar16 + (ulonglong)uVar13 * 4) = uVar2;
              unaff_RBP[4] = uVar14;
              if (uVar14 == uVar15) {
                FUN_1401b2620(unaff_RBP + 4,uVar14 + 1);
                uVar14 = unaff_RBP[4];
                lVar16 = *(longlong *)(unaff_RBP + 6);
                uVar15 = unaff_RBP[5];
              }
              uVar13 = uVar14 + 1;
              unaff_RDI = *(longlong *)(unaff_RBP + 100);
              *(uint *)(lVar16 + (ulonglong)uVar14 * 4) = uVar2 + 3;
              unaff_RBP[4] = uVar13;
              if (uVar13 == uVar15) {
                FUN_1401b2620(unaff_RBP + 4,uVar14 + 2);
                uVar2 = unaff_RBP[4];
                unaff_RBP[4] = uVar2 + 1;
                *(int *)(*(longlong *)(unaff_RBP + 6) + (ulonglong)uVar2 * 4) = iVar17;
              }
              else {
                unaff_RBP[4] = uVar14 + 2;
                *(int *)(lVar16 + (ulonglong)uVar13 * 4) = iVar17;
              }
              in_R10D = unaff_RBP[0x68];
              fVar31 = (float)unaff_RBP[0x6a];
              fVar34 = (float)unaff_RBP[8];
            }
            uVar2 = (uint)uStack0000000000000060;
            if (_DAT_145faaa40 < fVar41) {
              puVar20 = (undefined8 *)0x149289b60;
              fVar33 = (float)unaff_RBP[9];
              uVar14 = unaff_RBP[0x25];
              uVar15 = unaff_RBP[0x26];
              uVar13 = unaff_RBP[0x27];
              fVar35 = (fVar34 / _DAT_145dd4194) * _DAT_14593ca6c;
              fVar40 = (float)unaff_RBP[10] / fVar41;
              fVar38 = (float)unaff_RBP[0x24] / fVar41;
              fVar42 = fVar41 / _DAT_145dd4194 + _DAT_145e72bc4;
              fVar34 = fVar39;
              if (fVar35 <= fVar39) {
                fVar34 = fVar35;
              }
              unaff_RBP[0x20] = (uint)fVar38;
              fVar35 = (float)(uVar18 & 0xff) / _DAT_14619e438;
              unaff_RBP[0x21] = (uint)fVar40;
              unaff_RBP[0x22] = (uint)(fVar33 / fVar41);
              fVar42 = fVar42 * fVar31 * _DAT_1459560e8;
              unaff_RBP[0x23] = (uint)fVar34;
              uVar9 = *(undefined8 *)(unaff_RBP + 0x20);
              uVar10 = *(undefined8 *)(unaff_RBP + 0x22);
              unaff_RBP[0x1a] = (uint)fVar42;
              unaff_RBP[0x1b] = (uint)(fVar35 + fVar36 / fVar41);
              uVar11 = *(undefined8 *)(unaff_RBP + 0x1a);
              do {
                if ((uint)uStack0000000000000060 == uStack0000000000000060._4_4_) {
                  FUN_14055c1c0(&uStack0000000000000060,(uint)uStack0000000000000060 + 1);
                  *(ulonglong *)(in_stack_00000068 + (ulonglong)(uint)uStack0000000000000060 * 0xc)
                       = CONCAT44(fVar30,fVar37);
                  *(float *)(in_stack_00000068 + 8 + (ulonglong)(uint)uStack0000000000000060 * 0xc)
                       = fVar28;
                }
                else {
                  *(ulonglong *)(in_stack_00000068 + (ulonglong)(uint)uStack0000000000000060 * 0xc)
                       = CONCAT44(fVar30,fVar37);
                  *(float *)(in_stack_00000068 + 8 + (ulonglong)(uint)uStack0000000000000060 * 0xc)
                       = fVar28;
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
                uVar18 = unaff_RBP[-0x20];
                if (uVar18 == unaff_RBP[-0x1f]) {
                  FUN_14133f350(unaff_RBP + -0x20,uVar18 + 1);
                  uVar18 = unaff_RBP[-0x20];
                  auVar24._4_4_ = uVar14;
                  auVar24._0_4_ = fVar38;
                  auVar24._8_4_ = uVar15;
                  auVar24._12_4_ = uVar13;
                  auVar6._4_8_ = auVar24._8_8_;
                  auVar6._0_4_ = fVar38;
                  auVar25._0_8_ = auVar6._0_8_ << 0x20;
                  auVar25._8_4_ = uVar15;
                  auVar25._12_4_ = uVar13;
                  auVar7._4_8_ = auVar25._8_8_;
                  auVar7._0_4_ = fVar38;
                  auVar26._0_8_ = auVar7._0_8_ << 0x20;
                  auVar26._8_4_ = fVar40;
                  auVar26._12_4_ = uVar13;
                  unaff_RBP[-0x20] = uVar18 + 1;
                  auVar8._4_8_ = auVar26._8_8_;
                  auVar8._0_4_ = fVar38;
                  auVar22._0_8_ = auVar8._0_8_ << 0x20;
                  auVar22._8_4_ = fVar40;
                  auVar27._0_8_ = auVar22._4_8_;
                  auVar27._8_4_ = fVar33 / fVar41;
                  auVar27._12_4_ = fVar34;
                  *(undefined1 (*) [16])(unaff_RBP + 0xc) = auVar27;
                  *(undefined1 (*) [16])
                   ((ulonglong)uVar18 * 0x10 + *(longlong *)(unaff_RBP + -0x1e)) = auVar27;
                }
                else {
                  puVar12 = (undefined8 *)
                            ((ulonglong)uVar18 * 0x10 + *(longlong *)(unaff_RBP + -0x1e));
                  unaff_RBP[-0x20] = uVar18 + 1;
                  *puVar12 = uVar9;
                  puVar12[1] = uVar10;
                }
                uVar18 = unaff_RBP[-0x1c];
                uVar4 = *puVar20;
                if (uVar18 == unaff_RBP[-0x1b]) {
                  FUN_14027e2f0(unaff_RBP + -0x1c,uVar18 + 1);
                  uVar18 = unaff_RBP[-0x1c];
                  unaff_RBP[-0x1c] = uVar18 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -0x1a) + (ulonglong)uVar18 * 8) = uVar4;
                }
                else {
                  unaff_RBP[-0x1c] = uVar18 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -0x1a) + (ulonglong)uVar18 * 8) = uVar4;
                }
                uVar18 = unaff_RBP[-0x18];
                if (uVar18 == unaff_RBP[-0x17]) {
                  FUN_14027e2f0(unaff_RBP + -0x18,uVar18 + 1);
                  uVar18 = unaff_RBP[-0x18];
                  unaff_RBP[-0x18] = uVar18 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -0x16) + (ulonglong)uVar18 * 8) = uVar11
                  ;
                }
                else {
                  unaff_RBP[-0x18] = uVar18 + 1;
                  *(undefined8 *)(*(longlong *)(unaff_RBP + -0x16) + (ulonglong)uVar18 * 8) = uVar11
                  ;
                }
                puVar20 = puVar20 + 1;
              } while ((longlong)puVar20 < 0x149289b80);
              uVar18 = unaff_RBP[-0x14];
              uVar14 = unaff_RBP[-0x13];
              if (uVar18 == uVar14) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar18 + 1);
                uVar18 = unaff_RBP[-0x14];
                uVar14 = unaff_RBP[-0x13];
              }
              lVar16 = *(longlong *)(unaff_RBP + -0x12);
              iVar17 = uVar2 + 2;
              uVar15 = uVar18 + 1;
              unaff_RBP[-0x14] = uVar15;
              *(uint *)(lVar16 + (ulonglong)uVar18 * 4) = uVar2;
              if (uVar15 == uVar14) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar18 + 2);
                uVar15 = unaff_RBP[-0x14];
                lVar16 = *(longlong *)(unaff_RBP + -0x12);
                uVar14 = unaff_RBP[-0x13];
                uVar18 = uVar15 + 1;
              }
              else {
                uVar18 = uVar18 + 2;
              }
              *(int *)(lVar16 + (ulonglong)uVar15 * 4) = iVar17;
              unaff_RBP[-0x14] = uVar18;
              if (uVar18 == uVar14) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar18 + 1);
                uVar18 = unaff_RBP[-0x14];
                lVar16 = *(longlong *)(unaff_RBP + -0x12);
                uVar14 = unaff_RBP[-0x13];
              }
              uVar15 = uVar18 + 1;
              *(uint *)(lVar16 + (ulonglong)uVar18 * 4) = uVar2 + 1;
              unaff_RBP[-0x14] = uVar15;
              if (uVar15 == uVar14) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar18 + 2);
                uVar15 = unaff_RBP[-0x14];
                lVar16 = *(longlong *)(unaff_RBP + -0x12);
                uVar14 = unaff_RBP[-0x13];
                uVar18 = uVar15 + 1;
              }
              else {
                uVar18 = uVar18 + 2;
              }
              *(uint *)(lVar16 + (ulonglong)uVar15 * 4) = uVar2;
              unaff_RBP[-0x14] = uVar18;
              if (uVar18 == uVar14) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar18 + 1);
                uVar18 = unaff_RBP[-0x14];
                lVar16 = *(longlong *)(unaff_RBP + -0x12);
                uVar14 = unaff_RBP[-0x13];
              }
              uVar15 = uVar18 + 1;
              unaff_RDI = *(longlong *)(unaff_RBP + 100);
              *(uint *)(lVar16 + (ulonglong)uVar18 * 4) = uVar2 + 3;
              unaff_RBP[-0x14] = uVar15;
              if (uVar15 == uVar14) {
                FUN_1401b2620(unaff_RBP + -0x14,uVar18 + 2);
                uVar18 = unaff_RBP[-0x14];
                unaff_RBP[-0x14] = uVar18 + 1;
                *(int *)(*(longlong *)(unaff_RBP + -0x12) + (ulonglong)uVar18 * 4) = iVar17;
              }
              else {
                unaff_RBP[-0x14] = uVar18 + 2;
                *(int *)(lVar16 + (ulonglong)uVar15 * 4) = iVar17;
              }
              in_R10D = unaff_RBP[0x68];
            }
            param_4 = unaff_RBP[0x14];
            in_R10D = in_R10D + 2;
            in_EAX = unaff_RBP[0xb];
            unaff_RBP[0x68] = in_R10D;
          } while ((int)in_R10D < (int)param_4);
          in_R10D = unaff_RBP[0x15];
          param_1 = unaff_RBP[0x16];
        }
        uStack0000000000000050 = uStack0000000000000050 + 2;
      } while ((int)uStack0000000000000050 < (int)param_1);
      in_R11D = unaff_RBP[0x17];
    }
    in_EAX = in_EAX + 2;
    unaff_RBP[0xb] = in_EAX;
    if (*(int *)(unaff_RDI + 0x154) <= (int)in_EAX) {
      uVar11 = *(undefined8 *)(unaff_RBP + 0x66);
      FUN_141839a40(unaff_RBP + -0x10,uVar11,&UNK_145dca784);
      FUN_141839a40(&uStack0000000000000060,uVar11,&UNK_145f437e8);
      FUN_14182ba40(&uStack0000000000000060);
      FUN_14182ba40(unaff_RBP + -0x10);
      return uVar11;
    }
  } while( true );
}


