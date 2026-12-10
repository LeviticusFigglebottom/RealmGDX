
ulonglong FUN_141871f40(longlong param_1,int param_2,int param_3,int param_4)

{
  code *pcVar1;
  uint uVar2;
  ulonglong uVar3;
  
  if ((((param_2 < 0) || (param_3 < 0)) || (param_4 < 0)) ||
     (((*(int *)(param_1 + 0x150) <= param_2 || (*(int *)(param_1 + 0x154) <= param_3)) ||
      (*(int *)(param_1 + 0x158) <= param_4)))) {
    return 0;
  }
  uVar2 = (*(int *)(param_1 + 0x158) * param_3 + param_4) * *(int *)(param_1 + 0x150) + param_2;
  if (uVar2 < *(uint *)(param_1 + 0x160)) {
    return (ulonglong)*(byte *)(*(longlong *)(param_1 + 0x168) + (ulonglong)uVar2);
  }
  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar2,*(uint *)(param_1 + 0x160),&UNK_14592f1f8,
                &UNK_14592f2a0,&UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  uVar3 = (*pcVar1)();
  return uVar3;
}


