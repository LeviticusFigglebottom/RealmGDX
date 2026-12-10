
void FUN_141870959(int param_1,undefined8 param_2,undefined8 param_3,int param_4)

{
  code *pcVar1;
  uint uVar2;
  longlong in_RAX;
  int iVar3;
  undefined8 unaff_RBX;
  int iVar4;
  undefined8 unaff_RBP;
  longlong unaff_RDI;
  int unaff_R12D;
  int unaff_R14D;
  int iVar5;
  undefined8 unaff_R15;
  char in_SF;
  char in_OF;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  int in_stack_000000a8;
  
  *(undefined8 *)(in_RAX + 8) = unaff_RBX;
  *(undefined8 *)(in_RAX + 0x10) = unaff_RBP;
  *(undefined8 *)(in_RAX + -0x28) = unaff_R15;
  iVar5 = param_1;
  if (in_OF != in_SF) {
    iVar5 = param_4;
  }
  iVar3 = 0;
  if (0 < iVar5) {
    iVar3 = iVar5;
  }
  iVar5 = *(int *)(unaff_RDI + 0x154) + -1;
  if (param_1 < param_4) {
    param_1 = param_4;
  }
  if (param_1 < iVar5) {
    iVar5 = param_1;
  }
  iVar4 = 0;
  if ((-1 < in_stack_000000a8) && (iVar4 = in_stack_000000a8, 0xff < in_stack_000000a8)) {
    iVar4 = 0xff;
  }
  while( true ) {
    if (iVar5 < iVar3) {
      return;
    }
    uVar2 = (iVar3 * *(int *)(unaff_RDI + 0x158) + unaff_R14D) * *(int *)(unaff_RDI + 0x150) +
            unaff_R12D;
    if (*(uint *)(unaff_RDI + 0x160) <= uVar2) break;
    iVar3 = iVar3 + 1;
    *(char *)((ulonglong)uVar2 + *(longlong *)(unaff_RDI + 0x168)) = (char)iVar4;
  }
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


