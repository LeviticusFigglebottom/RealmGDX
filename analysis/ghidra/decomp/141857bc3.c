
void FUN_141857bc3(void)

{
  longlong *plVar1;
  char cVar2;
  ulonglong *puVar3;
  longlong lVar4;
  ulonglong uVar5;
  ulonglong uVar6;
  uint uVar7;
  longlong unaff_RDI;
  ulonglong unaff_R15;
  undefined1 uStack00000000000000a8;
  
  FUN_14014a330(unaff_RDI + 0x1b0);
  uVar6 = unaff_R15 & 0xffffffff;
  if ((int)unaff_R15 < *(int *)(unaff_RDI + 0x158)) {
    do {
      puVar3 = (ulonglong *)
               FUN_144f59880(&uStack00000000000000a8,*(undefined4 *)(unaff_RDI + 0x150),
                             *(undefined4 *)(unaff_RDI + 0x154),0,2);
      FUN_1401b2380(unaff_RDI + 0x1b0,puVar3);
      if (*puVar3 != 0) {
        cVar2 = FUN_144de8da0();
        if ((cVar2 != '\0') && (plVar1 = (longlong *)*puVar3, plVar1 != (longlong *)0x0)) {
          cVar2 = FUN_144dde600(plVar1);
          if (cVar2 != '\0') {
            (**(code **)(*plVar1 + 0x148))(plVar1,0);
            FUN_144d5e390(plVar1,0);
          }
        }
        *puVar3 = unaff_R15;
      }
      uVar7 = (int)uVar6 + 1;
      uVar6 = (ulonglong)uVar7;
    } while ((int)uVar7 < *(int *)(unaff_RDI + 0x158));
  }
  lVar4 = FUN_144d5e2b0(0x220,0);
  if (lVar4 != 0) {
    uVar5 = FUN_142b3d1f0(lVar4);
    uVar6 = unaff_R15;
    if (uVar5 == 0) goto LAB_141857cb5;
    cVar2 = FUN_144de8880(uVar5);
    uVar6 = uVar5;
    if (cVar2 != '\0') goto LAB_141857cb5;
  }
  uVar6 = unaff_R15;
LAB_141857cb5:
  FUN_144dde580(uVar6);
  plVar1 = *(longlong **)(unaff_RDI + 400);
  *(ulonglong *)(unaff_RDI + 400) = uVar6;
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


