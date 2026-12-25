
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14187014f(undefined8 param_1,undefined8 param_2,undefined4 param_3,undefined8 param_4)

{
  longlong lVar1;
  code *pcVar2;
  float fVar3;
  float fVar4;
  float fVar5;
  int *piVar6;
  undefined8 uVar7;
  uint uVar8;
  longlong lVar9;
  float *unaff_RBX;
  ulonglong uVar10;
  int iVar11;
  int iVar12;
  undefined8 unaff_RBP;
  float *unaff_RSI;
  int iVar13;
  undefined8 unaff_RDI;
  int iVar14;
  int iVar15;
  longlong in_R11;
  int iVar16;
  undefined8 unaff_R12;
  longlong unaff_R13;
  undefined8 unaff_R14;
  ulonglong uVar17;
  longlong unaff_R15;
  float fVar18;
  double dVar19;
  undefined1 in_XMM0 [16];
  undefined1 auVar20 [16];
  undefined4 in_XMM3_Dc;
  undefined4 in_XMM3_Dd;
  undefined1 in_XMM4 [16];
  undefined1 auVar21 [16];
  float fVar22;
  float fVar23;
  float fVar24;
  float fVar25;
  float fStack0000000000000054;
  int iStack000000000000005c;
  int iStack0000000000000064;
  undefined4 uStack0000000000000068;
  undefined4 uStack000000000000006c;
  undefined4 uStack0000000000000070;
  undefined1 uStack0000000000000074;
  undefined4 in_stack_00000078;
  undefined4 uStack000000000000007c;
  undefined1 uStack000000000000008c;
  undefined4 in_stack_000000a0;
  undefined4 in_stack_000000a8;
  undefined4 in_stack_000000b0;
  undefined4 in_stack_000000b8;
  undefined8 in_stack_000000c0;
  undefined8 in_stack_000000c8;
  undefined4 in_stack_000000d0;
  undefined4 in_stack_000000d8;
  undefined4 in_stack_000000e0;
  undefined4 in_stack_000000e8;
  undefined8 in_stack_000000f0;
  undefined8 in_stack_000000f8;
  undefined4 in_stack_00000100;
  undefined4 in_stack_00000108;
  undefined8 in_stack_00000110;
  undefined8 in_stack_00000118;
  undefined8 in_stack_00000120;
  undefined8 in_stack_00000128;
  undefined4 in_stack_00000130;
  undefined4 in_stack_00000138;
  float *in_stack_00000188;
  float *in_stack_00000190;
  int in_stack_00000198;
  float in_stack_000001a0;
  int in_stack_000001a8;
  char in_stack_000001b0;
  
  *(undefined8 *)(in_R11 + 8) = unaff_RBP;
  *(undefined8 *)(in_R11 + -0x28) = unaff_RDI;
  auVar21 = roundss(in_XMM4,in_XMM0,1);
  auVar20._8_4_ = in_XMM3_Dc;
  auVar20._0_8_ = param_4;
  auVar20._12_4_ = in_XMM3_Dd;
  auVar20 = roundss(ZEXT816(0),auVar20,1);
  *(undefined8 *)(in_R11 + -0x30) = unaff_R12;
  uStack0000000000000068 = auVar20._0_4_;
  uStack0000000000000070 = auVar21._0_4_;
  *(undefined8 *)(in_R11 + -0x38) = unaff_R14;
  uStack000000000000006c = param_3;
  piVar6 = (int *)func_0x0001450ee7d0(param_1,in_R11 + -0xf8);
  iVar13 = 0;
  if (0 < *piVar6) {
    iVar13 = *piVar6;
  }
  auVar20 = roundss(ZEXT816(0),ZEXT416((uint)(unaff_RBX[1] + unaff_RSI[1])),2);
  in_stack_00000078 = auVar20._0_4_;
  iVar12 = 0;
  if (0 < piVar6[1]) {
    iVar12 = piVar6[1];
  }
  auVar20 = roundss(ZEXT816(0),ZEXT416((uint)(unaff_RBX[2] + unaff_RSI[2])),2);
  iVar11 = 0;
  if (0 < piVar6[2]) {
    iVar11 = piVar6[2];
  }
  uStack000000000000007c = auVar20._0_4_;
  auVar20 = roundss(ZEXT816(0),ZEXT416((uint)(*unaff_RSI + *unaff_RBX)),2);
  _uStack0000000000000074 = auVar20._0_4_;
  iStack000000000000005c = iVar13;
  in_stack_00000198 = iVar12;
  piVar6 = (int *)func_0x0001450ee7d0(&uStack0000000000000074,&uStack000000000000008c);
  fVar5 = in_stack_000001a0;
  fVar4 = _DAT_145d9e398;
  fVar3 = _DAT_145d9473c;
  iVar15 = *(int *)(unaff_R13 + 0x154) + -1;
  iVar14 = *(int *)(unaff_R13 + 0x158) + -1;
  iVar16 = *(int *)(unaff_R13 + 0x150) + -1;
  if (*piVar6 < iVar16) {
    iVar16 = *piVar6;
  }
  if (piVar6[1] < iVar15) {
    iVar15 = piVar6[1];
  }
  if (piVar6[2] < iVar14) {
    iVar14 = piVar6[2];
  }
  iStack0000000000000064 = iVar15;
  if (iVar12 <= iVar15) {
    do {
      fVar25 = (((float)iVar12 + fVar3) - unaff_RSI[1]) / unaff_RBX[1];
      if (iVar11 <= iVar14) {
        fStack0000000000000054 = (float)iVar12;
        iVar12 = iVar11;
        fVar24 = fStack0000000000000054;
        do {
          fVar23 = (((float)iVar12 + fVar3) - unaff_RSI[2]) / unaff_RBX[2];
          if (iVar13 <= iVar16) {
            fVar24 = fVar24 / _DAT_145db6278;
            iVar15 = in_stack_000001a8;
            do {
              fVar22 = (((float)iVar13 + fVar3) - *unaff_RSI) / *unaff_RBX;
              fVar18 = (float)FUN_141877340((float)iVar13 / fVar4 + fVar24);
              if (fVar22 * fVar22 + fVar25 * fVar25 + fVar23 * fVar23 <
                  _DAT_145937014 - fVar18 * fVar5) {
                uVar8 = iVar13 * 0x165667b1 + in_stack_00000198 * 0x27d4eb2f + iVar12 * 0x7fffffff;
                uVar8 = (uVar8 >> 0xd ^ uVar8) * 0x4bf19f61;
                dVar19 = (double)(uVar8 >> 0x10 ^ uVar8) / _DAT_1461a1a00;
                fVar18 = (float)FUN_141877340((float)iVar13 / _DAT_145e620c0 +
                                              fStack0000000000000054 * _DAT_1461a19ec,
                                              (float)iVar12 / _DAT_145e620c0,iVar15 + 3);
                uVar8 = (in_stack_00000198 * *(int *)(unaff_R13 + 0x158) + iVar12) *
                        *(int *)(unaff_R13 + 0x150) + iVar13;
                uVar17 = (ulonglong)uVar8;
                if (*(uint *)(unaff_R13 + 0x160) <= uVar8) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar17,
                                *(uint *)(unaff_R13 + 0x160));
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                if ((in_stack_000001b0 == '\0') ||
                   (*(char *)(uVar17 + *(longlong *)(unaff_R13 + 0x168)) == '\0')) {
                  lVar1 = *(longlong *)(unaff_R15 + 8);
                  if (lVar1 == 0) {
                    iVar15 = 0;
                  }
                  else {
                    iVar15 = (int)*(undefined8 *)(lVar1 + -8);
                  }
                  uVar8 = (uint)((float)iVar15 *
                                (fVar18 * fVar3 + _DAT_145e776a8 + (float)dVar19 * _DAT_1461a19f4 +
                                fVar25 * _DAT_145e72bbc));
                  if ((int)uVar8 < 0) {
                    uVar8 = 0;
                  }
                  else {
                    if ((int)(iVar15 - 1U) < (int)uVar8) {
                      uVar8 = iVar15 - 1U;
                    }
                    if ((int)uVar8 < 0) {
                      uVar10 = (ulonglong)(int)uVar8;
                      goto LAB_141870566;
                    }
                  }
                  if (lVar1 == 0) {
                    lVar9 = 0;
                  }
                  else {
                    lVar9 = *(longlong *)(lVar1 + -8);
                  }
                  uVar10 = (ulonglong)uVar8;
                  if (lVar9 <= (longlong)uVar10) {
LAB_141870566:
                    if (lVar1 == 0) {
                      uVar7 = 0;
                    }
                    else {
                      uVar7 = *(undefined8 *)(lVar1 + -8);
                    }
                    FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar10,uVar7);
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  iVar15 = *(int *)(*(longlong *)(unaff_R15 + 8) + uVar10 * 4);
                  if (iVar15 < 0) {
                    iVar15 = 0;
                  }
                  else if (0xff < iVar15) {
                    iVar15 = 0xff;
                  }
                  *(char *)(uVar17 + *(longlong *)(unaff_R13 + 0x168)) = (char)iVar15;
                  unaff_RBX = in_stack_00000190;
                }
                unaff_RSI = in_stack_00000188;
                iVar15 = in_stack_000001a8;
              }
              iVar13 = iVar13 + 1;
            } while (iVar13 <= iVar16);
            iVar13 = iStack000000000000005c;
            fVar24 = fStack0000000000000054;
          }
          iVar12 = iVar12 + 1;
        } while (iVar12 <= iVar14);
        iVar12 = in_stack_00000198;
        iVar15 = iStack0000000000000064;
      }
      iVar12 = iVar12 + 1;
      in_stack_00000198 = iVar12;
    } while (iVar12 <= iVar15);
  }
  return;
}


