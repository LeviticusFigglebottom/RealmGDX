
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141863420(code *param_1,longlong *param_2,uint param_3,int *param_4,undefined8 *param_5,
                  longlong param_6)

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
  undefined1 auStack_b8 [32];
  undefined8 uStack_98;
  undefined *puStack_90;
  undefined *puStack_88;
  undefined *puStack_80;
  undefined1 uStack_78;
  undefined1 uStack_70;
  longlong lStack_68;
  code *pcStack_60;
  int aiStack_58 [2];
  int iStack_50;
  int iStack_4c;
  int iStack_48;
  int iStack_44;
  ulonglong uStack_40;
  
  uStack_40 = _DAT_1492dbf00 ^ (ulonglong)auStack_b8;
  lStack_68 = param_6;
  pcStack_60 = param_1;
  if (3 < param_3) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 3;
    goto FUN_1418637ad;
  }
  lVar7 = *(longlong *)(param_6 + 8);
  iVar8 = 0;
  iVar11 = 3 - param_3;
  if (lVar7 != 0) {
    iVar8 = (int)*(undefined8 *)(lVar7 + -8);
  }
  if (iVar8 < iVar11) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 3;
    goto FUN_1418637ad;
  }
  if ((int)param_3 < 1) {
    iVar3 = (iVar8 - param_3) - iVar11;
    lVar9 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar7 == 0) goto LAB_1418635b5;
    }
    else {
      if (lVar7 == 0) {
LAB_1418635b5:
        uStack_98 = 0;
        goto LAB_141863527;
      }
      if (lVar9 < *(longlong *)(lVar7 + -8)) {
        lVar7 = *(longlong *)(param_6 + 8);
        puVar12 = (undefined4 *)(lVar7 + lVar9 * 0x18);
        goto LAB_141863588;
      }
    }
    uStack_98 = *(undefined8 *)(lVar7 + -8);
LAB_141863527:
    uStack_70 = 1;
    uStack_78 = 0;
    puStack_80 = &UNK_14592c57b;
    puStack_88 = &UNK_14592f1f0;
    puStack_90 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar12 = (undefined4 *)*param_2;
  if (1 < (int)param_3) {
    puVar13 = (undefined4 *)param_2[1];
    if (2 < (int)param_3) {
      puVar10 = (undefined4 *)param_2[2];
LAB_14186369e:
      *(undefined4 *)param_5 = 0;
      cVar2 = func_0x000144db8840(*puVar10,2);
      if (cVar2 == '\0') {
        *(undefined4 *)param_5 = 2;
        *(undefined4 *)((longlong)param_5 + 4) = 2;
        *(undefined4 *)(param_5 + 1) = 2;
      }
      uVar4 = func_0x000144db73e0(puVar10);
      cVar2 = func_0x000144db8840(*puVar13,2);
      if (cVar2 == '\0') {
        *(undefined4 *)param_5 = 2;
        *(undefined4 *)((longlong)param_5 + 4) = 1;
        *(undefined4 *)(param_5 + 1) = 2;
      }
      uVar5 = func_0x000144db73e0(puVar13);
      cVar2 = func_0x000144db8840(*puVar12,2);
      if (cVar2 == '\0') {
        *param_5 = 2;
        *(undefined4 *)(param_5 + 1) = 2;
      }
      uVar6 = func_0x000144db73e0(puVar12);
      uVar4 = (*pcStack_60)(uVar6,uVar5,uVar4);
      func_0x000144db4910(aiStack_58,uVar4);
      if (param_4 != aiStack_58) {
        if ((&UNK_14592c548)[*param_4] != '\0') {
          FUN_144db7760(param_4);
        }
        *param_4 = aiStack_58[0];
        aiStack_58[0] = 0;
        param_4[2] = iStack_50;
        param_4[3] = iStack_4c;
        param_4[4] = iStack_48;
        param_4[5] = iStack_44;
      }
      if ((&UNK_14592c548)[aiStack_58[0]] != '\0') {
        FUN_144db7760(aiStack_58);
      }
FUN_1418637ad:
      FUN_14588fce0(uStack_40 ^ (ulonglong)auStack_b8);
      return;
    }
LAB_141863627:
    iVar8 = ((iVar8 - param_3) - iVar11) + 2;
    lVar9 = (longlong)iVar8;
    if (iVar8 < 0) {
LAB_14186363f:
      if (lVar7 != 0) {
        uStack_98 = *(undefined8 *)(lVar7 + -8);
        goto LAB_14186364d;
      }
    }
    else if (lVar7 != 0) {
      if (lVar9 < *(longlong *)(lVar7 + -8)) {
        puVar10 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar9 * 0x18);
        goto LAB_14186369e;
      }
      goto LAB_14186363f;
    }
    uStack_98 = 0;
LAB_14186364d:
    uStack_70 = 1;
    uStack_78 = 0;
    puStack_80 = &UNK_14592c57b;
    puStack_88 = &UNK_14592f1f0;
    puStack_90 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141863588:
  iVar3 = ((iVar8 - param_3) - iVar11) + 1;
  lVar9 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_1418635a2:
    if (lVar7 != 0) {
      uStack_98 = *(undefined8 *)(lVar7 + -8);
      goto LAB_1418635c1;
    }
  }
  else if (lVar7 != 0) {
    if (lVar9 < *(longlong *)(lVar7 + -8)) {
      lVar7 = *(longlong *)(param_6 + 8);
      puVar13 = (undefined4 *)(lVar7 + lVar9 * 0x18);
      goto LAB_141863627;
    }
    goto LAB_1418635a2;
  }
  uStack_98 = 0;
LAB_1418635c1:
  uStack_70 = 1;
  uStack_78 = 0;
  puStack_80 = &UNK_14592c57b;
  puStack_88 = &UNK_14592f1f0;
  puStack_90 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


