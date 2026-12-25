
void FUN_14185e221(longlong param_1,undefined8 *param_2,undefined8 param_3,undefined8 param_4,
                  int param_5,uint param_6,int param_7,ulonglong param_8)

{
  undefined4 uVar1;
  undefined8 uVar2;
  undefined4 uVar3;
  uint uVar4;
  longlong lVar5;
  int iVar6;
  undefined8 *puVar7;
  undefined8 *unaff_RBP;
  undefined8 *unaff_RSI;
  undefined8 *puVar8;
  uint *unaff_RDI;
  undefined8 *in_R10;
  longlong in_R11;
  uint uVar9;
  longlong unaff_R13;
  undefined8 unaff_R14;
  undefined8 unaff_R15;
  undefined8 uVar10;
  undefined1 uStack0000000000000000;
  int iStack000000000000002c;
  int iStack0000000000000034;
  int iStack000000000000003c;
  undefined8 *in_stack_000000b0;
  undefined8 *in_stack_000000b8;
  undefined8 *in_stack_000000c0;
  undefined8 *in_stack_000000c8;
  
  *(undefined8 *)(in_R11 + 0x20) = unaff_R14;
  *(undefined8 *)(in_R11 + -0x28) = unaff_R15;
  iVar6 = (int)unaff_R13;
  uVar9 = iVar6 + 1;
  if (iVar6 == *(int *)(param_1 + 4)) {
    uVar2 = *param_2;
    uVar3 = *(undefined4 *)(param_2 + 1);
    uVar10 = FUN_14055c1c0(param_1,uVar9);
    uVar4 = *unaff_RDI;
    lVar5 = *(longlong *)(unaff_RDI + 2);
    *unaff_RDI = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar2;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(param_1 + 8);
    *unaff_RDI = uVar9;
    uVar10 = *in_R10;
    *(undefined8 *)(lVar5 + unaff_R13 * 0xc) = uVar10;
    *(undefined4 *)(lVar5 + 8 + unaff_R13 * 0xc) = *(undefined4 *)(in_R10 + 1);
  }
  uVar4 = *unaff_RDI;
  if (uVar4 == unaff_RDI[1]) {
    uVar2 = *unaff_RSI;
    uVar3 = *(undefined4 *)(unaff_RSI + 1);
    uVar10 = FUN_14055c1c0(uVar10,uVar4 + 1);
    uVar4 = *unaff_RDI;
    lVar5 = *(longlong *)(unaff_RDI + 2);
    *unaff_RDI = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar2;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(unaff_RDI + 2);
    *unaff_RDI = uVar4 + 1;
    uVar10 = *unaff_RSI;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar10;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(unaff_RSI + 1);
  }
  uVar4 = *unaff_RDI;
  if (uVar4 == unaff_RDI[1]) {
    uVar2 = *unaff_RBP;
    uVar3 = *(undefined4 *)(unaff_RBP + 1);
    uVar10 = FUN_14055c1c0(uVar10,uVar4 + 1);
    uVar4 = *unaff_RDI;
    lVar5 = *(longlong *)(unaff_RDI + 2);
    *unaff_RDI = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar2;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(unaff_RDI + 2);
    *unaff_RDI = uVar4 + 1;
    uVar10 = *unaff_RBP;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar10;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(unaff_RBP + 1);
  }
  uVar4 = *unaff_RDI;
  if (uVar4 == unaff_RDI[1]) {
    uVar2 = *in_stack_000000b0;
    uVar3 = *(undefined4 *)(in_stack_000000b0 + 1);
    FUN_14055c1c0(uVar10,uVar4 + 1);
    uVar4 = *unaff_RDI;
    lVar5 = *(longlong *)(unaff_RDI + 2);
    *unaff_RDI = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar2;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(unaff_RDI + 2);
    *unaff_RDI = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *in_stack_000000b0;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(in_stack_000000b0 + 1);
  }
  puVar8 = in_stack_000000b8;
  uVar4 = unaff_RDI[4];
  if (uVar4 == unaff_RDI[5]) {
    uVar10 = *in_stack_000000b8;
    uVar3 = *(undefined4 *)(in_stack_000000b8 + 1);
    FUN_14055c1c0(unaff_RDI + 4,uVar4 + 1);
    uVar4 = unaff_RDI[4];
    lVar5 = *(longlong *)(unaff_RDI + 6);
    unaff_RDI[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar10;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(unaff_RDI + 6);
    unaff_RDI[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *in_stack_000000b8;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(in_stack_000000b8 + 1);
  }
  uVar4 = unaff_RDI[4];
  if (uVar4 == unaff_RDI[5]) {
    uVar10 = *puVar8;
    uVar3 = *(undefined4 *)(puVar8 + 1);
    FUN_14055c1c0(unaff_RDI + 4,uVar4 + 1);
    uVar4 = unaff_RDI[4];
    lVar5 = *(longlong *)(unaff_RDI + 6);
    unaff_RDI[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar10;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(unaff_RDI + 6);
    unaff_RDI[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *puVar8;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(puVar8 + 1);
  }
  uVar4 = unaff_RDI[4];
  if (uVar4 == unaff_RDI[5]) {
    uVar10 = *puVar8;
    uVar3 = *(undefined4 *)(puVar8 + 1);
    FUN_14055c1c0(unaff_RDI + 4,uVar4 + 1);
    uVar4 = unaff_RDI[4];
    lVar5 = *(longlong *)(unaff_RDI + 6);
    unaff_RDI[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar10;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(unaff_RDI + 6);
    unaff_RDI[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *puVar8;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(puVar8 + 1);
  }
  uVar4 = unaff_RDI[4];
  if (uVar4 == unaff_RDI[5]) {
    uVar10 = *puVar8;
    uVar3 = *(undefined4 *)(puVar8 + 1);
    FUN_14055c1c0(unaff_RDI + 4,uVar4 + 1);
    uVar4 = unaff_RDI[4];
    lVar5 = *(longlong *)(unaff_RDI + 6);
    unaff_RDI[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = uVar10;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = uVar3;
  }
  else {
    lVar5 = *(longlong *)(unaff_RDI + 6);
    unaff_RDI[4] = uVar4 + 1;
    *(undefined8 *)(lVar5 + (ulonglong)uVar4 * 0xc) = *puVar8;
    *(undefined4 *)(lVar5 + 8 + (ulonglong)uVar4 * 0xc) = *(undefined4 *)(puVar8 + 1);
  }
  puVar8 = in_stack_000000c0;
  uVar4 = unaff_RDI[8];
  if (uVar4 == unaff_RDI[9]) {
    uVar10 = *in_stack_000000c0;
    FUN_14027e2f0(unaff_RDI + 8,uVar4 + 1);
    uVar4 = unaff_RDI[8];
    unaff_RDI[8] = uVar4 + 1;
    *(undefined8 *)(*(longlong *)(unaff_RDI + 10) + (ulonglong)uVar4 * 8) = uVar10;
  }
  else {
    unaff_RDI[8] = uVar4 + 1;
    *(undefined8 *)(*(longlong *)(unaff_RDI + 10) + (ulonglong)uVar4 * 8) = *in_stack_000000c0;
  }
  puVar7 = in_stack_000000c8;
  uVar4 = unaff_RDI[8];
  uVar3 = *(undefined4 *)puVar8;
  uVar1 = *(undefined4 *)((longlong)in_stack_000000c8 + 4);
  if (uVar4 == unaff_RDI[9]) {
    FUN_14027e2f0(unaff_RDI + 8,uVar4 + 1);
    uVar4 = unaff_RDI[8];
    unaff_RDI[8] = uVar4 + 1;
  }
  else {
    unaff_RDI[8] = uVar4 + 1;
  }
  *(ulonglong *)(*(longlong *)(unaff_RDI + 10) + (ulonglong)uVar4 * 8) = CONCAT44(uVar1,uVar3);
  uVar4 = unaff_RDI[8];
  if (uVar4 == unaff_RDI[9]) {
    uVar10 = *puVar7;
    FUN_14027e2f0(unaff_RDI + 8,uVar4 + 1);
    uVar4 = unaff_RDI[8];
    unaff_RDI[8] = uVar4 + 1;
    *(undefined8 *)(*(longlong *)(unaff_RDI + 10) + (ulonglong)uVar4 * 8) = uVar10;
  }
  else {
    unaff_RDI[8] = uVar4 + 1;
    *(undefined8 *)(*(longlong *)(unaff_RDI + 10) + (ulonglong)uVar4 * 8) = *puVar7;
  }
  uVar4 = unaff_RDI[8];
  uVar3 = *(undefined4 *)((longlong)puVar8 + 4);
  uVar1 = *(undefined4 *)puVar7;
  if (uVar4 == unaff_RDI[9]) {
    FUN_14027e2f0(unaff_RDI + 8,uVar4 + 1);
    uVar4 = unaff_RDI[8];
    unaff_RDI[8] = uVar4 + 1;
  }
  else {
    unaff_RDI[8] = uVar4 + 1;
  }
  puVar8 = (undefined8 *)&param_5;
  param_5 = iVar6;
  param_6 = uVar9;
  *(ulonglong *)(*(longlong *)(unaff_RDI + 10) + (ulonglong)uVar4 * 8) = CONCAT44(uVar3,uVar1);
  iStack0000000000000034 = iVar6;
  iStack000000000000002c = iVar6 + 2;
  param_7 = iVar6 + 3;
  iStack000000000000003c = iVar6 + 2;
  do {
    uVar9 = unaff_RDI[0x14];
    uVar3 = *(undefined4 *)puVar8;
    if (uVar9 == unaff_RDI[0x15]) {
      FUN_1401b2620(unaff_RDI + 0x14,uVar9 + 1);
      uVar9 = unaff_RDI[0x14];
      unaff_RDI[0x14] = uVar9 + 1;
    }
    else {
      unaff_RDI[0x14] = uVar9 + 1;
    }
    puVar8 = (undefined8 *)((longlong)puVar8 + 4);
    *(undefined4 *)(*(longlong *)(unaff_RDI + 0x16) + (ulonglong)uVar9 * 4) = uVar3;
  } while (puVar8 != &param_8);
  FUN_14588fce0(param_8 ^ (ulonglong)&uStack0000000000000000);
  return;
}


