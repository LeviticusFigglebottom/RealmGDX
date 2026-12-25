
void FUN_141861efb(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  undefined4 uVar3;
  undefined4 uVar4;
  undefined4 uVar5;
  uint *unaff_RBX;
  int unaff_EBP;
  int unaff_ESI;
  int iVar6;
  longlong lVar7;
  undefined4 *puVar8;
  ulonglong unaff_RDI;
  int unaff_R12D;
  longlong unaff_R13;
  undefined4 *puVar9;
  undefined4 *puVar10;
  uint *unaff_R15;
  undefined1 uStack0000000000000000;
  longlong in_stack_00000050;
  undefined8 in_stack_00000058;
  code *in_stack_00000060;
  uint uStack0000000000000068;
  uint uStack0000000000000070;
  uint uStack0000000000000074;
  uint uStack0000000000000078;
  uint uStack000000000000007c;
  ulonglong in_stack_00000080;
  
  if (unaff_EBP < 1) {
    iVar6 = (unaff_ESI - unaff_EBP) - unaff_R12D;
    lVar7 = (longlong)iVar6;
    if (iVar6 < 0) {
      if (param_1 == 0) goto LAB_141861f64;
    }
    else {
      if (param_1 == 0) goto LAB_141861f64;
      if (lVar7 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar9 = (undefined4 *)(param_1 + lVar7 * 0x18);
        goto LAB_141861fc5;
      }
    }
    unaff_RDI = *(ulonglong *)(param_1 + -8);
LAB_141861f64:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7,unaff_RDI);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar9 = (undefined4 *)*param_3;
  if (unaff_EBP < 2) {
LAB_141861fc5:
    iVar6 = ((unaff_ESI - unaff_EBP) - unaff_R12D) + 1;
    lVar7 = (longlong)iVar6;
    if (-1 < iVar6) {
      if (param_1 == 0) goto LAB_141861ffe;
      if (lVar7 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(in_stack_00000050 + 8);
        puVar10 = (undefined4 *)(param_1 + lVar7 * 0x18);
        goto LAB_141862064;
      }
    }
    if (param_1 != 0) {
      unaff_RDI = *(ulonglong *)(param_1 + -8);
    }
LAB_141861ffe:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7,unaff_RDI);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar10 = (undefined4 *)param_3[1];
  if (2 < unaff_EBP) {
    puVar8 = (undefined4 *)param_3[2];
    goto LAB_1418620db;
  }
LAB_141862064:
  iVar6 = ((unaff_ESI - unaff_EBP) - unaff_R12D) + 2;
  lVar7 = (longlong)iVar6;
  if (-1 < iVar6) {
    if (param_1 == 0) goto LAB_14186208a;
    if (lVar7 < *(longlong *)(param_1 + -8)) {
      puVar8 = (undefined4 *)(*(longlong *)(in_stack_00000050 + 8) + lVar7 * 0x18);
LAB_1418620db:
      *unaff_RBX = (uint)unaff_RDI;
      cVar2 = func_0x000144db8840(*puVar8,2);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        unaff_RBX[1] = 2;
        unaff_RBX[2] = 2;
      }
      uVar3 = func_0x000144db73e0(puVar8);
      cVar2 = func_0x000144db8840(*puVar10,2);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        unaff_RBX[1] = 1;
        unaff_RBX[2] = 2;
      }
      uVar4 = func_0x000144db73e0(puVar10);
      cVar2 = func_0x000144db8840(*puVar9,2);
      if (cVar2 == '\0') {
        unaff_RBX[0] = 2;
        unaff_RBX[1] = 0;
        unaff_RBX[2] = 2;
      }
      uVar5 = func_0x000144db73e0(puVar9);
      uVar3 = (*in_stack_00000060)(in_stack_00000058,uVar5,uVar4,uVar3);
      func_0x000144db48d0(&uStack0000000000000068,uVar3);
      if (unaff_R15 == &uStack0000000000000068) {
        unaff_RDI = (ulonglong)uStack0000000000000068;
      }
      else {
        if ((&UNK_14592c548)[(int)*unaff_R15] != (char)unaff_RDI) {
          FUN_144db7760();
        }
        *unaff_R15 = uStack0000000000000068;
        unaff_R15[2] = uStack0000000000000070;
        unaff_R15[3] = uStack0000000000000074;
        unaff_R15[4] = uStack0000000000000078;
        unaff_R15[5] = uStack000000000000007c;
        uStack0000000000000068 = (uint)unaff_RDI;
      }
      if ((&UNK_14592c548)[(int)unaff_RDI] != '\0') {
        FUN_144db7760(&uStack0000000000000068);
      }
      FUN_14588fce0(in_stack_00000080 ^ (ulonglong)&uStack0000000000000000);
      return;
    }
  }
  if (param_1 != 0) {
    unaff_RDI = *(ulonglong *)(param_1 + -8);
  }
LAB_14186208a:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7,unaff_RDI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


