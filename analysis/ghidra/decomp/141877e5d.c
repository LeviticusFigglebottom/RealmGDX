
void FUN_141877e5d(void)

{
  char cVar1;
  undefined1 uStack0000000000000000;
  longlong *plStackX_20;
  undefined1 uStack0000000000000038;
  undefined1 uStack0000000000000040;
  ulonglong in_stack_00000058;
  
  FUN_144db7760(&uStack0000000000000040);
  if ((((plStackX_20 != (longlong *)0x0) && (cVar1 = FUN_144de8da0(), cVar1 != '\0')) &&
      (plStackX_20 != (longlong *)0x0)) && (cVar1 = FUN_144dde600(plStackX_20), cVar1 != '\0')) {
    (**(code **)(*plStackX_20 + 0x148))(plStackX_20,0);
    FUN_144d5e390(plStackX_20,0);
  }
  FUN_14002dda0(&uStack0000000000000038);
  FUN_14588fce0(in_stack_00000058 ^ (ulonglong)&uStack0000000000000000);
  return;
}


