
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141861b70(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,int *param_5,
                  undefined8 *param_6,longlong param_7)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined4 uVar4;
  undefined4 uVar5;
  longlong lVar6;
  int iVar7;
  longlong lVar8;
  undefined4 *puVar9;
  int iVar10;
  undefined4 *puVar11;
  undefined1 auStack_b8 [32];
  undefined8 uStack_98;
  undefined *puStack_90;
  undefined *puStack_88;
  undefined *puStack_80;
  undefined1 uStack_78;
  undefined1 uStack_70;
  undefined8 uStack_68;
  code *pcStack_60;
  int aiStack_58 [2];
  int iStack_50;
  int iStack_4c;
  int iStack_48;
  int iStack_44;
  ulonglong uStack_40;
  
  uStack_40 = _DAT_1492dbf00 ^ (ulonglong)auStack_b8;
  uStack_68 = param_1;
  pcStack_60 = param_2;
  if (2 < param_4) {
    *(undefined4 *)param_6 = 3;
    *(undefined4 *)(param_6 + 1) = 2;
    goto FUN_141861e31;
  }
  lVar6 = *(longlong *)(param_7 + 8);
  iVar7 = 0;
  iVar10 = 2 - param_4;
  if (lVar6 != 0) {
    iVar7 = (int)*(undefined8 *)(lVar6 + -8);
  }
  if (iVar7 < iVar10) {
    *(undefined4 *)param_6 = 4;
    *(undefined4 *)(param_6 + 1) = 2;
    goto FUN_141861e31;
  }
  if ((int)param_4 < 1) {
    iVar3 = (iVar7 - param_4) - iVar10;
    lVar8 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar6 == 0) goto LAB_141861cf8;
    }
    else {
      if (lVar6 == 0) {
LAB_141861cf8:
        uStack_98 = 0;
        goto LAB_141861c6c;
      }
      if (lVar8 < *(longlong *)(lVar6 + -8)) {
        lVar6 = *(longlong *)(param_7 + 8);
        puVar11 = (undefined4 *)(lVar6 + lVar8 * 0x18);
        goto LAB_141861ccd;
      }
    }
    uStack_98 = *(undefined8 *)(lVar6 + -8);
LAB_141861c6c:
    uStack_70 = 1;
    uStack_78 = 0;
    puStack_80 = &UNK_14592c57b;
    puStack_88 = &UNK_14592f1f0;
    puStack_90 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar11 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar9 = (undefined4 *)param_3[1];
LAB_141861d50:
    *(undefined4 *)param_6 = 0;
    cVar2 = func_0x000144db8840(*puVar9,2);
    if (cVar2 == '\0') {
      *(undefined4 *)param_6 = 2;
      *(undefined4 *)((longlong)param_6 + 4) = 1;
      *(undefined4 *)(param_6 + 1) = 2;
    }
    uVar4 = func_0x000144db73e0(puVar9);
    cVar2 = func_0x000144db8840(*puVar11,2);
    if (cVar2 == '\0') {
      *param_6 = 2;
      *(undefined4 *)(param_6 + 1) = 2;
    }
    uVar5 = func_0x000144db73e0(puVar11);
    uVar4 = (*pcStack_60)(uStack_68,uVar5,uVar4);
    func_0x000144db48d0(aiStack_58,uVar4);
    if (param_5 != aiStack_58) {
      if ((&UNK_14592c548)[*param_5] != '\0') {
        FUN_144db7760(param_5);
      }
      *param_5 = aiStack_58[0];
      aiStack_58[0] = 0;
      param_5[2] = iStack_50;
      param_5[3] = iStack_4c;
      param_5[4] = iStack_48;
      param_5[5] = iStack_44;
    }
    if ((&UNK_14592c548)[aiStack_58[0]] != '\0') {
      FUN_144db7760(aiStack_58);
    }
FUN_141861e31:
    FUN_14588fce0(uStack_40 ^ (ulonglong)auStack_b8);
    return;
  }
LAB_141861ccd:
  iVar7 = ((iVar7 - param_4) - iVar10) + 1;
  lVar8 = (longlong)iVar7;
  if (iVar7 < 0) {
LAB_141861ce5:
    if (lVar6 != 0) {
      uStack_98 = *(undefined8 *)(lVar6 + -8);
      goto LAB_141861d04;
    }
  }
  else if (lVar6 != 0) {
    if (lVar8 < *(longlong *)(lVar6 + -8)) {
      puVar9 = (undefined4 *)(*(longlong *)(param_7 + 8) + lVar8 * 0x18);
      goto LAB_141861d50;
    }
    goto LAB_141861ce5;
  }
  uStack_98 = 0;
LAB_141861d04:
  uStack_70 = 1;
  uStack_78 = 0;
  puStack_80 = &UNK_14592c57b;
  puStack_88 = &UNK_14592f1f0;
  puStack_90 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


