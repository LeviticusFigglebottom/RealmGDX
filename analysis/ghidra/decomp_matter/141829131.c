
void FUN_141829131(void)

{
  longlong *plVar1;
  char cVar2;
  undefined8 *unaff_RBX;
  code *unaff_R15;
  undefined8 uStack0000000000000050;
  undefined1 uStack0000000000000060;
  
  *unaff_RBX = 2;
  *(undefined4 *)(unaff_RBX + 1) = 0x18;
  FUN_14182b4c0(&uStack0000000000000050);
  (*unaff_R15)();
  if (uStack0000000000000050 != (longlong *)0x0) {
    cVar2 = FUN_144de8da0();
    plVar1 = uStack0000000000000050;
    if ((cVar2 != '\0') && (uStack0000000000000050 != (longlong *)0x0)) {
      cVar2 = FUN_144dde600(uStack0000000000000050);
      if (cVar2 != '\0') {
        (**(code **)(*plVar1 + 0x148))(plVar1,0);
        FUN_144d5e390(plVar1,0);
      }
    }
    uStack0000000000000050 = (longlong *)0x0;
  }
  FUN_14002db00(&uStack0000000000000060);
  return;
}


