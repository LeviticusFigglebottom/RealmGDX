
void FUN_14184d420(longlong param_1,int *param_2,undefined4 param_3)

{
  int iVar1;
  int iVar2;
  int iVar3;
  code *pcVar4;
  uint uVar5;
  undefined8 in_stack_ffffffffffffffb8;
  uint7 uVar6;
  undefined8 in_stack_ffffffffffffffc0;
  
  uVar5 = (uint)((ulonglong)in_stack_ffffffffffffffc0 >> 0x20);
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  iVar1 = *param_2;
  iVar2 = param_2[2];
  iVar3 = param_2[1];
  uVar6 = (uint7)((ulonglong)in_stack_ffffffffffffffb8 >> 8);
  if ((((iVar1 < 0) || (iVar3 < 0)) || (iVar2 < 0)) ||
     (((*(int *)(param_1 + 0x150) <= iVar1 || (*(int *)(param_1 + 0x154) <= iVar3)) ||
      (*(int *)(param_1 + 0x158) <= iVar2)))) {
    FUN_144d5d2d0(&UNK_14619b418,&UNK_14619ae60,0x516,&UNK_14619b3c0,(ulonglong)uVar6 << 8,
                  (ulonglong)uVar5 << 0x20);
    return;
  }
  uVar5 = (*(int *)(param_1 + 0x158) * iVar3 + iVar2) * *(int *)(param_1 + 0x150) + iVar1;
  if (uVar5 < *(uint *)(param_1 + 0xd1d8)) {
    *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + (ulonglong)uVar5 * 4) = param_3;
    FUN_141839410(param_1,*param_2,param_2[1],param_2[2],CONCAT71(uVar6,0x28));
    return;
  }
  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar5,*(uint *)(param_1 + 0xd1d8),&UNK_14592f1f8,
                &UNK_14592f2a0,&UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar4 = (code *)swi(3);
  (*pcVar4)();
  return;
}


