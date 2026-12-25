
void FUN_14186042f(longlong param_1,undefined8 param_2,longlong *param_3,int param_4)

{
  code *pcVar1;
  char cVar2;
  undefined8 uVar3;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  undefined4 *puVar4;
  longlong lVar5;
  undefined4 *puVar6;
  longlong unaff_R14;
  code *unaff_R15;
  
  if (param_4 < 1) {
    lVar5 = (longlong)(unaff_EBP + -2);
    if (unaff_EBP + -2 < 0) {
      if (param_1 != 0) {
LAB_141860489:
        uVar3 = *(undefined8 *)(param_1 + -8);
        goto LAB_14186048d;
      }
    }
    else if (param_1 != 0) {
      if (*(longlong *)(param_1 + -8) <= lVar5) goto LAB_141860489;
      param_1 = *(longlong *)(unaff_R14 + 8);
      puVar4 = (undefined4 *)(param_1 + lVar5 * 0x18);
      goto LAB_1418604ee;
    }
    uVar3 = 0;
LAB_14186048d:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar4 = (undefined4 *)*param_3;
  if (1 < param_4) {
    puVar6 = (undefined4 *)param_3[1];
    goto LAB_14186056c;
  }
LAB_1418604ee:
  lVar5 = (longlong)(unaff_EBP + -1);
  if (unaff_EBP + -1 < 0) {
LAB_141860503:
    if (param_1 != 0) {
      uVar3 = *(undefined8 *)(param_1 + -8);
      goto LAB_141860520;
    }
  }
  else if (param_1 != 0) {
    if (lVar5 < *(longlong *)(param_1 + -8)) {
      puVar6 = (undefined4 *)(*(longlong *)(unaff_R14 + 8) + lVar5 * 0x18);
LAB_14186056c:
      *(undefined4 *)unaff_RBX = 0;
      cVar2 = func_0x000144db8840(*puVar6,2);
      if (cVar2 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
        *(undefined4 *)(unaff_RBX + 1) = 2;
      }
      func_0x000144db73e0(puVar6);
      cVar2 = func_0x000144db8840(*puVar4,2);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        *(undefined4 *)(unaff_RBX + 1) = 2;
      }
      func_0x000144db73e0(puVar4);
      (*unaff_R15)();
      return;
    }
    goto LAB_141860503;
  }
  uVar3 = 0;
LAB_141860520:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


