
void FUN_141852a05(void)

{
  char cVar1;
  undefined8 *unaff_RBX;
  undefined4 *unaff_R12;
  undefined4 uVar2;
  undefined4 uVar3;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  
  *(undefined4 *)unaff_RBX = 2;
  *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
  *(undefined4 *)(unaff_RBX + 1) = 3;
  uVar2 = FUN_144db7460();
  cVar1 = func_0x000144db8840(*unaff_R12,3);
  if (cVar1 == '\0') {
    *unaff_RBX = 2;
    *(undefined4 *)(unaff_RBX + 1) = 3;
  }
  uVar3 = FUN_144db7460();
  (*in_stack_00000058)(in_stack_00000050,uVar3,uVar2);
  return;
}


