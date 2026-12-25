
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14185e1f0(uint *param_1,undefined8 *param_2,undefined8 *param_3,undefined8 *param_4,
                  undefined8 *param_5,undefined8 *param_6,undefined8 *param_7,undefined8 *param_8)

{
  undefined8 uVar1;
  uint uVar2;
  undefined4 uVar3;
  uint uVar4;
  longlong lVar5;
  ulonglong uVar6;
  ulonglong *puVar7;
  uint uVar8;
  undefined1 auStack_88 [32];
  undefined4 uStack_68;
  undefined4 uStack_64;
  undefined8 uStack_60;
  uint uStack_58;
  uint uStack_54;
  int iStack_50;
  int iStack_4c;
  ulonglong auStack_48 [4];
  
  auStack_48[0] = _DAT_1492dbf00 ^ (ulonglong)auStack_88;
  uVar2 = *param_1;
  uVar8 = uVar2 + 1;
  if (uVar2 == param_1[1]) {
    uVar1 = *param_2;
    uVar3 = *(undefined4 *)(param_2 + 1);
    FUN_14055c1c0(param_1,uVar8);
    uVar4 = *param_1;
    lVar5 = *(longlong *)(param_1 + 2);
    *param_1 = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar1;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(param_1 + 2);
    *param_1 = uVar8;
    *(undefined8 *)(lVar5 + (ulonglong)uVar2 * 0xc) = *param_2;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar2 * 0xc) = *(undefined4 *)(param_2 + 1);
  }
  uVar4 = *param_1;
  if (uVar4 == param_1[1]) {
    uVar1 = *param_3;
    uVar3 = *(undefined4 *)(param_3 + 1);
    FUN_14055c1c0(param_1,uVar4 + 1);
    uVar4 = *param_1;
    lVar5 = *(longlong *)(param_1 + 2);
    *param_1 = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar1;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(param_1 + 2);
    *param_1 = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *param_3;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(param_3 + 1);
  }
  uVar4 = *param_1;
  if (uVar4 == param_1[1]) {
    uVar1 = *param_4;
    uVar3 = *(undefined4 *)(param_4 + 1);
    FUN_14055c1c0(param_1,uVar4 + 1);
    uVar4 = *param_1;
    lVar5 = *(longlong *)(param_1 + 2);
    *param_1 = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar1;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(param_1 + 2);
    *param_1 = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *param_4;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(param_4 + 1);
  }
  uVar4 = *param_1;
  if (uVar4 == param_1[1]) {
    uVar1 = *param_5;
    uVar3 = *(undefined4 *)(param_5 + 1);
    FUN_14055c1c0(param_1,uVar4 + 1);
    uVar4 = *param_1;
    lVar5 = *(longlong *)(param_1 + 2);
    *param_1 = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar1;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(param_1 + 2);
    *param_1 = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *param_5;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(param_5 + 1);
  }
  uVar4 = param_1[4];
  if (uVar4 == param_1[5]) {
    uVar1 = *param_6;
    uVar3 = *(undefined4 *)(param_6 + 1);
    FUN_14055c1c0(param_1 + 4,uVar4 + 1);
    uVar4 = param_1[4];
    lVar5 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar1;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *param_6;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(param_6 + 1);
  }
  uVar4 = param_1[4];
  if (uVar4 == param_1[5]) {
    uVar1 = *param_6;
    uVar3 = *(undefined4 *)(param_6 + 1);
    FUN_14055c1c0(param_1 + 4,uVar4 + 1);
    uVar4 = param_1[4];
    lVar5 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar1;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *param_6;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(param_6 + 1);
  }
  uVar4 = param_1[4];
  if (uVar4 == param_1[5]) {
    uVar1 = *param_6;
    uVar3 = *(undefined4 *)(param_6 + 1);
    FUN_14055c1c0(param_1 + 4,uVar4 + 1);
    uVar4 = param_1[4];
    lVar5 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar1;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *param_6;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(param_6 + 1);
  }
  uVar4 = param_1[4];
  if (uVar4 == param_1[5]) {
    uVar1 = *param_6;
    uVar3 = *(undefined4 *)(param_6 + 1);
    FUN_14055c1c0(param_1 + 4,uVar4 + 1);
    uVar4 = param_1[4];
    lVar5 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar1;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *param_6;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(param_6 + 1);
  }
  uVar4 = param_1[8];
  if (uVar4 == param_1[9]) {
    uVar1 = *param_7;
    FUN_14027e2f0(param_1 + 8,uVar4 + 1);
    uVar4 = param_1[8];
    param_1[8] = uVar4 + 1;
    *(undefined8 *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar4 * 8) = uVar1;
  }
  else {
    param_1[8] = uVar4 + 1;
    *(undefined8 *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar4 * 8) = *param_7;
  }
  uVar4 = param_1[8];
  uStack_68 = *(undefined4 *)param_7;
  uStack_64 = *(undefined4 *)((longlong)param_8 + 4);
  if (uVar4 == param_1[9]) {
    FUN_14027e2f0(param_1 + 8,uVar4 + 1);
    uVar4 = param_1[8];
    param_1[8] = uVar4 + 1;
  }
  else {
    param_1[8] = uVar4 + 1;
  }
  *(ulonglong *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar4 * 8) = CONCAT44(uStack_64,uStack_68)
  ;
  uVar4 = param_1[8];
  if (uVar4 == param_1[9]) {
    uVar1 = *param_8;
    FUN_14027e2f0(param_1 + 8,uVar4 + 1);
    uVar4 = param_1[8];
    param_1[8] = uVar4 + 1;
    *(undefined8 *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar4 * 8) = uVar1;
  }
  else {
    param_1[8] = uVar4 + 1;
    *(undefined8 *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar4 * 8) = *param_8;
  }
  uVar4 = param_1[8];
  uStack_64 = *(undefined4 *)((longlong)param_7 + 4);
  uStack_68 = *(undefined4 *)param_8;
  if (uVar4 == param_1[9]) {
    FUN_14027e2f0(param_1 + 8,uVar4 + 1);
    uVar4 = param_1[8];
    param_1[8] = uVar4 + 1;
  }
  else {
    param_1[8] = uVar4 + 1;
  }
  puVar7 = &uStack_60;
  uStack_60._0_4_ = uVar2;
  uStack_58 = uVar8;
  *(ulonglong *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar4 * 8) = CONCAT44(uStack_64,uStack_68)
  ;
  uStack_54 = uVar2;
  uStack_60._4_4_ = uVar2 + 2;
  iStack_50 = uVar2 + 3;
  iStack_4c = uVar2 + 2;
  do {
    uVar2 = param_1[0x14];
    uVar6 = *puVar7;
    if (uVar2 == param_1[0x15]) {
      FUN_1401b2620(param_1 + 0x14,uVar2 + 1);
      uVar2 = param_1[0x14];
      param_1[0x14] = uVar2 + 1;
    }
    else {
      param_1[0x14] = uVar2 + 1;
    }
    puVar7 = (ulonglong *)((longlong)puVar7 + 4);
    *(int *)(*(longlong *)(param_1 + 0x16) + (ulonglong)uVar2 * 4) = (int)uVar6;
  } while (puVar7 != auStack_48);
  FUN_14588fce0(auStack_48[0] ^ (ulonglong)auStack_88);
  return;
}


