
void FUN_1418296ac(int param_1,int param_2,longlong *param_3,int param_4)

{
  code *pcVar1;
  char cVar2;
  longlong in_RAX;
  longlong lVar3;
  undefined4 *puVar4;
  longlong unaff_RBP;
  ulonglong unaff_RSI;
  uint *unaff_RDI;
  code *unaff_R12;
  uint *unaff_R14;
  undefined4 uVar5;
  undefined1 uStack0000000000000000;
  undefined1 uStack0000000000000050;
  uint uStack0000000000000058;
  uint uStack0000000000000060;
  uint uStack0000000000000064;
  uint uStack0000000000000068;
  uint uStack000000000000006c;
  ulonglong in_stack_00000070;
  
  if (0 < param_4) {
    puVar4 = (undefined4 *)*param_3;
LAB_141829745:
    *unaff_RDI = (uint)unaff_RSI;
    cVar2 = func_0x000144db8840(*puVar4,0x1b);
    if (cVar2 == '\0') {
      unaff_RDI[0] = 2;
      unaff_RDI[1] = 0;
      unaff_RDI[2] = 0x1b;
    }
    uVar5 = FUN_144db6f40(puVar4,&uStack0000000000000050);
    uVar5 = (*unaff_R12)(uVar5,&uStack0000000000000050);
    func_0x000144db48d0(&uStack0000000000000058,uVar5);
    if (unaff_R14 == &uStack0000000000000058) {
      unaff_RSI = (ulonglong)uStack0000000000000058;
    }
    else {
      if ((&UNK_14592c548)[(int)*unaff_R14] != (char)unaff_RSI) {
        FUN_144db7760();
      }
      *unaff_R14 = uStack0000000000000058;
      unaff_R14[2] = uStack0000000000000060;
      unaff_R14[3] = uStack0000000000000064;
      unaff_R14[4] = uStack0000000000000068;
      unaff_R14[5] = uStack000000000000006c;
      uStack0000000000000058 = (uint)unaff_RSI;
    }
    if ((&UNK_14592c548)[(int)unaff_RSI] != '\0') {
      FUN_144db7760(&uStack0000000000000058);
    }
    func_0x000144d88d50(&uStack0000000000000050);
    FUN_14588fce0(in_stack_00000070 ^ (ulonglong)&uStack0000000000000000);
    return;
  }
  param_2 = (param_1 - param_4) - param_2;
  lVar3 = (longlong)param_2;
  if (-1 < param_2) {
    if (in_RAX == 0) goto LAB_1418296e4;
    if (lVar3 < *(longlong *)(in_RAX + -8)) {
      puVar4 = (undefined4 *)(*(longlong *)(unaff_RBP + 8) + lVar3 * 0x18);
      goto LAB_141829745;
    }
  }
  if (in_RAX != 0) {
    unaff_RSI = *(ulonglong *)(in_RAX + -8);
  }
LAB_1418296e4:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar3,unaff_RSI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


