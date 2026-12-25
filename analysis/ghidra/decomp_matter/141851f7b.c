
void FUN_141851f7b(longlong param_1,undefined8 param_2,longlong *param_3,int param_4)

{
  code *pcVar1;
  longlong *plVar2;
  char cVar3;
  int in_EAX;
  undefined8 uVar4;
  longlong lVar5;
  undefined4 *puVar6;
  code *unaff_RSI;
  longlong unaff_RDI;
  undefined8 uStack0000000000000050;
  undefined8 *in_stack_00000090;
  
  if (0 < param_4) {
    puVar6 = (undefined4 *)*param_3;
LAB_14185200e:
    *(undefined4 *)in_stack_00000090 = 0;
    cVar3 = func_0x000144db8840(*puVar6,0x18);
    if (cVar3 == '\0') {
      *in_stack_00000090 = 2;
      *(undefined4 *)(in_stack_00000090 + 1) = 0x18;
    }
    FUN_14182b4c0(&uStack0000000000000050,puVar6);
    (*unaff_RSI)();
    if (uStack0000000000000050 != (longlong *)0x0) {
      cVar3 = FUN_144de8da0();
      plVar2 = uStack0000000000000050;
      if ((cVar3 != '\0') && (uStack0000000000000050 != (longlong *)0x0)) {
        cVar3 = FUN_144dde600(uStack0000000000000050);
        if (cVar3 != '\0') {
          (**(code **)(*plVar2 + 0x148))(plVar2,0);
          FUN_144d5e390(plVar2,0);
        }
      }
    }
    return;
  }
  lVar5 = (longlong)(in_EAX + -1);
  if (in_EAX + -1 < 0) {
LAB_141851fa0:
    if (param_1 != 0) {
      uVar4 = *(undefined8 *)(param_1 + -8);
      goto LAB_141851fad;
    }
  }
  else if (param_1 != 0) {
    if (lVar5 < *(longlong *)(param_1 + -8)) {
      puVar6 = (undefined4 *)(*(longlong *)(unaff_RDI + 8) + lVar5 * 0x18);
      goto LAB_14185200e;
    }
    goto LAB_141851fa0;
  }
  uVar4 = 0;
LAB_141851fad:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar4);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


