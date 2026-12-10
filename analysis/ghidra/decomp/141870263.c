
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141870263(undefined8 param_1,undefined8 param_2,int param_3,int param_4)

{
  longlong lVar1;
  code *pcVar2;
  float fVar3;
  float fVar4;
  undefined8 uVar5;
  int iVar6;
  uint uVar7;
  longlong lVar8;
  float *unaff_RBX;
  ulonglong uVar9;
  int unaff_EBP;
  float *unaff_RSI;
  int unaff_EDI;
  int unaff_R12D;
  longlong unaff_R13;
  int unaff_R14D;
  ulonglong uVar10;
  longlong unaff_R15;
  float fVar11;
  double dVar12;
  float fVar13;
  float fVar14;
  float fVar15;
  float fVar16;
  float fVar17;
  float fStack0000000000000050;
  float fStack0000000000000054;
  int iStack0000000000000058;
  int iStack000000000000005c;
  int iStack0000000000000060;
  int iStack0000000000000064;
  float *in_stack_00000188;
  float *in_stack_00000190;
  int in_stack_00000198;
  float in_stack_000001a0;
  int in_stack_000001a8;
  char in_stack_000001b0;
  
  fVar4 = _DAT_145d9e398;
  fVar3 = _DAT_145d9473c;
  do {
    fVar17 = (((float)unaff_EDI + fVar3) - unaff_RSI[1]) / unaff_RBX[1];
    if (iStack0000000000000058 <= param_3) {
      fStack0000000000000054 = (float)unaff_EDI;
      fVar16 = fStack0000000000000054;
      do {
        fVar15 = (((float)unaff_EBP + fVar3) - unaff_RSI[2]) / unaff_RBX[2];
        if (unaff_R14D <= unaff_R12D) {
          fVar16 = fVar16 / _DAT_145db6278;
          fVar14 = (float)unaff_EBP;
          fStack0000000000000050 = fVar14;
          do {
            fVar13 = (((float)unaff_R14D + fVar3) - *unaff_RSI) / *unaff_RBX;
            fVar11 = (float)FUN_141877340((float)unaff_R14D / fVar4 + fVar16,
                                          (float)unaff_EBP / fVar4,in_stack_000001a8);
            if (fVar13 * fVar13 + fVar17 * fVar17 + fVar15 * fVar15 <
                _DAT_145937014 - fVar11 * in_stack_000001a0) {
              uVar7 = unaff_R14D * 0x165667b1 + in_stack_00000198 * 0x27d4eb2f +
                      unaff_EBP * 0x7fffffff;
              uVar7 = (uVar7 >> 0xd ^ uVar7) * 0x4bf19f61;
              dVar12 = (double)(uVar7 >> 0x10 ^ uVar7) / _DAT_1461a1a00;
              fVar14 = (float)FUN_141877340((float)unaff_R14D / _DAT_145e620c0 +
                                            fStack0000000000000054 * _DAT_1461a19ec,
                                            fVar14 / _DAT_145e620c0,in_stack_000001a8 + 3);
              uVar7 = (in_stack_00000198 * *(int *)(unaff_R13 + 0x158) + unaff_EBP) *
                      *(int *)(unaff_R13 + 0x150) + unaff_R14D;
              uVar10 = (ulonglong)uVar7;
              if (*(uint *)(unaff_R13 + 0x160) <= uVar7) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar10,*(uint *)(unaff_R13 + 0x160)
                             );
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              if ((in_stack_000001b0 == '\0') ||
                 (*(char *)(uVar10 + *(longlong *)(unaff_R13 + 0x168)) == '\0')) {
                lVar1 = *(longlong *)(unaff_R15 + 8);
                if (lVar1 == 0) {
                  iVar6 = 0;
                }
                else {
                  iVar6 = (int)*(undefined8 *)(lVar1 + -8);
                }
                uVar7 = (uint)((float)iVar6 *
                              (fVar14 * fVar3 + _DAT_145e776a8 + (float)dVar12 * _DAT_1461a19f4 +
                              fVar17 * _DAT_145e72bbc));
                if ((int)uVar7 < 0) {
                  uVar7 = 0;
                }
                else {
                  if ((int)(iVar6 - 1U) < (int)uVar7) {
                    uVar7 = iVar6 - 1U;
                  }
                  if ((int)uVar7 < 0) {
                    uVar9 = (ulonglong)(int)uVar7;
                    goto LAB_141870566;
                  }
                }
                if (lVar1 == 0) {
                  lVar8 = 0;
                }
                else {
                  lVar8 = *(longlong *)(lVar1 + -8);
                }
                uVar9 = (ulonglong)uVar7;
                if (lVar8 <= (longlong)uVar9) {
LAB_141870566:
                  if (lVar1 == 0) {
                    uVar5 = 0;
                  }
                  else {
                    uVar5 = *(undefined8 *)(lVar1 + -8);
                  }
                  FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar9,uVar5);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                iVar6 = *(int *)(*(longlong *)(unaff_R15 + 8) + uVar9 * 4);
                if (iVar6 < 0) {
                  iVar6 = 0;
                }
                else if (0xff < iVar6) {
                  iVar6 = 0xff;
                }
                *(char *)(uVar10 + *(longlong *)(unaff_R13 + 0x168)) = (char)iVar6;
                unaff_RBX = in_stack_00000190;
              }
              unaff_RSI = in_stack_00000188;
              fVar14 = fStack0000000000000050;
            }
            unaff_R14D = unaff_R14D + 1;
          } while (unaff_R14D <= unaff_R12D);
          param_3 = iStack0000000000000060;
          unaff_R14D = iStack000000000000005c;
          fVar16 = fStack0000000000000054;
        }
        unaff_EBP = unaff_EBP + 1;
      } while (unaff_EBP <= param_3);
      unaff_EDI = in_stack_00000198;
      param_4 = iStack0000000000000064;
    }
    unaff_EDI = unaff_EDI + 1;
    unaff_EBP = iStack0000000000000058;
    in_stack_00000198 = unaff_EDI;
    if (param_4 < unaff_EDI) {
      return;
    }
  } while( true );
}


