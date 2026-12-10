
void FUN_14182916e(void)

{
  char cVar1;
  longlong *in_stack_00000050;
  undefined1 uStack0000000000000060;
  
  cVar1 = FUN_144de8da0();
  if ((cVar1 != '\0') && (in_stack_00000050 != (longlong *)0x0)) {
    cVar1 = FUN_144dde600(in_stack_00000050);
    if (cVar1 != '\0') {
      (**(code **)(*in_stack_00000050 + 0x148))(in_stack_00000050,0);
      FUN_144d5e390(in_stack_00000050,0);
    }
  }
  FUN_14002db00(&uStack0000000000000060);
  return;
}


