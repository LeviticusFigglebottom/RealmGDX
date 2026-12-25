
/* WARNING: Removing unreachable block (ram,0x0001418429dd) */

void FUN_1418428d7(longlong param_1)

{
  longlong *plVar1;
  int iVar2;
  uint uVar3;
  code *pcVar4;
  undefined4 uVar5;
  undefined4 uVar6;
  char cVar7;
  byte bVar8;
  undefined8 uVar9;
  longlong lVar10;
  undefined4 *puVar11;
  uint *puVar12;
  longlong lVar13;
  longlong unaff_RBP;
  longlong unaff_RSI;
  uint uVar14;
  longlong *unaff_RDI;
  longlong unaff_R12;
  longlong unaff_R13;
  longlong *unaff_R14;
  char cVar15;
  longlong unaff_R15;
  ulonglong uVar16;
  undefined4 uVar17;
  undefined1 uStack0000000000000000;
  longlong in_stack_00000050;
  undefined1 uStack0000000000000058;
  longlong *in_stack_00000060;
  undefined1 uStack0000000000000068;
  undefined1 uStack0000000000000070;
  undefined1 uStack0000000000000078;
  
  cVar15 = (char)unaff_R15;
  if (param_1 != 0) {
    LOCK();
    plVar1 = (longlong *)(param_1 + -0x18);
    lVar13 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar13 == 1) {
      lVar13 = *unaff_RDI;
      *unaff_RDI = unaff_R15;
      FUN_144d5e390(lVar13 + -0x18,0);
      if (*unaff_RDI != unaff_R15) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      *unaff_RDI = unaff_R15;
    }
  }
  *unaff_RDI = *unaff_R14;
  *unaff_R14 = unaff_R15;
  FUN_14002df10(&uStack0000000000000078);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x88)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x88);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x70)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x70);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  FUN_14002df10(unaff_RBP + -0x80);
  if (in_stack_00000050 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000050 + -0x18);
    lVar13 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar13 == 1) {
      FUN_144d5e390(in_stack_00000050 + -0x18,0);
    }
  }
  FUN_144db4a10(unaff_RBP + 0x70,&UNK_14619afb4);
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afbc);
  uVar9 = FUN_144d8d890(uVar17,unaff_RBP + 0x88,unaff_RBP + 0x58,unaff_RBP + 0x70);
  FUN_144db7260(uVar9,&uStack0000000000000058);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x88)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x88);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x70)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x70);
  }
  cVar7 = FUN_144d62fe0(&uStack0000000000000058,&UNK_14619afc4);
  if (cVar7 == '\0') {
    cVar7 = FUN_144d62fe0(&uStack0000000000000058,&UNK_14619afcc);
    if (cVar7 == '\0') {
      cVar7 = FUN_144d62fe0(&uStack0000000000000058,&UNK_14619afd4);
      bVar8 = -(cVar7 != '\0') & 3;
    }
    else {
      bVar8 = 2;
    }
  }
  else {
    bVar8 = 1;
  }
  *(byte *)(unaff_RDI + 1) = bVar8;
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afd8);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afd8);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0xc) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afe0);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afe0);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 2) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afec);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afec);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0x14) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619aff8);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619aff8);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 3) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b008);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b008);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0x1c) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b018);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b018);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 4) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b028);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b028);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0x24) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b034);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b034);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 5) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b03c);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b03c);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 6) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b044);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b044);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 7) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b050);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b050);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 8) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b05c);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b05c);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 9) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b064);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b064);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0x4c) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b070);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b070);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 10) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b080);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b080);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 0xc) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b090);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b090);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 100) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0a0);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0a0);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 0xd) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_146157f50);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_146157f50);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0x6c) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0b0);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0b0);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 0xe) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0bc);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0bc);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0x74) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0c8);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0c8);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0x84) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0d8);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0d8);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 0x11) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0e8);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0e8);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0x8c) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0f0);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0f0);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)unaff_RDI + 0x94) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14613b298);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14613b298);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 0x13) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b100);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b100);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 0x14) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9c4a0);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9c4a0);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = FUN_144db7460(uVar9);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 0x19) = uVar17;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b10c);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b10c);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    lVar10 = FUN_144db5cf0(uVar9,&uStack0000000000000068);
    lVar13 = *in_stack_00000060;
    if (lVar13 != *(longlong *)(lVar10 + 8)) {
      if (lVar13 != 0) {
        LOCK();
        plVar1 = (longlong *)(lVar13 + -0x18);
        lVar13 = *plVar1;
        *plVar1 = *plVar1 + unaff_R13;
        UNLOCK();
        if (lVar13 == 1) {
          lVar13 = *in_stack_00000060;
          *in_stack_00000060 = unaff_R15;
          FUN_144d5e390(lVar13 + -0x18,0);
          if (*in_stack_00000060 != unaff_R15) {
            FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
          }
        }
        else {
          *in_stack_00000060 = unaff_R15;
        }
      }
      *in_stack_00000060 = *(longlong *)(lVar10 + 8);
      *(longlong *)(lVar10 + 8) = unaff_R15;
    }
    FUN_14002db00(&uStack0000000000000070);
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9cf30);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9cf30);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    puVar11 = (undefined4 *)FUN_144db51d0(uVar9,&uStack0000000000000068);
    uVar17 = puVar11[1];
    uVar5 = puVar11[2];
    uVar6 = puVar11[3];
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(unaff_RDI + 0x17) = *puVar11;
    *(undefined4 *)((longlong)unaff_RDI + 0xbc) = uVar17;
    *(undefined4 *)(unaff_RDI + 0x18) = uVar5;
    *(undefined4 *)((longlong)unaff_RDI + 0xc4) = uVar6;
    if ((&UNK_14592c548)[iVar2] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145dd3a04);
  cVar7 = FUN_144d8e330(uVar17,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar7 != '\0') {
    uVar17 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145dd3a04);
    uVar9 = FUN_144d8a7f0(uVar17,unaff_RBP + 0x58);
    uVar17 = func_0x000144db73e0(uVar9);
    *(undefined4 *)((longlong)unaff_RDI + 0xcc) = uVar17;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar15) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  puVar12 = (uint *)FUN_140023300(unaff_RSI + 0xd180);
  *puVar12 = (uint)unaff_R12;
  uVar3 = *(uint *)(unaff_RSI + 0xd178);
  uVar14 = *(uint *)(unaff_RSI + 0xd278);
  if (uVar3 < uVar14) {
    uVar14 = uVar3;
    do {
      func_0x000144d88d50(*(longlong *)(unaff_RSI + 0xd280) + (ulonglong)uVar14 * 8);
      uVar14 = uVar14 + 1;
    } while (uVar14 < *(uint *)(unaff_RSI + 0xd278));
  }
  else {
    if (uVar3 <= uVar14) goto LAB_141843bef;
    uVar14 = *(uint *)(unaff_RSI + 0xd27c);
    if (uVar14 < uVar3) {
      uVar14 = uVar14 + (uVar14 + 1 >> 1);
      if (uVar14 < 2) {
        uVar14 = 2;
      }
      *(uint *)(unaff_RSI + 0xd27c) = uVar14;
      if (uVar14 < uVar3) {
        *(uint *)(unaff_RSI + 0xd27c) = uVar3;
        uVar14 = uVar3;
      }
      lVar13 = FUN_144d5e4c0(*(undefined8 *)(unaff_RSI + 0xd280),(ulonglong)uVar14 << 3,0);
      *(longlong *)(unaff_RSI + 0xd280) = lVar13;
      if (lVar13 == 0) {
        FUN_144d5cf20(&UNK_14619e1e8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
    }
    lVar13 = *(longlong *)(unaff_RSI + 0xd280) + (ulonglong)*(uint *)(unaff_RSI + 0xd278) * 8;
    uVar14 = uVar3 - *(uint *)(unaff_RSI + 0xd278);
    uVar16 = (ulonglong)uVar14;
    if (uVar14 != 0) {
      do {
        FUN_144d88c40(lVar13);
        lVar13 = lVar13 + 8;
        uVar16 = uVar16 - 1;
      } while (uVar16 != 0);
    }
  }
  *(uint *)(unaff_RSI + 0xd278) = uVar3;
  uVar14 = uVar3;
LAB_141843bef:
  if ((uint)unaff_R12 < uVar14) {
    func_0x000144d89070(*(longlong *)(unaff_RSI + 0xd280) + unaff_R12 * 8);
    FUN_14002df10(&uStack0000000000000058);
    FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0xa0) ^ (ulonglong)&uStack0000000000000000);
    return;
  }
  FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xf2);
  FUN_144d5cf00();
  pcVar4 = (code *)swi(3);
  (*pcVar4)();
  return;
}


