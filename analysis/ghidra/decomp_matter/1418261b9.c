
void FUN_1418261b9(longlong param_1,ulonglong param_2)

{
  longlong *plVar1;
  char cVar2;
  longlong unaff_RBX;
  
  FUN_14014a330(param_1 + 0x1b0);
  if (*(longlong *)(unaff_RBX + 400) != 0) {
    cVar2 = FUN_144de8da0();
    if (((cVar2 != '\0') && (plVar1 = *(longlong **)(unaff_RBX + 400), plVar1 != (longlong *)0x0))
       && (cVar2 = FUN_144dde600(plVar1), cVar2 != '\0')) {
      (**(code **)(*plVar1 + 0x148))(plVar1,0);
      FUN_144d5e390(plVar1,0);
    }
    *(undefined8 *)(unaff_RBX + 400) = 0;
  }
  if (*(longlong *)(unaff_RBX + 0x188) != 0) {
    *(undefined4 *)(unaff_RBX + 0x180) = 0;
    FUN_144d5e390(*(longlong *)(unaff_RBX + 0x188),0);
    *(undefined8 *)(unaff_RBX + 0x188) = 0;
    *(undefined4 *)(unaff_RBX + 0x184) = 0;
  }
  if (*(longlong *)(unaff_RBX + 0x178) != 0) {
    *(undefined4 *)(unaff_RBX + 0x170) = 0;
    FUN_144d5e390(*(longlong *)(unaff_RBX + 0x178),0);
    *(undefined8 *)(unaff_RBX + 0x178) = 0;
    *(undefined4 *)(unaff_RBX + 0x174) = 0;
  }
  if (*(longlong *)(unaff_RBX + 0x168) != 0) {
    *(undefined4 *)(unaff_RBX + 0x160) = 0;
    FUN_144d5e390(*(longlong *)(unaff_RBX + 0x168),0);
    *(undefined8 *)(unaff_RBX + 0x168) = 0;
    *(undefined4 *)(unaff_RBX + 0x164) = 0;
  }
  FUN_144dc8500();
  if ((param_2 & 1) != 0) {
    func_0x00014588f8a8();
  }
  return;
}


