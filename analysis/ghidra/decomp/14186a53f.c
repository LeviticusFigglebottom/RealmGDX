
void FUN_14186a53f(void)

{
  int iVar1;
  undefined8 uVar2;
  undefined4 uVar3;
  undefined8 unaff_RBX;
  longlong unaff_RBP;
  int unaff_ESI;
  undefined4 *unaff_RDI;
  
  uVar3 = (undefined4)unaff_RBX;
  *(undefined4 *)(unaff_RBP + -0x21) = uVar3;
  *(undefined4 *)(unaff_RBP + -9) = uVar3;
  *(undefined8 *)(unaff_RBP + -1) = unaff_RBX;
  *(undefined4 *)(unaff_RBP + 0x77) = uVar3;
  *(undefined8 *)(unaff_RBP + -0x19) = 0;
  *(undefined8 *)(unaff_RBP + -0x11) = 0;
  *(undefined4 *)(unaff_RBP + 7) = 6;
  FUN_140f1d140(unaff_ESI,unaff_RBP + 0x77,unaff_RBP + -0x21);
  FUN_140f1d140(unaff_ESI,unaff_RBP + 0x77,unaff_RBP + -0x21);
  iVar1 = *(int *)(unaff_RBP + 0x77);
  if (unaff_ESI == iVar1) {
    uVar2 = FUN_1401ff6b0(unaff_RBP + 0xf);
    FUN_1400cb8c0(unaff_RBP + -0x21,uVar2);
    FUN_14009d2c0(unaff_RBP + 0xf);
  }
  *(int *)(unaff_RBP + 0x77) = iVar1 + 1;
  FUN_14029da50(unaff_ESI,unaff_RBP + 0x77,unaff_RBP + -0x21);
  *unaff_RDI = *(undefined4 *)(unaff_RBP + -0x21);
  *(undefined8 *)(unaff_RDI + 2) = *(undefined8 *)(unaff_RBP + -0x19);
  *(undefined8 *)(unaff_RDI + 4) = *(undefined8 *)(unaff_RBP + -0x11);
  unaff_RDI[6] = *(undefined4 *)(unaff_RBP + -9);
  *(undefined8 *)(unaff_RDI + 8) = *(undefined8 *)(unaff_RBP + -1);
  unaff_RDI[10] = *(undefined4 *)(unaff_RBP + 7);
  *(undefined8 *)(unaff_RBP + -0x19) = unaff_RBX;
  *(undefined8 *)(unaff_RBP + -0x11) = unaff_RBX;
  *(undefined8 *)(unaff_RBP + -1) = unaff_RBX;
  FUN_14009d2c0(unaff_RBP + -0x21);
  return;
}


