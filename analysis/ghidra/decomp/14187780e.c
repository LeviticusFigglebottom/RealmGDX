
void FUN_14187780e(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  longlong *plVar2;
  char cVar3;
  undefined8 uVar4;
  undefined8 *puVar5;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  undefined4 *puVar6;
  int unaff_EDI;
  int iVar7;
  longlong lVar8;
  undefined4 *puVar9;
  longlong unaff_R13;
  int *unaff_R14;
  int unaff_R15D;
  undefined4 uVar10;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000050;
  undefined1 uStack0000000000000058;
  code *in_stack_00000060;
  undefined1 uStack0000000000000068;
  int iStack0000000000000078;
  int iStack0000000000000080;
  int iStack0000000000000084;
  int iStack0000000000000088;
  int iStack000000000000008c;
  ulonglong in_stack_00000090;
  
  if (unaff_EBP < 1) {
    iVar7 = (unaff_EDI - unaff_EBP) - unaff_R15D;
    lVar8 = (longlong)iVar7;
    if (iVar7 < 0) {
      if (param_1 != 0) {
LAB_141877863:
        uVar4 = *(undefined8 *)(param_1 + -8);
        goto LAB_141877867;
      }
    }
    else if (param_1 != 0) {
      if (*(longlong *)(param_1 + -8) <= lVar8) goto LAB_141877863;
      param_1 = *(longlong *)(unaff_R13 + 8);
      puVar6 = (undefined4 *)(param_1 + lVar8 * 0x18);
      goto LAB_1418778c8;
    }
    uVar4 = 0;
LAB_141877867:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar6 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar9 = (undefined4 *)param_3[1];
    goto LAB_141877949;
  }
LAB_1418778c8:
  iVar7 = ((unaff_EDI - unaff_EBP) - unaff_R15D) + 1;
  lVar8 = (longlong)iVar7;
  if (iVar7 < 0) {
LAB_1418778e0:
    if (param_1 != 0) {
      uVar4 = *(undefined8 *)(param_1 + -8);
      goto LAB_1418778fd;
    }
  }
  else if (param_1 != 0) {
    if (lVar8 < *(longlong *)(param_1 + -8)) {
      puVar9 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar8 * 0x18);
LAB_141877949:
      *(undefined4 *)unaff_RBX = 0;
      cVar3 = func_0x000144db8840(*puVar9,0x19);
      if (cVar3 == '\0') {
        *(undefined4 *)unaff_RBX = 2;
        *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
        *(undefined4 *)(unaff_RBX + 1) = 0x19;
      }
      FUN_144db6f00(puVar9,&uStack0000000000000068);
      cVar3 = func_0x000144db8840(*puVar6,4);
      if (cVar3 == '\0') {
        *unaff_RBX = 2;
        *(undefined4 *)(unaff_RBX + 1) = 4;
      }
      uVar10 = FUN_144db7260(puVar6,&uStack0000000000000058);
      puVar5 = (undefined8 *)
               (*in_stack_00000060)
                         (uVar10,&uStack0000000000000050,&uStack0000000000000058,
                          &uStack0000000000000068);
      FUN_144db4950(&iStack0000000000000078,*puVar5);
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
      if (uStack0000000000000050 != (longlong *)0x0) {
        cVar3 = FUN_144de8da0();
        plVar2 = uStack0000000000000050;
        if (((cVar3 != '\0') && (uStack0000000000000050 != (longlong *)0x0)) &&
           (cVar3 = FUN_144dde600(uStack0000000000000050), cVar3 != '\0')) {
          (**(code **)(*plVar2 + 0x148))(plVar2,0);
          FUN_144d5e390(plVar2,0);
        }
        uStack0000000000000050 = (longlong *)0x0;
      }
      FUN_14002df10(&uStack0000000000000058);
      FUN_144e6f8b0(&uStack0000000000000068);
      FUN_14588fce0(in_stack_00000090 ^ (ulonglong)&uStack0000000000000000);
      return;
    }
    goto LAB_1418778e0;
  }
  uVar4 = 0;
LAB_1418778fd:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


