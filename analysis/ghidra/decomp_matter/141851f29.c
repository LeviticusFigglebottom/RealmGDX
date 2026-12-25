
void FUN_141851f29(undefined8 param_1,undefined8 param_2,longlong *param_3,int param_4)

{
  longlong lVar1;
  code *pcVar2;
  longlong *plVar3;
  char cVar4;
  int iVar5;
  undefined8 uVar6;
  longlong lVar7;
  undefined4 *puVar8;
  code *unaff_RSI;
  undefined8 uStack0000000000000050;
  undefined8 *in_stack_00000090;
  longlong in_stack_00000098;
  
  lVar1 = *(longlong *)(in_stack_00000098 + 8);
  if (lVar1 == 0) {
    iVar5 = 0;
  }
  else {
    iVar5 = (int)*(undefined8 *)(lVar1 + -8);
  }
  if (iVar5 < 1 - param_4) {
    *(undefined4 *)in_stack_00000090 = 4;
    *(undefined4 *)(in_stack_00000090 + 1) = 1;
    return;
  }
  if (0 < param_4) {
    puVar8 = (undefined4 *)*param_3;
LAB_14185200e:
    *(undefined4 *)in_stack_00000090 = 0;
    cVar4 = func_0x000144db8840(*puVar8,0x18);
    if (cVar4 == '\0') {
      *in_stack_00000090 = 2;
      *(undefined4 *)(in_stack_00000090 + 1) = 0x18;
    }
    FUN_14182b4c0(&uStack0000000000000050,puVar8);
    (*unaff_RSI)();
    if (uStack0000000000000050 != (longlong *)0x0) {
      cVar4 = FUN_144de8da0();
      plVar3 = uStack0000000000000050;
      if ((cVar4 != '\0') && (uStack0000000000000050 != (longlong *)0x0)) {
        cVar4 = FUN_144dde600(uStack0000000000000050);
        if (cVar4 != '\0') {
          (**(code **)(*plVar3 + 0x148))(plVar3,0);
          FUN_144d5e390(plVar3,0);
        }
      }
    }
    return;
  }
  lVar7 = (longlong)(iVar5 + -1);
  if (iVar5 + -1 < 0) {
LAB_141851fa0:
    if (lVar1 != 0) {
      uVar6 = *(undefined8 *)(lVar1 + -8);
      goto LAB_141851fad;
    }
  }
  else if (lVar1 != 0) {
    if (lVar7 < *(longlong *)(lVar1 + -8)) {
      puVar8 = (undefined4 *)(*(longlong *)(in_stack_00000098 + 8) + lVar7 * 0x18);
      goto LAB_14185200e;
    }
    goto LAB_141851fa0;
  }
  uVar6 = 0;
LAB_141851fad:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7,uVar6);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  (*pcVar2)();
  return;
}


