
void FUN_141870720(longlong param_1,int *param_2,int *param_3,int param_4)

{
  code *pcVar1;
  int iVar2;
  uint uVar3;
  int iVar4;
  int iVar5;
  int iVar6;
  int iVar7;
  int iVar8;
  int iVar9;
  int iVar10;
  int iVar11;
  int iVar12;
  
  iVar11 = param_2[2];
  iVar5 = param_2[1];
  iVar8 = param_3[2];
  iVar9 = param_3[1];
  iVar7 = *param_3;
  iVar2 = *param_2;
  iVar12 = iVar7;
  if (iVar2 < iVar7) {
    iVar12 = iVar2;
  }
  iVar6 = iVar9;
  if (iVar5 < iVar9) {
    iVar6 = iVar5;
  }
  iVar4 = iVar8;
  if (iVar11 < iVar8) {
    iVar4 = iVar11;
  }
  iVar10 = 0;
  if (0 < iVar12) {
    iVar10 = iVar12;
  }
  iVar12 = 0;
  if (0 < iVar6) {
    iVar12 = iVar6;
  }
  iVar6 = 0;
  if (0 < iVar4) {
    iVar6 = iVar4;
  }
  if (iVar7 < iVar2) {
    iVar7 = iVar2;
  }
  if (iVar9 < iVar5) {
    iVar9 = iVar5;
  }
  if (iVar8 < iVar11) {
    iVar8 = iVar11;
  }
  iVar11 = *(int *)(param_1 + 0x150) + -1;
  iVar5 = *(int *)(param_1 + 0x154) + -1;
  iVar2 = *(int *)(param_1 + 0x158) + -1;
  if (iVar7 < iVar11) {
    iVar11 = iVar7;
  }
  if (iVar9 < iVar5) {
    iVar5 = iVar9;
  }
  if (iVar8 < iVar2) {
    iVar2 = iVar8;
  }
  iVar8 = 0;
  if ((-1 < param_4) && (iVar8 = param_4, 0xff < param_4)) {
    iVar8 = 0xff;
  }
  do {
    iVar9 = iVar6;
    if (iVar5 < iVar12) {
      return;
    }
    for (; iVar7 = iVar10, iVar9 <= iVar2; iVar9 = iVar9 + 1) {
      for (; iVar7 <= iVar11; iVar7 = iVar7 + 1) {
        uVar3 = (iVar12 * *(int *)(param_1 + 0x158) + iVar9) * *(int *)(param_1 + 0x150) + iVar7;
        if (*(uint *)(param_1 + 0x160) <= uVar3) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar3,*(uint *)(param_1 + 0x160),
                        &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar1 = (code *)swi(3);
          (*pcVar1)();
          return;
        }
        *(char *)((ulonglong)uVar3 + *(longlong *)(param_1 + 0x168)) = (char)iVar8;
      }
    }
    iVar12 = iVar12 + 1;
  } while( true );
}


