
void FUN_14186386e(longlong param_1,longlong *param_2)

{
  code *pcVar1;
  char cVar2;
  undefined4 uVar3;
  uint *unaff_RBX;
  int unaff_EBP;
  int unaff_ESI;
  int iVar4;
  longlong lVar5;
  undefined4 *puVar6;
  ulonglong unaff_RDI;
  int unaff_R12D;
  longlong unaff_R13;
  undefined4 *puVar7;
  undefined4 *puVar8;
  uint *unaff_R15;
  undefined4 uVar9;
  undefined4 uVar10;
  undefined1 uStack0000000000000000;
  longlong in_stack_00000050;
  code *in_stack_00000058;
  uint uStack0000000000000060;
  uint uStack0000000000000068;
  uint uStack000000000000006c;
  uint uStack0000000000000070;
  uint uStack0000000000000074;
  ulonglong in_stack_00000078;
  
  if (unaff_EBP < 1) {
    iVar4 = (unaff_ESI - unaff_EBP) - unaff_R12D;
    lVar5 = (longlong)iVar4;
    if (iVar4 < 0) {
      if (param_1 == 0) goto LAB_1418638df;
    }
    else {
      if (param_1 == 0) goto LAB_1418638df;
      if (lVar5 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar7 = (undefined4 *)(param_1 + lVar5 * 0x18);
        goto LAB_141863940;
      }
    }
    unaff_RDI = *(ulonglong *)(param_1 + -8);
LAB_1418638df:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,unaff_RDI);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar7 = (undefined4 *)*param_2;
  if (unaff_EBP < 2) {
LAB_141863940:
    iVar4 = ((unaff_ESI - unaff_EBP) - unaff_R12D) + 1;
    lVar5 = (longlong)iVar4;
    if (-1 < iVar4) {
      if (param_1 == 0) goto LAB_141863979;
      if (lVar5 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(in_stack_00000050 + 8);
        puVar8 = (undefined4 *)(param_1 + lVar5 * 0x18);
        goto LAB_1418639df;
      }
    }
    if (param_1 != 0) {
      unaff_RDI = *(ulonglong *)(param_1 + -8);
    }
LAB_141863979:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,unaff_RDI);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar8 = (undefined4 *)param_2[1];
  if (2 < unaff_EBP) {
    puVar6 = (undefined4 *)param_2[2];
    goto LAB_141863a56;
  }
LAB_1418639df:
  iVar4 = ((unaff_ESI - unaff_EBP) - unaff_R12D) + 2;
  lVar5 = (longlong)iVar4;
  if (-1 < iVar4) {
    if (param_1 == 0) goto LAB_141863a05;
    if (lVar5 < *(longlong *)(param_1 + -8)) {
      puVar6 = (undefined4 *)(*(longlong *)(in_stack_00000050 + 8) + lVar5 * 0x18);
LAB_141863a56:
      *unaff_RBX = (uint)unaff_RDI;
      cVar2 = func_0x000144db8840(*puVar6,2);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        unaff_RBX[1] = 2;
        unaff_RBX[2] = 2;
      }
      uVar3 = func_0x000144db73e0(puVar6);
      cVar2 = func_0x000144db8840(*puVar8,3);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        unaff_RBX[1] = 1;
        unaff_RBX[2] = 3;
      }
      uVar9 = FUN_144db7460(puVar8);
      cVar2 = func_0x000144db8840(*puVar7,3);
      if (cVar2 == '\0') {
        unaff_RBX[0] = 2;
        unaff_RBX[1] = 0;
        unaff_RBX[2] = 3;
      }
      uVar10 = FUN_144db7460(puVar7);
      uVar3 = (*in_stack_00000058)(uVar10,uVar9,uVar3);
      func_0x000144db4910(&uStack0000000000000060,uVar3);
      if (unaff_R15 == &uStack0000000000000060) {
        unaff_RDI = (ulonglong)uStack0000000000000060;
      }
      else {
        if ((&UNK_14592c548)[(int)*unaff_R15] != (char)unaff_RDI) {
          FUN_144db7760();
        }
        *unaff_R15 = uStack0000000000000060;
        unaff_R15[2] = uStack0000000000000068;
        unaff_R15[3] = uStack000000000000006c;
        unaff_R15[4] = uStack0000000000000070;
        unaff_R15[5] = uStack0000000000000074;
        uStack0000000000000060 = (uint)unaff_RDI;
      }
      if ((&UNK_14592c548)[(int)unaff_RDI] != '\0') {
        FUN_144db7760(&uStack0000000000000060);
      }
      FUN_14588fce0(in_stack_00000078 ^ (ulonglong)&uStack0000000000000000);
      return;
    }
  }
  if (param_1 != 0) {
    unaff_RDI = *(ulonglong *)(param_1 + -8);
  }
LAB_141863a05:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,unaff_RDI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


