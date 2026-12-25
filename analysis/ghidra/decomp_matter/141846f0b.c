
void FUN_141846f0b(undefined8 param_1,undefined8 param_2,int param_3,int param_4)

{
  byte *pbVar1;
  code *pcVar2;
  int in_EAX;
  int iVar3;
  int iVar4;
  int iVar5;
  longlong unaff_RBX;
  longlong unaff_RBP;
  int iVar6;
  uint uVar7;
  int in_R10D;
  int in_R11D;
  int iVar8;
  int iVar9;
  longlong unaff_R14;
  int unaff_R15D;
  int iStack0000000000000050;
  int iStack0000000000000054;
  int iStack00000000000000a0;
  int iStack00000000000000b8;
  char in_stack_000000c0;
  
  iVar6 = *(int *)(unaff_R14 + 8);
  iVar9 = *(int *)(unaff_R14 + 4);
  iVar3 = iVar9;
  if (param_4 < iVar9) {
    iVar3 = param_4;
  }
  iVar5 = iVar6;
  if (in_R10D < iVar6) {
    iVar5 = in_R10D;
  }
  iStack00000000000000b8 = 0;
  if (0 < in_EAX) {
    iStack00000000000000b8 = in_EAX;
  }
  iVar8 = 0;
  if (0 < iVar3) {
    iVar8 = iVar3;
  }
  iStack00000000000000a0 = 0;
  if (0 < iVar5) {
    iStack00000000000000a0 = iVar5;
  }
  if (in_R11D < param_3) {
    in_R11D = param_3;
  }
  if (iVar9 < param_4) {
    iVar9 = param_4;
  }
  if (iVar6 < in_R10D) {
    iVar6 = in_R10D;
  }
  iVar5 = *(int *)(unaff_RBX + 0x154) + -1;
  iVar4 = *(int *)(unaff_RBX + 0x158) + -1;
  iVar3 = unaff_R15D + -1;
  if (in_R11D < unaff_R15D + -1) {
    iVar3 = in_R11D;
  }
  if (iVar9 < iVar5) {
    iVar5 = iVar9;
  }
  if (iVar6 < iVar4) {
    iVar4 = iVar6;
  }
  iStack0000000000000050 = iVar4;
  iStack0000000000000054 = iVar5;
  if (iVar8 <= iVar5) {
    do {
      if (iStack00000000000000a0 <= iVar4) {
        iVar9 = iStack00000000000000a0;
        iVar6 = iStack00000000000000b8;
        do {
          if (iVar6 <= iVar3) {
            do {
              uVar7 = (iVar8 * *(int *)(unaff_RBX + 0x158) + iVar9) * *(int *)(unaff_RBX + 0x150) +
                      iVar6;
              FUN_1418317e0();
              if ((in_stack_000000c0 != '\0') &&
                 (*(char *)(unaff_RBP * 0xd0 + 0x180 + unaff_RBX) == '\0')) {
                if (*(uint *)(unaff_RBX + 0xd228) <= uVar7) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar7,
                                *(uint *)(unaff_RBX + 0xd228));
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                pbVar1 = (byte *)(*(longlong *)(unaff_RBX + 0xd230) + (ulonglong)uVar7);
                *pbVar1 = *pbVar1 | 2;
              }
              iVar6 = iVar6 + 1;
            } while (iVar6 <= iVar3);
            iVar4 = iStack0000000000000050;
            iVar6 = iStack00000000000000b8;
          }
          iVar9 = iVar9 + 1;
        } while (iVar9 <= iVar4);
        iVar5 = iStack0000000000000054;
      }
      iVar8 = iVar8 + 1;
    } while (iVar8 <= iVar5);
  }
  return;
}


