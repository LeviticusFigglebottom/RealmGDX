
void FUN_141862154(void)

{
  undefined4 uVar1;
  undefined8 *unaff_RBX;
  undefined4 unaff_EBP;
  undefined4 unaff_ESI;
  int unaff_EDI;
  int *unaff_R15;
  undefined1 uStack0000000000000000;
  undefined8 in_stack_00000058;
  code *in_stack_00000060;
  int iStack0000000000000068;
  int iStack0000000000000070;
  int iStack0000000000000074;
  int iStack0000000000000078;
  int iStack000000000000007c;
  ulonglong in_stack_00000080;
  
  *unaff_RBX = 2;
  *(undefined4 *)(unaff_RBX + 1) = 2;
  uVar1 = func_0x000144db73e0();
  uVar1 = (*in_stack_00000060)(in_stack_00000058,uVar1,unaff_ESI,unaff_EBP);
  func_0x000144db48d0(&iStack0000000000000068,uVar1);
  if (unaff_R15 != &iStack0000000000000068) {
    if ((&UNK_14592c548)[*unaff_R15] != (char)unaff_EDI) {
      FUN_144db7760();
    }
    *unaff_R15 = iStack0000000000000068;
    unaff_R15[2] = iStack0000000000000070;
    unaff_R15[3] = iStack0000000000000074;
    unaff_R15[4] = iStack0000000000000078;
    unaff_R15[5] = iStack000000000000007c;
    iStack0000000000000068 = unaff_EDI;
  }
  if ((&UNK_14592c548)[iStack0000000000000068] != '\0') {
    FUN_144db7760(&iStack0000000000000068);
  }
  FUN_14588fce0(in_stack_00000080 ^ (ulonglong)&uStack0000000000000000);
  return;
}


