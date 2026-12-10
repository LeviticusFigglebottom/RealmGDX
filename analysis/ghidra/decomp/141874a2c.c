
void FUN_141874a2c(int param_1,int param_2,int param_3,int param_4)

{
  code *pcVar1;
  int in_EAX;
  uint uVar2;
  longlong unaff_RDI;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  int in_stack_00000080;
  
  if (in_stack_00000080 < 0) {
    in_stack_00000080 = 0;
  }
  else if (0xff < in_stack_00000080) {
    in_stack_00000080 = 0xff;
  }
  uVar2 = (in_EAX * param_3 + param_4) * param_1 + param_2;
  if (uVar2 < *(uint *)(unaff_RDI + 0x160)) {
    *(char *)((ulonglong)uVar2 + *(longlong *)(unaff_RDI + 0x168)) = (char)in_stack_00000080;
    return;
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


