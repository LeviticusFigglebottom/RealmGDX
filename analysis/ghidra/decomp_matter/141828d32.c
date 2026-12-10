
void FUN_141828d32(longlong param_1,undefined8 param_2,longlong *param_3,int param_4)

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
  undefined4 uVar7;
  undefined4 uVar8;
  undefined1 uStack0000000000000050;
  
  if (param_4 < 1) {
    lVar5 = (longlong)(unaff_EBP + -2);
    if (unaff_EBP + -2 < 0) {
      if (param_1 != 0) {
LAB_141828d94:
        uVar3 = *(undefined8 *)(param_1 + -8);
        goto LAB_141828d98;
      }
    }
    else if (param_1 != 0) {
      if (*(longlong *)(param_1 + -8) <= lVar5) goto LAB_141828d94;
      param_1 = *(longlong *)(unaff_R14 + 8);
      puVar4 = (undefined4 *)(param_1 + lVar5 * 0x18);
      goto LAB_141828df9;
    }
    uVar3 = 0;
LAB_141828d98:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar4 = (undefined4 *)*param_3;
  if (1 < param_4) {
    puVar6 = (undefined4 *)param_3[1];
    goto LAB_141828e77;
  }
LAB_141828df9:
  lVar5 = (longlong)(unaff_EBP + -1);
  if (unaff_EBP + -1 < 0) {
LAB_141828e0e:
    if (param_1 != 0) {
      uVar3 = *(undefined8 *)(param_1 + -8);
      goto LAB_141828e2b;
    }
  }
  else if (param_1 != 0) {
    if (lVar5 < *(longlong *)(param_1 + -8)) {
      puVar6 = (undefined4 *)(*(longlong *)(unaff_R14 + 8) + lVar5 * 0x18);
LAB_141828e77:
      *(undefined4 *)unaff_RBX = 0;
      cVar2 = func_0x000144db8840(*puVar6,3);
      if (cVar2 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
        *(undefined4 *)(unaff_RBX + 1) = 3;
      }
      uVar7 = FUN_144db7460(puVar6);
      cVar2 = func_0x000144db8840(*puVar4,10);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        *(undefined4 *)(unaff_RBX + 1) = 10;
      }
      uVar8 = FUN_144db59c0(puVar4,&uStack0000000000000050);
      (*unaff_R15)(uVar8,&uStack0000000000000050,uVar7);
      return;
    }
    goto LAB_141828e0e;
  }
  uVar3 = 0;
LAB_141828e2b:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


