
void FUN_14182a871(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined8 uVar4;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  int iVar5;
  longlong lVar6;
  undefined4 *puVar7;
  int iVar8;
  longlong unaff_R13;
  int *unaff_R14;
  undefined4 *puVar9;
  undefined4 uVar10;
  undefined4 unaff_XMM6_Da;
  undefined4 unaff_XMM6_Dc;
  undefined1 uStack0000000000000000;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  undefined1 uStack0000000000000060;
  undefined1 uStack0000000000000068;
  int iStack0000000000000078;
  int iStack0000000000000080;
  int iStack0000000000000084;
  int iStack0000000000000088;
  int iStack000000000000008c;
  ulonglong in_stack_00000090;
  undefined4 in_stack_000000a0;
  undefined4 in_stack_000000a8;
  
  iVar5 = 0;
  iVar8 = 2 - unaff_EBP;
  if (param_1 != 0) {
    iVar5 = (int)*(undefined8 *)(param_1 + -8);
  }
  if (iVar5 < iVar8) {
    *(undefined4 *)unaff_RBX = 4;
    *(undefined4 *)(unaff_RBX + 1) = 2;
    goto LAB_14182aae8;
  }
  if (unaff_EBP < 1) {
    iVar3 = (iVar5 - unaff_EBP) - iVar8;
    lVar6 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (param_1 == 0) goto LAB_14182a9a3;
    }
    else {
      if (param_1 == 0) {
LAB_14182a9a3:
        uVar4 = 0;
        goto LAB_14182a917;
      }
      if (lVar6 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar9 = (undefined4 *)(param_1 + lVar6 * 0x18);
        goto LAB_14182a978;
      }
    }
    uVar4 = *(undefined8 *)(param_1 + -8);
LAB_14182a917:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar4);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar9 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar7 = (undefined4 *)param_3[1];
LAB_14182a9fb:
    *(undefined4 *)unaff_RBX = 0;
    in_stack_000000a0 = unaff_XMM6_Da;
    in_stack_000000a8 = unaff_XMM6_Dc;
    cVar2 = func_0x000144db8840(*puVar7,3);
    if (cVar2 == '\0') {
      *(undefined4 *)unaff_RBX = 2;
      *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
      *(undefined4 *)(unaff_RBX + 1) = 3;
    }
    uVar10 = FUN_144db7460(puVar7);
    cVar2 = func_0x000144db8840(*puVar9,9);
    if (cVar2 == '\0') {
      *unaff_RBX = 2;
      *(undefined4 *)(unaff_RBX + 1) = 9;
    }
    FUN_144db58c0(puVar9,&uStack0000000000000068);
    uVar4 = (*in_stack_00000058)
                      (in_stack_00000050,&uStack0000000000000060,&uStack0000000000000068,uVar10);
    FUN_144db46d0(&iStack0000000000000078,uVar4);
    if (unaff_R14 != &iStack0000000000000078) {
      if ((&UNK_14592c548)[*unaff_R14] != '\0') {
        FUN_144db7760();
      }
      *unaff_R14 = iStack0000000000000078;
      iStack0000000000000078 = 0;
      unaff_R14[2] = iStack0000000000000080;
      unaff_R14[3] = iStack0000000000000084;
      unaff_R14[4] = iStack0000000000000088;
      unaff_R14[5] = iStack000000000000008c;
    }
    if ((&UNK_14592c548)[iStack0000000000000078] != '\0') {
      FUN_144db7760(&iStack0000000000000078);
    }
    func_0x000144d88d50(&uStack0000000000000060);
LAB_14182aae8:
    FUN_14588fce0(in_stack_00000090 ^ (ulonglong)&uStack0000000000000000);
    return;
  }
LAB_14182a978:
  iVar5 = ((iVar5 - unaff_EBP) - iVar8) + 1;
  lVar6 = (longlong)iVar5;
  if (iVar5 < 0) {
LAB_14182a990:
    if (param_1 != 0) {
      uVar4 = *(undefined8 *)(param_1 + -8);
      goto LAB_14182a9af;
    }
  }
  else if (param_1 != 0) {
    if (lVar6 < *(longlong *)(param_1 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar6 * 0x18);
      goto LAB_14182a9fb;
    }
    goto LAB_14182a990;
  }
  uVar4 = 0;
LAB_14182a9af:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar4);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


