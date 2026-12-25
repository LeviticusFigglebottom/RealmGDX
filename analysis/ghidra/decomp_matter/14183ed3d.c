
void FUN_14183ed3d(void)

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
  int in_stack_000000c0;
  int *in_stack_000000c8;
  
  pcVar1 = *(code **)(unaff_RDI + 0x58);
  iVar8 = (int)unaff_R13;
  if (!in_CF && !in_ZF) {
    *in_stack_000000c8 = 3;
    in_stack_000000c8[2] = 1;
    goto LAB_14183ee6d;
  }
  lVar2 = *(longlong *)(unaff_RDI + 0x28);
  uVar5 = unaff_R13;
  if (lVar2 != 0) {
    uVar5 = *(undefined8 *)(lVar2 + -8);
  }
  if ((int)uVar5 < 1 - in_stack_000000c0) {
    *in_stack_000000c8 = 4;
    in_stack_000000c8[2] = 1;
    goto LAB_14183ee6d;
  }
  if (iVar8 < in_stack_000000c0) {
    puVar7 = (undefined4 *)*unaff_R15;
LAB_14183ee33:
    *in_stack_000000c8 = iVar8;
    cVar3 = func_0x000144db8840(*puVar7,3);
    if (cVar3 == '\0') {
      in_stack_000000c8[0] = 2;
      in_stack_000000c8[1] = 0;
      in_stack_000000c8[2] = 3;
    }
    uVar9 = FUN_144db7460(puVar7);
    (*pcVar1)(uVar9,uVar9);
LAB_14183ee6d:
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
    if (lVar2 == 0) goto LAB_14183edd2;
    if (lVar6 < *(longlong *)(lVar2 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(unaff_RDI + 0x28) + lVar6 * 0x18);
      goto LAB_14183ee33;
    }
  }
  if (lVar2 != 0) {
    unaff_R13 = *(undefined8 *)(lVar2 + -8);
  }
LAB_14183edd2:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,unaff_R13);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


