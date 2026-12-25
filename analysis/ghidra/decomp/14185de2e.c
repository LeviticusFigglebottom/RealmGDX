
/* WARNING: Removing unreachable block (ram,0x00014185dfef) */
/* WARNING: Removing unreachable block (ram,0x00014185df86) */
/* WARNING: Removing unreachable block (ram,0x00014185e058) */

void FUN_14185de2e(void)

{
  longlong *plVar1;
  undefined8 uVar2;
  int iVar3;
  undefined8 uVar4;
  longlong lVar5;
  longlong unaff_RBX;
  longlong unaff_RBP;
  longlong unaff_R13;
  undefined8 *unaff_R14;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000040;
  longlong in_stack_00000050;
  longlong in_stack_00000060;
  longlong in_stack_00000070;
  undefined1 uStack0000000000000078;
  
  FUN_144db7760(unaff_RBP + 0x40);
  FUN_142ff47b0();
  func_0x000144e66510(&uStack0000000000000040);
  func_0x000144d88d50(&uStack0000000000000078);
  lVar5 = *(longlong *)(unaff_RBP + -0x60);
  uVar2 = *unaff_R14;
  uStack0000000000000040 = unaff_RBX;
  if (lVar5 == 0) {
    *(longlong *)(unaff_RBP + -0x58) = unaff_RBX;
  }
  else {
    uVar4 = FUN_1458e1830(lVar5);
    *(undefined8 *)(unaff_RBP + -0x58) = uVar4;
  }
  *(longlong *)(unaff_RBP + -0x60) = lVar5;
  FUN_144d66330(&uStack0000000000000040,unaff_RBP + -0x60);
  iVar3 = (**(code **)(*(longlong *)*unaff_R14 + 0x1c8))();
  FUN_143011000(uVar2,iVar3 + -1,&uStack0000000000000040);
  if (uStack0000000000000040 != 0) {
    LOCK();
    plVar1 = (longlong *)(uStack0000000000000040 + -0x18);
    lVar5 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if ((lVar5 == 1) &&
       (lVar5 = uStack0000000000000040 + -0x18, uStack0000000000000040 = unaff_RBX,
       FUN_144d5e390(lVar5,0), uStack0000000000000040 != unaff_RBX)) {
      FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
    }
  }
  func_0x000144e66510(unaff_RBP + -0x68);
  if (in_stack_00000050 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000050 + -0x18);
    lVar5 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar5 == 1) {
      FUN_144d5e390(in_stack_00000050 + -0x18,0);
    }
  }
  if (in_stack_00000060 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000060 + -0x18);
    lVar5 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar5 == 1) {
      FUN_144d5e390(in_stack_00000060 + -0x18,0);
    }
  }
  if (in_stack_00000070 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000070 + -0x18);
    lVar5 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar5 == 1) {
      FUN_144d5e390(in_stack_00000070 + -0x18,0);
    }
  }
  if (*(longlong *)(unaff_RBP + -0x70) != 0) {
    LOCK();
    plVar1 = (longlong *)(*(longlong *)(unaff_RBP + -0x70) + -0x18);
    lVar5 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar5 == 1) {
      lVar5 = *(longlong *)(unaff_RBP + -0x70);
      *(longlong *)(unaff_RBP + -0x70) = unaff_RBX;
      FUN_144d5e390(lVar5 + -0x18,0);
      if (*(longlong *)(unaff_RBP + -0x70) != unaff_RBX) {
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x58) ^ (ulonglong)&uStack0000000000000000);
  return;
}


