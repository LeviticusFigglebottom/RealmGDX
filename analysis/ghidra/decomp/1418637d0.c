
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418637d0(code *param_1,longlong *param_2,uint param_3,int *param_4,undefined8 *param_5,
                  longlong param_6)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined4 uVar4;
  longlong lVar5;
  int iVar6;
  longlong lVar7;
  undefined4 *puVar8;
  int iVar9;
  undefined4 *puVar10;
  undefined4 *puVar11;
  undefined4 uVar12;
  undefined4 uVar13;
  undefined1 auStack_c8 [32];
  undefined8 uStack_a8;
  undefined *puStack_a0;
  undefined *puStack_98;
  undefined *puStack_90;
  undefined1 uStack_88;
  undefined1 uStack_80;
  longlong lStack_78;
  code *pcStack_70;
  int aiStack_68 [2];
  int iStack_60;
  int iStack_5c;
  int iStack_58;
  int iStack_54;
  ulonglong uStack_50;
  
  uStack_50 = _DAT_1492dbf00 ^ (ulonglong)auStack_c8;
  lStack_78 = param_6;
  pcStack_70 = param_1;
  if (3 < param_3) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 3;
    goto FUN_141863b6d;
  }
  lVar5 = *(longlong *)(param_6 + 8);
  iVar6 = 0;
  iVar9 = 3 - param_3;
  if (lVar5 != 0) {
    iVar6 = (int)*(undefined8 *)(lVar5 + -8);
  }
  if (iVar6 < iVar9) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 3;
    goto FUN_141863b6d;
  }
  if ((int)param_3 < 1) {
    iVar3 = (iVar6 - param_3) - iVar9;
    lVar7 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar5 == 0) goto LAB_14186396d;
    }
    else {
      if (lVar5 == 0) {
LAB_14186396d:
        uStack_a8 = 0;
        goto LAB_1418638df;
      }
      if (lVar7 < *(longlong *)(lVar5 + -8)) {
        lVar5 = *(longlong *)(param_6 + 8);
        puVar10 = (undefined4 *)(lVar5 + lVar7 * 0x18);
        goto LAB_141863940;
      }
    }
    uStack_a8 = *(undefined8 *)(lVar5 + -8);
LAB_1418638df:
    uStack_80 = 1;
    uStack_88 = 0;
    puStack_90 = &UNK_14592c57b;
    puStack_98 = &UNK_14592f1f0;
    puStack_a0 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar10 = (undefined4 *)*param_2;
  if (1 < (int)param_3) {
    puVar11 = (undefined4 *)param_2[1];
    if (2 < (int)param_3) {
      puVar8 = (undefined4 *)param_2[2];
LAB_141863a56:
      *(undefined4 *)param_5 = 0;
      cVar2 = func_0x000144db8840(*puVar8,2);
      if (cVar2 == '\0') {
        *(undefined4 *)param_5 = 2;
        *(undefined4 *)((longlong)param_5 + 4) = 2;
        *(undefined4 *)(param_5 + 1) = 2;
      }
      uVar4 = func_0x000144db73e0(puVar8);
      cVar2 = func_0x000144db8840(*puVar11,3);
      if (cVar2 == '\0') {
        *(undefined4 *)param_5 = 2;
        *(undefined4 *)((longlong)param_5 + 4) = 1;
        *(undefined4 *)(param_5 + 1) = 3;
      }
      uVar12 = FUN_144db7460(puVar11);
      cVar2 = func_0x000144db8840(*puVar10,3);
      if (cVar2 == '\0') {
        *param_5 = 2;
        *(undefined4 *)(param_5 + 1) = 3;
      }
      uVar13 = FUN_144db7460(puVar10);
      uVar4 = (*pcStack_70)(uVar13,uVar12,uVar4);
      func_0x000144db4910(aiStack_68,uVar4);
      if (param_4 != aiStack_68) {
        if ((&UNK_14592c548)[*param_4] != '\0') {
          FUN_144db7760(param_4);
        }
        *param_4 = aiStack_68[0];
        aiStack_68[0] = 0;
        param_4[2] = iStack_60;
        param_4[3] = iStack_5c;
        param_4[4] = iStack_58;
        param_4[5] = iStack_54;
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
FUN_141863b6d:
      FUN_14588fce0(uStack_50 ^ (ulonglong)auStack_c8);
      return;
    }
LAB_1418639df:
    iVar6 = ((iVar6 - param_3) - iVar9) + 2;
    lVar7 = (longlong)iVar6;
    if (iVar6 < 0) {
LAB_1418639f7:
      if (lVar5 != 0) {
        uStack_a8 = *(undefined8 *)(lVar5 + -8);
        goto LAB_141863a05;
      }
    }
    else if (lVar5 != 0) {
      if (lVar7 < *(longlong *)(lVar5 + -8)) {
        puVar8 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar7 * 0x18);
        goto LAB_141863a56;
      }
      goto LAB_1418639f7;
    }
    uStack_a8 = 0;
LAB_141863a05:
    uStack_80 = 1;
    uStack_88 = 0;
    puStack_90 = &UNK_14592c57b;
    puStack_98 = &UNK_14592f1f0;
    puStack_a0 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141863940:
  iVar3 = ((iVar6 - param_3) - iVar9) + 1;
  lVar7 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_14186395a:
    if (lVar5 != 0) {
      uStack_a8 = *(undefined8 *)(lVar5 + -8);
      goto LAB_141863979;
    }
  }
  else if (lVar5 != 0) {
    if (lVar7 < *(longlong *)(lVar5 + -8)) {
      lVar5 = *(longlong *)(param_6 + 8);
      puVar11 = (undefined4 *)(lVar5 + lVar7 * 0x18);
      goto LAB_1418639df;
    }
    goto LAB_14186395a;
  }
  uStack_a8 = 0;
LAB_141863979:
  uStack_80 = 1;
  uStack_88 = 0;
  puStack_90 = &UNK_14592c57b;
  puStack_98 = &UNK_14592f1f0;
  puStack_a0 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


