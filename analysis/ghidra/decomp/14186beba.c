
void FUN_14186beba(void)

{
  longlong unaff_RBP;
  undefined8 unaff_R13;
  undefined1 uStack0000000000000000;
  
  FUN_141867560(unaff_RBP + -0x60);
  if (*(longlong *)(unaff_RBP + -0x58) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + -0x58),0);
    *(undefined8 *)(unaff_RBP + -0x58) = unaff_R13;
    *(int *)(unaff_RBP + -0x5c) = (int)unaff_R13;
  }
  FUN_141863f00(unaff_RBP + -0x70);
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x38) ^ (ulonglong)&uStack0000000000000000);
  return;
}


