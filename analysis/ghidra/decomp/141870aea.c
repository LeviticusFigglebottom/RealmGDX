
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141870aea(undefined8 param_1,longlong param_2,float *param_3,undefined8 param_4)

{
  longlong lVar1;
  code *pcVar2;
  undefined1 auVar3 [16];
  float fVar4;
  float fVar5;
  int iVar6;
  int iVar7;
  undefined8 uVar8;
  uint uVar9;
  int iVar10;
  uint uVar11;
  longlong lVar12;
  int iVar13;
  undefined8 unaff_RBX;
  ulonglong uVar14;
  int iVar15;
  int iVar16;
  longlong in_R11;
  longlong unaff_R13;
  ulonglong uVar17;
  longlong unaff_R15;
  float fVar18;
  undefined1 auVar19 [16];
  undefined1 auVar20 [16];
  undefined1 in_XMM1 [16];
  undefined1 auVar21 [16];
  float fVar22;
  undefined4 uVar24;
  undefined4 in_XMM3_Dc;
  undefined4 in_XMM3_Dd;
  undefined1 auVar23 [16];
  float in_XMM4_Da;
  undefined4 in_XMM4_Db;
  undefined4 in_XMM4_Dc;
  undefined4 in_XMM4_Dd;
  float in_XMM5_Da;
  undefined4 unaff_XMM6_Da;
  float fVar25;
  undefined4 unaff_XMM6_Db;
  undefined4 unaff_XMM6_Dc;
  undefined4 unaff_XMM6_Dd;
  float fVar26;
  float fVar27;
  undefined4 unaff_XMM14_Da;
  undefined4 unaff_XMM14_Db;
  undefined4 unaff_XMM14_Dc;
  undefined4 unaff_XMM14_Dd;
  int iStack0000000000000050;
  float fStack0000000000000054;
  int iStack0000000000000058;
  int iStack000000000000005c;
  int iStack0000000000000060;
  int iStack0000000000000064;
  float *in_stack_00000158;
  float in_stack_00000160;
  float in_stack_00000168;
  float in_stack_00000170;
  int iStack0000000000000178;
  float in_stack_00000180;
  char in_stack_00000190;
  
  uVar24 = (undefined4)((ulonglong)param_4 >> 0x20);
  *(undefined8 *)(in_R11 + 8) = unaff_RBX;
  *(undefined4 *)(in_R11 + -0x48) = unaff_XMM6_Da;
  *(undefined4 *)(in_R11 + -0x44) = unaff_XMM6_Db;
  *(undefined4 *)(in_R11 + -0x40) = unaff_XMM6_Dc;
  *(undefined4 *)(in_R11 + -0x3c) = unaff_XMM6_Dd;
  auVar21._4_4_ = in_XMM4_Db;
  auVar21._0_4_ = in_XMM4_Da;
  auVar21._8_4_ = in_XMM4_Dc;
  auVar21._12_4_ = in_XMM4_Dd;
  auVar19._4_12_ = auVar21._4_12_;
  auVar19._0_4_ = in_XMM4_Da + *(float *)(param_2 + 4);
  *(undefined4 *)(in_R11 + -200) = unaff_XMM14_Da;
  *(undefined4 *)(in_R11 + -0xc4) = unaff_XMM14_Db;
  *(undefined4 *)(in_R11 + -0xc0) = unaff_XMM14_Dc;
  *(undefined4 *)(in_R11 + -0xbc) = unaff_XMM14_Dd;
  fVar5 = _DAT_145d9473c;
  fVar4 = _DAT_145937014;
  fVar22 = (float)param_4;
  if ((float)param_4 <= in_stack_00000170) {
    fVar22 = in_stack_00000170;
  }
  auVar23 = roundss(ZEXT816(0),*(undefined4 *)(param_2 + 4),1);
  auVar21 = roundss(in_XMM1,auVar19,2);
  fVar22 = fVar22 + _DAT_145937014;
  iStack0000000000000178 = (int)auVar23._0_4_;
  iVar16 = (int)auVar21._0_4_;
  if (*(int *)(unaff_R13 + 0x154) + -1 < (int)auVar21._0_4_ + -1) {
    iVar16 = *(int *)(unaff_R13 + 0x154);
  }
  auVar21 = roundss(ZEXT816(0),ZEXT416((uint)(*param_3 - fVar22)),1);
  iVar16 = iVar16 + -1;
  auVar23._4_4_ = uVar24;
  auVar23._0_4_ = fVar22;
  auVar23._8_4_ = in_XMM3_Dc;
  auVar23._12_4_ = in_XMM3_Dd;
  auVar20._4_12_ = auVar23._4_12_;
  auVar20._0_4_ = fVar22 + *param_3;
  iVar10 = (int)auVar21._0_4_;
  auVar21 = roundss(ZEXT816(0),auVar20,2);
  if (iVar10 < 0) {
    iVar10 = 0;
  }
  iVar6 = *(int *)(unaff_R13 + 0x150) + -1;
  iStack0000000000000050 = (int)auVar21._0_4_;
  if (iVar6 < (int)auVar21._0_4_) {
    iStack0000000000000050 = iVar6;
  }
  auVar21 = roundss(ZEXT816(0),ZEXT416((uint)(param_3[2] - fVar22)),1);
  iVar6 = (int)auVar21._0_4_;
  auVar3._4_4_ = uVar24;
  auVar3._0_4_ = fVar22 + param_3[2];
  auVar3._8_4_ = in_XMM3_Dc;
  auVar3._12_4_ = in_XMM3_Dd;
  auVar21 = roundss(ZEXT816(0),auVar3,2);
  if (iVar6 < 0) {
    iVar6 = 0;
  }
  iVar7 = *(int *)(unaff_R13 + 0x158) + -1;
  iVar15 = (int)auVar21._0_4_;
  if (iVar7 < (int)auVar21._0_4_) {
    iVar15 = iVar7;
  }
  if (iStack0000000000000178 < 0) {
    iStack0000000000000178 = 0;
  }
  if (iStack0000000000000178 <= iVar16) {
    in_stack_00000170 = in_stack_00000170 - in_XMM5_Da;
    iStack0000000000000058 = iVar10;
    iStack000000000000005c = iVar15;
    iStack0000000000000060 = iVar6;
    iStack0000000000000064 = iVar16;
    iVar7 = iStack0000000000000050;
    do {
      fVar27 = (((float)iStack0000000000000178 + fVar5) - param_3[1]) / in_XMM4_Da;
      fVar22 = in_stack_00000170 * fVar27 + in_XMM5_Da;
      iVar13 = iStack0000000000000178;
      if (iVar6 <= iVar15) {
        fVar18 = (float)iStack0000000000000178;
        fStack0000000000000054 = fVar18;
        do {
          if (iVar10 <= iVar7) {
            fVar18 = fVar18 * _DAT_145e72bb8;
            do {
              fVar25 = ((float)iVar6 + fVar5) - param_3[2];
              fVar26 = ((float)iVar10 + fVar5) - *param_3;
              fVar25 = (float)FUN_1458b9110(fVar25 * fVar25 + fVar26 * fVar26);
              fVar26 = (float)func_0x0001458bbb30();
              fVar26 = (float)FUN_141877340((float)((double)fVar26 + _DAT_145937018) *
                                            _DAT_145ee6880 + fVar18);
              if (fVar25 <= (fVar4 - fVar26 * in_stack_00000180) * fVar22) {
                fVar26 = fVar22;
                if (fVar22 <= fVar4) {
                  fVar26 = fVar4;
                }
                uVar11 = iVar10 * 0x165667b1 + iVar13 * 0x27d4eb2f + iVar6 * 0x7fffffff;
                uVar9 = (uVar11 >> 0xd ^ uVar11) * 0x4bf19f61;
                uVar11 = (iVar13 * *(int *)(unaff_R13 + 0x158) + iVar6) *
                         *(int *)(unaff_R13 + 0x150) + iVar10;
                uVar17 = (ulonglong)uVar11;
                if (*(uint *)(unaff_R13 + 0x160) <= uVar11) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar17,
                                *(uint *)(unaff_R13 + 0x160));
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                if ((in_stack_00000190 == '\0') ||
                   (*(char *)(uVar17 + *(longlong *)(unaff_R13 + 0x168)) == '\0')) {
                  lVar1 = *(longlong *)(unaff_R15 + 8);
                  iVar16 = 0;
                  if (lVar1 != 0) {
                    iVar16 = (int)*(undefined8 *)(lVar1 + -8);
                  }
                  uVar11 = (uint)((float)iVar16 *
                                 ((fVar25 / fVar26) * _DAT_145fa2414 + _DAT_14593ca68 +
                                  fVar27 * _DAT_145dd1948 +
                                 (float)((double)(uVar9 >> 0x10 ^ uVar9) / _DAT_1461a1a00) *
                                 _DAT_145dd1948));
                  if ((int)uVar11 < 0) {
                    uVar11 = 0;
                  }
                  else {
                    if ((int)(iVar16 - 1U) < (int)uVar11) {
                      uVar11 = iVar16 - 1U;
                    }
                    if ((int)uVar11 < 0) {
                      uVar14 = (ulonglong)(int)uVar11;
                      goto LAB_141870eed;
                    }
                  }
                  lVar12 = 0;
                  if (lVar1 != 0) {
                    lVar12 = *(longlong *)(lVar1 + -8);
                  }
                  uVar14 = (ulonglong)uVar11;
                  if (lVar12 <= (longlong)uVar14) {
LAB_141870eed:
                    uVar8 = 0;
                    if (lVar1 != 0) {
                      uVar8 = *(undefined8 *)(lVar1 + -8);
                    }
                    FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar14,uVar8);
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  iVar16 = *(int *)(*(longlong *)(unaff_R15 + 8) + uVar14 * 4);
                  if (iVar16 < 0) {
                    iVar16 = 0;
                  }
                  else if (0xff < iVar16) {
                    iVar16 = 0xff;
                  }
                  *(char *)(uVar17 + *(longlong *)(unaff_R13 + 0x168)) = (char)iVar16;
                  iVar13 = iStack0000000000000178;
                }
              }
              iVar10 = iVar10 + 1;
              param_3 = in_stack_00000158;
            } while (iVar10 <= iStack0000000000000050);
            iVar10 = iStack0000000000000058;
            iVar15 = iStack000000000000005c;
            fVar18 = fStack0000000000000054;
            iVar7 = iStack0000000000000050;
          }
          iVar6 = iVar6 + 1;
        } while (iVar6 <= iVar15);
        in_XMM4_Da = in_stack_00000160;
        in_XMM5_Da = in_stack_00000168;
        iVar16 = iStack0000000000000064;
        iVar6 = iStack0000000000000060;
      }
      iStack0000000000000178 = iVar13 + 1;
    } while (iStack0000000000000178 <= iVar16);
  }
  return;
}


