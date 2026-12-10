
ulonglong FUN_141845650(longlong param_1,int *param_2)

{
  int iVar1;
  int iVar2;
  int iVar3;
  code *pcVar4;
  uint uVar5;
  ulonglong uVar6;
  
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  iVar1 = *param_2;
  iVar2 = param_2[2];
  iVar3 = param_2[1];
  if ((((iVar1 < 0) || (iVar3 < 0)) || (iVar2 < 0)) ||
     (((*(int *)(param_1 + 0x150) <= iVar1 || (*(int *)(param_1 + 0x154) <= iVar3)) ||
      (*(int *)(param_1 + 0x158) <= iVar2)))) {
    return (ulonglong)*(uint *)(param_1 + 0x16c);
  }
  uVar5 = (*(int *)(param_1 + 0x158) * iVar3 + iVar2) * *(int *)(param_1 + 0x150) + iVar1;
  if (uVar5 < *(uint *)(param_1 + 0xd1d8)) {
    return (ulonglong)*(uint *)(*(longlong *)(param_1 + 0xd1e0) + (ulonglong)uVar5 * 4);
  }
  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uVar5,*(uint *)(param_1 + 0xd1d8),&UNK_14592f1f8,
                &UNK_14592f2a0,&UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar4 = (code *)swi(3);
  uVar6 = (*pcVar4)();
  return uVar6;
}


