
void FUN_141869efd(void)

{
  undefined8 uVar1;
  int unaff_EBX;
  longlong unaff_RBP;
  undefined4 *unaff_RDI;
  
  *(undefined4 *)(unaff_RBP + -0x38) = 6;
  *(undefined4 *)(unaff_RBP + -0x60) = 0;
  *(undefined4 *)(unaff_RBP + -0x48) = 0;
  *(undefined8 *)(unaff_RBP + -0x40) = 0;
  *(undefined8 *)(unaff_RBP + -0x58) = 0;
  *(undefined8 *)(unaff_RBP + -0x50) = 0;
  if (unaff_EBX == 0) {
    uVar1 = FUN_1401dca10(unaff_RBP + -0x30);
  }
  else {
    if (unaff_EBX != 1) goto LAB_141869f52;
    uVar1 = FUN_1401ff6b0(unaff_RBP + -0x30);
  }
  FUN_1400cb8c0(unaff_RBP + -0x60,uVar1);
  FUN_14009d2c0(unaff_RBP + -0x30);
LAB_141869f52:
  *(undefined4 *)(unaff_RBP + 0x20) = 2;
  FUN_14029da50(unaff_EBX,unaff_RBP + 0x20,unaff_RBP + -0x60);
  if (unaff_EBX == *(int *)(unaff_RBP + 0x20)) {
    uVar1 = FUN_1400d1950(unaff_RBP + -0x30);
    FUN_1400cb8c0(unaff_RBP + -0x60,uVar1);
    FUN_14009d2c0(unaff_RBP + -0x30);
  }
  *unaff_RDI = *(undefined4 *)(unaff_RBP + -0x60);
  *(undefined8 *)(unaff_RDI + 2) = *(undefined8 *)(unaff_RBP + -0x58);
  *(undefined8 *)(unaff_RDI + 4) = *(undefined8 *)(unaff_RBP + -0x50);
  unaff_RDI[6] = *(undefined4 *)(unaff_RBP + -0x48);
  *(undefined8 *)(unaff_RDI + 8) = *(undefined8 *)(unaff_RBP + -0x40);
  unaff_RDI[10] = *(undefined4 *)(unaff_RBP + -0x38);
  *(undefined8 *)(unaff_RBP + -0x58) = 0;
  *(undefined8 *)(unaff_RBP + -0x50) = 0;
  *(undefined8 *)(unaff_RBP + -0x40) = 0;
  FUN_14009d2c0(unaff_RBP + -0x60);
  return;
}


