
void FUN_141828fa2(longlong param_1,undefined8 param_2,longlong *param_3,int param_4)

{
  code *pcVar1;
  longlong *plVar2;
  char cVar3;
  undefined8 uVar4;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  undefined4 *puVar5;
  longlong lVar6;
  undefined4 *puVar7;
  longlong unaff_R14;
  code *unaff_R15;
  undefined8 uStack0000000000000050;
  undefined1 uStack0000000000000058;
  undefined1 uStack0000000000000060;
  
  if (param_4 < 1) {
    lVar6 = (longlong)(unaff_EBP + -2);
    if (unaff_EBP + -2 < 0) {
      if (param_1 != 0) {
LAB_141828fff:
        uVar4 = *(undefined8 *)(param_1 + -8);
        goto LAB_141829003;
      }
    }
    else if (param_1 != 0) {
      if (*(longlong *)(param_1 + -8) <= lVar6) goto LAB_141828fff;
      param_1 = *(longlong *)(unaff_R14 + 8);
      puVar5 = (undefined4 *)(param_1 + lVar6 * 0x18);
      goto LAB_141829064;
    }
    uVar4 = 0;
LAB_141829003:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar4);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar5 = (undefined4 *)*param_3;
  if (1 < param_4) {
    puVar7 = (undefined4 *)param_3[1];
    goto LAB_1418290e2;
  }
LAB_141829064:
  lVar6 = (longlong)(unaff_EBP + -1);
  if (unaff_EBP + -1 < 0) {
LAB_141829079:
    if (param_1 != 0) {
      uVar4 = *(undefined8 *)(param_1 + -8);
      goto LAB_141829096;
    }
  }
  else if (param_1 != 0) {
    if (lVar6 < *(longlong *)(param_1 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(unaff_R14 + 8) + lVar6 * 0x18);
LAB_1418290e2:
      *(undefined4 *)unaff_RBX = 0;
      cVar3 = func_0x000144db8840(*puVar7,0x1e);
      if (cVar3 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
        *(undefined4 *)(unaff_RBX + 1) = 0x1e;
      }
      FUN_144db5cf0(puVar7,&uStack0000000000000058);
      cVar3 = func_0x000144db8840(*puVar5,0x18);
      if (cVar3 == '\0') {
        *unaff_RBX = 2;
        *(undefined4 *)(unaff_RBX + 1) = 0x18;
      }
      FUN_14182b4c0(&uStack0000000000000050,puVar5);
      (*unaff_R15)();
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
        uStack0000000000000050 = (longlong *)0x0;
      }
      FUN_14002db00(&uStack0000000000000060);
      return;
    }
    goto LAB_141829079;
  }
  uVar4 = 0;
LAB_141829096:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar4);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


