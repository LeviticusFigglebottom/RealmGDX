
void FUN_14185e20a(uint *param_1,undefined8 *param_2,undefined8 *param_3,undefined8 *param_4,
                  uint param_5,uint param_6,int param_7,ulonglong param_8)

{
  undefined4 uVar1;
  undefined8 uVar2;
  uint uVar3;
  undefined4 uVar4;
  uint uVar5;
  longlong lVar6;
  undefined8 *puVar7;
  undefined8 *puVar8;
  longlong in_R11;
  uint uVar9;
  undefined8 unaff_R12;
  undefined8 unaff_R13;
  undefined8 unaff_R14;
  undefined8 unaff_R15;
  undefined1 uStack0000000000000000;
  int iStack000000000000002c;
  uint uStack0000000000000034;
  int iStack000000000000003c;
  undefined8 *in_stack_000000b0;
  undefined8 *in_stack_000000b8;
  undefined8 *in_stack_000000c0;
  undefined8 *in_stack_000000c8;
  
  *(undefined8 *)(in_R11 + 0x10) = unaff_R12;
  *(undefined8 *)(in_R11 + 0x18) = unaff_R13;
  uVar3 = *param_1;
  *(undefined8 *)(in_R11 + 0x20) = unaff_R14;
  *(undefined8 *)(in_R11 + -0x28) = unaff_R15;
  uVar9 = uVar3 + 1;
  if (uVar3 == param_1[1]) {
    uVar2 = *param_2;
    uVar4 = *(undefined4 *)(param_2 + 1);
    FUN_14055c1c0(param_1,uVar9);
    uVar5 = *param_1;
    lVar6 = *(longlong *)(param_1 + 2);
    *param_1 = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = uVar2;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = uVar4;
  }
  else {
    lVar6 = *(longlong *)(param_1 + 2);
    *param_1 = uVar9;
    *(undefined8 *)(lVar6 + (ulonglong)uVar3 * 0xc) = *param_2;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar3 * 0xc) = *(undefined4 *)(param_2 + 1);
  }
  uVar5 = *param_1;
  if (uVar5 == param_1[1]) {
    uVar2 = *param_3;
    uVar4 = *(undefined4 *)(param_3 + 1);
    FUN_14055c1c0(param_1,uVar5 + 1);
    uVar5 = *param_1;
    lVar6 = *(longlong *)(param_1 + 2);
    *param_1 = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = uVar2;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = uVar4;
  }
  else {
    lVar6 = *(longlong *)(param_1 + 2);
    *param_1 = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = *param_3;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = *(undefined4 *)(param_3 + 1);
  }
  uVar5 = *param_1;
  if (uVar5 == param_1[1]) {
    uVar2 = *param_4;
    uVar4 = *(undefined4 *)(param_4 + 1);
    FUN_14055c1c0(param_1,uVar5 + 1);
    uVar5 = *param_1;
    lVar6 = *(longlong *)(param_1 + 2);
    *param_1 = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = uVar2;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = uVar4;
  }
  else {
    lVar6 = *(longlong *)(param_1 + 2);
    *param_1 = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = *param_4;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = *(undefined4 *)(param_4 + 1);
  }
  uVar5 = *param_1;
  if (uVar5 == param_1[1]) {
    uVar2 = *in_stack_000000b0;
    uVar4 = *(undefined4 *)(in_stack_000000b0 + 1);
    FUN_14055c1c0(param_1,uVar5 + 1);
    uVar5 = *param_1;
    lVar6 = *(longlong *)(param_1 + 2);
    *param_1 = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = uVar2;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = uVar4;
  }
  else {
    lVar6 = *(longlong *)(param_1 + 2);
    *param_1 = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = *in_stack_000000b0;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = *(undefined4 *)(in_stack_000000b0 + 1);
  }
  puVar8 = in_stack_000000b8;
  uVar5 = param_1[4];
  if (uVar5 == param_1[5]) {
    uVar2 = *in_stack_000000b8;
    uVar4 = *(undefined4 *)(in_stack_000000b8 + 1);
    FUN_14055c1c0(param_1 + 4,uVar5 + 1);
    uVar5 = param_1[4];
    lVar6 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = uVar2;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = uVar4;
  }
  else {
    lVar6 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = *in_stack_000000b8;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = *(undefined4 *)(in_stack_000000b8 + 1);
  }
  uVar5 = param_1[4];
  if (uVar5 == param_1[5]) {
    uVar2 = *puVar8;
    uVar4 = *(undefined4 *)(puVar8 + 1);
    FUN_14055c1c0(param_1 + 4,uVar5 + 1);
    uVar5 = param_1[4];
    lVar6 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = uVar2;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = uVar4;
  }
  else {
    lVar6 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = *puVar8;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = *(undefined4 *)(puVar8 + 1);
  }
  uVar5 = param_1[4];
  if (uVar5 == param_1[5]) {
    uVar2 = *puVar8;
    uVar4 = *(undefined4 *)(puVar8 + 1);
    FUN_14055c1c0(param_1 + 4,uVar5 + 1);
    uVar5 = param_1[4];
    lVar6 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = uVar2;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = uVar4;
  }
  else {
    lVar6 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = *puVar8;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = *(undefined4 *)(puVar8 + 1);
  }
  uVar5 = param_1[4];
  if (uVar5 == param_1[5]) {
    uVar2 = *puVar8;
    uVar4 = *(undefined4 *)(puVar8 + 1);
    FUN_14055c1c0(param_1 + 4,uVar5 + 1);
    uVar5 = param_1[4];
    lVar6 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = uVar2;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = uVar4;
  }
  else {
    lVar6 = *(longlong *)(param_1 + 6);
    param_1[4] = uVar5 + 1;
    *(undefined8 *)(lVar6 + (ulonglong)uVar5 * 0xc) = *puVar8;
    *(undefined4 *)(lVar6 + 8 + (ulonglong)uVar5 * 0xc) = *(undefined4 *)(puVar8 + 1);
  }
  puVar8 = in_stack_000000c0;
  uVar5 = param_1[8];
  if (uVar5 == param_1[9]) {
    uVar2 = *in_stack_000000c0;
    FUN_14027e2f0(param_1 + 8,uVar5 + 1);
    uVar5 = param_1[8];
    param_1[8] = uVar5 + 1;
    *(undefined8 *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar5 * 8) = uVar2;
  }
  else {
    param_1[8] = uVar5 + 1;
    *(undefined8 *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar5 * 8) = *in_stack_000000c0;
  }
  puVar7 = in_stack_000000c8;
  uVar5 = param_1[8];
  uVar4 = *(undefined4 *)puVar8;
  uVar1 = *(undefined4 *)((longlong)in_stack_000000c8 + 4);
  if (uVar5 == param_1[9]) {
    FUN_14027e2f0(param_1 + 8,uVar5 + 1);
    uVar5 = param_1[8];
    param_1[8] = uVar5 + 1;
  }
  else {
    param_1[8] = uVar5 + 1;
  }
  *(ulonglong *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar5 * 8) = CONCAT44(uVar1,uVar4);
  uVar5 = param_1[8];
  if (uVar5 == param_1[9]) {
    uVar2 = *puVar7;
    FUN_14027e2f0(param_1 + 8,uVar5 + 1);
    uVar5 = param_1[8];
    param_1[8] = uVar5 + 1;
    *(undefined8 *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar5 * 8) = uVar2;
  }
  else {
    param_1[8] = uVar5 + 1;
    *(undefined8 *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar5 * 8) = *puVar7;
  }
  uVar5 = param_1[8];
  uVar4 = *(undefined4 *)((longlong)puVar8 + 4);
  uVar1 = *(undefined4 *)puVar7;
  if (uVar5 == param_1[9]) {
    FUN_14027e2f0(param_1 + 8,uVar5 + 1);
    uVar5 = param_1[8];
    param_1[8] = uVar5 + 1;
  }
  else {
    param_1[8] = uVar5 + 1;
  }
  puVar8 = (undefined8 *)&param_5;
  param_5 = uVar3;
  param_6 = uVar9;
  *(ulonglong *)(*(longlong *)(param_1 + 10) + (ulonglong)uVar5 * 8) = CONCAT44(uVar4,uVar1);
  uStack0000000000000034 = uVar3;
  iStack000000000000002c = uVar3 + 2;
  param_7 = uVar3 + 3;
  iStack000000000000003c = uVar3 + 2;
  do {
    uVar3 = param_1[0x14];
    uVar4 = *(undefined4 *)puVar8;
    if (uVar3 == param_1[0x15]) {
      FUN_1401b2620(param_1 + 0x14,uVar3 + 1);
      uVar3 = param_1[0x14];
      param_1[0x14] = uVar3 + 1;
    }
    else {
      param_1[0x14] = uVar3 + 1;
    }
    puVar8 = (undefined8 *)((longlong)puVar8 + 4);
    *(undefined4 *)(*(longlong *)(param_1 + 0x16) + (ulonglong)uVar3 * 4) = uVar4;
  } while (puVar8 != &param_8);
  FUN_14588fce0(param_8 ^ (ulonglong)&uStack0000000000000000);
  return;
}


