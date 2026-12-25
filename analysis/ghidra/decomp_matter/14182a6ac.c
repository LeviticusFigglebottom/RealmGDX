
void FUN_14182a6ac(int param_1,int param_2,longlong *param_3,int param_4)

{
  code *pcVar1;
  char cVar2;
  undefined4 uVar3;
  longlong in_RAX;
  undefined8 uVar4;
  longlong lVar5;
  undefined4 *puVar6;
  longlong unaff_RBP;
  ulonglong unaff_RSI;
  uint *unaff_RDI;
  code *unaff_R12;
  uint *unaff_R14;
  undefined4 extraout_XMM0_Da;
  undefined1 uStack0000000000000000;
  undefined1 uStack0000000000000050;
  uint uStack0000000000000058;
  uint uStack0000000000000060;
  uint uStack0000000000000064;
  uint uStack0000000000000068;
  uint uStack000000000000006c;
  ulonglong in_stack_00000070;
  
  if (0 < param_4) {
    puVar6 = (undefined4 *)*param_3;
LAB_14182a745:
    *unaff_RDI = (uint)unaff_RSI;
    cVar2 = func_0x000144db8840(*puVar6,2);
    if (cVar2 == '\0') {
      unaff_RDI[0] = 2;
      unaff_RDI[1] = 0;
      unaff_RDI[2] = 2;
    }
    uVar3 = func_0x000144db73e0(puVar6);
    uVar4 = (*unaff_R12)(extraout_XMM0_Da,&uStack0000000000000050,uVar3);
    FUN_144db4670(&uStack0000000000000058,uVar4);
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
    func_0x000144e66510(&uStack0000000000000050);
    FUN_14588fce0(in_stack_00000070 ^ (ulonglong)&uStack0000000000000000);
    return;
  }
  param_2 = (param_1 - param_4) - param_2;
  lVar5 = (longlong)param_2;
  if (-1 < param_2) {
    if (in_RAX == 0) goto LAB_14182a6e4;
    if (lVar5 < *(longlong *)(in_RAX + -8)) {
      puVar6 = (undefined4 *)(*(longlong *)(unaff_RBP + 8) + lVar5 * 0x18);
      goto LAB_14182a745;
    }
  }
  if (in_RAX != 0) {
    unaff_RSI = *(ulonglong *)(in_RAX + -8);
  }
LAB_14182a6e4:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,unaff_RSI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


