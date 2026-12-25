
void FUN_141861bce(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined4 uVar4;
  undefined4 uVar5;
  undefined8 uVar6;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  int iVar7;
  longlong lVar8;
  undefined4 *puVar9;
  int iVar10;
  longlong unaff_R13;
  undefined4 *puVar11;
  int *unaff_R15;
  undefined1 uStack0000000000000000;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  int iStack0000000000000060;
  int iStack0000000000000068;
  int iStack000000000000006c;
  int iStack0000000000000070;
  int iStack0000000000000074;
  ulonglong in_stack_00000078;
  
  iVar7 = 0;
  iVar10 = 2 - unaff_EBP;
  if (param_1 != 0) {
    iVar7 = (int)*(undefined8 *)(param_1 + -8);
  }
  if (iVar7 < iVar10) {
    *(undefined4 *)unaff_RBX = 4;
    *(undefined4 *)(unaff_RBX + 1) = 2;
    goto LAB_141861e19;
  }
  if (unaff_EBP < 1) {
    iVar3 = (iVar7 - unaff_EBP) - iVar10;
    lVar8 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (param_1 == 0) goto LAB_141861cf8;
    }
    else {
      if (param_1 == 0) {
LAB_141861cf8:
        uVar6 = 0;
        goto LAB_141861c6c;
      }
      if (lVar8 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar11 = (undefined4 *)(param_1 + lVar8 * 0x18);
        goto LAB_141861ccd;
      }
    }
    uVar6 = *(undefined8 *)(param_1 + -8);
LAB_141861c6c:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar6);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar11 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar9 = (undefined4 *)param_3[1];
LAB_141861d50:
    *(undefined4 *)unaff_RBX = 0;
    cVar2 = func_0x000144db8840(*puVar9,2);
    if (cVar2 == '\0') {
      *(undefined4 *)unaff_RBX = 2;
      *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
      *(undefined4 *)(unaff_RBX + 1) = 2;
    }
    uVar4 = func_0x000144db73e0(puVar9);
    cVar2 = func_0x000144db8840(*puVar11,2);
    if (cVar2 == '\0') {
      *unaff_RBX = 2;
      *(undefined4 *)(unaff_RBX + 1) = 2;
    }
    uVar5 = func_0x000144db73e0(puVar11);
    uVar4 = (*in_stack_00000058)(in_stack_00000050,uVar5,uVar4);
    func_0x000144db48d0(&iStack0000000000000060,uVar4);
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
LAB_141861e19:
    FUN_14588fce0(in_stack_00000078 ^ (ulonglong)&uStack0000000000000000);
    return;
  }
LAB_141861ccd:
  iVar7 = ((iVar7 - unaff_EBP) - iVar10) + 1;
  lVar8 = (longlong)iVar7;
  if (iVar7 < 0) {
LAB_141861ce5:
    if (param_1 != 0) {
      uVar6 = *(undefined8 *)(param_1 + -8);
      goto LAB_141861d04;
    }
  }
  else if (param_1 != 0) {
    if (lVar8 < *(longlong *)(param_1 + -8)) {
      puVar9 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar8 * 0x18);
      goto LAB_141861d50;
    }
    goto LAB_141861ce5;
  }
  uVar6 = 0;
LAB_141861d04:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar6);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


