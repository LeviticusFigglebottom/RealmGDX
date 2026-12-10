
void FUN_14185fce8(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  undefined8 uVar3;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  undefined4 *puVar4;
  int unaff_EDI;
  int iVar5;
  longlong lVar6;
  undefined4 *puVar7;
  longlong unaff_R13;
  undefined4 *puVar8;
  int unaff_R15D;
  code *in_stack_00000050;
  undefined1 uStack0000000000000058;
  undefined1 uStack0000000000000064;
  
  if (unaff_EBP < 1) {
    iVar5 = (unaff_EDI - unaff_EBP) - unaff_R15D;
    lVar6 = (longlong)iVar5;
    if (iVar5 < 0) {
      if (param_1 == 0) goto LAB_14185fde3;
    }
    else {
      if (param_1 == 0) {
LAB_14185fde3:
        uVar3 = 0;
        goto LAB_14185fd56;
      }
      if (lVar6 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar8 = (undefined4 *)(param_1 + lVar6 * 0x18);
        goto LAB_14185fdb7;
      }
    }
    uVar3 = *(undefined8 *)(param_1 + -8);
LAB_14185fd56:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar8 = (undefined4 *)*param_3;
  if (unaff_EBP < 2) {
LAB_14185fdb7:
    iVar5 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 1;
    lVar6 = (longlong)iVar5;
    if (iVar5 < 0) {
LAB_14185fdd1:
      if (param_1 != 0) {
        uVar3 = *(undefined8 *)(param_1 + -8);
        goto LAB_14185fdee;
      }
    }
    else if (param_1 != 0) {
      if (lVar6 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar4 = (undefined4 *)(param_1 + lVar6 * 0x18);
        goto LAB_14185fe4f;
      }
      goto LAB_14185fdd1;
    }
    uVar3 = 0;
LAB_14185fdee:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar4 = (undefined4 *)param_3[1];
  if (2 < unaff_EBP) {
    puVar7 = (undefined4 *)param_3[2];
    goto LAB_14185fec0;
  }
LAB_14185fe4f:
  iVar5 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 2;
  lVar6 = (longlong)iVar5;
  if (iVar5 < 0) {
LAB_14185fe67:
    if (param_1 != 0) {
      uVar3 = *(undefined8 *)(param_1 + -8);
      goto LAB_14185fe74;
    }
  }
  else if (param_1 != 0) {
    if (lVar6 < *(longlong *)(param_1 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar6 * 0x18);
LAB_14185fec0:
      *(undefined4 *)unaff_RBX = 0;
      cVar2 = func_0x000144db8840(*puVar7,2);
      if (cVar2 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 2;
        *(undefined4 *)(unaff_RBX + 1) = 2;
      }
      func_0x000144db73e0(puVar7);
      cVar2 = func_0x000144db8840(*puVar4,10);
      if (cVar2 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
        *(undefined4 *)(unaff_RBX + 1) = 10;
      }
      FUN_144db59c0(puVar4,&uStack0000000000000058);
      cVar2 = func_0x000144db8840(*puVar8,10);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        *(undefined4 *)(unaff_RBX + 1) = 10;
      }
      FUN_144db59c0(puVar8,&uStack0000000000000064);
      (*in_stack_00000050)();
      return;
    }
    goto LAB_14185fe67;
  }
  uVar3 = 0;
LAB_14185fe74:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


