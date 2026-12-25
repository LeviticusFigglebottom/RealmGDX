
void FUN_1418775c3(int param_1,int param_2,longlong *param_3,int param_4)

{
  code *pcVar1;
  longlong *plVar2;
  char cVar3;
  longlong in_RAX;
  undefined8 uVar4;
  undefined8 *puVar5;
  longlong lVar6;
  undefined4 *puVar7;
  longlong unaff_RBP;
  int *unaff_RSI;
  undefined8 *unaff_RDI;
  code *unaff_R15;
  undefined4 uVar8;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000050;
  undefined1 uStack0000000000000058;
  int iStack0000000000000060;
  int iStack0000000000000068;
  int iStack000000000000006c;
  int iStack0000000000000070;
  int iStack0000000000000074;
  ulonglong in_stack_00000078;
  
  if (0 < param_4) {
    puVar7 = (undefined4 *)*param_3;
LAB_14187765b:
    *(undefined4 *)unaff_RDI = 0;
    cVar3 = func_0x000144db8840(*puVar7,4);
    if (cVar3 == '\0') {
      *unaff_RDI = 2;
      *(undefined4 *)(unaff_RDI + 1) = 4;
    }
    uVar8 = FUN_144db7260(puVar7,&uStack0000000000000058);
    puVar5 = (undefined8 *)(*unaff_R15)(uVar8,&uStack0000000000000050,&uStack0000000000000058);
    FUN_144db4950(&iStack0000000000000060,*puVar5);
    if (unaff_RSI != &iStack0000000000000060) {
      if ((&UNK_14592c548)[*unaff_RSI] != '\0') {
        FUN_144db7760();
      }
      *unaff_RSI = iStack0000000000000060;
      iStack0000000000000060 = 0;
      unaff_RSI[2] = iStack0000000000000068;
      unaff_RSI[3] = iStack000000000000006c;
      unaff_RSI[4] = iStack0000000000000070;
      unaff_RSI[5] = iStack0000000000000074;
    }
    if ((&UNK_14592c548)[iStack0000000000000060] != '\0') {
      FUN_144db7760(&iStack0000000000000060);
    }
    if (uStack0000000000000050 != (longlong *)0x0) {
      cVar3 = FUN_144de8da0();
      plVar2 = uStack0000000000000050;
      if (((cVar3 != '\0') && (uStack0000000000000050 != (longlong *)0x0)) &&
         (cVar3 = FUN_144dde600(uStack0000000000000050), cVar3 != '\0')) {
        (**(code **)(*plVar2 + 0x148))(plVar2,0);
        FUN_144d5e390(plVar2,0);
      }
      uStack0000000000000050 = (longlong *)0x0;
    }
    FUN_14002df10(&uStack0000000000000058);
    FUN_14588fce0(in_stack_00000078 ^ (ulonglong)&uStack0000000000000000);
    return;
  }
  param_2 = (param_1 - param_4) - param_2;
  lVar6 = (longlong)param_2;
  if (param_2 < 0) {
LAB_1418775ed:
    if (in_RAX != 0) {
      uVar4 = *(undefined8 *)(in_RAX + -8);
      goto LAB_1418775fa;
    }
  }
  else if (in_RAX != 0) {
    if (lVar6 < *(longlong *)(in_RAX + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(unaff_RBP + 8) + lVar6 * 0x18);
      goto LAB_14187765b;
    }
    goto LAB_1418775ed;
  }
  uVar4 = 0;
LAB_1418775fa:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar4);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


