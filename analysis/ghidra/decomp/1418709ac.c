
void FUN_1418709ac(void)

{
  code *pcVar1;
  uint uVar2;
  int unaff_EBX;
  undefined1 unaff_BPL;
  longlong unaff_RDI;
  int unaff_R12D;
  int unaff_R14D;
  int unaff_R15D;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  
  do {
    uVar2 = (unaff_EBX * *(int *)(unaff_RDI + 0x158) + unaff_R14D) * *(int *)(unaff_RDI + 0x150) +
            unaff_R12D;
    if (*(uint *)(unaff_RDI + 0x160) <= uVar2) {
      uStack0000000000000048 = 1;
      uStack0000000000000040 = 0;
      puStack0000000000000038 = &UNK_14592c57b;
      puStack0000000000000030 = &UNK_14592f2a0;
      puStack0000000000000028 = &UNK_14592f1f8;
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar2,*(uint *)(unaff_RDI + 0x160));
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    unaff_EBX = unaff_EBX + 1;
    *(undefined1 *)((ulonglong)uVar2 + *(longlong *)(unaff_RDI + 0x168)) = unaff_BPL;
  } while (unaff_EBX <= unaff_R15D);
  return;
}


