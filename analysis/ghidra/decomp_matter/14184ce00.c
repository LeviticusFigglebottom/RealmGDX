
void FUN_14184ce00(longlong param_1,int *param_2,int param_3,char param_4)

{
  byte *pbVar1;
  int iVar2;
  int iVar3;
  int iVar4;
  int iVar5;
  code *pcVar6;
  uint uVar7;
  undefined8 in_stack_ffffffffffffffc8;
  uint7 uVar8;
  undefined8 in_stack_ffffffffffffffd0;
  
  uVar7 = (uint)((ulonglong)in_stack_ffffffffffffffd0 >> 0x20);
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  iVar2 = *param_2;
  iVar3 = param_2[2];
  iVar4 = param_2[1];
  uVar8 = (uint7)((ulonglong)in_stack_ffffffffffffffc8 >> 8);
  if (((((iVar2 < 0) || (iVar4 < 0)) || (iVar3 < 0)) ||
      ((iVar5 = *(int *)(param_1 + 0x150), iVar5 <= iVar2 || (*(int *)(param_1 + 0x154) <= iVar4))))
     || (*(int *)(param_1 + 0x158) <= iVar3)) {
    FUN_144d5d2d0(&UNK_14619b400,&UNK_14619ae60,0x4f3,&UNK_14619b3c0,(ulonglong)uVar8 << 8,
                  (ulonglong)uVar7 << 0x20);
  }
  else if ((param_3 < 0) || (*(int *)(param_1 + 0xd178) <= param_3)) {
    FUN_144d5d680(&UNK_14619b400,&UNK_14619ae60,0x4f4,(longlong)param_3,
                  (longlong)*(int *)(param_1 + 0xd178),&UNK_14619b380,&UNK_14619b1c0,&UNK_14592c57b,
                  0,0);
  }
  else {
    uVar7 = (iVar3 + *(int *)(param_1 + 0x158) * iVar4) * iVar5 + iVar2;
    FUN_1418317e0(param_1,(ulonglong)uVar7,param_3,CONCAT71((uint7)(uint3)((uint)iVar5 >> 8),1),
                  (ulonglong)uVar8 << 8);
    if ((param_4 != '\0') && (*(char *)((longlong)param_3 * 0xd0 + 0x180 + param_1) == '\0')) {
      if (*(uint *)(param_1 + 0xd228) <= uVar7) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar7,*(uint *)(param_1 + 0xd228),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar6 = (code *)swi(3);
        (*pcVar6)();
        return;
      }
      pbVar1 = (byte *)(*(longlong *)(param_1 + 0xd230) + (ulonglong)uVar7);
      *pbVar1 = *pbVar1 | 2;
    }
  }
  return;
}


