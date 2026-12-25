
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418317e0(longlong param_1,uint param_2,int param_3,undefined1 param_4,char param_5)

{
  uint *puVar1;
  char cVar2;
  ulonglong uVar3;
  code *pcVar4;
  bool bVar5;
  bool bVar6;
  short sVar7;
  uint uVar8;
  int iVar9;
  uint uVar10;
  uint uVar11;
  int iVar12;
  byte *pbVar13;
  int iVar14;
  int iVar15;
  uint uVar16;
  uint uVar17;
  uint uVar18;
  longlong lVar19;
  ulonglong uVar20;
  undefined2 uVar21;
  float fVar22;
  undefined4 uVar23;
  undefined8 in_stack_ffffffffffffff88;
  undefined4 uVar24;
  
  uVar24 = (undefined4)((ulonglong)in_stack_ffffffffffffff88 >> 0x20);
  uVar11 = *(uint *)(param_1 + 0x150);
  uVar20 = (ulonglong)param_2;
  uVar3 = (ulonglong)param_2 % (ulonglong)uVar11;
  iVar14 = (int)uVar3;
  uVar8 = param_2 / (*(uint *)(param_1 + 0x158) * uVar11);
  uVar10 = *(uint *)(param_1 + 0xd1b8);
  iVar15 = (int)(((ulonglong)param_2 / (ulonglong)uVar11) % (ulonglong)*(uint *)(param_1 + 0x158));
  if (uVar10 <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,param_2,uVar10,&UNK_14592f1f8,&UNK_14592f2a0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  cVar2 = *(char *)((ulonglong)*(byte *)(uVar20 + *(longlong *)(param_1 + 0xd1c0)) * 0xd0 + 0x180 +
                   param_1);
  if (cVar2 == '\x02') {
LAB_14183194a:
    bVar5 = true;
  }
  else {
    if (cVar2 == '\x03') {
      if (uVar10 <= param_2) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,uVar10,&UNK_14592f1f8,&UNK_14592f2a0
                      ,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
      if (*(char *)(uVar20 + *(longlong *)(param_1 + 0xd1c0)) != '\0') goto LAB_14183194a;
    }
    bVar5 = false;
  }
  if (param_3 < 0) {
    param_3 = 0;
  }
  else {
    iVar9 = *(int *)(param_1 + 0xd178) + -1;
    if (iVar9 < param_3) {
      param_3 = iVar9;
    }
  }
  lVar19 = (longlong)param_3 * 0xd0 + param_1;
  if (uVar10 <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,uVar10,&UNK_14592f1f8,&UNK_14592f2a0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  *(char *)(uVar20 + *(longlong *)(param_1 + 0xd1c0)) = (char)param_3;
  if (*(uint *)(param_1 + 0xd238) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0xd238),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  *(undefined1 *)(uVar20 + *(longlong *)(param_1 + 0xd240)) = param_4;
  if (*(uint *)(param_1 + 0xd228) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0xd228),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  pbVar13 = (byte *)(*(longlong *)(param_1 + 0xd230) + uVar20);
  *pbVar13 = *pbVar13 & 2;
  if (*(char *)(lVar19 + 0x180) != '\0') {
    if (*(uint *)(param_1 + 0xd228) <= param_2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0xd228),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar4 = (code *)swi(3);
      (*pcVar4)();
      return;
    }
    pbVar13 = (byte *)(*(longlong *)(param_1 + 0xd230) + uVar20);
    *pbVar13 = *pbVar13 & 0xfd;
  }
  if ((param_5 == '\0') ||
     (sVar7 = func_0x0001458bb210(*(undefined4 *)(lVar19 + 0x198)), sVar7 != 2)) {
    sVar7 = func_0x0001458bb210(*(undefined4 *)(lVar19 + 0x198));
    if (sVar7 == 2) {
      uVar23 = *(undefined4 *)(param_1 + 0x16c);
    }
    else {
      uVar23 = *(undefined4 *)(lVar19 + 0x198);
    }
    if (*(uint *)(param_1 + 0xd1d8) <= param_2) {
      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0xd1d8),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar4 = (code *)swi(3);
      (*pcVar4)();
      return;
    }
    *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + uVar20 * 4) = uVar23;
  }
  if (*(uint *)(param_1 + 0xd208) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0xd208),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  *(undefined1 *)(uVar20 + *(longlong *)(param_1 + 0xd210)) = 0xff;
  if (*(float *)(lVar19 + 0x210) <= 0.0) {
    uVar21 = 0;
  }
  else {
    uVar11 = (*(int *)(param_1 + 0xd360) + iVar15) * 0x4f9ffb7 ^ iVar14 * 0x466f45d ^
             uVar8 * 0x127409f;
    uVar11 = (uVar11 >> 0xd ^ uVar11) * 0x5bd1e995;
    fVar22 = (((float)((uVar11 >> 0xf ^ uVar11) & 0xff) / _DAT_14593704c) * _DAT_146008c34 +
             _DAT_145e776b0) * *(float *)(lVar19 + 0x210) * _DAT_145dd42f0;
    if (_DAT_145e72bdc <= fVar22) {
      fVar22 = _DAT_145e72bdc;
    }
    uVar21 = (undefined2)(int)fVar22;
  }
  if (*(uint *)(param_1 + 0xd218) <= param_2) {
    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0xd218),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  *(undefined2 *)(*(longlong *)(param_1 + 0xd220) + uVar20 * 2) = uVar21;
  if (*(uint *)(param_1 + 0xd258) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0xd258),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  *(undefined1 *)(uVar20 + *(longlong *)(param_1 + 0xd260)) = 0;
  if ((*(char *)(lVar19 + 0x180) == '\x03') || (*(char *)(lVar19 + 0x180) == '\x02')) {
    if (*(uint *)(param_1 + 0xd1e8) <= param_2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0xd1e8),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar4 = (code *)swi(3);
      (*pcVar4)();
      return;
    }
    *(undefined1 *)(uVar20 + *(longlong *)(param_1 + 0xd1f0)) = 0;
    if (*(uint *)(param_1 + 0xd1f8) <= param_2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0xd1f8),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar4 = (code *)swi(3);
      (*pcVar4)();
      return;
    }
    *(undefined1 *)(uVar20 + *(longlong *)(param_1 + 0xd200)) = 0;
  }
  if (0.0 < *(float *)(lVar19 + 0x1e4)) {
    iVar9 = func_0x000145890af0(param_1 + 0xd298);
    if (iVar9 != 0) {
      FUN_145890e98(5);
      pcVar4 = (code *)swi(3);
      (*pcVar4)();
      return;
    }
    if (*(int *)(param_1 + 0xd2e4) == 0x7fffffff) {
      *(undefined4 *)(param_1 + 0xd2e4) = 0x7ffffffe;
      FUN_145890e98(6);
      pcVar4 = (code *)swi(3);
      (*pcVar4)();
      return;
    }
    puVar1 = (uint *)(param_1 + 0xd288);
    uVar11 = *puVar1;
    if (uVar11 == *(uint *)(param_1 + 0xd28c)) {
      FUN_140141bf0(puVar1,uVar11 + 1);
      uVar11 = *puVar1;
      *puVar1 = uVar11 + 1;
      *(uint *)(*(longlong *)(param_1 + 0xd290) + (ulonglong)uVar11 * 4) = param_2;
    }
    else {
      *puVar1 = uVar11 + 1;
      *(uint *)(*(longlong *)(param_1 + 0xd290) + (ulonglong)uVar11 * 4) = param_2;
    }
    FUN_145890b1c(param_1 + 0xd298);
  }
  if ((*(char *)(lVar19 + 0x180) == '\x02') ||
     ((*(char *)(lVar19 + 0x180) == '\x03' && (param_3 != 0)))) {
    bVar6 = true;
  }
  else {
    bVar6 = false;
  }
  if (((bVar5) || (bVar6)) && (*(longlong *)(param_1 + 0xd340) != 0)) {
    *(undefined1 *)
     ((ulonglong)
      (uint)((iVar15 / *(int *)(param_1 + 0xd328)) * *(int *)(param_1 + 0xd32c) +
            iVar14 / *(int *)(param_1 + 0xd328)) + *(longlong *)(param_1 + 0xd340)) = 1;
  }
  FUN_141830a20(param_1,param_2,uVar3,uVar8,CONCAT44(uVar24,iVar15));
  uVar16 = iVar14 >> 0x1f & 0xf;
  uVar11 = iVar14 + uVar16 & 0xf;
  iVar9 = (int)(iVar14 + uVar16) >> 4;
  uVar17 = (int)uVar8 >> 0x1f & 0xf;
  uVar10 = uVar8 + uVar17 & 0xf;
  iVar14 = (int)(uVar8 + uVar17) >> 4;
  uVar18 = iVar15 >> 0x1f & 0xf;
  uVar8 = iVar15 + uVar18 & 0xf;
  iVar15 = (int)(iVar15 + uVar18) >> 4;
  if ((((-1 < iVar9) && (-1 < iVar14)) &&
      ((-1 < iVar15 && ((iVar9 < *(int *)(param_1 + 0x15c) && (iVar14 < *(int *)(param_1 + 0x160))))
       ))) && ((iVar15 < *(int *)(param_1 + 0x164) &&
               (pbVar13 = (byte *)((longlong)
                                   ((*(int *)(param_1 + 0x164) * iVar14 + iVar15) *
                                    *(int *)(param_1 + 0x15c) + iVar9) +
                                  *(longlong *)(param_1 + 0xd2f8)), *pbVar13 < 0x28)))) {
    *pbVar13 = 0x28;
  }
  if (uVar11 == uVar16) {
    iVar12 = iVar9 + -1;
LAB_1418394cd:
    if (((((-1 < iVar12) && (-1 < iVar14)) && (-1 < iVar15)) &&
        ((iVar12 < *(int *)(param_1 + 0x15c) && (iVar14 < *(int *)(param_1 + 0x160))))) &&
       ((iVar15 < *(int *)(param_1 + 0x164) &&
        (pbVar13 = (byte *)((longlong)
                            ((*(int *)(param_1 + 0x164) * iVar14 + iVar15) *
                             *(int *)(param_1 + 0x15c) + iVar12) + *(longlong *)(param_1 + 0xd2f8)),
        *pbVar13 < 0x28)))) {
      *pbVar13 = 0x28;
    }
  }
  else if (uVar11 - uVar16 == 0xf) {
    iVar12 = iVar9 + 1;
    goto LAB_1418394cd;
  }
  if (uVar10 == uVar17) {
    iVar12 = iVar14 + -1;
  }
  else {
    if (uVar10 - uVar17 != 0xf) goto LAB_14183957b;
    iVar12 = iVar14 + 1;
  }
  if (((-1 < iVar9) && (-1 < iVar12)) &&
     (((-1 < iVar15 &&
       (((iVar9 < *(int *)(param_1 + 0x15c) && (iVar12 < *(int *)(param_1 + 0x160))) &&
        (iVar15 < *(int *)(param_1 + 0x164))))) &&
      (pbVar13 = (byte *)((longlong)
                          ((*(int *)(param_1 + 0x164) * iVar12 + iVar15) * *(int *)(param_1 + 0x15c)
                          + iVar9) + *(longlong *)(param_1 + 0xd2f8)), *pbVar13 < 0x28)))) {
    *pbVar13 = 0x28;
  }
LAB_14183957b:
  if (uVar8 == uVar18) {
    iVar15 = iVar15 + -1;
  }
  else {
    if (uVar8 - uVar18 != 0xf) {
      return;
    }
    iVar15 = iVar15 + 1;
  }
  if ((((-1 < iVar9) && (-1 < iVar14)) &&
      ((-1 < iVar15 && ((iVar9 < *(int *)(param_1 + 0x15c) && (iVar14 < *(int *)(param_1 + 0x160))))
       ))) && ((iVar15 < *(int *)(param_1 + 0x164) &&
               (pbVar13 = (byte *)((longlong)
                                   ((*(int *)(param_1 + 0x164) * iVar14 + iVar15) *
                                    *(int *)(param_1 + 0x15c) + iVar9) +
                                  *(longlong *)(param_1 + 0xd2f8)), *pbVar13 < 0x28)))) {
    *pbVar13 = 0x28;
  }
  return;
}


