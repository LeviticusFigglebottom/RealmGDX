
ulonglong FUN_141871ae0(longlong param_1,int param_2,int param_3)

{
  uint uVar1;
  code *pcVar2;
  uint uVar3;
  ulonglong uVar4;
  
  if ((((param_2 < 0) || (param_3 < 0)) || (*(int *)(param_1 + 0x150) <= param_2)) ||
     (*(int *)(param_1 + 0x158) <= param_3)) {
LAB_141871bd3:
    uVar4 = 0xffffffff;
  }
  else {
    uVar1 = *(uint *)(param_1 + 0x154);
    do {
      uVar1 = uVar1 - 1;
      if ((int)uVar1 < 0) goto LAB_141871bd3;
      uVar3 = (uVar1 * *(int *)(param_1 + 0x158) + param_3) * *(int *)(param_1 + 0x150) + param_2;
      if (*(uint *)(param_1 + 0x160) <= uVar3) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar3,*(uint *)(param_1 + 0x160),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar2 = (code *)swi(3);
        uVar4 = (*pcVar2)();
        return uVar4;
      }
    } while (*(char *)((ulonglong)uVar3 + *(longlong *)(param_1 + 0x168)) == '\0');
    uVar4 = (ulonglong)uVar1;
  }
  return uVar4;
}


