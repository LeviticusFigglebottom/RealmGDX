
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141846b40(undefined8 param_1,undefined8 param_2,int param_3,int param_4)

{
  byte *pbVar1;
  char cVar2;
  code *pcVar3;
  float fVar4;
  longlong unaff_RBX;
  int unaff_ESI;
  uint uVar5;
  ulonglong uVar6;
  int unaff_EDI;
  float *unaff_R12;
  int unaff_R13D;
  ulonglong unaff_R14;
  float fVar7;
  float fVar8;
  float fVar9;
  float fVar10;
  float unaff_XMM9_Da;
  ulonglong in_stack_00000020;
  int iStack0000000000000050;
  int iStack0000000000000054;
  int iStack0000000000000058;
  int iStack000000000000005c;
  int in_stack_00000110;
  int in_stack_00000128;
  char in_stack_00000130;
  char in_stack_00000138;
  
  fVar4 = _DAT_145d9473c;
  do {
    if (iStack0000000000000050 <= param_3) {
      do {
        if (unaff_ESI <= in_stack_00000128) {
          fVar10 = (float)unaff_EDI;
          do {
            fVar7 = unaff_R12[1] - (fVar10 + fVar4);
            fVar9 = unaff_R12[2] - ((float)unaff_R13D + fVar4);
            fVar8 = *unaff_R12 - ((float)unaff_ESI + fVar4);
            if (fVar8 * fVar8 + fVar7 * fVar7 + fVar9 * fVar9 <= unaff_XMM9_Da) {
              uVar5 = (unaff_EDI * *(int *)(unaff_RBX + 0x158) + unaff_R13D) *
                      *(int *)(unaff_RBX + 0x150) + unaff_ESI;
              uVar6 = (ulonglong)uVar5;
              if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar5) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar5,*(uint *)(unaff_RBX + 0xd1b8)
                             );
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              if ((((int)unaff_R14 == 0) || (in_stack_00000130 != '\0')) ||
                 ((cVar2 = *(char *)((ulonglong)*(byte *)(uVar6 + *(longlong *)(unaff_RBX + 0xd1c0))
                                     * 0xd0 + 0x180 + unaff_RBX), cVar2 != '\0' && (cVar2 != '\x01')
                  ))) {
LAB_141846d05:
                in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
                FUN_1418317e0((float)unaff_ESI + fVar4,uVar5,unaff_R14 & 0xffffffff,2,
                              in_stack_00000020);
                if ((in_stack_00000138 != '\0') &&
                   (*(char *)(unaff_R14 * 0xd0 + 0x180 + unaff_RBX) == '\0')) {
                  if (*(uint *)(unaff_RBX + 0xd228) <= uVar5) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar5,
                                  *(uint *)(unaff_RBX + 0xd228));
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    (*pcVar3)();
                    return;
                  }
                  pbVar1 = (byte *)(*(longlong *)(unaff_RBX + 0xd230) + uVar6);
                  *pbVar1 = *pbVar1 | 2;
                }
              }
              else {
                if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar5) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar5,
                                *(uint *)(unaff_RBX + 0xd1b8));
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  (*pcVar3)();
                  return;
                }
                if (*(char *)(uVar6 + *(longlong *)(unaff_RBX + 0xd1c0)) == '\0')
                goto LAB_141846d05;
              }
              unaff_EDI = in_stack_00000110;
            }
            unaff_ESI = unaff_ESI + 1;
          } while (unaff_ESI <= in_stack_00000128);
          param_3 = iStack0000000000000058;
          unaff_ESI = iStack0000000000000054;
        }
        unaff_R13D = unaff_R13D + 1;
      } while (unaff_R13D <= param_3);
      param_4 = iStack000000000000005c;
    }
    unaff_EDI = unaff_EDI + 1;
    unaff_R13D = iStack0000000000000050;
    in_stack_00000110 = unaff_EDI;
    if (param_4 < unaff_EDI) {
      return;
    }
  } while( true );
}


