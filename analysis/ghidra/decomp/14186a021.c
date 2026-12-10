
void FUN_14186a021(undefined8 param_1,undefined8 param_2,int param_3,undefined8 param_4,
                  undefined8 param_5,undefined8 param_6,undefined4 param_7,undefined8 param_8,
                  undefined4 param_9,undefined1 param_10)

{
  longlong in_RAX;
  undefined8 uVar1;
  undefined4 *unaff_RBX;
  undefined8 unaff_RDI;
  undefined4 auStackX_20 [2];
  
  *(undefined8 *)(in_RAX + 8) = unaff_RDI;
  *(undefined4 *)(in_RAX + -0x40) = 6;
  *(undefined4 *)(in_RAX + -0x68) = 0;
  *(undefined4 *)(in_RAX + -0x50) = 0;
  *(undefined8 *)(in_RAX + -0x48) = 0;
  *(undefined8 *)(in_RAX + -0x60) = 0;
  *(undefined8 *)(in_RAX + -0x58) = 0;
  if ((param_3 == 0) || (param_3 == 1)) {
    uVar1 = FUN_1401dca10(&param_10);
    FUN_1400cb8c0(auStackX_20,uVar1);
    FUN_14009d2c0(&param_10);
  }
  *unaff_RBX = auStackX_20[0];
  *(undefined8 *)(unaff_RBX + 2) = param_5;
  *(undefined8 *)(unaff_RBX + 4) = param_6;
  unaff_RBX[6] = param_7;
  *(undefined8 *)(unaff_RBX + 8) = param_8;
  unaff_RBX[10] = param_9;
  FUN_14009d2c0(auStackX_20);
  return;
}


