
void FUN_141839410(longlong param_1,int param_2,int param_3,int param_4,byte param_5)

{
  uint uVar1;
  uint uVar2;
  uint uVar3;
  int iVar4;
  byte *pbVar5;
  uint uVar6;
  uint uVar7;
  uint uVar8;
  int iVar9;
  int iVar10;
  int iVar11;
  
  uVar6 = param_2 >> 0x1f & 0xf;
  uVar1 = param_2 + uVar6 & 0xf;
  iVar11 = (int)(param_2 + uVar6) >> 4;
  uVar7 = param_3 >> 0x1f & 0xf;
  uVar2 = param_3 + uVar7 & 0xf;
  iVar9 = (int)(param_3 + uVar7) >> 4;
  uVar8 = param_4 >> 0x1f & 0xf;
  uVar3 = param_4 + uVar8 & 0xf;
  iVar10 = (int)(param_4 + uVar8) >> 4;
  if ((((-1 < iVar11) && (-1 < iVar9)) && (-1 < iVar10)) &&
     (((iVar11 < *(int *)(param_1 + 0x15c) && (iVar9 < *(int *)(param_1 + 0x160))) &&
      ((iVar10 < *(int *)(param_1 + 0x164) &&
       (pbVar5 = (byte *)((longlong)
                          ((*(int *)(param_1 + 0x164) * iVar9 + iVar10) * *(int *)(param_1 + 0x15c)
                          + iVar11) + *(longlong *)(param_1 + 0xd2f8)), *pbVar5 < param_5)))))) {
    *pbVar5 = param_5;
  }
  if (uVar1 == uVar6) {
    iVar4 = iVar11 + -1;
LAB_1418394cd:
    if (((-1 < iVar4) && (-1 < iVar9)) &&
       ((-1 < iVar10 &&
        ((((iVar4 < *(int *)(param_1 + 0x15c) && (iVar9 < *(int *)(param_1 + 0x160))) &&
          (iVar10 < *(int *)(param_1 + 0x164))) &&
         (pbVar5 = (byte *)((longlong)
                            ((*(int *)(param_1 + 0x164) * iVar9 + iVar10) *
                             *(int *)(param_1 + 0x15c) + iVar4) + *(longlong *)(param_1 + 0xd2f8)),
         *pbVar5 < param_5)))))) {
      *pbVar5 = param_5;
    }
  }
  else if (uVar1 - uVar6 == 0xf) {
    iVar4 = iVar11 + 1;
    goto LAB_1418394cd;
  }
  if (uVar2 == uVar7) {
    iVar4 = iVar9 + -1;
  }
  else {
    if (uVar2 - uVar7 != 0xf) goto LAB_14183957b;
    iVar4 = iVar9 + 1;
  }
  if (((((-1 < iVar11) && (-1 < iVar4)) &&
       ((-1 < iVar10 &&
        ((iVar11 < *(int *)(param_1 + 0x15c) && (iVar4 < *(int *)(param_1 + 0x160))))))) &&
      (iVar10 < *(int *)(param_1 + 0x164))) &&
     (pbVar5 = (byte *)((longlong)
                        ((*(int *)(param_1 + 0x164) * iVar4 + iVar10) * *(int *)(param_1 + 0x15c) +
                        iVar11) + *(longlong *)(param_1 + 0xd2f8)), *pbVar5 < param_5)) {
    *pbVar5 = param_5;
  }
LAB_14183957b:
  if (uVar3 == uVar8) {
    iVar10 = iVar10 + -1;
  }
  else {
    if (uVar3 - uVar8 != 0xf) {
      return;
    }
    iVar10 = iVar10 + 1;
  }
  if (((((-1 < iVar11) && (-1 < iVar9)) && (-1 < iVar10)) &&
      ((iVar11 < *(int *)(param_1 + 0x15c) && (iVar9 < *(int *)(param_1 + 0x160))))) &&
     ((iVar10 < *(int *)(param_1 + 0x164) &&
      (pbVar5 = (byte *)((longlong)
                         ((*(int *)(param_1 + 0x164) * iVar9 + iVar10) * *(int *)(param_1 + 0x15c) +
                         iVar11) + *(longlong *)(param_1 + 0xd2f8)), *pbVar5 < param_5)))) {
    *pbVar5 = param_5;
  }
  return;
}


