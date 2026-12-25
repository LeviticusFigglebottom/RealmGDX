
void FUN_141863ad0(void)

{
  undefined8 *unaff_RBX;
  int unaff_EDI;
  int *unaff_R15;
  undefined4 uVar1;
  undefined1 uStack0000000000000000;
  code *in_stack_00000058;
  int iStack0000000000000060;
  int iStack0000000000000068;
  int iStack000000000000006c;
  int iStack0000000000000070;
  int iStack0000000000000074;
  ulonglong in_stack_00000078;
  
  *unaff_RBX = 2;
  *(undefined4 *)(unaff_RBX + 1) = 3;
  FUN_144db7460();
  uVar1 = (*in_stack_00000058)();
  func_0x000144db4910(&iStack0000000000000060,uVar1);
  if (unaff_R15 != &iStack0000000000000060) {
    if ((&UNK_14592c548)[*unaff_R15] != (char)unaff_EDI) {
      FUN_144db7760();
    }
    *unaff_R15 = iStack0000000000000060;
    unaff_R15[2] = iStack0000000000000068;
    unaff_R15[3] = iStack000000000000006c;
    unaff_R15[4] = iStack0000000000000070;
    unaff_R15[5] = iStack0000000000000074;
    iStack0000000000000060 = unaff_EDI;
  }
  if ((&UNK_14592c548)[iStack0000000000000060] != '\0') {
    FUN_144db7760(&iStack0000000000000060);
  }
  FUN_14588fce0(in_stack_00000078 ^ (ulonglong)&uStack0000000000000000);
  return;
}


