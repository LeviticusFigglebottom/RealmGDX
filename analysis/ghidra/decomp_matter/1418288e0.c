
void FUN_1418288e0(void)

{
  char cVar1;
  undefined8 *unaff_RBX;
  undefined4 unaff_EDI;
  undefined4 *unaff_R12;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  undefined1 uStack0000000000000060;
  undefined1 uStack000000000000006c;
  
  *(undefined4 *)unaff_RBX = 2;
  *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
  *(undefined4 *)(unaff_RBX + 1) = 10;
  FUN_144db59c0();
  cVar1 = func_0x000144db8840(*unaff_R12,10);
  if (cVar1 == '\0') {
    *unaff_RBX = 2;
    *(undefined4 *)(unaff_RBX + 1) = 10;
  }
  FUN_144db59c0();
  (*in_stack_00000058)(in_stack_00000050,&uStack000000000000006c,&uStack0000000000000060,unaff_EDI);
  return;
}


