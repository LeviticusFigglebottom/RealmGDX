
void FUN_141861c13(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  undefined4 uVar3;
  undefined4 uVar4;
  uint *unaff_RBX;
  int unaff_EBP;
  int unaff_ESI;
  int iVar5;
  longlong lVar6;
  undefined4 *puVar7;
  ulonglong unaff_RDI;
  int unaff_R12D;
  longlong unaff_R13;
  undefined4 *puVar8;
  uint *unaff_R15;
  undefined1 uStack0000000000000000;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  uint uStack0000000000000060;
  uint uStack0000000000000068;
  uint uStack000000000000006c;
  uint uStack0000000000000070;
  uint uStack0000000000000074;
  ulonglong in_stack_00000078;
  
  if (unaff_EBP < 1) {
    iVar5 = (unaff_ESI - unaff_EBP) - unaff_R12D;
    lVar6 = (longlong)iVar5;
    if (iVar5 < 0) {
      if (param_1 == 0) goto LAB_141861c6c;
    }
    else {
      if (param_1 == 0) goto LAB_141861c6c;
      if (lVar6 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar8 = (undefined4 *)(param_1 + lVar6 * 0x18);
        goto LAB_141861ccd;
      }
    }
    unaff_RDI = *(ulonglong *)(param_1 + -8);
LAB_141861c6c:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,unaff_RDI);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar8 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar7 = (undefined4 *)param_3[1];
    goto LAB_141861d50;
  }
LAB_141861ccd:
  iVar5 = ((unaff_ESI - unaff_EBP) - unaff_R12D) + 1;
  lVar6 = (longlong)iVar5;
  if (-1 < iVar5) {
    if (param_1 == 0) goto LAB_141861d04;
    if (lVar6 < *(longlong *)(param_1 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar6 * 0x18);
LAB_141861d50:
      *unaff_RBX = (uint)unaff_RDI;
      cVar2 = func_0x000144db8840(*puVar7,2);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        unaff_RBX[1] = 1;
        unaff_RBX[2] = 2;
      }
      uVar3 = func_0x000144db73e0(puVar7);
      cVar2 = func_0x000144db8840(*puVar8,2);
      if (cVar2 == '\0') {
        unaff_RBX[0] = 2;
        unaff_RBX[1] = 0;
        unaff_RBX[2] = 2;
      }
      uVar4 = func_0x000144db73e0(puVar8);
      uVar3 = (*in_stack_00000058)(in_stack_00000050,uVar4,uVar3);
      func_0x000144db48d0(&uStack0000000000000060,uVar3);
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
LAB_141861d04:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,unaff_RDI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


