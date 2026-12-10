
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418712f1(void)

{
  longlong lVar1;
  code *pcVar2;
  float fVar3;
  double dVar4;
  int in_EAX;
  uint uVar5;
  undefined8 uVar6;
  uint uVar7;
  int iVar8;
  uint uVar9;
  longlong lVar10;
  ulonglong uVar11;
  int unaff_EBP;
  float *unaff_RSI;
  int unaff_EDI;
  int unaff_R12D;
  longlong unaff_R13;
  int unaff_R14D;
  ulonglong uVar12;
  longlong unaff_R15;
  float fVar13;
  float fVar14;
  float fVar15;
  float fVar16;
  float fVar17;
  float fVar18;
  float unaff_XMM10_Da;
  float unaff_XMM11_Da;
  float unaff_XMM12_Da;
  float unaff_XMM13_Da;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  int iStack0000000000000050;
  int iStack0000000000000054;
  int iStack0000000000000058;
  float fStack000000000000005c;
  float fStack0000000000000060;
  int iStack0000000000000064;
  int in_stack_00000068;
  float in_stack_00000188;
  float in_stack_00000190;
  int in_stack_00000198;
  int in_stack_000001a0;
  char in_stack_000001a8;
  
  dVar4 = _DAT_1461a1a00;
  fVar3 = _DAT_145d9473c;
  do {
    if (iStack0000000000000058 <= unaff_EDI) {
      do {
        if (unaff_R14D <= in_stack_00000198) {
          fVar18 = (float)unaff_EBP;
          do {
            fVar15 = (unaff_XMM11_Da * ((fVar18 + fVar3) - unaff_RSI[1]) +
                      (((float)unaff_R14D + fVar3) - *unaff_RSI) * unaff_XMM12_Da +
                     unaff_XMM10_Da * (((float)unaff_R12D + fVar3) - unaff_RSI[2])) /
                     fStack000000000000005c;
            if (0.0 <= fVar15) {
              fVar17 = _DAT_145937014;
              if (fVar15 <= _DAT_145937014) {
                fVar17 = fVar15;
              }
            }
            else {
              fVar17 = 0.0;
            }
            fVar13 = (unaff_XMM12_Da * fVar17 + *unaff_RSI) - ((float)unaff_R14D + fVar3);
            fVar15 = (unaff_XMM11_Da * fVar17 + unaff_RSI[1]) - (fVar18 + fVar3);
            fVar16 = (unaff_XMM13_Da - in_stack_00000188) * fVar17 + in_stack_00000188;
            fVar14 = (unaff_XMM10_Da * fVar17 + unaff_RSI[2]) - ((float)unaff_R12D + fVar3);
            if (fVar13 * fVar13 + fVar15 * fVar15 + fVar14 * fVar14 <= fVar16 * fVar16) {
              uVar5 = (in_stack_000001a0 + unaff_R14D) * 0x165667b1 +
                      (int)((fVar17 * fStack0000000000000060) / _DAT_145f0f3cc) * -0x27d4eb2f +
                      unaff_R12D * 0x7fffffff;
              uVar5 = (uVar5 >> 0xd ^ uVar5) * 0x4bf19f61;
              uVar9 = unaff_R14D * 0x165667b1 + unaff_EBP * 0x27d4eb2f + unaff_R12D * 0x7fffffff;
              uVar7 = (uVar9 >> 0xd ^ uVar9) * 0x4bf19f61;
              uVar9 = (unaff_EBP * *(int *)(unaff_R15 + 0x158) + unaff_R12D) *
                      *(int *)(unaff_R15 + 0x150) + unaff_R14D;
              uVar12 = (ulonglong)uVar9;
              if (*(uint *)(unaff_R15 + 0x160) <= uVar9) {
                uStack0000000000000048 = 1;
                uStack0000000000000040 = 0;
                puStack0000000000000038 = &UNK_14592c57b;
                puStack0000000000000030 = &UNK_14592f2a0;
                puStack0000000000000028 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(unaff_R15 + 0x160)
                             );
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              if ((in_stack_000001a8 == '\0') ||
                 (*(char *)(uVar12 + *(longlong *)(unaff_R15 + 0x168)) == '\0')) {
                lVar1 = *(longlong *)(unaff_R13 + 8);
                if (lVar1 == 0) {
                  iVar8 = 0;
                }
                else {
                  iVar8 = (int)*(undefined8 *)(lVar1 + -8);
                }
                uVar5 = (uint)((float)iVar8 *
                              ((float)((double)(uVar7 >> 0x10 ^ uVar7) / dVar4) * _DAT_14619e41c +
                              (float)((double)(uVar5 ^ uVar5 >> 0x10) / dVar4) * _DAT_145ed20dc));
                if ((int)uVar5 < 0) {
                  uVar5 = 0;
                }
                else {
                  if ((int)(iVar8 - 1U) < (int)uVar5) {
                    uVar5 = iVar8 - 1U;
                  }
                  if ((int)uVar5 < 0) {
                    uVar11 = (ulonglong)(int)uVar5;
                    goto LAB_1418715e5;
                  }
                }
                if (lVar1 == 0) {
                  lVar10 = 0;
                }
                else {
                  lVar10 = *(longlong *)(lVar1 + -8);
                }
                uVar11 = (ulonglong)uVar5;
                if (lVar10 <= (longlong)uVar11) {
LAB_1418715e5:
                  if (lVar1 == 0) {
                    uVar6 = 0;
                  }
                  else {
                    uVar6 = *(undefined8 *)(lVar1 + -8);
                  }
                  uStack0000000000000048 = 1;
                  uStack0000000000000040 = 0;
                  puStack0000000000000038 = &UNK_14592c57b;
                  puStack0000000000000030 = &UNK_14592f1f0;
                  puStack0000000000000028 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar11,uVar6);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                iVar8 = *(int *)(*(longlong *)(unaff_R13 + 8) + uVar11 * 4);
                if (iVar8 < 0) {
                  iVar8 = 0;
                }
                else if (0xff < iVar8) {
                  iVar8 = 0xff;
                }
                *(char *)(uVar12 + *(longlong *)(unaff_R15 + 0x168)) = (char)iVar8;
              }
              unaff_EBP = iStack0000000000000050;
            }
            unaff_R14D = unaff_R14D + 1;
          } while (unaff_R14D <= in_stack_00000198);
          unaff_XMM13_Da = in_stack_00000190;
          unaff_R14D = iStack0000000000000064;
        }
        unaff_R12D = unaff_R12D + 1;
      } while (unaff_R12D <= in_stack_00000068);
      unaff_EDI = in_stack_00000068;
      in_EAX = iStack0000000000000054;
    }
    unaff_EBP = unaff_EBP + 1;
    unaff_R12D = iStack0000000000000058;
    iStack0000000000000050 = unaff_EBP;
    if (in_EAX < unaff_EBP) {
      return;
    }
  } while( true );
}


