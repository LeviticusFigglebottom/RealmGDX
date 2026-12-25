
void FUN_141857bf0(void)

{
  longlong *plVar1;
  char cVar2;
  longlong *plVar3;
  longlong lVar4;
  longlong lVar5;
  int unaff_EBP;
  longlong unaff_RDI;
  longlong unaff_R15;
  undefined1 uStack00000000000000a8;
  
  do {
    plVar3 = (longlong *)
             FUN_144f59880(&uStack00000000000000a8,*(undefined4 *)(unaff_RDI + 0x150),
                           *(undefined4 *)(unaff_RDI + 0x154),0,2);
    FUN_1401b2380(unaff_RDI + 0x1b0,plVar3);
    if (*plVar3 != 0) {
      cVar2 = FUN_144de8da0();
      if ((cVar2 != '\0') && (plVar1 = (longlong *)*plVar3, plVar1 != (longlong *)0x0)) {
        cVar2 = FUN_144dde600(plVar1);
        if (cVar2 != '\0') {
          (**(code **)(*plVar1 + 0x148))(plVar1,0);
          FUN_144d5e390(plVar1,0);
        }
      }
      *plVar3 = unaff_R15;
    }
    unaff_EBP = unaff_EBP + 1;
  } while (unaff_EBP < *(int *)(unaff_RDI + 0x158));
  lVar4 = FUN_144d5e2b0(0x220,0);
  if (lVar4 != 0) {
    lVar5 = FUN_142b3d1f0(lVar4);
    lVar4 = unaff_R15;
    if (lVar5 == 0) goto LAB_141857cb5;
    cVar2 = FUN_144de8880(lVar5);
    lVar4 = lVar5;
    if (cVar2 != '\0') goto LAB_141857cb5;
  }
  lVar4 = unaff_R15;
LAB_141857cb5:
  FUN_144dde580(lVar4);
  plVar3 = *(longlong **)(unaff_RDI + 400);
  *(longlong *)(unaff_RDI + 400) = lVar4;
  if (plVar3 != (longlong *)0x0) {
    cVar2 = FUN_144de8da0(plVar3);
    if (cVar2 != '\0') {
      cVar2 = FUN_144dde600(plVar3);
      if (cVar2 != '\0') {
        (**(code **)(*plVar3 + 0x148))(plVar3,0);
        FUN_144d5e390(plVar3,0);
      }
    }
  }
  FUN_142b436b0(*(undefined8 *)(unaff_RDI + 400),2,*(undefined4 *)(unaff_RDI + 0x150),
                *(undefined4 *)(unaff_RDI + 0x154),*(undefined4 *)(unaff_RDI + 0x158));
  return;
}


