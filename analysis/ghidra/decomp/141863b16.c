
void FUN_141863b16(void)

{
  longlong unaff_RBX;
  int unaff_EDI;
  int *unaff_R15;
  undefined1 uStack0000000000000000;
  undefined4 uStack0000000000000060;
  int iStack0000000000000068;
  int iStack000000000000006c;
  int iStack0000000000000070;
  int iStack0000000000000074;
  ulonglong in_stack_00000078;
  
  if (*(char *)(*unaff_R15 + unaff_RBX) != (char)unaff_EDI) {
    FUN_144db7760();
  }
  *unaff_R15 = uStack0000000000000060;
  unaff_R15[2] = iStack0000000000000068;
  unaff_R15[3] = iStack000000000000006c;
  unaff_R15[4] = iStack0000000000000070;
  unaff_R15[5] = iStack0000000000000074;
  if (*(char *)(unaff_EDI + unaff_RBX) != '\0') {
    FUN_144db7760(&uStack0000000000000060);
  }
  FUN_14588fce0(in_stack_00000078 ^ (ulonglong)&uStack0000000000000000);
  return;
}


