
void FUN_141861eb6(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined4 uVar4;
  undefined4 uVar5;
  undefined4 uVar6;
  undefined8 uVar7;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  int iVar8;
  longlong lVar9;
  undefined4 *puVar10;
  int iVar11;
  longlong unaff_R13;
  undefined4 *puVar12;
  undefined4 *puVar13;
  int *unaff_R15;
  undefined1 uStack0000000000000000;
  longlong in_stack_00000050;
  undefined8 in_stack_00000058;
  code *in_stack_00000060;
  int iStack0000000000000068;
  int iStack0000000000000070;
  int iStack0000000000000074;
  int iStack0000000000000078;
  int iStack000000000000007c;
  ulonglong in_stack_00000080;
  
  iVar8 = 0;
  iVar11 = 3 - unaff_EBP;
  if (param_1 != 0) {
    iVar8 = (int)*(undefined8 *)(param_1 + -8);
  }
  if (iVar8 < iVar11) {
    *(undefined4 *)unaff_RBX = 4;
    *(undefined4 *)(unaff_RBX + 1) = 3;
    goto LAB_1418621d7;
  }
  if (unaff_EBP < 1) {
    iVar3 = (iVar8 - unaff_EBP) - iVar11;
    lVar9 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (param_1 == 0) goto LAB_141861ff2;
    }
    else {
      if (param_1 == 0) {
LAB_141861ff2:
        uVar7 = 0;
        goto LAB_141861f64;
      }
      if (lVar9 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar12 = (undefined4 *)(param_1 + lVar9 * 0x18);
        goto LAB_141861fc5;
      }
    }
    uVar7 = *(undefined8 *)(param_1 + -8);
LAB_141861f64:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9,uVar7);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar12 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar13 = (undefined4 *)param_3[1];
    if (2 < unaff_EBP) {
      puVar10 = (undefined4 *)param_3[2];
LAB_1418620db:
      *(undefined4 *)unaff_RBX = 0;
      cVar2 = func_0x000144db8840(*puVar10,2);
      if (cVar2 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 2;
        *(undefined4 *)(unaff_RBX + 1) = 2;
      }
      uVar4 = func_0x000144db73e0(puVar10);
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
      uVar4 = (*in_stack_00000060)(in_stack_00000058,uVar6,uVar5,uVar4);
      func_0x000144db48d0(&iStack0000000000000068,uVar4);
      if (unaff_R15 != &iStack0000000000000068) {
        if ((&UNK_14592c548)[*unaff_R15] != '\0') {
          FUN_144db7760();
        }
        *unaff_R15 = iStack0000000000000068;
        iStack0000000000000068 = 0;
        unaff_R15[2] = iStack0000000000000070;
        unaff_R15[3] = iStack0000000000000074;
        unaff_R15[4] = iStack0000000000000078;
        unaff_R15[5] = iStack000000000000007c;
      }
      if ((&UNK_14592c548)[iStack0000000000000068] != '\0') {
        FUN_144db7760(&iStack0000000000000068);
      }
LAB_1418621d7:
      FUN_14588fce0(in_stack_00000080 ^ (ulonglong)&uStack0000000000000000);
      return;
    }
LAB_141862064:
    iVar8 = ((iVar8 - unaff_EBP) - iVar11) + 2;
    lVar9 = (longlong)iVar8;
    if (iVar8 < 0) {
LAB_14186207c:
      if (param_1 != 0) {
        uVar7 = *(undefined8 *)(param_1 + -8);
        goto LAB_14186208a;
      }
    }
    else if (param_1 != 0) {
      if (lVar9 < *(longlong *)(param_1 + -8)) {
        puVar10 = (undefined4 *)(*(longlong *)(in_stack_00000050 + 8) + lVar9 * 0x18);
        goto LAB_1418620db;
      }
      goto LAB_14186207c;
    }
    uVar7 = 0;
LAB_14186208a:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9,uVar7);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141861fc5:
  iVar3 = ((iVar8 - unaff_EBP) - iVar11) + 1;
  lVar9 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_141861fdf:
    if (param_1 != 0) {
      uVar7 = *(undefined8 *)(param_1 + -8);
      goto LAB_141861ffe;
    }
  }
  else if (param_1 != 0) {
    if (lVar9 < *(longlong *)(param_1 + -8)) {
      param_1 = *(longlong *)(in_stack_00000050 + 8);
      puVar13 = (undefined4 *)(param_1 + lVar9 * 0x18);
      goto LAB_141862064;
    }
    goto LAB_141861fdf;
  }
  uVar7 = 0;
LAB_141861ffe:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9,uVar7);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


