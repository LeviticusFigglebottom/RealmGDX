
void FUN_14185e509(undefined4 param_1)

{
  undefined4 uVar1;
  undefined4 uVar2;
  uint uVar3;
  undefined8 uVar4;
  undefined8 *puVar5;
  longlong unaff_RDI;
  int unaff_R13D;
  undefined8 *unaff_R14;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000028;
  undefined4 in_stack_00000030;
  int in_stack_00000038;
  int iStack000000000000003c;
  undefined8 uStack0000000000000040;
  undefined8 *in_stack_000000c8;
  
  uVar4 = *unaff_R14;
  FUN_14027e2f0(unaff_RDI + 0x20,param_1);
  puVar5 = in_stack_000000c8;
  uVar3 = *(uint *)(unaff_RDI + 0x20);
  *(uint *)(unaff_RDI + 0x20) = uVar3 + 1;
  *(undefined8 *)(*(longlong *)(unaff_RDI + 0x28) + (ulonglong)uVar3 * 8) = uVar4;
  uVar3 = *(uint *)(unaff_RDI + 0x20);
  uVar1 = *(undefined4 *)unaff_R14;
  uVar2 = *(undefined4 *)((longlong)in_stack_000000c8 + 4);
  if (uVar3 == *(uint *)(unaff_RDI + 0x24)) {
    FUN_14027e2f0(unaff_RDI + 0x20,uVar3 + 1);
    uVar3 = *(uint *)(unaff_RDI + 0x20);
    *(uint *)(unaff_RDI + 0x20) = uVar3 + 1;
  }
  else {
    *(uint *)(unaff_RDI + 0x20) = uVar3 + 1;
  }
  *(ulonglong *)(*(longlong *)(unaff_RDI + 0x28) + (ulonglong)uVar3 * 8) = CONCAT44(uVar2,uVar1);
  uVar3 = *(uint *)(unaff_RDI + 0x20);
  if (uVar3 == *(uint *)(unaff_RDI + 0x24)) {
    uVar4 = *puVar5;
    FUN_14027e2f0(unaff_RDI + 0x20,uVar3 + 1);
    uVar3 = *(uint *)(unaff_RDI + 0x20);
    *(uint *)(unaff_RDI + 0x20) = uVar3 + 1;
    *(undefined8 *)(*(longlong *)(unaff_RDI + 0x28) + (ulonglong)uVar3 * 8) = uVar4;
  }
  else {
    *(uint *)(unaff_RDI + 0x20) = uVar3 + 1;
    *(undefined8 *)(*(longlong *)(unaff_RDI + 0x28) + (ulonglong)uVar3 * 8) = *puVar5;
  }
  uVar3 = *(uint *)(unaff_RDI + 0x20);
  uVar1 = *(undefined4 *)((longlong)unaff_R14 + 4);
  uVar2 = *(undefined4 *)puVar5;
  if (uVar3 == *(uint *)(unaff_RDI + 0x24)) {
    FUN_14027e2f0(unaff_RDI + 0x20,uVar3 + 1);
    uVar3 = *(uint *)(unaff_RDI + 0x20);
    *(uint *)(unaff_RDI + 0x20) = uVar3 + 1;
  }
  else {
    *(uint *)(unaff_RDI + 0x20) = uVar3 + 1;
  }
  puVar5 = &uStack0000000000000028;
  *(ulonglong *)(*(longlong *)(unaff_RDI + 0x28) + (ulonglong)uVar3 * 8) = CONCAT44(uVar1,uVar2);
  uStack0000000000000028._4_4_ = unaff_R13D + 2;
  in_stack_00000038 = unaff_R13D + 3;
  iStack000000000000003c = unaff_R13D + 2;
  do {
    uVar3 = *(uint *)(unaff_RDI + 0x50);
    uVar1 = *(undefined4 *)puVar5;
    if (uVar3 == *(uint *)(unaff_RDI + 0x54)) {
      FUN_1401b2620(unaff_RDI + 0x50,uVar3 + 1);
      uVar3 = *(uint *)(unaff_RDI + 0x50);
      *(uint *)(unaff_RDI + 0x50) = uVar3 + 1;
    }
    else {
      *(uint *)(unaff_RDI + 0x50) = uVar3 + 1;
    }
    puVar5 = (undefined8 *)((longlong)puVar5 + 4);
    *(undefined4 *)(*(longlong *)(unaff_RDI + 0x58) + (ulonglong)uVar3 * 4) = uVar1;
  } while (puVar5 != &uStack0000000000000040);
  FUN_14588fce0(uStack0000000000000040 ^ (ulonglong)&uStack0000000000000000);
  return;
}


