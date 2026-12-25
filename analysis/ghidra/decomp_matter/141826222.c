
void FUN_141826222(void)

{
  longlong unaff_RBX;
  undefined4 uVar1;
  undefined8 unaff_RBP;
  ulonglong unaff_RSI;
  
  *(undefined8 *)(unaff_RBX + 400) = unaff_RBP;
  uVar1 = (undefined4)unaff_RBP;
  if (*(longlong *)(unaff_RBX + 0x188) != 0) {
    *(undefined4 *)(unaff_RBX + 0x180) = uVar1;
    FUN_144d5e390(*(longlong *)(unaff_RBX + 0x188),0);
    *(undefined8 *)(unaff_RBX + 0x188) = unaff_RBP;
    *(undefined4 *)(unaff_RBX + 0x184) = uVar1;
  }
  if (*(longlong *)(unaff_RBX + 0x178) != 0) {
    *(undefined4 *)(unaff_RBX + 0x170) = uVar1;
    FUN_144d5e390(*(longlong *)(unaff_RBX + 0x178),0);
    *(undefined8 *)(unaff_RBX + 0x178) = unaff_RBP;
    *(undefined4 *)(unaff_RBX + 0x174) = uVar1;
  }
  if (*(longlong *)(unaff_RBX + 0x168) != 0) {
    *(undefined4 *)(unaff_RBX + 0x160) = uVar1;
    FUN_144d5e390(*(longlong *)(unaff_RBX + 0x168),0);
    *(undefined8 *)(unaff_RBX + 0x168) = unaff_RBP;
    *(undefined4 *)(unaff_RBX + 0x164) = uVar1;
  }
  FUN_144dc8500();
  if ((unaff_RSI & 1) != 0) {
    func_0x00014588f8a8();
  }
  return;
}


