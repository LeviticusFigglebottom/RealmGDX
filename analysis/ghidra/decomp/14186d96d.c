
void FUN_14186d96d(void)

{
  code *pcVar1;
  longlong lVar2;
  char cVar3;
  int iVar4;
  undefined8 uVar5;
  longlong lVar6;
  undefined4 *puVar7;
  longlong unaff_RDI;
  int iVar8;
  undefined8 unaff_R13;
  int *unaff_R14;
  longlong *unaff_R15;
  bool in_CF;
  bool in_ZF;
  undefined4 uVar9;
  undefined1 uStack0000000000000060;
  undefined1 uStack0000000000000068;
  int in_stack_000000c0;
  int *in_stack_000000c8;
  
  pcVar1 = *(code **)(unaff_RDI + 0x58);
  iVar8 = (int)unaff_R13;
  if (!in_CF && !in_ZF) {
    *in_stack_000000c8 = 3;
    in_stack_000000c8[2] = 1;
    goto LAB_14186daae;
  }
  lVar2 = *(longlong *)(unaff_RDI + 0x28);
  uVar5 = unaff_R13;
  if (lVar2 != 0) {
    uVar5 = *(undefined8 *)(lVar2 + -8);
  }
  if ((int)uVar5 < 1 - in_stack_000000c0) {
    *in_stack_000000c8 = 4;
    in_stack_000000c8[2] = 1;
    goto LAB_14186daae;
  }
  if (iVar8 < in_stack_000000c0) {
    puVar7 = (undefined4 *)*unaff_R15;
LAB_14186da63:
    *in_stack_000000c8 = iVar8;
    cVar3 = func_0x000144db8840(*puVar7,0x1d);
    if (cVar3 == '\0') {
      in_stack_000000c8[0] = 2;
      in_stack_000000c8[1] = 0;
      in_stack_000000c8[2] = 0x1d;
    }
    uVar9 = FUN_144db5c70(puVar7,&uStack0000000000000060);
    (*pcVar1)(uVar9,&uStack0000000000000060);
    FUN_14002da70(&uStack0000000000000068);
LAB_14186daae:
    *unaff_R14 = iVar8;
    unaff_R14[2] = 0;
    unaff_R14[3] = 0;
    unaff_R14[4] = 0;
    unaff_R14[5] = 0;
    return;
  }
  iVar4 = (int)uVar5 + -1;
  lVar6 = (longlong)iVar4;
  if (-1 < iVar4) {
    if (lVar2 == 0) goto LAB_14186da02;
    if (lVar6 < *(longlong *)(lVar2 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(unaff_RDI + 0x28) + lVar6 * 0x18);
      goto LAB_14186da63;
    }
  }
  if (lVar2 != 0) {
    unaff_R13 = *(undefined8 *)(lVar2 + -8);
  }
LAB_14186da02:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,unaff_R13);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


