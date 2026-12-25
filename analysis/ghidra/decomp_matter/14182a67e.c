
void FUN_14182a67e(undefined8 param_1,int param_2,longlong *param_3,int param_4)

{
  code *pcVar1;
  char cVar2;
  undefined4 uVar3;
  longlong in_RAX;
  undefined8 uVar4;
  int iVar5;
  longlong lVar6;
  undefined4 *puVar7;
  longlong unaff_RBP;
  undefined8 *unaff_RDI;
  code *unaff_R12;
  int *unaff_R14;
  undefined4 extraout_XMM0_Da;
  undefined1 uStack0000000000000000;
  undefined1 uStack0000000000000050;
  int iStack0000000000000058;
  int iStack0000000000000060;
  int iStack0000000000000064;
  int iStack0000000000000068;
  int iStack000000000000006c;
  ulonglong in_stack_00000070;
  
  iVar5 = 0;
  if (in_RAX != 0) {
    iVar5 = (int)*(undefined8 *)(in_RAX + -8);
  }
  if (iVar5 < param_2 - param_4) {
    *(undefined4 *)unaff_RDI = 4;
    *(undefined4 *)(unaff_RDI + 1) = 1;
    goto LAB_14182a7ea;
  }
  if (0 < param_4) {
    puVar7 = (undefined4 *)*param_3;
LAB_14182a745:
    *(undefined4 *)unaff_RDI = 0;
    cVar2 = func_0x000144db8840(*puVar7,2);
    if (cVar2 == '\0') {
      *unaff_RDI = 2;
      *(undefined4 *)(unaff_RDI + 1) = 2;
    }
    uVar3 = func_0x000144db73e0(puVar7);
    uVar4 = (*unaff_R12)(extraout_XMM0_Da,&uStack0000000000000050,uVar3);
    FUN_144db4670(&iStack0000000000000058,uVar4);
    if (unaff_R14 != &iStack0000000000000058) {
      if ((&UNK_14592c548)[*unaff_R14] != '\0') {
        FUN_144db7760();
      }
      *unaff_R14 = iStack0000000000000058;
      iStack0000000000000058 = 0;
      unaff_R14[2] = iStack0000000000000060;
      unaff_R14[3] = iStack0000000000000064;
      unaff_R14[4] = iStack0000000000000068;
      unaff_R14[5] = iStack000000000000006c;
    }
    if ((&UNK_14592c548)[iStack0000000000000058] != '\0') {
      FUN_144db7760(&iStack0000000000000058);
    }
    func_0x000144e66510(&uStack0000000000000050);
LAB_14182a7ea:
    FUN_14588fce0(in_stack_00000070 ^ (ulonglong)&uStack0000000000000000);
    return;
  }
  iVar5 = (iVar5 - param_4) - (param_2 - param_4);
  lVar6 = (longlong)iVar5;
  if (iVar5 < 0) {
LAB_14182a6d6:
    if (in_RAX != 0) {
      uVar4 = *(undefined8 *)(in_RAX + -8);
      goto LAB_14182a6e4;
    }
  }
  else if (in_RAX != 0) {
    if (lVar6 < *(longlong *)(in_RAX + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(unaff_RBP + 8) + lVar6 * 0x18);
      goto LAB_14182a745;
    }
    goto LAB_14182a6d6;
  }
  uVar4 = 0;
LAB_14182a6e4:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar4);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


