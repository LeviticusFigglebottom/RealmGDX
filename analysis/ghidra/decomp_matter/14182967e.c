
void FUN_14182967e(undefined8 param_1,int param_2,longlong *param_3,int param_4)

{
  code *pcVar1;
  char cVar2;
  longlong in_RAX;
  undefined8 uVar3;
  int iVar4;
  longlong lVar5;
  undefined4 *puVar6;
  longlong unaff_RBP;
  undefined8 *unaff_RDI;
  code *unaff_R12;
  int *unaff_R14;
  undefined4 uVar7;
  undefined1 uStack0000000000000000;
  undefined1 uStack0000000000000050;
  int iStack0000000000000058;
  int iStack0000000000000060;
  int iStack0000000000000064;
  int iStack0000000000000068;
  int iStack000000000000006c;
  ulonglong in_stack_00000070;
  
  iVar4 = 0;
  if (in_RAX != 0) {
    iVar4 = (int)*(undefined8 *)(in_RAX + -8);
  }
  if (iVar4 < param_2 - param_4) {
    *(undefined4 *)unaff_RDI = 4;
    *(undefined4 *)(unaff_RDI + 1) = 1;
    goto LAB_1418297eb;
  }
  if (0 < param_4) {
    puVar6 = (undefined4 *)*param_3;
LAB_141829745:
    *(undefined4 *)unaff_RDI = 0;
    cVar2 = func_0x000144db8840(*puVar6,0x1b);
    if (cVar2 == '\0') {
      *unaff_RDI = 2;
      *(undefined4 *)(unaff_RDI + 1) = 0x1b;
    }
    uVar7 = FUN_144db6f40(puVar6,&uStack0000000000000050);
    uVar7 = (*unaff_R12)(uVar7,&uStack0000000000000050);
    func_0x000144db48d0(&iStack0000000000000058,uVar7);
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
    func_0x000144d88d50(&uStack0000000000000050);
LAB_1418297eb:
    FUN_14588fce0(in_stack_00000070 ^ (ulonglong)&uStack0000000000000000);
    return;
  }
  iVar4 = (iVar4 - param_4) - (param_2 - param_4);
  lVar5 = (longlong)iVar4;
  if (iVar4 < 0) {
LAB_1418296d6:
    if (in_RAX != 0) {
      uVar3 = *(undefined8 *)(in_RAX + -8);
      goto LAB_1418296e4;
    }
  }
  else if (in_RAX != 0) {
    if (lVar5 < *(longlong *)(in_RAX + -8)) {
      puVar6 = (undefined4 *)(*(longlong *)(unaff_RBP + 8) + lVar5 * 0x18);
      goto LAB_141829745;
    }
    goto LAB_1418296d6;
  }
  uVar3 = 0;
LAB_1418296e4:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


