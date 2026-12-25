
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

ulonglong FUN_14186aa40(longlong param_1,float *param_2)

{
  code *pcVar1;
  float fVar2;
  int iVar3;
  uint uVar4;
  int iVar5;
  uint uVar6;
  int iVar7;
  int iVar8;
  uint uVar9;
  float fVar10;
  ulonglong uVar11;
  undefined1 auVar12 [16];
  undefined1 auVar13 [16];
  undefined1 auVar14 [16];
  float fVar15;
  float fVar16;
  float fVar17;
  float fVar18;
  float fVar19;
  
  if (*(int *)(param_1 + 0x1d90) == 0) {
    return (ulonglong)(uint)_DAT_145937014;
  }
  uVar6 = 0;
  fVar16 = 0.0;
  fVar19 = *param_2 / _DAT_145dd4194 - _DAT_145d9473c;
  fVar17 = param_2[2] / _DAT_145dd4194 - _DAT_145d9473c;
  fVar18 = param_2[1] / _DAT_145dd4194 - _DAT_145d9473c;
  auVar12 = roundss(ZEXT816(0),ZEXT416((uint)fVar19),1);
  auVar14 = roundss(ZEXT816(0),ZEXT416((uint)fVar18),1);
  auVar13 = roundss(ZEXT816(0),ZEXT416((uint)fVar17),1);
  fVar17 = fVar17 - (float)(int)auVar13._0_4_;
  fVar18 = fVar18 - (float)(int)auVar14._0_4_;
  fVar19 = fVar19 - (float)(int)auVar12._0_4_;
  while( true ) {
    iVar7 = *(int *)(param_1 + 0x1d70) + -1;
    iVar5 = (uVar6 & 1) + (int)auVar12._0_4_;
    if (iVar5 < 0) {
      iVar5 = 0;
    }
    else if (iVar7 < iVar5) {
      iVar5 = iVar7;
    }
    uVar4 = uVar6 >> 1 & 1;
    iVar7 = uVar4 + (int)auVar14._0_4_;
    if (iVar7 < 0) {
      iVar7 = 0;
    }
    else {
      iVar3 = *(int *)(param_1 + 0x1d74) + -1;
      if (iVar3 < iVar7) {
        iVar7 = iVar3;
      }
    }
    uVar9 = uVar6 >> 2 & 1;
    iVar3 = *(int *)(param_1 + 0x1d78) + -1;
    iVar8 = uVar9 + (int)auVar13._0_4_;
    if (iVar8 < 0) {
      iVar8 = 0;
    }
    else if (iVar3 < iVar8) {
      iVar8 = iVar3;
    }
    fVar2 = fVar19;
    if ((uVar6 & 1) == 0) {
      fVar2 = _DAT_145937014 - fVar19;
    }
    if (uVar4 == 0) {
      fVar15 = _DAT_145937014 - fVar18;
    }
    else {
      fVar15 = fVar18;
    }
    if (uVar9 == 0) {
      fVar10 = _DAT_145937014 - fVar17;
    }
    else {
      fVar10 = fVar17;
    }
    uVar4 = (*(int *)(param_1 + 0x1d78) * iVar7 + iVar8) * *(int *)(param_1 + 0x1d70) + iVar5;
    if (*(uint *)(param_1 + 0x1d90) <= uVar4) break;
    uVar6 = uVar6 + 1;
    fVar16 = fVar16 + (float)*(byte *)(*(longlong *)(param_1 + 0x1d98) + (ulonglong)uVar4) *
                      fVar15 * fVar2 * fVar10;
    if (7 < (int)uVar6) {
      return (ulonglong)(uint)(fVar16 / _DAT_14593704c);
    }
  }
  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar4,*(uint *)(param_1 + 0x1d90),&UNK_14592f1f8,
                &UNK_14592f2a0,&UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  uVar11 = (*pcVar1)();
  return uVar11;
}


