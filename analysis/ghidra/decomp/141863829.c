
void FUN_141863829(longlong param_1,longlong *param_2)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined4 uVar4;
  undefined8 uVar5;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  int iVar6;
  longlong lVar7;
  undefined4 *puVar8;
  int iVar9;
  longlong unaff_R13;
  undefined4 *puVar10;
  undefined4 *puVar11;
  int *unaff_R15;
  undefined4 uVar12;
  undefined4 uVar13;
  undefined4 unaff_XMM6_Da;
  undefined4 unaff_XMM6_Dc;
  undefined1 uStack0000000000000000;
  longlong in_stack_00000050;
  code *in_stack_00000058;
  int iStack0000000000000060;
  int iStack0000000000000068;
  int iStack000000000000006c;
  int iStack0000000000000070;
  int iStack0000000000000074;
  ulonglong in_stack_00000078;
  undefined4 in_stack_00000080;
  undefined4 in_stack_00000088;
  
  iVar6 = 0;
  iVar9 = 3 - unaff_EBP;
  if (param_1 != 0) {
    iVar6 = (int)*(undefined8 *)(param_1 + -8);
  }
  if (iVar6 < iVar9) {
    *(undefined4 *)unaff_RBX = 4;
    *(undefined4 *)(unaff_RBX + 1) = 3;
    goto LAB_141863b55;
  }
  if (unaff_EBP < 1) {
    iVar3 = (iVar6 - unaff_EBP) - iVar9;
    lVar7 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (param_1 == 0) goto LAB_14186396d;
    }
    else {
      if (param_1 == 0) {
LAB_14186396d:
        uVar5 = 0;
        goto LAB_1418638df;
      }
      if (lVar7 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar10 = (undefined4 *)(param_1 + lVar7 * 0x18);
        goto LAB_141863940;
      }
    }
    uVar5 = *(undefined8 *)(param_1 + -8);
LAB_1418638df:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7,uVar5);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar10 = (undefined4 *)*param_2;
  if (1 < unaff_EBP) {
    puVar11 = (undefined4 *)param_2[1];
    if (2 < unaff_EBP) {
      puVar8 = (undefined4 *)param_2[2];
LAB_141863a56:
      *(undefined4 *)unaff_RBX = 0;
      in_stack_00000080 = unaff_XMM6_Da;
      in_stack_00000088 = unaff_XMM6_Dc;
      cVar2 = func_0x000144db8840(*puVar8,2);
      if (cVar2 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 2;
        *(undefined4 *)(unaff_RBX + 1) = 2;
      }
      uVar4 = func_0x000144db73e0(puVar8);
      cVar2 = func_0x000144db8840(*puVar11,3);
      if (cVar2 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
        *(undefined4 *)(unaff_RBX + 1) = 3;
      }
      uVar12 = FUN_144db7460(puVar11);
      cVar2 = func_0x000144db8840(*puVar10,3);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        *(undefined4 *)(unaff_RBX + 1) = 3;
      }
      uVar13 = FUN_144db7460(puVar10);
      uVar4 = (*in_stack_00000058)(uVar13,uVar12,uVar4);
      func_0x000144db4910(&iStack0000000000000060,uVar4);
      if (unaff_R15 != &iStack0000000000000060) {
        if ((&UNK_14592c548)[*unaff_R15] != '\0') {
          FUN_144db7760();
        }
        *unaff_R15 = iStack0000000000000060;
        iStack0000000000000060 = 0;
        unaff_R15[2] = iStack0000000000000068;
        unaff_R15[3] = iStack000000000000006c;
        unaff_R15[4] = iStack0000000000000070;
        unaff_R15[5] = iStack0000000000000074;
      }
      if ((&UNK_14592c548)[iStack0000000000000060] != '\0') {
        FUN_144db7760(&iStack0000000000000060);
      }
LAB_141863b55:
      FUN_14588fce0(in_stack_00000078 ^ (ulonglong)&uStack0000000000000000);
      return;
    }
LAB_1418639df:
    iVar6 = ((iVar6 - unaff_EBP) - iVar9) + 2;
    lVar7 = (longlong)iVar6;
    if (iVar6 < 0) {
LAB_1418639f7:
      if (param_1 != 0) {
        uVar5 = *(undefined8 *)(param_1 + -8);
        goto LAB_141863a05;
      }
    }
    else if (param_1 != 0) {
      if (lVar7 < *(longlong *)(param_1 + -8)) {
        puVar8 = (undefined4 *)(*(longlong *)(in_stack_00000050 + 8) + lVar7 * 0x18);
        goto LAB_141863a56;
      }
      goto LAB_1418639f7;
    }
    uVar5 = 0;
LAB_141863a05:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7,uVar5);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141863940:
  iVar3 = ((iVar6 - unaff_EBP) - iVar9) + 1;
  lVar7 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_14186395a:
    if (param_1 != 0) {
      uVar5 = *(undefined8 *)(param_1 + -8);
      goto LAB_141863979;
    }
  }
  else if (param_1 != 0) {
    if (lVar7 < *(longlong *)(param_1 + -8)) {
      param_1 = *(longlong *)(in_stack_00000050 + 8);
      puVar11 = (undefined4 *)(param_1 + lVar7 * 0x18);
      goto LAB_1418639df;
    }
    goto LAB_14186395a;
  }
  uVar5 = 0;
LAB_141863979:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7,uVar5);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


