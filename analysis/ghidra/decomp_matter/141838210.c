
void FUN_141838210(longlong param_1,uint param_2,uint param_3,int *param_4,int *param_5)

{
  undefined4 uVar1;
  undefined1 uVar2;
  undefined2 uVar3;
  longlong lVar4;
  code *pcVar5;
  uint uVar6;
  uint uVar7;
  uint uVar8;
  uint uVar9;
  int iVar10;
  byte *pbVar11;
  uint uVar12;
  uint uVar13;
  uint uVar14;
  ulonglong uVar15;
  int iVar16;
  int iVar17;
  int iVar18;
  ulonglong uVar19;
  char cVar20;
  
  uVar15 = (ulonglong)param_2;
  uVar19 = (ulonglong)param_3;
  if (*(uint *)(param_1 + 0xd1b8) <= param_3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1b8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd1c0);
  if (*(uint *)(param_1 + 0xd1b8) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd1b8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar2 = *(undefined1 *)(*(longlong *)(param_1 + 0xd1c0) + uVar15);
  *(undefined1 *)(*(longlong *)(param_1 + 0xd1c0) + uVar15) = *(undefined1 *)(uVar19 + lVar4);
  *(undefined1 *)(uVar19 + lVar4) = uVar2;
  if (*(uint *)(param_1 + 0xd1c8) <= param_3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1c8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd1d0);
  if (*(uint *)(param_1 + 0xd1c8) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd1c8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar2 = *(undefined1 *)(*(longlong *)(param_1 + 0xd1d0) + uVar15);
  *(undefined1 *)(*(longlong *)(param_1 + 0xd1d0) + uVar15) = *(undefined1 *)(uVar19 + lVar4);
  *(undefined1 *)(uVar19 + lVar4) = uVar2;
  if (*(uint *)(param_1 + 0xd1d8) <= param_3) {
    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1d8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd1e0);
  if (*(uint *)(param_1 + 0xd1d8) <= param_2) {
    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd1d8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar1 = *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + uVar15 * 4);
  *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + uVar15 * 4) =
       *(undefined4 *)(lVar4 + uVar19 * 4);
  *(undefined4 *)(lVar4 + uVar19 * 4) = uVar1;
  if (*(uint *)(param_1 + 0xd1e8) <= param_3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1e8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd1f0);
  if (*(uint *)(param_1 + 0xd1e8) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd1e8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar2 = *(undefined1 *)(*(longlong *)(param_1 + 0xd1f0) + uVar15);
  *(undefined1 *)(*(longlong *)(param_1 + 0xd1f0) + uVar15) = *(undefined1 *)(uVar19 + lVar4);
  *(undefined1 *)(uVar19 + lVar4) = uVar2;
  if (*(uint *)(param_1 + 0xd1f8) <= param_3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1f8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd200);
  if (*(uint *)(param_1 + 0xd1f8) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd1f8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar2 = *(undefined1 *)(*(longlong *)(param_1 + 0xd200) + uVar15);
  *(undefined1 *)(*(longlong *)(param_1 + 0xd200) + uVar15) = *(undefined1 *)(uVar19 + lVar4);
  *(undefined1 *)(uVar19 + lVar4) = uVar2;
  if (*(uint *)(param_1 + 0xd208) <= param_3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd208),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd210);
  if (*(uint *)(param_1 + 0xd208) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd208),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar2 = *(undefined1 *)(*(longlong *)(param_1 + 0xd210) + uVar15);
  *(undefined1 *)(*(longlong *)(param_1 + 0xd210) + uVar15) = *(undefined1 *)(uVar19 + lVar4);
  *(undefined1 *)(uVar19 + lVar4) = uVar2;
  if (*(uint *)(param_1 + 0xd218) <= param_3) {
    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd218),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd220);
  if (*(uint *)(param_1 + 0xd218) <= param_2) {
    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd218),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar3 = *(undefined2 *)(*(longlong *)(param_1 + 0xd220) + uVar15 * 2);
  *(undefined2 *)(*(longlong *)(param_1 + 0xd220) + uVar15 * 2) =
       *(undefined2 *)(lVar4 + uVar19 * 2);
  *(undefined2 *)(lVar4 + uVar19 * 2) = uVar3;
  if (*(uint *)(param_1 + 0xd228) <= param_3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd228),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd230);
  if (*(uint *)(param_1 + 0xd228) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd228),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar2 = *(undefined1 *)(*(longlong *)(param_1 + 0xd230) + uVar15);
  *(undefined1 *)(*(longlong *)(param_1 + 0xd230) + uVar15) = *(undefined1 *)(uVar19 + lVar4);
  *(undefined1 *)(uVar19 + lVar4) = uVar2;
  if (*(uint *)(param_1 + 0xd238) <= param_3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd238),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd240);
  if (*(uint *)(param_1 + 0xd238) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd238),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar2 = *(undefined1 *)(*(longlong *)(param_1 + 0xd240) + uVar15);
  *(undefined1 *)(*(longlong *)(param_1 + 0xd240) + uVar15) = *(undefined1 *)(uVar19 + lVar4);
  *(undefined1 *)(uVar19 + lVar4) = uVar2;
  if (*(uint *)(param_1 + 0xd258) <= param_3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd258),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar4 = *(longlong *)(param_1 + 0xd260);
  if (*(uint *)(param_1 + 0xd258) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd258),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  uVar2 = *(undefined1 *)(*(longlong *)(param_1 + 0xd260) + uVar15);
  *(undefined1 *)(*(longlong *)(param_1 + 0xd260) + uVar15) = *(undefined1 *)(uVar19 + lVar4);
  *(undefined1 *)(uVar19 + lVar4) = uVar2;
  cVar20 = (char)*(uint *)(param_1 + 0xd360) + (char)(*(uint *)(param_1 + 0xd360) / 0xff) + '\x01';
  if (*(uint *)(param_1 + 0xd268) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd268),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  *(char *)(uVar15 + *(longlong *)(param_1 + 0xd270)) = cVar20;
  if (*(uint *)(param_1 + 0xd268) <= param_3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd268),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  *(char *)(uVar19 + *(longlong *)(param_1 + 0xd270)) = cVar20;
  if (*(uint *)(param_1 + 0xd1c8) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd1c8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  if (*(char *)(uVar15 + *(longlong *)(param_1 + 0xd1d0)) == '\0') {
    if (*(uint *)(param_1 + 0xd1c8) <= param_3) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1c8),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    if (*(char *)(uVar19 + *(longlong *)(param_1 + 0xd1d0)) != '\0') goto LAB_141838c27;
  }
  else {
LAB_141838c27:
    if (*(longlong *)(param_1 + 0xd320) != 0) {
      if (*(uint *)(param_1 + 0xd1c8) <= param_2) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,*(uint *)(param_1 + 0xd1c8),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      FUN_1418749e0(*(longlong *)(param_1 + 0xd320),*param_4,param_4[1],param_4[2],
                    *(undefined1 *)(*(longlong *)(param_1 + 0xd1d0) + uVar15));
      if (*(uint *)(param_1 + 0xd1c8) <= param_3) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0xd1c8),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      FUN_1418749e0(*(undefined8 *)(param_1 + 0xd320),*param_5,param_5[1],param_5[2],
                    *(undefined1 *)(uVar19 + *(longlong *)(param_1 + 0xd1d0)));
    }
    if (*(longlong *)(param_1 + 0xd340) != 0) {
      *(undefined1 *)
       ((ulonglong)
        (uint)((param_4[2] / *(int *)(param_1 + 0xd328)) * *(int *)(param_1 + 0xd32c) +
              *param_4 / *(int *)(param_1 + 0xd328)) + *(longlong *)(param_1 + 0xd338)) = 1;
    }
    if (*(longlong *)(param_1 + 0xd340) != 0) {
      *(undefined1 *)
       ((ulonglong)
        (uint)((param_5[2] / *(int *)(param_1 + 0xd328)) * *(int *)(param_1 + 0xd32c) +
              *param_5 / *(int *)(param_1 + 0xd328)) + *(longlong *)(param_1 + 0xd338)) = 1;
    }
  }
  if (*(longlong *)(param_1 + 0xd340) != 0) {
    *(undefined1 *)
     ((ulonglong)
      (uint)((param_4[2] / *(int *)(param_1 + 0xd328)) * *(int *)(param_1 + 0xd32c) +
            *param_4 / *(int *)(param_1 + 0xd328)) + *(longlong *)(param_1 + 0xd340)) = 1;
  }
  if (*(longlong *)(param_1 + 0xd340) != 0) {
    *(undefined1 *)
     ((ulonglong)
      (uint)((param_5[2] / *(int *)(param_1 + 0xd328)) * *(int *)(param_1 + 0xd32c) +
            *param_5 / *(int *)(param_1 + 0xd328)) + *(longlong *)(param_1 + 0xd340)) = 1;
  }
  FUN_141839410(param_1,*param_4,param_4[1],param_4[2],0x28);
  uVar12 = *param_5 >> 0x1f & 0xf;
  uVar6 = *param_5 + uVar12;
  uVar7 = uVar6 & 0xf;
  iVar18 = (int)uVar6 >> 4;
  uVar13 = param_5[1] >> 0x1f & 0xf;
  uVar6 = param_5[1] + uVar13;
  uVar8 = uVar6 & 0xf;
  iVar16 = (int)uVar6 >> 4;
  uVar14 = param_5[2] >> 0x1f & 0xf;
  uVar6 = param_5[2] + uVar14;
  uVar9 = uVar6 & 0xf;
  iVar17 = (int)uVar6 >> 4;
  if ((((-1 < iVar18) && (-1 < iVar16)) && (-1 < iVar17)) &&
     (((iVar18 < *(int *)(param_1 + 0x15c) && (iVar16 < *(int *)(param_1 + 0x160))) &&
      ((iVar17 < *(int *)(param_1 + 0x164) &&
       (pbVar11 = (byte *)((longlong)
                           ((*(int *)(param_1 + 0x164) * iVar16 + iVar17) *
                            *(int *)(param_1 + 0x15c) + iVar18) + *(longlong *)(param_1 + 0xd2f8)),
       *pbVar11 < 0x28)))))) {
    *pbVar11 = 0x28;
  }
  if (uVar7 == uVar12) {
    iVar10 = iVar18 + -1;
LAB_1418394cd:
    if (((-1 < iVar10) && (-1 < iVar16)) &&
       ((-1 < iVar17 &&
        ((((iVar10 < *(int *)(param_1 + 0x15c) && (iVar16 < *(int *)(param_1 + 0x160))) &&
          (iVar17 < *(int *)(param_1 + 0x164))) &&
         (pbVar11 = (byte *)((longlong)
                             ((*(int *)(param_1 + 0x164) * iVar16 + iVar17) *
                              *(int *)(param_1 + 0x15c) + iVar10) + *(longlong *)(param_1 + 0xd2f8))
         , *pbVar11 < 0x28)))))) {
      *pbVar11 = 0x28;
    }
  }
  else if (uVar7 - uVar12 == 0xf) {
    iVar10 = iVar18 + 1;
    goto LAB_1418394cd;
  }
  if (uVar8 == uVar13) {
    iVar10 = iVar16 + -1;
  }
  else {
    if (uVar8 - uVar13 != 0xf) goto LAB_14183957b;
    iVar10 = iVar16 + 1;
  }
  if (((((-1 < iVar18) && (-1 < iVar10)) &&
       ((-1 < iVar17 &&
        ((iVar18 < *(int *)(param_1 + 0x15c) && (iVar10 < *(int *)(param_1 + 0x160))))))) &&
      (iVar17 < *(int *)(param_1 + 0x164))) &&
     (pbVar11 = (byte *)((longlong)
                         ((*(int *)(param_1 + 0x164) * iVar10 + iVar17) * *(int *)(param_1 + 0x15c)
                         + iVar18) + *(longlong *)(param_1 + 0xd2f8)), *pbVar11 < 0x28)) {
    *pbVar11 = 0x28;
  }
LAB_14183957b:
  if (uVar9 == uVar14) {
    iVar17 = iVar17 + -1;
  }
  else {
    if (uVar9 - uVar14 != 0xf) {
      return;
    }
    iVar17 = iVar17 + 1;
  }
  if (((((-1 < iVar18) && (-1 < iVar16)) && (-1 < iVar17)) &&
      ((iVar18 < *(int *)(param_1 + 0x15c) && (iVar16 < *(int *)(param_1 + 0x160))))) &&
     ((iVar17 < *(int *)(param_1 + 0x164) &&
      (pbVar11 = (byte *)((longlong)
                          ((*(int *)(param_1 + 0x164) * iVar16 + iVar17) * *(int *)(param_1 + 0x15c)
                          + iVar18) + *(longlong *)(param_1 + 0xd2f8)), *pbVar11 < 0x28)))) {
    *pbVar11 = 0x28;
  }
  return;
}


