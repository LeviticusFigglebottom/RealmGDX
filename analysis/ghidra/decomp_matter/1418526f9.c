
void FUN_1418526f9(longlong param_1,undefined8 param_2,longlong *param_3)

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
  undefined4 *puVar8;
  longlong unaff_R13;
  undefined4 *puVar9;
  int unaff_R15D;
  undefined4 uVar10;
  undefined4 uVar11;
  undefined4 uVar12;
  undefined4 uVar13;
  undefined8 in_stack_00000020;
  undefined4 uVar14;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  
  uVar14 = (undefined4)((ulonglong)in_stack_00000020 >> 0x20);
  if (unaff_EBP < 1) {
    iVar5 = (unaff_EDI - unaff_EBP) - unaff_R15D;
    lVar6 = (longlong)iVar5;
    if (iVar5 < 0) {
      if (param_1 == 0) goto LAB_141852822;
    }
    else {
      if (param_1 == 0) {
LAB_141852822:
        uVar3 = 0;
        goto LAB_141852795;
      }
      if (lVar6 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar8 = (undefined4 *)(param_1 + lVar6 * 0x18);
        goto LAB_1418527f6;
      }
    }
    uVar3 = *(undefined8 *)(param_1 + -8);
LAB_141852795:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar8 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar9 = (undefined4 *)param_3[1];
    if (unaff_EBP < 3) {
LAB_14185288e:
      iVar5 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 2;
      lVar6 = (longlong)iVar5;
      if (iVar5 < 0) {
LAB_1418528a8:
        if (param_1 != 0) {
          uVar3 = *(undefined8 *)(param_1 + -8);
          goto LAB_1418528b5;
        }
      }
      else if (param_1 != 0) {
        if (lVar6 < *(longlong *)(param_1 + -8)) {
          param_1 = *(longlong *)(unaff_R13 + 8);
          puVar4 = (undefined4 *)(param_1 + lVar6 * 0x18);
          goto LAB_141852916;
        }
        goto LAB_1418528a8;
      }
      uVar3 = 0;
LAB_1418528b5:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    puVar4 = (undefined4 *)param_3[2];
    if (3 < unaff_EBP) {
      puVar7 = (undefined4 *)param_3[3];
      goto LAB_141852987;
    }
LAB_141852916:
    iVar5 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 3;
    lVar6 = (longlong)iVar5;
    if (iVar5 < 0) {
LAB_14185292e:
      if (param_1 != 0) {
        uVar3 = *(undefined8 *)(param_1 + -8);
        goto LAB_14185293b;
      }
    }
    else if (param_1 != 0) {
      if (lVar6 < *(longlong *)(param_1 + -8)) {
        puVar7 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar6 * 0x18);
LAB_141852987:
        *(undefined4 *)unaff_RBX = 0;
        cVar2 = func_0x000144db8840(*puVar7,3);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 3;
          *(undefined4 *)(unaff_RBX + 1) = 3;
        }
        uVar10 = FUN_144db7460(puVar7);
        cVar2 = func_0x000144db8840(*puVar4,3);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 2;
          *(undefined4 *)(unaff_RBX + 1) = 3;
        }
        uVar11 = FUN_144db7460(puVar4);
        cVar2 = func_0x000144db8840(*puVar9,3);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
          *(undefined4 *)(unaff_RBX + 1) = 3;
        }
        uVar12 = FUN_144db7460(puVar9);
        cVar2 = func_0x000144db8840(*puVar8,3);
        if (cVar2 == '\0') {
          *unaff_RBX = 2;
          *(undefined4 *)(unaff_RBX + 1) = 3;
        }
        uVar13 = FUN_144db7460(puVar8);
        (*in_stack_00000058)(in_stack_00000050,uVar13,uVar12,uVar11,CONCAT44(uVar14,uVar10));
        return;
      }
      goto LAB_14185292e;
    }
    uVar3 = 0;
LAB_14185293b:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_1418527f6:
  iVar5 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 1;
  lVar6 = (longlong)iVar5;
  if (iVar5 < 0) {
LAB_141852810:
    if (param_1 != 0) {
      uVar3 = *(undefined8 *)(param_1 + -8);
      goto LAB_14185282d;
    }
  }
  else if (param_1 != 0) {
    if (lVar6 < *(longlong *)(param_1 + -8)) {
      param_1 = *(longlong *)(unaff_R13 + 8);
      puVar9 = (undefined4 *)(param_1 + lVar6 * 0x18);
      goto LAB_14185288e;
    }
    goto LAB_141852810;
  }
  uVar3 = 0;
LAB_14185282d:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


