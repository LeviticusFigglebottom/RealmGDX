
void FUN_141846ea0(longlong param_1,int *param_2,int *param_3,int param_4,char param_5)

{
  byte *pbVar1;
  code *pcVar2;
  int iVar3;
  int iVar4;
  int iVar5;
  int iVar6;
  int iVar7;
  int iVar8;
  uint uVar9;
  int iVar10;
  int iVar11;
  int iVar12;
  int iVar13;
  ulonglong in_stack_ffffffffffffff88;
  
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  if ((param_4 < 0) || (*(int *)(param_1 + 0xd178) <= param_4)) {
    FUN_144d5d680(&UNK_14619b3a8,&UNK_14619ae60,0x4e1,(longlong)param_4,
                  (longlong)*(int *)(param_1 + 0xd178),&UNK_14619b380,&UNK_14619b1c0,&UNK_14592c57b,
                  0,0);
    return;
  }
  iVar10 = *param_3;
  iVar13 = *param_2;
  iVar6 = param_2[1];
  iVar4 = param_2[2];
  iVar11 = iVar10;
  if (iVar13 < iVar10) {
    iVar11 = iVar13;
  }
  iVar7 = param_3[2];
  iVar8 = param_3[1];
  iVar3 = iVar8;
  if (iVar6 < iVar8) {
    iVar3 = iVar6;
  }
  iVar5 = iVar7;
  if (iVar4 < iVar7) {
    iVar5 = iVar4;
  }
  iVar12 = 0;
  if (0 < iVar11) {
    iVar12 = iVar11;
  }
  iVar11 = 0;
  if (0 < iVar3) {
    iVar11 = iVar3;
  }
  iVar3 = 0;
  if (0 < iVar5) {
    iVar3 = iVar5;
  }
  if (iVar10 < iVar13) {
    iVar10 = iVar13;
  }
  if (iVar8 < iVar6) {
    iVar8 = iVar6;
  }
  if (iVar7 < iVar4) {
    iVar7 = iVar4;
  }
  iVar13 = *(int *)(param_1 + 0x150) + -1;
  iVar6 = *(int *)(param_1 + 0x154) + -1;
  iVar4 = *(int *)(param_1 + 0x158) + -1;
  if (iVar10 < iVar13) {
    iVar13 = iVar10;
  }
  if (iVar8 < iVar6) {
    iVar6 = iVar8;
  }
  if (iVar7 < iVar4) {
    iVar4 = iVar7;
  }
  do {
    iVar10 = iVar3;
    if (iVar6 < iVar11) {
      return;
    }
    for (; iVar7 = iVar12, iVar10 <= iVar4; iVar10 = iVar10 + 1) {
      for (; iVar7 <= iVar13; iVar7 = iVar7 + 1) {
        in_stack_ffffffffffffff88 = in_stack_ffffffffffffff88 & 0xffffffffffffff00;
        uVar9 = (iVar11 * *(int *)(param_1 + 0x158) + iVar10) * *(int *)(param_1 + 0x150) + iVar7;
        FUN_1418317e0(param_1,(ulonglong)uVar9,param_4,1,in_stack_ffffffffffffff88);
        if ((param_5 != '\0') && (*(char *)((longlong)param_4 * 0xd0 + 0x180 + param_1) == '\0')) {
          if (*(uint *)(param_1 + 0xd228) <= uVar9) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar9,*(uint *)(param_1 + 0xd228),
                          &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
            FUN_144d5cf00();
            pcVar2 = (code *)swi(3);
            (*pcVar2)();
            return;
          }
          pbVar1 = (byte *)(*(longlong *)(param_1 + 0xd230) + (ulonglong)uVar9);
          *pbVar1 = *pbVar1 | 2;
        }
      }
    }
    iVar11 = iVar11 + 1;
  } while( true );
}


