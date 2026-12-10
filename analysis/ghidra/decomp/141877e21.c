
void FUN_141877e21(void)

{
  char cVar1;
  char *unaff_RBX;
  int *unaff_RDI;
  undefined1 uStack0000000000000000;
  longlong *plStackX_20;
  undefined1 uStack0000000000000038;
  undefined4 uStack0000000000000040;
  int iStack0000000000000048;
  int iStack000000000000004c;
  int iStack0000000000000050;
  int iStack0000000000000054;
  ulonglong in_stack_00000058;
  
  if (unaff_RBX[*unaff_RDI] != '\0') {
    FUN_144db7760();
  }
  *unaff_RDI = uStack0000000000000040;
  uStack0000000000000040 = 0;
  unaff_RDI[2] = iStack0000000000000048;
  unaff_RDI[3] = iStack000000000000004c;
  unaff_RDI[4] = iStack0000000000000050;
  unaff_RDI[5] = iStack0000000000000054;
  if (*unaff_RBX != '\0') {
    FUN_144db7760(&uStack0000000000000040);
  }
  if ((((plStackX_20 != (longlong *)0x0) && (cVar1 = FUN_144de8da0(), cVar1 != '\0')) &&
      (plStackX_20 != (longlong *)0x0)) && (cVar1 = FUN_144dde600(plStackX_20), cVar1 != '\0')) {
    (**(code **)(*plStackX_20 + 0x148))(plStackX_20,0);
    FUN_144d5e390(plStackX_20,0);
  }
  FUN_14002dda0(&uStack0000000000000038);
  FUN_14588fce0(in_stack_00000058 ^ (ulonglong)&uStack0000000000000000);
  return;
}


