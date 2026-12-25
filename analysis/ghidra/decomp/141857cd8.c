
void FUN_141857cd8(void)

{
  char cVar1;
  longlong *unaff_RSI;
  longlong unaff_RDI;
  
  cVar1 = FUN_144de8da0();
  if (cVar1 != '\0') {
    cVar1 = FUN_144dde600();
    if (cVar1 != '\0') {
      (**(code **)(*unaff_RSI + 0x148))();
      FUN_144d5e390();
    }
  }
  FUN_142b436b0(*(undefined8 *)(unaff_RDI + 400),2,*(undefined4 *)(unaff_RDI + 0x150),
                *(undefined4 *)(unaff_RDI + 0x154),*(undefined4 *)(unaff_RDI + 0x158));
  return;
}


