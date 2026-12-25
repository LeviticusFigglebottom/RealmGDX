
/* WARNING: Removing unreachable block (ram,0x00014185dfef) */
/* WARNING: Removing unreachable block (ram,0x00014185df0b) */
/* WARNING: Removing unreachable block (ram,0x00014185df86) */
/* WARNING: Removing unreachable block (ram,0x00014185e058) */

void FUN_14185ded6(void)

{
  longlong *plVar1;
  longlong lVar2;
  longlong in_RAX;
  longlong unaff_RBX;
  longlong unaff_RBP;
  longlong unaff_R13;
  undefined1 uStack0000000000000000;
  longlong in_stack_00000040;
  longlong in_stack_00000050;
  longlong in_stack_00000060;
  longlong in_stack_00000070;
  
  LOCK();
  plVar1 = (longlong *)(in_RAX + -0x18);
  lVar2 = *plVar1;
  *plVar1 = *plVar1 + unaff_R13;
  UNLOCK();
  if (lVar2 == 1) {
    FUN_144d5e390(in_stack_00000040 + -0x18,0);
  }
  func_0x000144e66510(unaff_RBP + -0x68);
  if (in_stack_00000050 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000050 + -0x18);
    lVar2 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar2 == 1) {
      FUN_144d5e390(in_stack_00000050 + -0x18,0);
    }
  }
  if (in_stack_00000060 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000060 + -0x18);
    lVar2 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar2 == 1) {
      FUN_144d5e390(in_stack_00000060 + -0x18,0);
    }
  }
  if (in_stack_00000070 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000070 + -0x18);
    lVar2 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar2 == 1) {
      FUN_144d5e390(in_stack_00000070 + -0x18,0);
    }
  }
  if (*(longlong *)(unaff_RBP + -0x70) != 0) {
    LOCK();
    plVar1 = (longlong *)(*(longlong *)(unaff_RBP + -0x70) + -0x18);
    lVar2 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar2 == 1) {
      lVar2 = *(longlong *)(unaff_RBP + -0x70);
      *(longlong *)(unaff_RBP + -0x70) = unaff_RBX;
      FUN_144d5e390(lVar2 + -0x18,0);
      if (*(longlong *)(unaff_RBP + -0x70) != unaff_RBX) {
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x58) ^ (ulonglong)&uStack0000000000000000);
  return;
}


