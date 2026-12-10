
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_14183cb7d(undefined8 param_1,int param_2,int param_3,int param_4)

{
  byte bVar1;
  char cVar2;
  int iVar3;
  undefined8 uVar4;
  undefined8 uVar5;
  float *pfVar6;
  code *pcVar7;
  undefined8 uVar8;
  float fVar9;
  float fVar10;
  uint uVar11;
  undefined8 uVar12;
  ulonglong uVar13;
  int iVar14;
  undefined8 *puVar15;
  int iVar16;
  uint uVar17;
  longlong unaff_RBP;
  uint unaff_ESI;
  longlong lVar18;
  int iVar19;
  int in_R10D;
  int in_R11D;
  int *piVar20;
  longlong unaff_R13;
  int *piVar21;
  uint uVar22;
  float fVar23;
  float fVar24;
  float fVar25;
  float fVar26;
  float unaff_XMM13_Da;
  int in_stack_00000050;
  int iStack0000000000000054;
  undefined8 uStack0000000000000060;
  longlong in_stack_00000068;
  undefined8 uStack0000000000000070;
  longlong in_stack_00000078;
  
  fVar10 = _DAT_14619e420;
  fVar9 = _DAT_145937014;
  fVar23 = _DAT_14619e434;
  fVar24 = _DAT_14593704c;
  do {
    iStack0000000000000054 = in_R11D;
    if (in_R11D < in_R10D) {
      do {
        *(int *)(unaff_RBP + 0xf0) = param_4;
        iVar14 = iStack0000000000000054;
        if (param_4 < param_3) {
          do {
            uVar11 = *(uint *)(unaff_R13 + 0xd1b8);
            uVar22 = (param_2 * *(int *)(unaff_R13 + 0x158) + iVar14) * *(int *)(unaff_R13 + 0x150)
                     + param_4;
            uVar13 = (ulonglong)uVar22;
            *(ulonglong *)(unaff_RBP + -0x10) = uVar13;
            *(uint *)(unaff_RBP + -0x30) = uVar22;
            if (uVar11 <= uVar22) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar22,uVar11);
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              uVar12 = (*pcVar7)();
              return uVar12;
            }
            lVar18 = (ulonglong)*(byte *)(uVar13 + *(longlong *)(unaff_R13 + 0xd1c0)) * 0xd0;
            if (*(char *)(lVar18 + 0x180 + unaff_R13) == '\x02') {
              param_2 = param_2 + 1;
              if ((((param_4 < 0) || (param_2 < 0)) || (iVar14 < 0)) ||
                 (((*(int *)(unaff_R13 + 0x150) <= param_4 ||
                   (*(int *)(unaff_R13 + 0x154) <= param_2)) ||
                  (*(int *)(unaff_R13 + 0x158) <= iVar14)))) {
LAB_14183cdae:
                fVar26 = fVar10;
              }
              else {
                uVar11 = (param_2 * *(int *)(unaff_R13 + 0x158) + iVar14) *
                         *(int *)(unaff_R13 + 0x150) + param_4;
                if (*(uint *)(unaff_R13 + 0xd1b8) <= uVar11) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar11,
                                *(uint *)(unaff_R13 + 0xd1b8));
                  FUN_144d5cf00();
                  pcVar7 = (code *)swi(3);
                  uVar12 = (*pcVar7)();
                  return uVar12;
                }
                if (*(char *)((ulonglong)
                              *(byte *)(*(longlong *)(unaff_R13 + 0xd1c0) + (ulonglong)uVar11) *
                              0xd0 + 0x180 + unaff_R13) != '\x02') goto LAB_14183cdae;
                fVar26 = fVar9;
              }
              if (*(uint *)(unaff_R13 + 0xd1d8) <= uVar22) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uVar13,
                              *(uint *)(unaff_R13 + 0xd1d8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                uVar12 = (*pcVar7)();
                return uVar12;
              }
              fVar23 = (*(float *)(*(longlong *)(unaff_R13 + 0xd1e0) + uVar13 * 4) -
                       *(float *)(unaff_R13 + 0x16c)) / fVar23;
              if (0.0 <= fVar23) {
                fVar25 = fVar9;
                if (fVar23 <= fVar9) {
                  fVar25 = fVar23;
                }
              }
              else {
                fVar25 = 0.0;
              }
              uVar11 = *(uint *)(unaff_R13 + 0xd248);
              *(undefined4 *)(unaff_RBP + -0x20) = *(undefined4 *)(lVar18 + 0x240 + unaff_R13);
              *(float *)(unaff_RBP + -0x1c) = fVar25;
              puVar15 = (undefined8 *)(lVar18 + 0x230 + unaff_R13);
              uVar12 = *puVar15;
              uVar8 = puVar15[1];
              if (uVar11 <= uVar22) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar13,uVar11);
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                uVar12 = (*pcVar7)();
                return uVar12;
              }
              piVar20 = (int *)&UNK_14619ac74;
              iVar14 = *(int *)(lVar18 + 0x244 + unaff_R13);
              lVar18 = 0;
              uVar4 = *(undefined8 *)(unaff_RBP + -0x20);
              bVar1 = *(byte *)(*(longlong *)(unaff_R13 + 0xd250) + uVar13);
              *(undefined8 *)(unaff_RBP + -0x40) = 0;
              *(float *)(unaff_RBP + -0x18) = (float)iVar14;
              *(float *)(unaff_RBP + -0x14) = (float)bVar1 / fVar24;
              uVar5 = *(undefined8 *)(unaff_RBP + -0x18);
              do {
                iVar14 = in_stack_00000050 + *piVar20;
                iVar16 = iStack0000000000000054 + piVar20[1];
                iVar19 = piVar20[-1] + param_4;
                if (((-1 < iVar19) && (-1 < iVar14)) &&
                   ((-1 < iVar16 &&
                    (((iVar19 < *(int *)(unaff_R13 + 0x150) &&
                      (iVar14 < *(int *)(unaff_R13 + 0x154))) &&
                     (iVar16 < *(int *)(unaff_R13 + 0x158))))))) {
                  uVar11 = (iVar16 + *(int *)(unaff_R13 + 0x158) * iVar14) *
                           *(int *)(unaff_R13 + 0x150) + iVar19;
                  uVar13 = (ulonglong)uVar11;
                  if (*(uint *)(unaff_R13 + 0xd1b8) <= uVar11) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar11,
                                  *(uint *)(unaff_R13 + 0xd1b8));
                    FUN_144d5cf00();
                    pcVar7 = (code *)swi(3);
                    uVar12 = (*pcVar7)();
                    return uVar12;
                  }
                  cVar2 = *(char *)((ulonglong)*(byte *)(*(longlong *)(unaff_R13 + 0xd1c0) + uVar13)
                                    * 0xd0 + 0x180 + unaff_R13);
                  if (cVar2 == '\x03') {
LAB_14183d0f0:
                    piVar21 = piVar20 + 4;
                    iVar14 = *(int *)(unaff_RBP + 0xf0);
                    lVar18 = 4;
                    *(uint *)(unaff_RBP + -0x38) = unaff_ESI;
                    while( true ) {
                      if (piVar21[-1] == 0) {
                        fVar23 = 0.0;
                      }
                      else {
                        fVar23 = fVar26;
                      }
                      pfVar6 = *(float **)(unaff_RBP + 0x100);
                      fVar25 = ((float)(piVar21[-2] + iVar14) + *pfVar6) * unaff_XMM13_Da;
                      fVar23 = (fVar23 + (float)in_stack_00000050 + pfVar6[1]) * unaff_XMM13_Da;
                      fVar24 = ((float)(iStack0000000000000054 + *piVar21) + pfVar6[2]) *
                               unaff_XMM13_Da;
                      if (unaff_ESI == uStack0000000000000060._4_4_) {
                        FUN_14055c1c0(&uStack0000000000000060,unaff_ESI + 1);
                        uVar13 = (ulonglong)(uint)uStack0000000000000060;
                        *(float *)(in_stack_00000068 + uVar13 * 0xc) = fVar25;
                        *(float *)(in_stack_00000068 + 4 + uVar13 * 0xc) = fVar23;
                        *(float *)(in_stack_00000068 + 8 + uVar13 * 0xc) = fVar24;
                        unaff_ESI = (uint)uStack0000000000000060;
                      }
                      else {
                        uVar13 = (ulonglong)unaff_ESI;
                        *(float *)(in_stack_00000068 + uVar13 * 0xc) = fVar25;
                        *(float *)(in_stack_00000068 + 4 + uVar13 * 0xc) = fVar23;
                        *(float *)(in_stack_00000068 + 8 + uVar13 * 0xc) = fVar24;
                      }
                      uStack0000000000000060._0_4_ = unaff_ESI + 1;
                      uVar13 = (ulonglong)(uint)uStack0000000000000070;
                      iVar16 = piVar20[1];
                      iVar19 = *piVar20;
                      iVar3 = piVar20[-1];
                      if ((uint)uStack0000000000000070 == uStack0000000000000070._4_4_) {
                        FUN_14055c1c0(&uStack0000000000000070,(uint)uStack0000000000000070 + 1);
                        uVar13 = (ulonglong)(uint)uStack0000000000000070;
                        *(float *)(in_stack_00000078 + uVar13 * 0xc) = (float)iVar3;
                        *(float *)(in_stack_00000078 + 4 + uVar13 * 0xc) = (float)iVar19;
                        *(float *)(in_stack_00000078 + 8 + uVar13 * 0xc) = (float)iVar16;
                      }
                      else {
                        *(float *)(in_stack_00000078 + uVar13 * 0xc) = (float)iVar3;
                        *(float *)(in_stack_00000078 + 4 + uVar13 * 0xc) = (float)iVar19;
                        *(float *)(in_stack_00000078 + 8 + uVar13 * 0xc) = (float)iVar16;
                      }
                      uStack0000000000000070._0_4_ = (uint)uStack0000000000000070 + 1;
                      uVar11 = *(uint *)(unaff_RBP + -0x80);
                      if (uVar11 == *(uint *)(unaff_RBP + -0x7c)) {
                        FUN_14133f350(unaff_RBP + -0x80,uVar11 + 1);
                        puVar15 = (undefined8 *)
                                  ((ulonglong)*(uint *)(unaff_RBP + -0x80) * 0x10 +
                                  *(longlong *)(unaff_RBP + -0x78));
                        *(uint *)(unaff_RBP + -0x80) = *(uint *)(unaff_RBP + -0x80) + 1;
                        *puVar15 = uVar12;
                        puVar15[1] = uVar8;
                      }
                      else {
                        puVar15 = (undefined8 *)
                                  ((ulonglong)uVar11 * 0x10 + *(longlong *)(unaff_RBP + -0x78));
                        *(uint *)(unaff_RBP + -0x80) = uVar11 + 1;
                        *puVar15 = uVar12;
                        puVar15[1] = uVar8;
                      }
                      uVar11 = *(uint *)(unaff_RBP + -0x70);
                      if (uVar11 == *(uint *)(unaff_RBP + -0x6c)) {
                        FUN_14027e2f0(unaff_RBP + -0x70,uVar11 + 1);
                        uVar11 = *(uint *)(unaff_RBP + -0x70);
                        *(uint *)(unaff_RBP + -0x70) = uVar11 + 1;
                        *(undefined8 *)(*(longlong *)(unaff_RBP + -0x68) + (ulonglong)uVar11 * 8) =
                             uVar4;
                      }
                      else {
                        *(uint *)(unaff_RBP + -0x70) = uVar11 + 1;
                        *(undefined8 *)(*(longlong *)(unaff_RBP + -0x68) + (ulonglong)uVar11 * 8) =
                             uVar4;
                      }
                      uVar11 = *(uint *)(unaff_RBP + -0x60);
                      if (uVar11 == *(uint *)(unaff_RBP + -0x5c)) {
                        FUN_14027e2f0(unaff_RBP + -0x60,uVar11 + 1);
                        uVar11 = *(uint *)(unaff_RBP + -0x60);
                        *(uint *)(unaff_RBP + -0x60) = uVar11 + 1;
                        *(undefined8 *)(*(longlong *)(unaff_RBP + -0x58) + (ulonglong)uVar11 * 8) =
                             uVar5;
                      }
                      else {
                        *(uint *)(unaff_RBP + -0x60) = uVar11 + 1;
                        *(undefined8 *)(*(longlong *)(unaff_RBP + -0x58) + (ulonglong)uVar11 * 8) =
                             uVar5;
                      }
                      piVar21 = piVar21 + 3;
                      lVar18 = lVar18 + -1;
                      if (lVar18 == 0) break;
                      unaff_ESI = (uint)uStack0000000000000060;
                    }
                    uVar11 = *(uint *)(unaff_RBP + -0x50);
                    uVar22 = *(uint *)(unaff_RBP + -0x4c);
                    if (uVar11 == uVar22) {
                      FUN_1401b2620(unaff_RBP + -0x50,uVar11 + 1);
                      uVar11 = *(uint *)(unaff_RBP + -0x50);
                      uVar22 = *(uint *)(unaff_RBP + -0x4c);
                    }
                    iVar16 = *(int *)(unaff_RBP + -0x38);
                    lVar18 = *(longlong *)(unaff_RBP + -0x48);
                    uVar17 = uVar11 + 1;
                    *(uint *)(unaff_RBP + -0x50) = uVar17;
                    iVar14 = iVar16 + 2;
                    *(int *)(lVar18 + (ulonglong)uVar11 * 4) = iVar16;
                    if (uVar17 == uVar22) {
                      FUN_1401b2620(unaff_RBP + -0x50,uVar11 + 2);
                      uVar17 = *(uint *)(unaff_RBP + -0x50);
                      lVar18 = *(longlong *)(unaff_RBP + -0x48);
                      uVar22 = *(uint *)(unaff_RBP + -0x4c);
                      uVar11 = uVar17 + 1;
                    }
                    else {
                      uVar11 = uVar11 + 2;
                    }
                    *(int *)(lVar18 + (ulonglong)uVar17 * 4) = iVar14;
                    *(uint *)(unaff_RBP + -0x50) = uVar11;
                    if (uVar11 == uVar22) {
                      FUN_1401b2620(unaff_RBP + -0x50,uVar11 + 1);
                      uVar11 = *(uint *)(unaff_RBP + -0x50);
                      lVar18 = *(longlong *)(unaff_RBP + -0x48);
                      uVar22 = *(uint *)(unaff_RBP + -0x4c);
                    }
                    uVar17 = uVar11 + 1;
                    *(int *)(lVar18 + (ulonglong)uVar11 * 4) = iVar16 + 1;
                    *(uint *)(unaff_RBP + -0x50) = uVar17;
                    if (uVar17 == uVar22) {
                      FUN_1401b2620(unaff_RBP + -0x50,uVar11 + 2);
                      uVar17 = *(uint *)(unaff_RBP + -0x50);
                      lVar18 = *(longlong *)(unaff_RBP + -0x48);
                      uVar22 = *(uint *)(unaff_RBP + -0x4c);
                      uVar11 = uVar17 + 1;
                    }
                    else {
                      uVar11 = uVar11 + 2;
                    }
                    *(int *)(lVar18 + (ulonglong)uVar17 * 4) = iVar16;
                    *(uint *)(unaff_RBP + -0x50) = uVar11;
                    if (uVar11 == uVar22) {
                      FUN_1401b2620(unaff_RBP + -0x50,uVar11 + 1);
                      uVar11 = *(uint *)(unaff_RBP + -0x50);
                      lVar18 = *(longlong *)(unaff_RBP + -0x48);
                      uVar22 = *(uint *)(unaff_RBP + -0x4c);
                    }
                    uVar17 = uVar11 + 1;
                    unaff_R13 = *(longlong *)(unaff_RBP + 0xe0);
                    *(int *)(lVar18 + (ulonglong)uVar11 * 4) = iVar16 + 3;
                    *(uint *)(unaff_RBP + -0x50) = uVar17;
                    if (uVar17 == uVar22) {
                      FUN_1401b2620(unaff_RBP + -0x50,uVar11 + 2);
                      uVar11 = *(uint *)(unaff_RBP + -0x50);
                      *(uint *)(unaff_RBP + -0x50) = uVar11 + 1;
                      *(int *)(*(longlong *)(unaff_RBP + -0x48) + (ulonglong)uVar11 * 4) = iVar14;
                    }
                    else {
                      *(uint *)(unaff_RBP + -0x50) = uVar11 + 2;
                      *(int *)(lVar18 + (ulonglong)uVar17 * 4) = iVar14;
                    }
                    lVar18 = *(longlong *)(unaff_RBP + -0x40);
                    unaff_ESI = (uint)uStack0000000000000060;
                  }
                  else if (cVar2 == '\x02') {
                    if (*(uint *)(unaff_R13 + 0xd1b8) <= uVar11) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar13,
                                    *(uint *)(unaff_R13 + 0xd1b8));
                      FUN_144d5cf00();
                      pcVar7 = (code *)swi(3);
                      uVar12 = (*pcVar7)();
                      return uVar12;
                    }
                    if (*(uint *)(unaff_R13 + 0xd1b8) <= *(uint *)(unaff_RBP + -0x30)) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,
                                    *(undefined8 *)(unaff_RBP + -0x10),*(uint *)(unaff_R13 + 0xd1b8)
                                   );
                      FUN_144d5cf00();
                      pcVar7 = (code *)swi(3);
                      uVar12 = (*pcVar7)();
                      return uVar12;
                    }
                    lVar18 = *(longlong *)(unaff_RBP + -0x40);
                    if ((*(char *)(uVar13 + *(longlong *)(unaff_R13 + 0xd1c0)) !=
                         *(char *)(*(longlong *)(unaff_RBP + -0x10) +
                                  *(longlong *)(unaff_R13 + 0xd1c0))) && (lVar18 == 2))
                    goto LAB_14183d0f0;
                  }
                  param_4 = *(int *)(unaff_RBP + 0xf0);
                }
                lVar18 = lVar18 + 1;
                piVar20 = piVar20 + 0xf;
                *(longlong *)(unaff_RBP + -0x40) = lVar18;
              } while ((longlong)piVar20 < 0x14619addc);
              param_3 = *(int *)(unaff_RBP + -0x34);
              iVar14 = iStack0000000000000054;
              fVar23 = _DAT_14619e434;
              fVar24 = _DAT_14593704c;
            }
            param_4 = param_4 + 1;
            *(int *)(unaff_RBP + 0xf0) = param_4;
            param_2 = in_stack_00000050;
          } while (param_4 < param_3);
          param_4 = *(int *)(unaff_RBP + -0x2c);
          in_R10D = *(int *)(unaff_RBP + -0x28);
        }
        iStack0000000000000054 = iVar14 + 1;
      } while (iStack0000000000000054 < in_R10D);
      in_R11D = *(int *)(unaff_RBP + -0x24);
    }
    param_2 = param_2 + 1;
    in_stack_00000050 = param_2;
    if (*(int *)(unaff_R13 + 0x154) <= param_2) {
      uVar12 = *(undefined8 *)(unaff_RBP + 0xe8);
      FUN_141839a40(&uStack0000000000000060,uVar12,&UNK_14619afcc);
      FUN_14182ba40(&uStack0000000000000060);
      return uVar12;
    }
  } while( true );
}


