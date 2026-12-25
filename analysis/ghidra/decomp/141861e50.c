
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141861e50(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,int *param_5,
                  undefined8 *param_6,longlong param_7)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined4 uVar4;
  undefined4 uVar5;
  undefined4 uVar6;
  longlong lVar7;
  int iVar8;
  longlong lVar9;
  undefined4 *puVar10;
  int iVar11;
  undefined4 *puVar12;
  undefined4 *puVar13;
  undefined1 auStack_c8 [32];
  undefined8 uStack_a8;
  undefined *puStack_a0;
  undefined *puStack_98;
  undefined *puStack_90;
  undefined1 uStack_88;
  undefined1 uStack_80;
  longlong lStack_78;
  undefined8 uStack_70;
  code *pcStack_68;
  int aiStack_60 [2];
  int iStack_58;
  int iStack_54;
  int iStack_50;
  int iStack_4c;
  ulonglong uStack_48;
  
  uStack_48 = _DAT_1492dbf00 ^ (ulonglong)auStack_c8;
  lStack_78 = param_7;
  uStack_70 = param_1;
  pcStack_68 = param_2;
  if (3 < param_4) {
    *(undefined4 *)param_6 = 3;
    *(undefined4 *)(param_6 + 1) = 3;
    goto FUN_1418621ef;
  }
  lVar7 = *(longlong *)(param_7 + 8);
  iVar8 = 0;
  iVar11 = 3 - param_4;
  if (lVar7 != 0) {
    iVar8 = (int)*(undefined8 *)(lVar7 + -8);
  }
  if (iVar8 < iVar11) {
    *(undefined4 *)param_6 = 4;
    *(undefined4 *)(param_6 + 1) = 3;
    goto FUN_1418621ef;
  }
  if ((int)param_4 < 1) {
    iVar3 = (iVar8 - param_4) - iVar11;
    lVar9 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar7 == 0) goto LAB_141861ff2;
    }
    else {
      if (lVar7 == 0) {
LAB_141861ff2:
        uStack_a8 = 0;
        goto LAB_141861f64;
      }
      if (lVar9 < *(longlong *)(lVar7 + -8)) {
        lVar7 = *(longlong *)(param_7 + 8);
        puVar12 = (undefined4 *)(lVar7 + lVar9 * 0x18);
        goto LAB_141861fc5;
      }
    }
    uStack_a8 = *(undefined8 *)(lVar7 + -8);
LAB_141861f64:
    uStack_80 = 1;
    uStack_88 = 0;
    puStack_90 = &UNK_14592c57b;
    puStack_98 = &UNK_14592f1f0;
    puStack_a0 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar12 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar13 = (undefined4 *)param_3[1];
    if (2 < (int)param_4) {
      puVar10 = (undefined4 *)param_3[2];
LAB_1418620db:
      *(undefined4 *)param_6 = 0;
      cVar2 = func_0x000144db8840(*puVar10,2);
      if (cVar2 == '\0') {
        *(undefined4 *)param_6 = 2;
        *(undefined4 *)((longlong)param_6 + 4) = 2;
        *(undefined4 *)(param_6 + 1) = 2;
      }
      uVar4 = func_0x000144db73e0(puVar10);
      cVar2 = func_0x000144db8840(*puVar13,2);
      if (cVar2 == '\0') {
        *(undefined4 *)param_6 = 2;
        *(undefined4 *)((longlong)param_6 + 4) = 1;
        *(undefined4 *)(param_6 + 1) = 2;
      }
      uVar5 = func_0x000144db73e0(puVar13);
      cVar2 = func_0x000144db8840(*puVar12,2);
      if (cVar2 == '\0') {
        *param_6 = 2;
        *(undefined4 *)(param_6 + 1) = 2;
      }
      uVar6 = func_0x000144db73e0(puVar12);
      uVar4 = (*pcStack_68)(uStack_70,uVar6,uVar5,uVar4);
      func_0x000144db48d0(aiStack_60,uVar4);
      if (param_5 != aiStack_60) {
        if ((&UNK_14592c548)[*param_5] != '\0') {
          FUN_144db7760(param_5);
        }
        *param_5 = aiStack_60[0];
        aiStack_60[0] = 0;
        param_5[2] = iStack_58;
        param_5[3] = iStack_54;
        param_5[4] = iStack_50;
        param_5[5] = iStack_4c;
      }
      if ((&UNK_14592c548)[aiStack_60[0]] != '\0') {
        FUN_144db7760(aiStack_60);
      }
FUN_1418621ef:
      FUN_14588fce0(uStack_48 ^ (ulonglong)auStack_c8);
      return;
    }
LAB_141862064:
    iVar8 = ((iVar8 - param_4) - iVar11) + 2;
    lVar9 = (longlong)iVar8;
    if (iVar8 < 0) {
LAB_14186207c:
      if (lVar7 != 0) {
        uStack_a8 = *(undefined8 *)(lVar7 + -8);
        goto LAB_14186208a;
      }
    }
    else if (lVar7 != 0) {
      if (lVar9 < *(longlong *)(lVar7 + -8)) {
        puVar10 = (undefined4 *)(*(longlong *)(param_7 + 8) + lVar9 * 0x18);
        goto LAB_1418620db;
      }
      goto LAB_14186207c;
    }
    uStack_a8 = 0;
LAB_14186208a:
    uStack_80 = 1;
    uStack_88 = 0;
    puStack_90 = &UNK_14592c57b;
    puStack_98 = &UNK_14592f1f0;
    puStack_a0 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141861fc5:
  iVar3 = ((iVar8 - param_4) - iVar11) + 1;
  lVar9 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_141861fdf:
    if (lVar7 != 0) {
      uStack_a8 = *(undefined8 *)(lVar7 + -8);
      goto LAB_141861ffe;
    }
  }
  else if (lVar7 != 0) {
    if (lVar9 < *(longlong *)(lVar7 + -8)) {
      lVar7 = *(longlong *)(param_7 + 8);
      puVar13 = (undefined4 *)(lVar7 + lVar9 * 0x18);
      goto LAB_141862064;
    }
    goto LAB_141861fdf;
  }
  uStack_a8 = 0;
LAB_141861ffe:
  uStack_80 = 1;
  uStack_88 = 0;
  puStack_90 = &UNK_14592c57b;
  puStack_98 = &UNK_14592f1f0;
  puStack_a0 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


