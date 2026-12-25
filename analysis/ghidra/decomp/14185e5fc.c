
void FUN_14185e5fc(undefined4 param_1)

{
  uint uVar1;
  undefined4 uVar2;
  undefined8 *puVar3;
  longlong unaff_RDI;
  int unaff_R13D;
  undefined1 uStack0000000000000000;
  undefined8 uStackX_20;
  undefined8 uStack0000000000000028;
  undefined4 in_stack_00000030;
  int in_stack_00000038;
  int iStack000000000000003c;
  undefined8 uStack0000000000000040;
  
  FUN_14027e2f0(unaff_RDI + 0x20,param_1);
  uVar1 = *(uint *)(unaff_RDI + 0x20);
  *(uint *)(unaff_RDI + 0x20) = uVar1 + 1;
  puVar3 = &uStack0000000000000028;
  *(undefined8 *)(*(longlong *)(unaff_RDI + 0x28) + (ulonglong)uVar1 * 8) = uStackX_20;
  uStack0000000000000028._4_4_ = unaff_R13D + 2;
  in_stack_00000038 = unaff_R13D + 3;
  iStack000000000000003c = unaff_R13D + 2;
  do {
    uVar1 = *(uint *)(unaff_RDI + 0x50);
    uVar2 = *(undefined4 *)puVar3;
    if (uVar1 == *(uint *)(unaff_RDI + 0x54)) {
      FUN_1401b2620(unaff_RDI + 0x50,uVar1 + 1);
      uVar1 = *(uint *)(unaff_RDI + 0x50);
      *(uint *)(unaff_RDI + 0x50) = uVar1 + 1;
    }
    else {
      *(uint *)(unaff_RDI + 0x50) = uVar1 + 1;
    }
    puVar3 = (undefined8 *)((longlong)puVar3 + 4);
    *(undefined4 *)(*(longlong *)(unaff_RDI + 0x58) + (ulonglong)uVar1 * 4) = uVar2;
  } while (puVar3 != &uStack0000000000000040);
  FUN_14588fce0(uStack0000000000000040 ^ (ulonglong)&uStack0000000000000000);
  return;
}


