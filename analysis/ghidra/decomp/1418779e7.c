
void FUN_1418779e7(void)

{
  char cVar1;
  char *unaff_RBX;
  int *unaff_R14;
  undefined1 uStack0000000000000000;
  longlong *in_stack_00000050;
  undefined1 uStack0000000000000058;
  undefined1 uStack0000000000000068;
  undefined4 uStack0000000000000078;
  int iStack0000000000000080;
  int iStack0000000000000084;
  int iStack0000000000000088;
  int iStack000000000000008c;
  ulonglong in_stack_00000090;
  
  if (unaff_RBX[*unaff_R14] != '\0') {
    FUN_144db7760();
  }
  *unaff_R14 = uStack0000000000000078;
  uStack0000000000000078 = 0;
  unaff_R14[2] = iStack0000000000000080;
  unaff_R14[3] = iStack0000000000000084;
  unaff_R14[4] = iStack0000000000000088;
  unaff_R14[5] = iStack000000000000008c;
  if (*unaff_RBX != '\0') {
    FUN_144db7760(&uStack0000000000000078);
  }
  if ((((in_stack_00000050 != (longlong *)0x0) && (cVar1 = FUN_144de8da0(), cVar1 != '\0')) &&
      (in_stack_00000050 != (longlong *)0x0)) &&
     (cVar1 = FUN_144dde600(in_stack_00000050), cVar1 != '\0')) {
    (**(code **)(*in_stack_00000050 + 0x148))(in_stack_00000050,0);
    FUN_144d5e390(in_stack_00000050,0);
  }
  FUN_14002df10(&uStack0000000000000058);
  FUN_144e6f8b0(&uStack0000000000000068);
  FUN_14588fce0(in_stack_00000090 ^ (ulonglong)&uStack0000000000000000);
  return;
}


