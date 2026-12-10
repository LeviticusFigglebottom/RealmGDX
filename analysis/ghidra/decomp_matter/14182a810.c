
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14182a810(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,int *param_5,
                  undefined8 *param_6,longlong param_7)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined8 uVar4;
  longlong lVar5;
  int iVar6;
  longlong lVar7;
  undefined4 *puVar8;
  int iVar9;
  undefined4 *puVar10;
  undefined4 uVar11;
  undefined1 auStack_e8 [32];
  undefined8 uStack_c8;
  undefined *puStack_c0;
  undefined *puStack_b8;
  undefined *puStack_b0;
  undefined1 uStack_a8;
  undefined1 uStack_a0;
  undefined8 uStack_98;
  code *pcStack_90;
  undefined1 auStack_88 [8];
  undefined1 auStack_80 [16];
  int aiStack_70 [2];
  int iStack_68;
  int iStack_64;
  int iStack_60;
  int iStack_5c;
  ulonglong uStack_58;
  
  uStack_58 = _DAT_1492dbf00 ^ (ulonglong)auStack_e8;
  uStack_98 = param_1;
  pcStack_90 = param_2;
  if (2 < param_4) {
    *(undefined4 *)param_6 = 3;
    *(undefined4 *)(param_6 + 1) = 2;
    goto FUN_14182ab00;
  }
  lVar5 = *(longlong *)(param_7 + 8);
  iVar6 = 0;
  iVar9 = 2 - param_4;
  if (lVar5 != 0) {
    iVar6 = (int)*(undefined8 *)(lVar5 + -8);
  }
  if (iVar6 < iVar9) {
    *(undefined4 *)param_6 = 4;
    *(undefined4 *)(param_6 + 1) = 2;
    goto FUN_14182ab00;
  }
  if ((int)param_4 < 1) {
    iVar3 = (iVar6 - param_4) - iVar9;
    lVar7 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar5 == 0) goto LAB_14182a9a3;
    }
    else {
      if (lVar5 == 0) {
LAB_14182a9a3:
        uStack_c8 = 0;
        goto LAB_14182a917;
      }
      if (lVar7 < *(longlong *)(lVar5 + -8)) {
        lVar5 = *(longlong *)(param_7 + 8);
        puVar10 = (undefined4 *)(lVar5 + lVar7 * 0x18);
        goto LAB_14182a978;
      }
    }
    uStack_c8 = *(undefined8 *)(lVar5 + -8);
LAB_14182a917:
    uStack_a0 = 1;
    uStack_a8 = 0;
    puStack_b0 = &UNK_14592c57b;
    puStack_b8 = &UNK_14592f1f0;
    puStack_c0 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar10 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar8 = (undefined4 *)param_3[1];
LAB_14182a9fb:
    *(undefined4 *)param_6 = 0;
    cVar2 = func_0x000144db8840(*puVar8,3);
    if (cVar2 == '\0') {
      *(undefined4 *)param_6 = 2;
      *(undefined4 *)((longlong)param_6 + 4) = 1;
      *(undefined4 *)(param_6 + 1) = 3;
    }
    uVar11 = FUN_144db7460(puVar8);
    cVar2 = func_0x000144db8840(*puVar10,9);
    if (cVar2 == '\0') {
      *param_6 = 2;
      *(undefined4 *)(param_6 + 1) = 9;
    }
    FUN_144db58c0(puVar10,auStack_80);
    uVar4 = (*pcStack_90)(uStack_98,auStack_88,auStack_80,uVar11);
    FUN_144db46d0(aiStack_70,uVar4);
    if (param_5 != aiStack_70) {
      if ((&UNK_14592c548)[*param_5] != '\0') {
        FUN_144db7760(param_5);
      }
      *param_5 = aiStack_70[0];
      aiStack_70[0] = 0;
      param_5[2] = iStack_68;
      param_5[3] = iStack_64;
      param_5[4] = iStack_60;
      param_5[5] = iStack_5c;
    }
    if ((&UNK_14592c548)[aiStack_70[0]] != '\0') {
      FUN_144db7760(aiStack_70);
    }
    func_0x000144d88d50(auStack_88);
FUN_14182ab00:
    FUN_14588fce0(uStack_58 ^ (ulonglong)auStack_e8);
    return;
  }
LAB_14182a978:
  iVar6 = ((iVar6 - param_4) - iVar9) + 1;
  lVar7 = (longlong)iVar6;
  if (iVar6 < 0) {
LAB_14182a990:
    if (lVar5 != 0) {
      uStack_c8 = *(undefined8 *)(lVar5 + -8);
      goto LAB_14182a9af;
    }
  }
  else if (lVar5 != 0) {
    if (lVar7 < *(longlong *)(lVar5 + -8)) {
      puVar8 = (undefined4 *)(*(longlong *)(param_7 + 8) + lVar7 * 0x18);
      goto LAB_14182a9fb;
    }
    goto LAB_14182a990;
  }
  uStack_c8 = 0;
LAB_14182a9af:
  uStack_a0 = 1;
  uStack_a8 = 0;
  puStack_b0 = &UNK_14592c57b;
  puStack_b8 = &UNK_14592f1f0;
  puStack_c0 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


