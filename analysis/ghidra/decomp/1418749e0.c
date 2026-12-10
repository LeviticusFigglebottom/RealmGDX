
void FUN_1418749e0(longlong param_1,int param_2,int param_3,int param_4,int param_5)

{
  code *pcVar1;
  uint uVar2;
  
  if ((((-1 < param_2) && (-1 < param_3)) && (-1 < param_4)) &&
     (((param_2 < *(int *)(param_1 + 0x150) && (param_3 < *(int *)(param_1 + 0x154))) &&
      (param_4 < *(int *)(param_1 + 0x158))))) {
    if (param_5 < 0) {
      param_5 = 0;
    }
    else if (0xff < param_5) {
      param_5 = 0xff;
    }
    uVar2 = (*(int *)(param_1 + 0x158) * param_3 + param_4) * *(int *)(param_1 + 0x150) + param_2;
    if (*(uint *)(param_1 + 0x160) <= uVar2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar2,*(uint *)(param_1 + 0x160),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    *(char *)((ulonglong)uVar2 + *(longlong *)(param_1 + 0x168)) = (char)param_5;
  }
  return;
}


