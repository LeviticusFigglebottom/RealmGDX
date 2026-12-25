
void FUN_14184d4a9(uint param_1,int param_2,int param_3,int param_4)

{
  code *pcVar1;
  int in_EAX;
  uint uVar2;
  longlong unaff_RBX;
  undefined4 unaff_XMM6_Da;
  
  uVar2 = (in_EAX + param_2) * param_4 + param_3;
  if (uVar2 < param_1) {
    *(undefined4 *)(*(longlong *)(unaff_RBX + 0xd1e0) + (ulonglong)uVar2 * 4) = unaff_XMM6_Da;
    FUN_141839410();
    return;
  }
  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar2,param_1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


