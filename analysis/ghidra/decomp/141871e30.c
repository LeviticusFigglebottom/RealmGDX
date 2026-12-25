
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

ulonglong FUN_141871e30(longlong param_1,int *param_2)

{
  uint uVar1;
  int iVar2;
  int iVar3;
  int iVar4;
  code *pcVar5;
  uint uVar6;
  ulonglong uVar7;
  
  uVar1 = *(uint *)(param_1 + 0x1d90);
  if ((((uVar1 == 0) || (iVar2 = *param_2, iVar2 < 0)) || (iVar3 = param_2[1], iVar3 < 0)) ||
     (((iVar4 = param_2[2], iVar4 < 0 || (*(int *)(param_1 + 0x1d70) <= iVar2)) ||
      ((*(int *)(param_1 + 0x1d74) <= iVar3 || (*(int *)(param_1 + 0x1d78) <= iVar4)))))) {
    return (ulonglong)_DAT_145937014;
  }
  uVar6 = (iVar3 * *(int *)(param_1 + 0x1d78) + iVar4) * *(int *)(param_1 + 0x1d70) + iVar2;
  if (uVar6 < uVar1) {
    return (ulonglong)
           (uint)((float)*(byte *)(*(longlong *)(param_1 + 0x1d98) + (ulonglong)uVar6) /
                 _DAT_14593704c);
  }
  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar6,uVar1,&UNK_14592f1f8,&UNK_14592f2a0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar5 = (code *)swi(3);
  uVar7 = (*pcVar5)();
  return uVar7;
}


