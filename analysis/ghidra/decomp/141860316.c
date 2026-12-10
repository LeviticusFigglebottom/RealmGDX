
void FUN_141860316(void)

{
  char cVar1;
  undefined4 uVar2;
  undefined8 *unaff_RBX;
  undefined4 *unaff_R12;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  undefined1 uStack0000000000000060;
  
  *(undefined4 *)unaff_RBX = 2;
  *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
  *(undefined4 *)(unaff_RBX + 1) = 0x14;
  FUN_144db51d0();
  cVar1 = func_0x000144db8840(*unaff_R12,2);
  if (cVar1 == '\0') {
    *unaff_RBX = 2;
    *(undefined4 *)(unaff_RBX + 1) = 2;
  }
  uVar2 = func_0x000144db73e0();
  (*in_stack_00000058)(in_stack_00000050,uVar2,&uStack0000000000000060);
  return;
}


