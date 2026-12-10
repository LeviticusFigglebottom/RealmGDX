
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14183180f(longlong param_1,uint param_2)

{
  uint *puVar1;
  char cVar2;
  ulonglong uVar3;
  ulonglong uVar4;
  code *pcVar5;
  bool bVar6;
  bool bVar7;
  short sVar8;
  int iVar9;
  uint uVar10;
  uint uVar11;
  uint uVar12;
  int iVar13;
  byte *pbVar14;
  int iVar15;
  uint uVar16;
  uint uVar17;
  uint uVar18;
  ulonglong uVar19;
  longlong lVar20;
  ulonglong unaff_RSI;
  int iVar21;
  uint in_R10D;
  uint in_R11D;
  undefined1 unaff_R14B;
  undefined2 uVar22;
  int unaff_R15D;
  float fVar23;
  undefined4 uVar24;
  undefined8 in_stack_00000020;
  undefined4 uVar25;
  int iStack00000000000000b8;
  char in_stack_000000c0;
  
  uVar25 = (undefined4)((ulonglong)in_stack_00000020 >> 0x20);
  uVar10 = (uint)unaff_RSI;
  uVar19 = (ulonglong)param_2 << 0x20 | unaff_RSI & 0xffffffff;
  uVar4 = uVar19 % (ulonglong)in_R10D;
  iVar15 = (int)uVar4;
  uVar3 = (unaff_RSI & 0xffffffff) / (ulonglong)(in_R11D * in_R10D);
  uVar12 = *(uint *)(param_1 + 0xd1b8);
  iVar21 = (int)uVar3;
  iStack00000000000000b8 = (int)((uVar19 / in_R10D & 0xffffffff) % (ulonglong)in_R11D);
  uVar19 = unaff_RSI & 0xffffffff;
  if (uVar12 <= uVar10) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,unaff_RSI & 0xffffffff,uVar12);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  cVar2 = *(char *)((ulonglong)*(byte *)(unaff_RSI + *(longlong *)(param_1 + 0xd1c0)) * 0xd0 + 0x180
                   + param_1);
  if (cVar2 == '\x02') {
LAB_14183194a:
    bVar6 = true;
  }
  else {
    if (cVar2 == '\x03') {
      if (uVar12 <= uVar10) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,uVar12);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      if (*(char *)(unaff_RSI + *(longlong *)(param_1 + 0xd1c0)) != '\0') goto LAB_14183194a;
    }
    bVar6 = false;
  }
  if (unaff_R15D < 0) {
    unaff_R15D = 0;
  }
  else {
    iVar9 = *(int *)(param_1 + 0xd178) + -1;
    if (iVar9 < unaff_R15D) {
      unaff_R15D = iVar9;
    }
  }
  lVar20 = (longlong)unaff_R15D * 0xd0 + param_1;
  if (uVar12 <= uVar10) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,uVar12);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  *(char *)(unaff_RSI + *(longlong *)(param_1 + 0xd1c0)) = (char)unaff_R15D;
  if (*(uint *)(param_1 + 0xd238) <= uVar10) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd238));
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  *(undefined1 *)(unaff_RSI + *(longlong *)(param_1 + 0xd240)) = unaff_R14B;
  if (*(uint *)(param_1 + 0xd228) <= uVar10) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd228));
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  pbVar14 = (byte *)(*(longlong *)(param_1 + 0xd230) + unaff_RSI);
  *pbVar14 = *pbVar14 & 2;
  if (*(char *)(lVar20 + 0x180) != '\0') {
    if (*(uint *)(param_1 + 0xd228) <= uVar10) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd228));
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    pbVar14 = (byte *)(*(longlong *)(param_1 + 0xd230) + unaff_RSI);
    *pbVar14 = *pbVar14 & 0xfd;
  }
  if ((in_stack_000000c0 == '\0') ||
     (sVar8 = func_0x0001458bb210(*(undefined4 *)(lVar20 + 0x198)), sVar8 != 2)) {
    sVar8 = func_0x0001458bb210(*(undefined4 *)(lVar20 + 0x198));
    if (sVar8 == 2) {
      uVar24 = *(undefined4 *)(param_1 + 0x16c);
    }
    else {
      uVar24 = *(undefined4 *)(lVar20 + 0x198);
    }
    if (*(uint *)(param_1 + 0xd1d8) <= uVar10) {
      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1d8));
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + unaff_RSI * 4) = uVar24;
  }
  if (*(uint *)(param_1 + 0xd208) <= uVar10) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd208));
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  *(undefined1 *)(unaff_RSI + *(longlong *)(param_1 + 0xd210)) = 0xff;
  if (*(float *)(lVar20 + 0x210) <= 0.0) {
    uVar22 = 0;
  }
  else {
    uVar12 = (*(int *)(param_1 + 0xd360) + iStack00000000000000b8) * 0x4f9ffb7 ^ iVar15 * 0x466f45d
             ^ iVar21 * 0x127409f;
    uVar12 = (uVar12 >> 0xd ^ uVar12) * 0x5bd1e995;
    fVar23 = (((float)((uVar12 >> 0xf ^ uVar12) & 0xff) / _DAT_14593704c) * _DAT_146008c34 +
             _DAT_145e776b0) * *(float *)(lVar20 + 0x210) * _DAT_145dd42f0;
    if (_DAT_145e72bdc <= fVar23) {
      fVar23 = _DAT_145e72bdc;
    }
    uVar22 = (undefined2)(int)fVar23;
  }
  if (*(uint *)(param_1 + 0xd218) <= uVar10) {
    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd218));
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  *(undefined2 *)(*(longlong *)(param_1 + 0xd220) + unaff_RSI * 2) = uVar22;
  if (*(uint *)(param_1 + 0xd258) <= uVar10) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd258));
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  *(undefined1 *)(unaff_RSI + *(longlong *)(param_1 + 0xd260)) = 0;
  if ((*(char *)(lVar20 + 0x180) == '\x03') || (*(char *)(lVar20 + 0x180) == '\x02')) {
    if (*(uint *)(param_1 + 0xd1e8) <= uVar10) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1e8));
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    *(undefined1 *)(unaff_RSI + *(longlong *)(param_1 + 0xd1f0)) = 0;
    if (*(uint *)(param_1 + 0xd1f8) <= uVar10) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1f8));
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    *(undefined1 *)(unaff_RSI + *(longlong *)(param_1 + 0xd200)) = 0;
  }
  if (0.0 < *(float *)(lVar20 + 0x1e4)) {
    iVar9 = func_0x000145890af0(param_1 + 0xd298);
    if (iVar9 != 0) {
      FUN_145890e98(5);
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    if (*(int *)(param_1 + 0xd2e4) == 0x7fffffff) {
      *(undefined4 *)(param_1 + 0xd2e4) = 0x7ffffffe;
      FUN_145890e98(6);
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    puVar1 = (uint *)(param_1 + 0xd288);
    uVar12 = *puVar1;
    if (uVar12 == *(uint *)(param_1 + 0xd28c)) {
      FUN_140141bf0(puVar1,uVar12 + 1);
      uVar12 = *puVar1;
      *puVar1 = uVar12 + 1;
      *(uint *)(*(longlong *)(param_1 + 0xd290) + (ulonglong)uVar12 * 4) = uVar10;
    }
    else {
      *puVar1 = uVar12 + 1;
      *(uint *)(*(longlong *)(param_1 + 0xd290) + (ulonglong)uVar12 * 4) = uVar10;
    }
    FUN_145890b1c(param_1 + 0xd298);
  }
  if ((*(char *)(lVar20 + 0x180) == '\x02') ||
     ((*(char *)(lVar20 + 0x180) == '\x03' && (unaff_R15D != 0)))) {
    bVar7 = true;
  }
  else {
    bVar7 = false;
  }
  if (((bVar6) || (bVar7)) && (*(longlong *)(param_1 + 0xd340) != 0)) {
    *(undefined1 *)
     ((ulonglong)
      (uint)((iStack00000000000000b8 / *(int *)(param_1 + 0xd328)) * *(int *)(param_1 + 0xd32c) +
            iVar15 / *(int *)(param_1 + 0xd328)) + *(longlong *)(param_1 + 0xd340)) = 1;
  }
  FUN_141830a20(param_1,unaff_RSI & 0xffffffff,uVar4,uVar3,CONCAT44(uVar25,iStack00000000000000b8));
  uVar16 = iVar15 >> 0x1f & 0xf;
  uVar12 = iVar15 + uVar16 & 0xf;
  iVar9 = (int)(iVar15 + uVar16) >> 4;
  uVar17 = iVar21 >> 0x1f & 0xf;
  uVar10 = iVar21 + uVar17 & 0xf;
  iVar21 = (int)(iVar21 + uVar17) >> 4;
  uVar18 = iStack00000000000000b8 >> 0x1f & 0xf;
  uVar11 = iStack00000000000000b8 + uVar18 & 0xf;
  iVar15 = (int)(iStack00000000000000b8 + uVar18) >> 4;
  if ((((-1 < iVar9) && (-1 < iVar21)) &&
      ((-1 < iVar15 && ((iVar9 < *(int *)(param_1 + 0x15c) && (iVar21 < *(int *)(param_1 + 0x160))))
       ))) && ((iVar15 < *(int *)(param_1 + 0x164) &&
               (pbVar14 = (byte *)((longlong)
                                   ((*(int *)(param_1 + 0x164) * iVar21 + iVar15) *
                                    *(int *)(param_1 + 0x15c) + iVar9) +
                                  *(longlong *)(param_1 + 0xd2f8)), *pbVar14 < 0x28)))) {
    *pbVar14 = 0x28;
  }
  if (uVar12 == uVar16) {
    iVar13 = iVar9 + -1;
LAB_1418394cd:
    if (((((-1 < iVar13) && (-1 < iVar21)) && (-1 < iVar15)) &&
        ((iVar13 < *(int *)(param_1 + 0x15c) && (iVar21 < *(int *)(param_1 + 0x160))))) &&
       ((iVar15 < *(int *)(param_1 + 0x164) &&
        (pbVar14 = (byte *)((longlong)
                            ((*(int *)(param_1 + 0x164) * iVar21 + iVar15) *
                             *(int *)(param_1 + 0x15c) + iVar13) + *(longlong *)(param_1 + 0xd2f8)),
        *pbVar14 < 0x28)))) {
      *pbVar14 = 0x28;
    }
  }
  else if (uVar12 - uVar16 == 0xf) {
    iVar13 = iVar9 + 1;
    goto LAB_1418394cd;
  }
  if (uVar10 == uVar17) {
    iVar13 = iVar21 + -1;
  }
  else {
    if (uVar10 - uVar17 != 0xf) goto LAB_14183957b;
    iVar13 = iVar21 + 1;
  }
  if (((-1 < iVar9) && (-1 < iVar13)) &&
     (((-1 < iVar15 &&
       (((iVar9 < *(int *)(param_1 + 0x15c) && (iVar13 < *(int *)(param_1 + 0x160))) &&
        (iVar15 < *(int *)(param_1 + 0x164))))) &&
      (pbVar14 = (byte *)((longlong)
                          ((*(int *)(param_1 + 0x164) * iVar13 + iVar15) * *(int *)(param_1 + 0x15c)
                          + iVar9) + *(longlong *)(param_1 + 0xd2f8)), *pbVar14 < 0x28)))) {
    *pbVar14 = 0x28;
  }
LAB_14183957b:
  if (uVar11 == uVar18) {
    iVar15 = iVar15 + -1;
  }
  else {
    if (uVar11 - uVar18 != 0xf) {
      return;
    }
    iVar15 = iVar15 + 1;
  }
  if ((((-1 < iVar9) && (-1 < iVar21)) &&
      ((-1 < iVar15 && ((iVar9 < *(int *)(param_1 + 0x15c) && (iVar21 < *(int *)(param_1 + 0x160))))
       ))) && ((iVar15 < *(int *)(param_1 + 0x164) &&
               (pbVar14 = (byte *)((longlong)
                                   ((*(int *)(param_1 + 0x164) * iVar21 + iVar15) *
                                    *(int *)(param_1 + 0x15c) + iVar9) +
                                  *(longlong *)(param_1 + 0xd2f8)), *pbVar14 < 0x28)))) {
    *pbVar14 = 0x28;
  }
  return;
}


