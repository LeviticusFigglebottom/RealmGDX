
void FUN_14182aa9c(void)

{
  longlong unaff_RBX;
  int unaff_EDI;
  int *unaff_R14;
  undefined1 uStack0000000000000000;
  undefined1 uStack0000000000000060;
  undefined4 uStack0000000000000078;
  int iStack0000000000000080;
  int iStack0000000000000084;
  int iStack0000000000000088;
  int iStack000000000000008c;
  ulonglong in_stack_00000090;
  
  if (*(char *)(*unaff_R14 + unaff_RBX) != (char)unaff_EDI) {
    FUN_144db7760();
  }
  *unaff_R14 = uStack0000000000000078;
  unaff_R14[2] = iStack0000000000000080;
  unaff_R14[3] = iStack0000000000000084;
  unaff_R14[4] = iStack0000000000000088;
  unaff_R14[5] = iStack000000000000008c;
  if (*(char *)(unaff_EDI + unaff_RBX) != '\0') {
    FUN_144db7760(&uStack0000000000000078);
  }
  func_0x000144d88d50(&uStack0000000000000060);
  FUN_14588fce0(in_stack_00000090 ^ (ulonglong)&uStack0000000000000000);
  return;
}


