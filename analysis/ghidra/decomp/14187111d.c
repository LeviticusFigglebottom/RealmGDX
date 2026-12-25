
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14187111d(void)

{
  longlong lVar1;
  code *pcVar2;
  float fVar3;
  double dVar4;
  uint uVar5;
  int *piVar6;
  undefined8 uVar7;
  uint uVar8;
  int iVar9;
  uint uVar10;
  longlong lVar11;
  float *unaff_RBX;
  ulonglong uVar12;
  int iVar13;
  undefined8 unaff_RBP;
  float *unaff_RSI;
  int iVar14;
  int iVar15;
  undefined8 unaff_RDI;
  longlong in_R11;
  int iVar16;
  int iVar17;
  undefined8 unaff_R12;
  longlong unaff_R13;
  undefined8 unaff_R14;
  ulonglong uVar18;
  longlong unaff_R15;
  float fVar19;
  undefined1 in_XMM0 [16];
  float fVar20;
  undefined1 in_XMM1 [16];
  undefined1 auVar21 [16];
  float fVar22;
  undefined1 in_XMM2 [16];
  undefined1 auVar23 [16];
  float in_XMM3_Da;
  float fVar24;
  float fVar25;
  undefined1 auVar26 [16];
  float in_XMM4_Da;
  float fVar27;
  undefined4 in_XMM4_Db;
  undefined4 in_XMM4_Dc;
  undefined4 in_XMM4_Dd;
  undefined4 unaff_XMM6_Da;
  undefined4 unaff_XMM6_Db;
  undefined4 unaff_XMM6_Dc;
  undefined4 unaff_XMM6_Dd;
  undefined4 unaff_XMM10_Da;
  float fVar28;
  undefined4 unaff_XMM10_Db;
  undefined4 unaff_XMM10_Dc;
  undefined4 unaff_XMM10_Dd;
  undefined4 unaff_XMM11_Da;
  float fVar29;
  undefined4 unaff_XMM11_Db;
  undefined4 unaff_XMM11_Dc;
  undefined4 unaff_XMM11_Dd;
  undefined4 unaff_XMM12_Da;
  float fVar30;
  undefined4 unaff_XMM12_Db;
  undefined4 unaff_XMM12_Dc;
  undefined4 unaff_XMM12_Dd;
  undefined4 unaff_XMM13_Da;
  float fVar31;
  undefined4 unaff_XMM13_Db;
  undefined4 unaff_XMM13_Dc;
  undefined4 unaff_XMM13_Dd;
  int iStack0000000000000054;
  float fStack000000000000005c;
  int iStack0000000000000064;
  undefined4 uStack000000000000006c;
  undefined4 uStack0000000000000070;
  undefined4 uStack0000000000000074;
  undefined4 uStack0000000000000078;
  undefined4 uStack000000000000007c;
  undefined4 in_stack_00000080;
  undefined1 uStack0000000000000090;
  undefined4 in_stack_000000a0;
  undefined4 in_stack_000000a8;
  undefined4 in_stack_000000b0;
  undefined4 in_stack_000000b8;
  undefined4 in_stack_00000100;
  undefined4 in_stack_00000108;
  undefined8 in_stack_00000110;
  undefined8 in_stack_00000118;
  undefined8 in_stack_00000120;
  undefined8 in_stack_00000128;
  float in_stack_00000188;
  float in_stack_00000190;
  int in_stack_00000198;
  int in_stack_000001a0;
  char in_stack_000001a8;
  
  fVar31 = in_stack_00000190;
  *(undefined8 *)(in_R11 + 8) = unaff_RBP;
  *(undefined8 *)(in_R11 + 0x10) = unaff_RDI;
  *(undefined8 *)(in_R11 + 0x18) = unaff_R12;
  *(undefined8 *)(in_R11 + -0x28) = unaff_R14;
  *(undefined4 *)(in_R11 + -0x38) = unaff_XMM6_Da;
  *(undefined4 *)(in_R11 + -0x34) = unaff_XMM6_Db;
  *(undefined4 *)(in_R11 + -0x30) = unaff_XMM6_Dc;
  *(undefined4 *)(in_R11 + -0x2c) = unaff_XMM6_Dd;
  *(undefined4 *)(in_R11 + -0x78) = unaff_XMM10_Da;
  *(undefined4 *)(in_R11 + -0x74) = unaff_XMM10_Db;
  *(undefined4 *)(in_R11 + -0x70) = unaff_XMM10_Dc;
  *(undefined4 *)(in_R11 + -0x6c) = unaff_XMM10_Dd;
  *(undefined4 *)(in_R11 + -0x88) = unaff_XMM11_Da;
  *(undefined4 *)(in_R11 + -0x84) = unaff_XMM11_Db;
  *(undefined4 *)(in_R11 + -0x80) = unaff_XMM11_Dc;
  *(undefined4 *)(in_R11 + -0x7c) = unaff_XMM11_Dd;
  *(undefined4 *)(in_R11 + -0x98) = unaff_XMM12_Da;
  *(undefined4 *)(in_R11 + -0x94) = unaff_XMM12_Db;
  *(undefined4 *)(in_R11 + -0x90) = unaff_XMM12_Dc;
  *(undefined4 *)(in_R11 + -0x8c) = unaff_XMM12_Dd;
  *(undefined4 *)(in_R11 + -0xa8) = unaff_XMM13_Da;
  *(undefined4 *)(in_R11 + -0xa4) = unaff_XMM13_Db;
  *(undefined4 *)(in_R11 + -0xa0) = unaff_XMM13_Dc;
  *(undefined4 *)(in_R11 + -0x9c) = unaff_XMM13_Dd;
  if (in_XMM3_Da <= in_stack_00000190) {
    in_XMM3_Da = in_stack_00000190;
  }
  in_XMM3_Da = in_XMM3_Da + _DAT_145937014;
  auVar21._4_12_ = in_XMM1._4_12_;
  auVar21._0_4_ = in_XMM1._0_4_ - in_XMM3_Da;
  auVar26._4_12_ = in_XMM0._4_12_;
  auVar26._0_4_ = in_XMM0._0_4_ - in_XMM3_Da;
  auVar23 = roundss(in_XMM2,auVar21,1);
  uStack0000000000000070 = auVar23._0_4_;
  auVar23._4_4_ = in_XMM4_Db;
  auVar23._0_4_ = in_XMM4_Da - in_XMM3_Da;
  auVar23._8_4_ = in_XMM4_Dc;
  auVar23._12_4_ = in_XMM4_Dd;
  auVar23 = roundss(ZEXT816(0),auVar23,1);
  auVar26 = roundss(ZEXT816(0),auVar26,1);
  uStack000000000000006c = auVar23._0_4_;
  uStack0000000000000074 = auVar26._0_4_;
  piVar6 = (int *)func_0x0001450ee7d0();
  fVar28 = unaff_RSI[1];
  if (unaff_RSI[1] <= unaff_RBX[1]) {
    fVar28 = unaff_RBX[1];
  }
  fVar29 = unaff_RSI[2];
  if (unaff_RSI[2] <= unaff_RBX[2]) {
    fVar29 = unaff_RBX[2];
  }
  fVar30 = *unaff_RSI;
  if (*unaff_RSI <= *unaff_RBX) {
    fVar30 = *unaff_RBX;
  }
  iVar15 = 0;
  if (0 < *piVar6) {
    iVar15 = *piVar6;
  }
  auVar23 = roundss(ZEXT816(0),ZEXT416((uint)(fVar28 + in_XMM3_Da)),2);
  iVar13 = 0;
  if (0 < piVar6[1]) {
    iVar13 = piVar6[1];
  }
  uStack000000000000007c = auVar23._0_4_;
  iVar16 = 0;
  if (0 < piVar6[2]) {
    iVar16 = piVar6[2];
  }
  auVar26 = roundss(ZEXT816(0),ZEXT416((uint)(fVar29 + in_XMM3_Da)),2);
  auVar23 = roundss(ZEXT816(0),ZEXT416((uint)(fVar30 + in_XMM3_Da)),2);
  uStack0000000000000078 = auVar23._0_4_;
  in_stack_00000080 = auVar26._0_4_;
  iStack0000000000000064 = iVar15;
  piVar6 = (int *)func_0x0001450ee7d0(&uStack0000000000000078,&uStack0000000000000090);
  in_stack_00000198 = *(int *)(unaff_R15 + 0x150) + -1;
  iStack0000000000000054 = *(int *)(unaff_R15 + 0x154) + -1;
  iVar14 = *(int *)(unaff_R15 + 0x158) + -1;
  if (*piVar6 < in_stack_00000198) {
    in_stack_00000198 = *piVar6;
  }
  if (piVar6[1] < iStack0000000000000054) {
    iStack0000000000000054 = piVar6[1];
  }
  fVar29 = unaff_RBX[1] - unaff_RSI[1];
  fVar30 = *unaff_RBX - *unaff_RSI;
  fVar28 = unaff_RBX[2] - unaff_RSI[2];
  if (piVar6[2] < iVar14) {
    iVar14 = piVar6[2];
  }
  fStack000000000000005c = fVar29 * fVar29 + fVar30 * fVar30 + fVar28 * fVar28;
  if (fStack000000000000005c <= _DAT_145d9e2e8) {
    fStack000000000000005c = _DAT_145d9e2e8;
  }
  fVar19 = (float)FUN_1458b9110();
  dVar4 = _DAT_1461a1a00;
  fVar3 = _DAT_145d9473c;
  do {
    if (iStack0000000000000054 < iVar13) {
      return;
    }
    if (iVar16 <= iVar14) {
      iVar17 = iVar16;
      do {
        if (iVar15 <= in_stack_00000198) {
          do {
            fVar24 = (fVar29 * (((float)iVar13 + fVar3) - unaff_RSI[1]) +
                      (((float)iVar15 + fVar3) - *unaff_RSI) * fVar30 +
                     fVar28 * (((float)iVar17 + fVar3) - unaff_RSI[2])) / fStack000000000000005c;
            if (0.0 <= fVar24) {
              fVar27 = _DAT_145937014;
              if (fVar24 <= _DAT_145937014) {
                fVar27 = fVar24;
              }
            }
            else {
              fVar27 = 0.0;
            }
            fVar20 = (fVar30 * fVar27 + *unaff_RSI) - ((float)iVar15 + fVar3);
            fVar24 = (fVar29 * fVar27 + unaff_RSI[1]) - ((float)iVar13 + fVar3);
            fVar25 = (fVar31 - in_stack_00000188) * fVar27 + in_stack_00000188;
            fVar22 = (fVar28 * fVar27 + unaff_RSI[2]) - ((float)iVar17 + fVar3);
            if (fVar20 * fVar20 + fVar24 * fVar24 + fVar22 * fVar22 <= fVar25 * fVar25) {
              uVar5 = (in_stack_000001a0 + iVar15) * 0x165667b1 +
                      (int)((fVar27 * fVar19) / _DAT_145f0f3cc) * -0x27d4eb2f + iVar17 * 0x7fffffff;
              uVar5 = (uVar5 >> 0xd ^ uVar5) * 0x4bf19f61;
              uVar10 = iVar15 * 0x165667b1 + iVar13 * 0x27d4eb2f + iVar17 * 0x7fffffff;
              uVar8 = (uVar10 >> 0xd ^ uVar10) * 0x4bf19f61;
              uVar10 = (iVar13 * *(int *)(unaff_R15 + 0x158) + iVar17) * *(int *)(unaff_R15 + 0x150)
                       + iVar15;
              uVar18 = (ulonglong)uVar10;
              if (*(uint *)(unaff_R15 + 0x160) <= uVar10) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar18,*(uint *)(unaff_R15 + 0x160)
                             );
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              if ((in_stack_000001a8 == '\0') ||
                 (*(char *)(uVar18 + *(longlong *)(unaff_R15 + 0x168)) == '\0')) {
                lVar1 = *(longlong *)(unaff_R13 + 8);
                if (lVar1 == 0) {
                  iVar9 = 0;
                }
                else {
                  iVar9 = (int)*(undefined8 *)(lVar1 + -8);
                }
                uVar5 = (uint)((float)iVar9 *
                              ((float)((double)(uVar8 >> 0x10 ^ uVar8) / dVar4) * _DAT_14619e41c +
                              (float)((double)(uVar5 ^ uVar5 >> 0x10) / dVar4) * _DAT_145ed20dc));
                if ((int)uVar5 < 0) {
                  uVar5 = 0;
                }
                else {
                  if ((int)(iVar9 - 1U) < (int)uVar5) {
                    uVar5 = iVar9 - 1U;
                  }
                  if ((int)uVar5 < 0) {
                    uVar12 = (ulonglong)(int)uVar5;
                    goto LAB_1418715e5;
                  }
                }
                if (lVar1 == 0) {
                  lVar11 = 0;
                }
                else {
                  lVar11 = *(longlong *)(lVar1 + -8);
                }
                uVar12 = (ulonglong)uVar5;
                if (lVar11 <= (longlong)uVar12) {
LAB_1418715e5:
                  if (lVar1 == 0) {
                    uVar7 = 0;
                  }
                  else {
                    uVar7 = *(undefined8 *)(lVar1 + -8);
                  }
                  FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar12,uVar7);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                iVar9 = *(int *)(*(longlong *)(unaff_R13 + 8) + uVar12 * 4);
                if (iVar9 < 0) {
                  iVar9 = 0;
                }
                else if (0xff < iVar9) {
                  iVar9 = 0xff;
                }
                *(char *)(uVar18 + *(longlong *)(unaff_R15 + 0x168)) = (char)iVar9;
              }
            }
            iVar15 = iVar15 + 1;
          } while (iVar15 <= in_stack_00000198);
          fVar31 = in_stack_00000190;
          iVar15 = iStack0000000000000064;
        }
        iVar17 = iVar17 + 1;
      } while (iVar17 <= iVar14);
    }
    iVar13 = iVar13 + 1;
  } while( true );
}


