
void FUN_14186a976(undefined8 param_1,undefined8 param_2,int param_3)

{
  undefined8 uVar1;
  undefined4 *unaff_RBX;
  longlong unaff_RBP;
  
  *(undefined4 *)(unaff_RBP + -0x38) = 6;
  *(undefined4 *)(unaff_RBP + -0x60) = 0;
  *(undefined4 *)(unaff_RBP + -0x48) = 0;
  *(undefined8 *)(unaff_RBP + -0x40) = 0;
  *(undefined8 *)(unaff_RBP + -0x58) = 0;
  *(undefined8 *)(unaff_RBP + -0x50) = 0;
  if ((param_3 == 0) || (param_3 == 1)) {
    uVar1 = FUN_1401ff6b0(unaff_RBP + -0x30);
  }
  else {
    if ((param_3 != 2) && (param_3 != 3)) goto LAB_14186a9d9;
    uVar1 = FUN_1401dca10(unaff_RBP + -0x30);
  }
  FUN_1400cb8c0(unaff_RBP + -0x60,uVar1);
  FUN_14009d2c0(unaff_RBP + -0x30);
LAB_14186a9d9:
  *unaff_RBX = *(undefined4 *)(unaff_RBP + -0x60);
  *(undefined8 *)(unaff_RBX + 2) = *(undefined8 *)(unaff_RBP + -0x58);
  *(undefined8 *)(unaff_RBX + 4) = *(undefined8 *)(unaff_RBP + -0x50);
  unaff_RBX[6] = *(undefined4 *)(unaff_RBP + -0x48);
  *(undefined8 *)(unaff_RBX + 8) = *(undefined8 *)(unaff_RBP + -0x40);
  unaff_RBX[10] = *(undefined4 *)(unaff_RBP + -0x38);
  *(undefined8 *)(unaff_RBP + -0x58) = 0;
  *(undefined8 *)(unaff_RBP + -0x50) = 0;
  *(undefined8 *)(unaff_RBP + -0x40) = 0;
  FUN_14009d2c0(unaff_RBP + -0x60);
  return;
}


