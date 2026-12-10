
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141842710(void)

{
  longlong *plVar1;
  int iVar2;
  uint uVar3;
  code *pcVar4;
  undefined4 uVar5;
  char cVar6;
  byte bVar7;
  undefined8 uVar8;
  longlong lVar9;
  undefined4 *puVar10;
  uint *puVar11;
  longlong lVar12;
  longlong unaff_RBP;
  longlong unaff_RSI;
  uint uVar13;
  longlong unaff_RDI;
  longlong *plVar14;
  ulonglong unaff_R12;
  longlong unaff_R13;
  longlong unaff_R14;
  longlong *plVar15;
  char cVar16;
  undefined4 uVar17;
  longlong unaff_R15;
  ulonglong uVar18;
  undefined4 uVar19;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000050;
  undefined1 uStack0000000000000058;
  longlong *in_stack_00000060;
  undefined8 uStack0000000000000068;
  undefined8 uStack0000000000000070;
  undefined1 uStack0000000000000078;
  
  lVar9 = _UNK_145937088;
  lVar12 = _DAT_145937080;
  *(undefined8 *)(unaff_RBP + -0x48) = 0xffffffffff800000;
  plVar14 = (longlong *)(unaff_RDI + unaff_R14);
  *(undefined4 *)(unaff_RBP + -0x40) = 0x7f800000;
  *(undefined8 *)(unaff_RBP + -0x38) = 0xffffffffff800000;
  *(undefined8 *)(unaff_RBP + -0x30) = 0x7f800000;
  *(undefined8 *)(unaff_RBP + -4) = 0x3f000000;
  *(undefined8 *)(unaff_RBP + 0x10) = 0x3f800000;
  *(undefined4 *)(unaff_RBP + 0x28) = 0x7f800000;
  if (*plVar14 != 0) {
    FUN_14002df10(plVar14);
    *plVar14 = unaff_R15;
  }
  cVar16 = (char)unaff_R15;
  *(char *)(plVar14 + 1) = cVar16;
  plVar15 = (longlong *)(unaff_R14 + 0x228 + unaff_RSI);
  *(undefined8 *)((longlong)plVar14 + 0xc) = 0x447a0000;
  *(undefined4 *)((longlong)plVar14 + 0x14) = 0x3f000000;
  *(undefined4 *)(plVar14 + 3) = 0x3f800000;
  *(undefined4 *)((longlong)plVar14 + 0x1c) = 0x3dcccccd;
  *(undefined4 *)(plVar14 + 4) = 0x7fc00000;
  *(undefined4 *)((longlong)plVar14 + 0x24) = 0x7fc00000;
  *(undefined4 *)(plVar14 + 5) = 0x7f800000;
  uVar19 = (undefined4)unaff_R13;
  *(undefined4 *)((longlong)plVar14 + 0x2c) = uVar19;
  plVar14[6] = -0x800000;
  *(undefined4 *)(plVar14 + 7) = 0x7f800000;
  *(undefined4 *)((longlong)plVar14 + 0x3c) = uVar19;
  plVar14[8] = -0x800000;
  plVar14[9] = 0x7f800000;
  plVar14[10] = unaff_R15;
  plVar14[0xb] = unaff_R13;
  plVar14[0xc] = 0x3e99999a;
  plVar14[0xd] = unaff_R15;
  uVar17 = (undefined4)unaff_R15;
  *(undefined4 *)(plVar14 + 0xe) = uVar17;
  *(undefined8 *)((longlong)plVar14 + 0x74) = 0x3f000000;
  *(longlong *)((longlong)plVar14 + 0x7c) = unaff_R13;
  *(undefined4 *)((longlong)plVar14 + 0x84) = uVar17;
  plVar14[0x11] = 0x3f800000;
  *(undefined4 *)(plVar14 + 0x12) = uVar19;
  *(longlong *)((longlong)plVar14 + 0x94) = unaff_R15;
  *(undefined4 *)((longlong)plVar14 + 0x9c) = uVar17;
  *(undefined4 *)(plVar14 + 0x14) = 0x7f800000;
  in_stack_00000060 = plVar15;
  if (*plVar15 != unaff_R15) {
    FUN_14002db00(plVar15);
    *plVar15 = unaff_R15;
  }
  plVar14[0x19] = unaff_R15;
  uStack0000000000000068 = &UNK_14619afa8;
  plVar14[0x17] = lVar12;
  plVar14[0x18] = lVar9;
  uStack0000000000000070 = 0xb;
  uStack0000000000000050 = unaff_R15;
  FUN_144d66330(&uStack0000000000000050,&uStack0000000000000068);
  uVar8 = FUN_140078b70(unaff_RBP + -0x80,&uStack0000000000000050,unaff_R12 & 0xffffffff);
  func_0x000144db47c0(unaff_RBP + 0x58,uVar8);
  uVar19 = FUN_144db4a10(unaff_RBP + 0x70,&UNK_145930e60);
  uVar8 = FUN_144d8d890(uVar19,unaff_RBP + 0x88,unaff_RBP + 0x70,unaff_RBP + 0x58);
  plVar15 = (longlong *)FUN_144db7260(uVar8,&uStack0000000000000078);
  lVar12 = *plVar14;
  if (lVar12 != *plVar15) {
    if (lVar12 != 0) {
      LOCK();
      plVar1 = (longlong *)(lVar12 + -0x18);
      lVar12 = *plVar1;
      *plVar1 = *plVar1 + unaff_R13;
      UNLOCK();
      if (lVar12 == 1) {
        lVar12 = *plVar14;
        *plVar14 = unaff_R15;
        FUN_144d5e390(lVar12 + -0x18,0);
        if (*plVar14 != unaff_R15) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
        }
      }
      else {
        *plVar14 = unaff_R15;
      }
    }
    *plVar14 = *plVar15;
    *plVar15 = unaff_R15;
  }
  FUN_14002df10(&uStack0000000000000078);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x88)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x88);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x70)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x70);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  FUN_14002df10(unaff_RBP + -0x80);
  if (uStack0000000000000050 != 0) {
    LOCK();
    plVar15 = (longlong *)(uStack0000000000000050 + -0x18);
    lVar12 = *plVar15;
    *plVar15 = *plVar15 + unaff_R13;
    UNLOCK();
    if ((lVar12 == 1) &&
       (lVar12 = uStack0000000000000050 + -0x18, uStack0000000000000050 = unaff_R15,
       FUN_144d5e390(lVar12,0), uStack0000000000000050 != unaff_R15)) {
      FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
    }
  }
  FUN_144db4a10(unaff_RBP + 0x70,&UNK_14619afb4);
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afbc);
  uVar8 = FUN_144d8d890(uVar19,unaff_RBP + 0x88,unaff_RBP + 0x58,unaff_RBP + 0x70);
  FUN_144db7260(uVar8,&uStack0000000000000058);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x88)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x88);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x70)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x70);
  }
  cVar6 = FUN_144d62fe0(&uStack0000000000000058,&UNK_14619afc4);
  if (cVar6 == '\0') {
    cVar6 = FUN_144d62fe0(&uStack0000000000000058,&UNK_14619afcc);
    if (cVar6 == '\0') {
      cVar6 = FUN_144d62fe0(&uStack0000000000000058,&UNK_14619afd4);
      bVar7 = -(cVar6 != '\0') & 3;
    }
    else {
      bVar7 = 2;
    }
  }
  else {
    bVar7 = 1;
  }
  *(byte *)(plVar14 + 1) = bVar7;
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afd8);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afd8);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0xc) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afe0);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afe0);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 2) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afec);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afec);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0x14) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619aff8);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619aff8);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 3) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b008);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b008);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0x1c) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b018);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b018);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 4) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b028);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b028);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0x24) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b034);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b034);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 5) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b03c);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b03c);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 6) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b044);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b044);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 7) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b050);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b050);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 8) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b05c);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b05c);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 9) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b064);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b064);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0x4c) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b070);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b070);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 10) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b080);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b080);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 0xc) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b090);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b090);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 100) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0a0);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0a0);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 0xd) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_146157f50);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_146157f50);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0x6c) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0b0);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0b0);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 0xe) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0bc);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0bc);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0x74) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0c8);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0c8);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0x84) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0d8);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0d8);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 0x11) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0e8);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0e8);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0x8c) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0f0);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0f0);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar14 + 0x94) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14613b298);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14613b298);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 0x13) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b100);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b100);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 0x14) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9c4a0);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9c4a0);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = FUN_144db7460(uVar8);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 0x19) = uVar19;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b10c);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b10c);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    lVar9 = FUN_144db5cf0(uVar8,&uStack0000000000000068);
    lVar12 = *in_stack_00000060;
    if (lVar12 != *(longlong *)(lVar9 + 8)) {
      if (lVar12 != 0) {
        LOCK();
        plVar15 = (longlong *)(lVar12 + -0x18);
        lVar12 = *plVar15;
        *plVar15 = *plVar15 + unaff_R13;
        UNLOCK();
        if (lVar12 == 1) {
          lVar12 = *in_stack_00000060;
          *in_stack_00000060 = unaff_R15;
          FUN_144d5e390(lVar12 + -0x18,0);
          if (*in_stack_00000060 != unaff_R15) {
            FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
          }
        }
        else {
          *in_stack_00000060 = unaff_R15;
        }
      }
      *in_stack_00000060 = *(longlong *)(lVar9 + 8);
      *(longlong *)(lVar9 + 8) = unaff_R15;
    }
    FUN_14002db00(&uStack0000000000000070);
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9cf30);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9cf30);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    puVar10 = (undefined4 *)FUN_144db51d0(uVar8,&uStack0000000000000068);
    uVar19 = puVar10[1];
    uVar17 = puVar10[2];
    uVar5 = puVar10[3];
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar14 + 0x17) = *puVar10;
    *(undefined4 *)((longlong)plVar14 + 0xbc) = uVar19;
    *(undefined4 *)(plVar14 + 0x18) = uVar17;
    *(undefined4 *)((longlong)plVar14 + 0xc4) = uVar5;
    if ((&UNK_14592c548)[iVar2] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145dd3a04);
  cVar6 = FUN_144d8e330(uVar19,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar6 != '\0') {
    uVar19 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145dd3a04);
    uVar8 = FUN_144d8a7f0(uVar19,unaff_RBP + 0x58);
    uVar19 = func_0x000144db73e0(uVar8);
    *(undefined4 *)((longlong)plVar14 + 0xcc) = uVar19;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar16) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  puVar11 = (uint *)FUN_140023300(unaff_RSI + 0xd180,plVar14);
  *puVar11 = (uint)unaff_R12;
  uVar3 = *(uint *)(unaff_RSI + 0xd178);
  uVar13 = *(uint *)(unaff_RSI + 0xd278);
  if (uVar3 < uVar13) {
    uVar13 = uVar3;
    do {
      func_0x000144d88d50(*(longlong *)(unaff_RSI + 0xd280) + (ulonglong)uVar13 * 8);
      uVar13 = uVar13 + 1;
    } while (uVar13 < *(uint *)(unaff_RSI + 0xd278));
  }
  else {
    if (uVar3 <= uVar13) goto LAB_141843bef;
    uVar13 = *(uint *)(unaff_RSI + 0xd27c);
    if (uVar13 < uVar3) {
      uVar13 = uVar13 + (uVar13 + 1 >> 1);
      if (uVar13 < 2) {
        uVar13 = 2;
      }
      *(uint *)(unaff_RSI + 0xd27c) = uVar13;
      if (uVar13 < uVar3) {
        *(uint *)(unaff_RSI + 0xd27c) = uVar3;
        uVar13 = uVar3;
      }
      lVar12 = FUN_144d5e4c0(*(undefined8 *)(unaff_RSI + 0xd280),(ulonglong)uVar13 << 3,0);
      *(longlong *)(unaff_RSI + 0xd280) = lVar12;
      if (lVar12 == 0) {
        FUN_144d5cf20(&UNK_14619e1e8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
    }
    lVar12 = *(longlong *)(unaff_RSI + 0xd280) + (ulonglong)*(uint *)(unaff_RSI + 0xd278) * 8;
    uVar13 = uVar3 - *(uint *)(unaff_RSI + 0xd278);
    uVar18 = (ulonglong)uVar13;
    if (uVar13 != 0) {
      do {
        FUN_144d88c40(lVar12);
        lVar12 = lVar12 + 8;
        uVar18 = uVar18 - 1;
      } while (uVar18 != 0);
    }
  }
  *(uint *)(unaff_RSI + 0xd278) = uVar3;
  uVar13 = uVar3;
LAB_141843bef:
  if ((uint)unaff_R12 < uVar13) {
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


