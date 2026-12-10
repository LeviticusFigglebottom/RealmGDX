
void FUN_14186a20f(void)

{
  int iVar1;
  undefined8 uVar2;
  undefined4 uVar3;
  undefined8 unaff_RBX;
  longlong unaff_RBP;
  undefined4 *unaff_RSI;
  int unaff_EDI;
  
  uVar3 = (undefined4)unaff_RBX;
  *(undefined4 *)(unaff_RBP + -0x21) = uVar3;
  *(undefined4 *)(unaff_RBP + -9) = uVar3;
  *(undefined8 *)(unaff_RBP + -1) = unaff_RBX;
  *(undefined4 *)(unaff_RBP + 0x77) = uVar3;
  *(undefined8 *)(unaff_RBP + -0x19) = 0;
  *(undefined8 *)(unaff_RBP + -0x11) = 0;
  *(undefined4 *)(unaff_RBP + 7) = 6;
  FUN_140f1d140(unaff_EDI,unaff_RBP + 0x77,unaff_RBP + -0x21);
  FUN_140f1d140(unaff_EDI,unaff_RBP + 0x77,unaff_RBP + -0x21);
  iVar1 = *(int *)(unaff_RBP + 0x77);
  if (unaff_EDI == iVar1) {
    uVar2 = FUN_1401ff6b0(unaff_RBP + 0xf);
    FUN_1400cb8c0(unaff_RBP + -0x21,uVar2);
    FUN_14009d2c0(unaff_RBP + 0xf);
  }
  *(int *)(unaff_RBP + 0x77) = iVar1 + 1;
  FUN_14029da50(unaff_EDI,unaff_RBP + 0x77,unaff_RBP + -0x21);
  *unaff_RSI = *(undefined4 *)(unaff_RBP + -0x21);
  *(undefined8 *)(unaff_RSI + 2) = *(undefined8 *)(unaff_RBP + -0x19);
  *(undefined8 *)(unaff_RSI + 4) = *(undefined8 *)(unaff_RBP + -0x11);
  unaff_RSI[6] = *(undefined4 *)(unaff_RBP + -9);
  *(undefined8 *)(unaff_RSI + 8) = *(undefined8 *)(unaff_RBP + -1);
  unaff_RSI[10] = *(undefined4 *)(unaff_RBP + 7);
  *(undefined8 *)(unaff_RBP + -0x19) = unaff_RBX;
  *(undefined8 *)(unaff_RBP + -0x11) = unaff_RBX;
  *(undefined8 *)(unaff_RBP + -1) = unaff_RBX;
  FUN_14009d2c0(unaff_RBP + -0x21);
  return;
}


