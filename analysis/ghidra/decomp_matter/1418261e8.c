
void FUN_1418261e8(void)

{
  longlong *plVar1;
  char cVar2;
  longlong unaff_RBX;
  undefined4 uVar3;
  undefined8 unaff_RBP;
  ulonglong unaff_RSI;
  
  plVar1 = *(longlong **)(unaff_RBX + 400);
  if (plVar1 != (longlong *)0x0) {
    cVar2 = FUN_144dde600(plVar1);
    if (cVar2 != '\0') {
      (**(code **)(*plVar1 + 0x148))(plVar1,0);
      FUN_144d5e390(plVar1,0);
    }
  }
  *(undefined8 *)(unaff_RBX + 400) = unaff_RBP;
  uVar3 = (undefined4)unaff_RBP;
  if (*(longlong *)(unaff_RBX + 0x188) != 0) {
    *(undefined4 *)(unaff_RBX + 0x180) = uVar3;
    FUN_144d5e390(*(longlong *)(unaff_RBX + 0x188),0);
    *(undefined8 *)(unaff_RBX + 0x188) = unaff_RBP;
    *(undefined4 *)(unaff_RBX + 0x184) = uVar3;
  }
  if (*(longlong *)(unaff_RBX + 0x178) != 0) {
    *(undefined4 *)(unaff_RBX + 0x170) = uVar3;
    FUN_144d5e390(*(longlong *)(unaff_RBX + 0x178),0);
    *(undefined8 *)(unaff_RBX + 0x178) = unaff_RBP;
    *(undefined4 *)(unaff_RBX + 0x174) = uVar3;
  }
  if (*(longlong *)(unaff_RBX + 0x168) != 0) {
    *(undefined4 *)(unaff_RBX + 0x160) = uVar3;
    FUN_144d5e390(*(longlong *)(unaff_RBX + 0x168),0);
    *(undefined8 *)(unaff_RBX + 0x168) = unaff_RBP;
    *(undefined4 *)(unaff_RBX + 0x164) = uVar3;
  }
  FUN_144dc8500();
  if ((unaff_RSI & 1) != 0) {
    func_0x00014588f8a8();
  }
  return;
}


