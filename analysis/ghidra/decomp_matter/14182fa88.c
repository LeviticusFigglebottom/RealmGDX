
void FUN_14182fa88(void)

{
  longlong in_RAX;
  undefined8 uVar1;
  undefined4 *unaff_RBX;
  undefined8 unaff_RSI;
  int unaff_EDI;
  undefined4 auStackX_20 [2];
  undefined8 in_stack_00000028;
  undefined8 in_stack_00000030;
  undefined4 in_stack_00000038;
  undefined8 in_stack_00000040;
  undefined4 in_stack_00000048;
  undefined1 uStack0000000000000050;
  int in_stack_000000a0;
  
  *(undefined8 *)(in_RAX + 8) = unaff_RSI;
  *(undefined4 *)(in_RAX + -0x40) = 6;
  *(undefined4 *)(in_RAX + -0x68) = 0;
  *(undefined4 *)(in_RAX + -0x50) = 0;
  *(undefined8 *)(in_RAX + -0x48) = 0;
  *(undefined4 *)(in_RAX + 0x18) = 0;
  *(undefined8 *)(in_RAX + -0x60) = 0;
  *(undefined8 *)(in_RAX + -0x58) = 0;
  FUN_14029da50(unaff_EDI,in_RAX + 0x18,in_RAX + -0x68);
  if (unaff_EDI == in_stack_000000a0) {
    uVar1 = FUN_1401ff6b0(&uStack0000000000000050);
    FUN_1400cb8c0(auStackX_20,uVar1);
    FUN_14009d2c0(&uStack0000000000000050);
  }
  *unaff_RBX = auStackX_20[0];
  *(undefined8 *)(unaff_RBX + 2) = in_stack_00000028;
  *(undefined8 *)(unaff_RBX + 4) = in_stack_00000030;
  unaff_RBX[6] = in_stack_00000038;
  *(undefined8 *)(unaff_RBX + 8) = in_stack_00000040;
  unaff_RBX[10] = in_stack_00000048;
  FUN_14009d2c0(auStackX_20);
  return;
}


