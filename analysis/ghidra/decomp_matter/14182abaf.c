
void FUN_14182abaf(int param_1,int param_2,longlong *param_3,int param_4)

{
  code *pcVar1;
  char cVar2;
  longlong in_RAX;
  undefined8 uVar3;
  longlong lVar4;
  undefined4 *puVar5;
  longlong unaff_RBP;
  ulonglong unaff_RSI;
  uint *unaff_RDI;
  code *unaff_R12;
  uint *unaff_R14;
  undefined4 uVar6;
  undefined1 uStack0000000000000000;
  undefined1 uStack0000000000000050;
  undefined1 uStack0000000000000058;
  uint uStack0000000000000068;
  uint uStack0000000000000070;
  uint uStack0000000000000074;
  uint uStack0000000000000078;
  uint uStack000000000000007c;
  ulonglong in_stack_00000080;
  
  if (0 < param_4) {
    puVar5 = (undefined4 *)*param_3;
LAB_14182ac48:
    *unaff_RDI = (uint)unaff_RSI;
    cVar2 = func_0x000144db8840(*puVar5,10);
    if (cVar2 == '\0') {
      unaff_RDI[0] = 2;
      unaff_RDI[1] = 0;
      unaff_RDI[2] = 10;
    }
    uVar6 = FUN_144db59c0(puVar5,&uStack0000000000000058);
    uVar3 = (*unaff_R12)(uVar6,&uStack0000000000000050,&uStack0000000000000058);
    FUN_144db46d0(&uStack0000000000000068,uVar3);
    if (unaff_R14 == &uStack0000000000000068) {
      unaff_RSI = (ulonglong)uStack0000000000000068;
    }
    else {
      if ((&UNK_14592c548)[(int)*unaff_R14] != (char)unaff_RSI) {
        FUN_144db7760();
      }
      *unaff_R14 = uStack0000000000000068;
      unaff_R14[2] = uStack0000000000000070;
      unaff_R14[3] = uStack0000000000000074;
      unaff_R14[4] = uStack0000000000000078;
      unaff_R14[5] = uStack000000000000007c;
      uStack0000000000000068 = (uint)unaff_RSI;
    }
    if ((&UNK_14592c548)[(int)unaff_RSI] != '\0') {
      FUN_144db7760(&uStack0000000000000068);
    }
    func_0x000144d88d50(&uStack0000000000000050);
    FUN_14588fce0(in_stack_00000080 ^ (ulonglong)&uStack0000000000000000);
    return;
  }
  param_2 = (param_1 - param_4) - param_2;
  lVar4 = (longlong)param_2;
  if (-1 < param_2) {
    if (in_RAX == 0) goto LAB_14182abe7;
    if (lVar4 < *(longlong *)(in_RAX + -8)) {
      puVar5 = (undefined4 *)(*(longlong *)(unaff_RBP + 8) + lVar4 * 0x18);
      goto LAB_14182ac48;
    }
  }
  if (in_RAX != 0) {
    unaff_RSI = *(ulonglong *)(in_RAX + -8);
  }
LAB_14182abe7:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar4,unaff_RSI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


