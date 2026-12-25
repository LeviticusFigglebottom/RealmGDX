
void FUN_14186069e(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  undefined4 uVar3;
  undefined4 uVar4;
  undefined4 uVar5;
  undefined4 uVar6;
  undefined8 uVar7;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  undefined4 *puVar8;
  int unaff_EDI;
  int iVar9;
  longlong lVar10;
  undefined4 *puVar11;
  undefined4 *puVar12;
  longlong unaff_R13;
  undefined4 *puVar13;
  int unaff_R15D;
  undefined8 in_stack_00000020;
  undefined4 uVar14;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  
  uVar14 = (undefined4)((ulonglong)in_stack_00000020 >> 0x20);
  if (unaff_EBP < 1) {
    iVar9 = (unaff_EDI - unaff_EBP) - unaff_R15D;
    lVar10 = (longlong)iVar9;
    if (iVar9 < 0) {
      if (param_1 == 0) goto LAB_141860793;
    }
    else {
      if (param_1 == 0) {
LAB_141860793:
        uVar7 = 0;
        goto LAB_141860706;
      }
      if (lVar10 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar12 = (undefined4 *)(param_1 + lVar10 * 0x18);
        goto LAB_141860767;
      }
    }
    uVar7 = *(undefined8 *)(param_1 + -8);
LAB_141860706:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar7);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar12 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar13 = (undefined4 *)param_3[1];
    if (unaff_EBP < 3) {
LAB_1418607ff:
      iVar9 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 2;
      lVar10 = (longlong)iVar9;
      if (iVar9 < 0) {
LAB_141860819:
        if (param_1 != 0) {
          uVar7 = *(undefined8 *)(param_1 + -8);
          goto LAB_141860826;
        }
      }
      else if (param_1 != 0) {
        if (lVar10 < *(longlong *)(param_1 + -8)) {
          param_1 = *(longlong *)(unaff_R13 + 8);
          puVar8 = (undefined4 *)(param_1 + lVar10 * 0x18);
          goto LAB_141860887;
        }
        goto LAB_141860819;
      }
      uVar7 = 0;
LAB_141860826:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar7);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    puVar8 = (undefined4 *)param_3[2];
    if (3 < unaff_EBP) {
      puVar11 = (undefined4 *)param_3[3];
      goto LAB_1418608f8;
    }
LAB_141860887:
    iVar9 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 3;
    lVar10 = (longlong)iVar9;
    if (iVar9 < 0) {
LAB_14186089f:
      if (param_1 != 0) {
        uVar7 = *(undefined8 *)(param_1 + -8);
        goto LAB_1418608ac;
      }
    }
    else if (param_1 != 0) {
      if (lVar10 < *(longlong *)(param_1 + -8)) {
        puVar11 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar10 * 0x18);
LAB_1418608f8:
        *(undefined4 *)unaff_RBX = 0;
        cVar2 = func_0x000144db8840(*puVar11,2);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 3;
          *(undefined4 *)(unaff_RBX + 1) = 2;
        }
        uVar3 = func_0x000144db73e0(puVar11);
        cVar2 = func_0x000144db8840(*puVar8,2);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 2;
          *(undefined4 *)(unaff_RBX + 1) = 2;
        }
        uVar4 = func_0x000144db73e0(puVar8);
        cVar2 = func_0x000144db8840(*puVar13,2);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
          *(undefined4 *)(unaff_RBX + 1) = 2;
        }
        uVar5 = func_0x000144db73e0(puVar13);
        cVar2 = func_0x000144db8840(*puVar12,2);
        if (cVar2 == '\0') {
          *unaff_RBX = 2;
          *(undefined4 *)(unaff_RBX + 1) = 2;
        }
        uVar6 = func_0x000144db73e0(puVar12);
        (*in_stack_00000058)(in_stack_00000050,uVar6,uVar5,uVar4,CONCAT44(uVar14,uVar3));
        return;
      }
      goto LAB_14186089f;
    }
    uVar7 = 0;
LAB_1418608ac:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar7);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141860767:
  iVar9 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 1;
  lVar10 = (longlong)iVar9;
  if (iVar9 < 0) {
LAB_141860781:
    if (param_1 != 0) {
      uVar7 = *(undefined8 *)(param_1 + -8);
      goto LAB_14186079e;
    }
  }
  else if (param_1 != 0) {
    if (lVar10 < *(longlong *)(param_1 + -8)) {
      param_1 = *(longlong *)(unaff_R13 + 8);
      puVar13 = (undefined4 *)(param_1 + lVar10 * 0x18);
      goto LAB_1418607ff;
    }
    goto LAB_141860781;
  }
  uVar7 = 0;
LAB_14186079e:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar7);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


