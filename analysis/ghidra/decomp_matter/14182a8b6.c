
void FUN_14182a8b6(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  undefined8 uVar3;
  uint *unaff_RBX;
  int unaff_EBP;
  int unaff_ESI;
  int iVar4;
  longlong lVar5;
  undefined4 *puVar6;
  ulonglong unaff_RDI;
  int unaff_R12D;
  longlong unaff_R13;
  uint *unaff_R14;
  undefined4 *puVar7;
  undefined4 uVar8;
  undefined1 uStack0000000000000000;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  undefined1 uStack0000000000000060;
  undefined1 uStack0000000000000068;
  uint uStack0000000000000078;
  uint uStack0000000000000080;
  uint uStack0000000000000084;
  uint uStack0000000000000088;
  uint uStack000000000000008c;
  ulonglong in_stack_00000090;
  
  if (unaff_EBP < 1) {
    iVar4 = (unaff_ESI - unaff_EBP) - unaff_R12D;
    lVar5 = (longlong)iVar4;
    if (iVar4 < 0) {
      if (param_1 == 0) goto LAB_14182a917;
    }
    else {
      if (param_1 == 0) goto LAB_14182a917;
      if (lVar5 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar7 = (undefined4 *)(param_1 + lVar5 * 0x18);
        goto LAB_14182a978;
      }
    }
    unaff_RDI = *(ulonglong *)(param_1 + -8);
LAB_14182a917:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,unaff_RDI);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar7 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar6 = (undefined4 *)param_3[1];
    goto LAB_14182a9fb;
  }
LAB_14182a978:
  iVar4 = ((unaff_ESI - unaff_EBP) - unaff_R12D) + 1;
  lVar5 = (longlong)iVar4;
  if (-1 < iVar4) {
    if (param_1 == 0) goto LAB_14182a9af;
    if (lVar5 < *(longlong *)(param_1 + -8)) {
      puVar6 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar5 * 0x18);
LAB_14182a9fb:
      *unaff_RBX = (uint)unaff_RDI;
      cVar2 = func_0x000144db8840(*puVar6,3);
      if (cVar2 == '\0') {
        *unaff_RBX = 2;
        unaff_RBX[1] = 1;
        unaff_RBX[2] = 3;
      }
      uVar8 = FUN_144db7460(puVar6);
      cVar2 = func_0x000144db8840(*puVar7,9);
      if (cVar2 == '\0') {
        unaff_RBX[0] = 2;
        unaff_RBX[1] = 0;
        unaff_RBX[2] = 9;
      }
      FUN_144db58c0(puVar7,&uStack0000000000000068);
      uVar3 = (*in_stack_00000058)
                        (in_stack_00000050,&uStack0000000000000060,&uStack0000000000000068,uVar8);
      FUN_144db46d0(&uStack0000000000000078,uVar3);
      if (unaff_R14 == &uStack0000000000000078) {
        unaff_RDI = (ulonglong)uStack0000000000000078;
      }
      else {
        if ((&UNK_14592c548)[(int)*unaff_R14] != (char)unaff_RDI) {
          FUN_144db7760();
        }
        *unaff_R14 = uStack0000000000000078;
        unaff_R14[2] = uStack0000000000000080;
        unaff_R14[3] = uStack0000000000000084;
        unaff_R14[4] = uStack0000000000000088;
        unaff_R14[5] = uStack000000000000008c;
        uStack0000000000000078 = (uint)unaff_RDI;
      }
      if ((&UNK_14592c548)[(int)unaff_RDI] != '\0') {
        FUN_144db7760(&uStack0000000000000078);
      }
      func_0x000144d88d50(&uStack0000000000000060);
      FUN_14588fce0(in_stack_00000090 ^ (ulonglong)&uStack0000000000000000);
      return;
    }
  }
  if (param_1 != 0) {
    unaff_RDI = *(ulonglong *)(param_1 + -8);
  }
LAB_14182a9af:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,unaff_RDI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


