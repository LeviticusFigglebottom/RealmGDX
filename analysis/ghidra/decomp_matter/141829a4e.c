
void FUN_141829a4e(undefined8 param_1,int param_2,longlong *param_3,int param_4)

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
  int iStack0000000000000060;
  int iStack0000000000000068;
  int iStack000000000000006c;
  int iStack0000000000000070;
  int iStack0000000000000074;
  ulonglong in_stack_00000078;
  
  iVar4 = 0;
  if (in_RAX != 0) {
    iVar4 = (int)*(undefined8 *)(in_RAX + -8);
  }
  if (iVar4 < param_2 - param_4) {
    *(undefined4 *)unaff_RDI = 4;
    *(undefined4 *)(unaff_RDI + 1) = 1;
    goto LAB_141829bb1;
  }
  if (0 < param_4) {
    puVar6 = (undefined4 *)*param_3;
LAB_141829b15:
    *(undefined4 *)unaff_RDI = 0;
    cVar2 = func_0x000144db8840(*puVar6,10);
    if (cVar2 == '\0') {
      *unaff_RDI = 2;
      *(undefined4 *)(unaff_RDI + 1) = 10;
    }
    uVar7 = FUN_144db59c0(puVar6,&uStack0000000000000050);
    uVar7 = (*unaff_R12)(uVar7,&uStack0000000000000050);
    func_0x000144db48d0(&iStack0000000000000060,uVar7);
    if (unaff_R14 != &iStack0000000000000060) {
      if ((&UNK_14592c548)[*unaff_R14] != '\0') {
        FUN_144db7760();
      }
      *unaff_R14 = iStack0000000000000060;
      iStack0000000000000060 = 0;
      unaff_R14[2] = iStack0000000000000068;
      unaff_R14[3] = iStack000000000000006c;
      unaff_R14[4] = iStack0000000000000070;
      unaff_R14[5] = iStack0000000000000074;
    }
    if ((&UNK_14592c548)[iStack0000000000000060] != '\0') {
      FUN_144db7760(&iStack0000000000000060);
    }
LAB_141829bb1:
    FUN_14588fce0(in_stack_00000078 ^ (ulonglong)&uStack0000000000000000);
    return;
  }
  iVar4 = (iVar4 - param_4) - (param_2 - param_4);
  lVar5 = (longlong)iVar4;
  if (iVar4 < 0) {
LAB_141829aa6:
    if (in_RAX != 0) {
      uVar3 = *(undefined8 *)(in_RAX + -8);
      goto LAB_141829ab4;
    }
  }
  else if (in_RAX != 0) {
    if (lVar5 < *(longlong *)(in_RAX + -8)) {
      puVar6 = (undefined4 *)(*(longlong *)(unaff_RBP + 8) + lVar5 * 0x18);
      goto LAB_141829b15;
    }
    goto LAB_141829aa6;
  }
  uVar3 = 0;
LAB_141829ab4:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


