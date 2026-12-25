
void FUN_141860019(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  undefined1 uVar3;
  undefined4 uVar4;
  undefined8 uVar5;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  undefined4 *puVar6;
  int unaff_EDI;
  int iVar7;
  longlong lVar8;
  undefined4 *puVar9;
  undefined4 *puVar10;
  longlong unaff_R13;
  undefined4 *puVar11;
  int unaff_R15D;
  undefined4 uVar12;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  undefined1 uStack0000000000000060;
  
  if (unaff_EBP < 1) {
    iVar7 = (unaff_EDI - unaff_EBP) - unaff_R15D;
    lVar8 = (longlong)iVar7;
    if (iVar7 < 0) {
      if (param_1 == 0) goto LAB_141860134;
    }
    else {
      if (param_1 == 0) {
LAB_141860134:
        uVar5 = 0;
        goto LAB_1418600a7;
      }
      if (lVar8 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar10 = (undefined4 *)(param_1 + lVar8 * 0x18);
        goto LAB_141860108;
      }
    }
    uVar5 = *(undefined8 *)(param_1 + -8);
LAB_1418600a7:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar5);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar10 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar11 = (undefined4 *)param_3[1];
    if (unaff_EBP < 3) {
LAB_1418601a0:
      iVar7 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 2;
      lVar8 = (longlong)iVar7;
      if (iVar7 < 0) {
LAB_1418601ba:
        if (param_1 != 0) {
          uVar5 = *(undefined8 *)(param_1 + -8);
          goto LAB_1418601c7;
        }
      }
      else if (param_1 != 0) {
        if (lVar8 < *(longlong *)(param_1 + -8)) {
          param_1 = *(longlong *)(unaff_R13 + 8);
          puVar6 = (undefined4 *)(param_1 + lVar8 * 0x18);
          goto LAB_141860228;
        }
        goto LAB_1418601ba;
      }
      uVar5 = 0;
LAB_1418601c7:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar5);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    puVar6 = (undefined4 *)param_3[2];
    if (3 < unaff_EBP) {
      puVar9 = (undefined4 *)param_3[3];
      goto LAB_141860299;
    }
LAB_141860228:
    iVar7 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 3;
    lVar8 = (longlong)iVar7;
    if (iVar7 < 0) {
LAB_141860240:
      if (param_1 != 0) {
        uVar5 = *(undefined8 *)(param_1 + -8);
        goto LAB_14186024d;
      }
    }
    else if (param_1 != 0) {
      if (lVar8 < *(longlong *)(param_1 + -8)) {
        puVar9 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar8 * 0x18);
LAB_141860299:
        *(undefined4 *)unaff_RBX = 0;
        cVar2 = func_0x000144db8840(*puVar9,1);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 3;
          *(undefined4 *)(unaff_RBX + 1) = 1;
        }
        uVar3 = FUN_144e76440(puVar9);
        cVar2 = func_0x000144db8840(*puVar6,3);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 2;
          *(undefined4 *)(unaff_RBX + 1) = 3;
        }
        uVar12 = FUN_144db7460(puVar6);
        cVar2 = func_0x000144db8840(*puVar11,0x14);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
          *(undefined4 *)(unaff_RBX + 1) = 0x14;
        }
        FUN_144db51d0(puVar11,&uStack0000000000000060);
        cVar2 = func_0x000144db8840(*puVar10,2);
        if (cVar2 == '\0') {
          *unaff_RBX = 2;
          *(undefined4 *)(unaff_RBX + 1) = 2;
        }
        uVar4 = func_0x000144db73e0(puVar10);
        (*in_stack_00000058)(in_stack_00000050,uVar4,&uStack0000000000000060,uVar12,uVar3);
        return;
      }
      goto LAB_141860240;
    }
    uVar5 = 0;
LAB_14186024d:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar5);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141860108:
  iVar7 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 1;
  lVar8 = (longlong)iVar7;
  if (iVar7 < 0) {
LAB_141860122:
    if (param_1 != 0) {
      uVar5 = *(undefined8 *)(param_1 + -8);
      goto LAB_14186013f;
    }
  }
  else if (param_1 != 0) {
    if (lVar8 < *(longlong *)(param_1 + -8)) {
      param_1 = *(longlong *)(unaff_R13 + 8);
      puVar11 = (undefined4 *)(param_1 + lVar8 * 0x18);
      goto LAB_1418601a0;
    }
    goto LAB_141860122;
  }
  uVar5 = 0;
LAB_14186013f:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar5);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


