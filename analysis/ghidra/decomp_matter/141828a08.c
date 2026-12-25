
void FUN_141828a08(longlong param_1,undefined8 param_2,longlong *param_3)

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
  
  if (unaff_EBP < 1) {
    iVar5 = (unaff_EDI - unaff_EBP) - unaff_R15D;
    lVar6 = (longlong)iVar5;
    if (iVar5 < 0) {
      if (param_1 == 0) goto LAB_141828b03;
    }
    else {
      if (param_1 == 0) {
LAB_141828b03:
        uVar3 = 0;
        goto LAB_141828a76;
      }
      if (lVar6 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar8 = (undefined4 *)(param_1 + lVar6 * 0x18);
        goto LAB_141828ad7;
      }
    }
    uVar3 = *(undefined8 *)(param_1 + -8);
LAB_141828a76:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar8 = (undefined4 *)*param_3;
  if (unaff_EBP < 2) {
LAB_141828ad7:
    iVar5 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 1;
    lVar6 = (longlong)iVar5;
    if (iVar5 < 0) {
LAB_141828af1:
      if (param_1 != 0) {
        uVar3 = *(undefined8 *)(param_1 + -8);
        goto LAB_141828b0e;
      }
    }
    else if (param_1 != 0) {
      if (lVar6 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar4 = (undefined4 *)(param_1 + lVar6 * 0x18);
        goto LAB_141828b6f;
      }
      goto LAB_141828af1;
    }
    uVar3 = 0;
LAB_141828b0e:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar4 = (undefined4 *)param_3[1];
  if (2 < unaff_EBP) {
    puVar7 = (undefined4 *)param_3[2];
    goto LAB_141828be0;
  }
LAB_141828b6f:
  iVar5 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 2;
  lVar6 = (longlong)iVar5;
  if (iVar5 < 0) {
LAB_141828b87:
    if (param_1 != 0) {
      uVar3 = *(undefined8 *)(param_1 + -8);
      goto LAB_141828b94;
    }
  }
  else if (param_1 != 0) {
    if (lVar6 < *(longlong *)(param_1 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar6 * 0x18);
LAB_141828be0:
      *(undefined4 *)unaff_RBX = 0;
      cVar2 = func_0x000144db8840(*puVar7,1);
      if (cVar2 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 2;
        *(undefined4 *)(unaff_RBX + 1) = 1;
      }
      FUN_144e76440(puVar7);
      cVar2 = func_0x000144db8840(*puVar4,2);
      if (cVar2 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
        *(undefined4 *)(unaff_RBX + 1) = 2;
      }
      func_0x000144db73e0(puVar4);
      cVar2 = func_0x000144db8840(*puVar8,10);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        *(undefined4 *)(unaff_RBX + 1) = 10;
      }
      FUN_144db59c0(puVar8,&uStack0000000000000058);
      (*in_stack_00000050)();
      return;
    }
    goto LAB_141828b87;
  }
  uVar3 = 0;
LAB_141828b94:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


