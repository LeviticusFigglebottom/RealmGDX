
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141877770(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,int *param_5,
                  undefined8 *param_6,longlong param_7)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined8 *puVar4;
  longlong lVar5;
  undefined4 *puVar6;
  int iVar7;
  longlong lVar8;
  undefined4 *puVar9;
  int iVar10;
  undefined1 auStack_d8 [32];
  undefined8 uStack_b8;
  undefined *puStack_b0;
  undefined *puStack_a8;
  undefined *puStack_a0;
  undefined1 uStack_98;
  undefined1 uStack_90;
  longlong *plStack_88;
  undefined1 auStack_80 [8];
  code *pcStack_78;
  undefined1 auStack_70 [16];
  int aiStack_60 [2];
  int iStack_58;
  int iStack_54;
  int iStack_50;
  int iStack_4c;
  ulonglong uStack_48;
  
  uStack_48 = _DAT_1492dbf00 ^ (ulonglong)auStack_d8;
  pcStack_78 = param_2;
  if (2 < param_4) {
    *(undefined4 *)param_6 = 3;
    *(undefined4 *)(param_6 + 1) = 2;
    goto FUN_141877a98;
  }
  lVar5 = *(longlong *)(param_7 + 8);
  iVar10 = 2 - param_4;
  if (lVar5 == 0) {
    iVar7 = 0;
  }
  else {
    iVar7 = (int)*(undefined8 *)(lVar5 + -8);
  }
  if (iVar7 < iVar10) {
    *(undefined4 *)param_6 = 4;
    *(undefined4 *)(param_6 + 1) = 2;
    goto FUN_141877a98;
  }
  if ((int)param_4 < 1) {
    iVar3 = (iVar7 - param_4) - iVar10;
    lVar8 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar5 == 0) goto LAB_1418778f2;
    }
    else {
      if (lVar5 == 0) {
LAB_1418778f2:
        uStack_b8 = 0;
        goto LAB_141877867;
      }
      if (lVar8 < *(longlong *)(lVar5 + -8)) {
        lVar5 = *(longlong *)(param_7 + 8);
        puVar6 = (undefined4 *)(lVar5 + lVar8 * 0x18);
        goto LAB_1418778c8;
      }
    }
    uStack_b8 = *(undefined8 *)(lVar5 + -8);
LAB_141877867:
    uStack_90 = 1;
    uStack_98 = 0;
    puStack_a0 = &UNK_14592c57b;
    puStack_a8 = &UNK_14592f1f0;
    puStack_b0 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar6 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar9 = (undefined4 *)param_3[1];
LAB_141877949:
    *(undefined4 *)param_6 = 0;
    cVar2 = func_0x000144db8840(*puVar9,0x19);
    if (cVar2 == '\0') {
      *(undefined4 *)param_6 = 2;
      *(undefined4 *)((longlong)param_6 + 4) = 1;
      *(undefined4 *)(param_6 + 1) = 0x19;
    }
    FUN_144db6f00(puVar9,auStack_70);
    cVar2 = func_0x000144db8840(*puVar6,4);
    if (cVar2 == '\0') {
      *param_6 = 2;
      *(undefined4 *)(param_6 + 1) = 4;
    }
    FUN_144db7260(puVar6,auStack_80);
    puVar4 = (undefined8 *)(*pcStack_78)(param_1,&plStack_88,auStack_80,auStack_70);
    FUN_144db4950(aiStack_60,*puVar4);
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
    if (plStack_88 != (longlong *)0x0) {
      cVar2 = FUN_144de8da0();
      if (((cVar2 != '\0') && (plStack_88 != (longlong *)0x0)) &&
         (cVar2 = FUN_144dde600(plStack_88), cVar2 != '\0')) {
        (**(code **)(*plStack_88 + 0x148))(plStack_88,0);
        FUN_144d5e390(plStack_88,0);
      }
      plStack_88 = (longlong *)0x0;
    }
    FUN_14002df10(auStack_80);
    FUN_144e6f8b0(auStack_70);
FUN_141877a98:
    FUN_14588fce0(uStack_48 ^ (ulonglong)auStack_d8);
    return;
  }
LAB_1418778c8:
  iVar10 = ((iVar7 - param_4) - iVar10) + 1;
  lVar8 = (longlong)iVar10;
  if (iVar10 < 0) {
LAB_1418778e0:
    if (lVar5 != 0) {
      uStack_b8 = *(undefined8 *)(lVar5 + -8);
      goto LAB_1418778fd;
    }
  }
  else if (lVar5 != 0) {
    if (lVar8 < *(longlong *)(lVar5 + -8)) {
      puVar9 = (undefined4 *)(*(longlong *)(param_7 + 8) + lVar8 * 0x18);
      goto LAB_141877949;
    }
    goto LAB_1418778e0;
  }
  uStack_b8 = 0;
LAB_1418778fd:
  uStack_90 = 1;
  uStack_98 = 0;
  puStack_a0 = &UNK_14592c57b;
  puStack_a8 = &UNK_14592f1f0;
  puStack_b0 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


