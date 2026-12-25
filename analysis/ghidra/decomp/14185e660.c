
void FUN_14185e660(void)

{
  uint uVar1;
  undefined4 uVar2;
  undefined8 *unaff_RSI;
  longlong unaff_RDI;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000040;
  
  do {
    uVar1 = *(uint *)(unaff_RDI + 0x50);
    uVar2 = *(undefined4 *)unaff_RSI;
    if (uVar1 == *(uint *)(unaff_RDI + 0x54)) {
      FUN_1401b2620(unaff_RDI + 0x50,uVar1 + 1);
      uVar1 = *(uint *)(unaff_RDI + 0x50);
      *(uint *)(unaff_RDI + 0x50) = uVar1 + 1;
    }
    else {
      *(uint *)(unaff_RDI + 0x50) = uVar1 + 1;
    }
    unaff_RSI = (undefined8 *)((longlong)unaff_RSI + 4);
    *(undefined4 *)(*(longlong *)(unaff_RDI + 0x58) + (ulonglong)uVar1 * 4) = uVar2;
  } while (unaff_RSI != &uStack0000000000000040);
  FUN_14588fce0(uStack0000000000000040 ^ (ulonglong)&uStack0000000000000000);
  return;
}


