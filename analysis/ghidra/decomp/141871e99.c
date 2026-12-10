
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

ulonglong FUN_141871e99(int param_1,int param_2,int param_3,undefined8 param_4)

{
  code *pcVar1;
  int in_EAX;
  uint uVar2;
  longlong unaff_RBX;
  ulonglong uVar3;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  
  uVar2 = (in_EAX + param_3) * param_2 + param_1;
  if (uVar2 < (uint)param_4) {
    return (ulonglong)
           (uint)((float)*(byte *)(*(longlong *)(unaff_RBX + 0x1d98) + (ulonglong)uVar2) /
                 _DAT_14593704c);
  }
  uStack0000000000000048 = 1;
  uStack0000000000000040 = 0;
  puStack0000000000000038 = &UNK_14592c57b;
  puStack0000000000000030 = &UNK_14592f2a0;
  puStack0000000000000028 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar2,param_4);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  uVar3 = (*pcVar1)();
  return uVar3;
}


