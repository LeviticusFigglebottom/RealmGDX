
void FUN_141831e78(void)

{
  uint *puVar1;
  code *pcVar2;
  bool bVar3;
  int iVar4;
  uint uVar5;
  uint uVar6;
  uint uVar7;
  int iVar8;
  byte *pbVar9;
  uint uVar10;
  uint uVar11;
  uint uVar12;
  longlong unaff_RBP;
  undefined4 unaff_ESI;
  longlong unaff_RDI;
  int iVar13;
  int iVar14;
  char unaff_R12B;
  int unaff_R13D;
  int unaff_R15D;
  int in_stack_000000a8;
  int in_stack_000000b8;
  
  iVar4 = func_0x000145890af0(unaff_RDI + 0xd298);
  if (iVar4 != 0) {
    FUN_145890e98(5);
    pcVar2 = (code *)swi(3);
    (*pcVar2)();
    return;
  }
  if (*(int *)(unaff_RDI + 0xd2e4) == 0x7fffffff) {
    *(undefined4 *)(unaff_RDI + 0xd2e4) = 0x7ffffffe;
    FUN_145890e98(6);
    pcVar2 = (code *)swi(3);
    (*pcVar2)();
    return;
  }
  puVar1 = (uint *)(unaff_RDI + 0xd288);
  uVar5 = *puVar1;
  if (uVar5 == *(uint *)(unaff_RDI + 0xd28c)) {
    FUN_140141bf0(puVar1,uVar5 + 1);
    uVar5 = *puVar1;
    *puVar1 = uVar5 + 1;
    *(undefined4 *)(*(longlong *)(unaff_RDI + 0xd290) + (ulonglong)uVar5 * 4) = unaff_ESI;
  }
  else {
    *puVar1 = uVar5 + 1;
    *(undefined4 *)(*(longlong *)(unaff_RDI + 0xd290) + (ulonglong)uVar5 * 4) = unaff_ESI;
  }
  FUN_145890b1c(unaff_RDI + 0xd298);
  if ((*(char *)(unaff_RBP + 0x180) == '\x02') ||
     ((*(char *)(unaff_RBP + 0x180) == '\x03' && (unaff_R15D != 0)))) {
    bVar3 = true;
  }
  else {
    bVar3 = false;
  }
  if (((unaff_R12B != '\0') || (bVar3)) && (*(longlong *)(unaff_RDI + 0xd340) != 0)) {
    *(undefined1 *)
     ((ulonglong)
      (uint)((in_stack_000000b8 / *(int *)(unaff_RDI + 0xd328)) * *(int *)(unaff_RDI + 0xd32c) +
            unaff_R13D / *(int *)(unaff_RDI + 0xd328)) + *(longlong *)(unaff_RDI + 0xd340)) = 1;
  }
  FUN_141830a20();
  uVar10 = unaff_R13D >> 0x1f & 0xf;
  uVar5 = unaff_R13D + uVar10 & 0xf;
  iVar14 = (int)(unaff_R13D + uVar10) >> 4;
  uVar11 = in_stack_000000a8 >> 0x1f & 0xf;
  uVar6 = in_stack_000000a8 + uVar11 & 0xf;
  iVar4 = (int)(in_stack_000000a8 + uVar11) >> 4;
  uVar12 = in_stack_000000b8 >> 0x1f & 0xf;
  uVar7 = in_stack_000000b8 + uVar12 & 0xf;
  iVar13 = (int)(in_stack_000000b8 + uVar12) >> 4;
  if ((((-1 < iVar14) && (-1 < iVar4)) &&
      ((-1 < iVar13 &&
       ((iVar14 < *(int *)(unaff_RDI + 0x15c) && (iVar4 < *(int *)(unaff_RDI + 0x160))))))) &&
     ((iVar13 < *(int *)(unaff_RDI + 0x164) &&
      (pbVar9 = (byte *)((longlong)
                         ((*(int *)(unaff_RDI + 0x164) * iVar4 + iVar13) *
                          *(int *)(unaff_RDI + 0x15c) + iVar14) + *(longlong *)(unaff_RDI + 0xd2f8))
      , *pbVar9 < 0x28)))) {
    *pbVar9 = 0x28;
  }
  if (uVar5 == uVar10) {
    iVar8 = iVar14 + -1;
LAB_1418394cd:
    if (((((-1 < iVar8) && (-1 < iVar4)) && (-1 < iVar13)) &&
        ((iVar8 < *(int *)(unaff_RDI + 0x15c) && (iVar4 < *(int *)(unaff_RDI + 0x160))))) &&
       ((iVar13 < *(int *)(unaff_RDI + 0x164) &&
        (pbVar9 = (byte *)((longlong)
                           ((*(int *)(unaff_RDI + 0x164) * iVar4 + iVar13) *
                            *(int *)(unaff_RDI + 0x15c) + iVar8) + *(longlong *)(unaff_RDI + 0xd2f8)
                          ), *pbVar9 < 0x28)))) {
      *pbVar9 = 0x28;
    }
  }
  else if (uVar5 - uVar10 == 0xf) {
    iVar8 = iVar14 + 1;
    goto LAB_1418394cd;
  }
  if (uVar6 == uVar11) {
    iVar8 = iVar4 + -1;
  }
  else {
    if (uVar6 - uVar11 != 0xf) goto LAB_14183957b;
    iVar8 = iVar4 + 1;
  }
  if (((-1 < iVar14) && (-1 < iVar8)) &&
     (((-1 < iVar13 &&
       (((iVar14 < *(int *)(unaff_RDI + 0x15c) && (iVar8 < *(int *)(unaff_RDI + 0x160))) &&
        (iVar13 < *(int *)(unaff_RDI + 0x164))))) &&
      (pbVar9 = (byte *)((longlong)
                         ((*(int *)(unaff_RDI + 0x164) * iVar8 + iVar13) *
                          *(int *)(unaff_RDI + 0x15c) + iVar14) + *(longlong *)(unaff_RDI + 0xd2f8))
      , *pbVar9 < 0x28)))) {
    *pbVar9 = 0x28;
  }
LAB_14183957b:
  if (uVar7 == uVar12) {
    iVar13 = iVar13 + -1;
  }
  else {
    if (uVar7 - uVar12 != 0xf) {
      return;
    }
    iVar13 = iVar13 + 1;
  }
  if ((((-1 < iVar14) && (-1 < iVar4)) &&
      ((-1 < iVar13 &&
       ((iVar14 < *(int *)(unaff_RDI + 0x15c) && (iVar4 < *(int *)(unaff_RDI + 0x160))))))) &&
     ((iVar13 < *(int *)(unaff_RDI + 0x164) &&
      (pbVar9 = (byte *)((longlong)
                         ((*(int *)(unaff_RDI + 0x164) * iVar4 + iVar13) *
                          *(int *)(unaff_RDI + 0x15c) + iVar14) + *(longlong *)(unaff_RDI + 0xd2f8))
      , *pbVar9 < 0x28)))) {
    *pbVar9 = 0x28;
  }
  return;
}


