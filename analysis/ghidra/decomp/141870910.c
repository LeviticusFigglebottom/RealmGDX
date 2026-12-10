
void FUN_141870910(longlong param_1,int param_2,int param_3,int param_4,int param_5,int param_6)

{
  code *pcVar1;
  uint uVar2;
  int iVar3;
  int iVar4;
  int iVar5;
  
  if ((((-1 < param_2) && (-1 < param_3)) && (param_2 < *(int *)(param_1 + 0x150))) &&
     (param_3 < *(int *)(param_1 + 0x158))) {
    iVar5 = param_5;
    if (param_4 < param_5) {
      iVar5 = param_4;
    }
    iVar3 = 0;
    if (0 < iVar5) {
      iVar3 = iVar5;
    }
    iVar5 = *(int *)(param_1 + 0x154) + -1;
    if (param_5 < param_4) {
      param_5 = param_4;
    }
    if (param_5 < iVar5) {
      iVar5 = param_5;
    }
    iVar4 = 0;
    if ((-1 < param_6) && (iVar4 = param_6, 0xff < param_6)) {
      iVar4 = 0xff;
    }
    for (; iVar3 <= iVar5; iVar3 = iVar3 + 1) {
      uVar2 = (iVar3 * *(int *)(param_1 + 0x158) + param_3) * *(int *)(param_1 + 0x150) + param_2;
      if (*(uint *)(param_1 + 0x160) <= uVar2) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar2,*(uint *)(param_1 + 0x160),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
      *(char *)((ulonglong)uVar2 + *(longlong *)(param_1 + 0x168)) = (char)iVar4;
    }
  }
  return;
}


