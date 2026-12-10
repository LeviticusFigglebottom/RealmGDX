
void FUN_141857c93(void)

{
  longlong *plVar1;
  char cVar2;
  longlong lVar3;
  longlong lVar4;
  longlong unaff_RDI;
  longlong unaff_R15;
  
  lVar3 = FUN_142b3d1f0();
  lVar4 = unaff_R15;
  if (lVar3 != 0) {
    cVar2 = FUN_144de8880(lVar3);
    lVar4 = lVar3;
    if (cVar2 == '\0') {
      lVar4 = unaff_R15;
    }
  }
  FUN_144dde580(lVar4);
  plVar1 = *(longlong **)(unaff_RDI + 400);
  *(longlong *)(unaff_RDI + 400) = lVar4;
  if (plVar1 != (longlong *)0x0) {
    cVar2 = FUN_144de8da0(plVar1);
    if (cVar2 != '\0') {
      cVar2 = FUN_144dde600(plVar1);
      if (cVar2 != '\0') {
        (**(code **)(*plVar1 + 0x148))(plVar1,0);
        FUN_144d5e390(plVar1,0);
      }
    }
  }
  FUN_142b436b0(*(undefined8 *)(unaff_RDI + 400),2,*(undefined4 *)(unaff_RDI + 0x150),
                *(undefined4 *)(unaff_RDI + 0x154),*(undefined4 *)(unaff_RDI + 0x158));
  return;
}


