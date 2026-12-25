
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418426dd(void)

{
  longlong *plVar1;
  int iVar2;
  uint uVar3;
  code *pcVar4;
  uint uVar5;
  undefined4 uVar6;
  undefined4 uVar7;
  char cVar8;
  byte bVar9;
  undefined8 uVar10;
  longlong lVar11;
  undefined4 *puVar12;
  uint *puVar13;
  longlong lVar14;
  longlong unaff_RBP;
  longlong unaff_RSI;
  uint uVar15;
  longlong *plVar16;
  ulonglong unaff_R12;
  longlong *plVar17;
  char cVar18;
  longlong unaff_R15;
  ulonglong uVar19;
  undefined4 uVar20;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000050;
  undefined1 uStack0000000000000058;
  longlong *in_stack_00000060;
  undefined8 uStack0000000000000068;
  undefined8 uStack0000000000000070;
  undefined1 uStack0000000000000078;
  
  uVar5 = (uint)unaff_R12;
  *(uint *)(unaff_RSI + 0xd178) = uVar5 + 1;
  lVar11 = _UNK_145937088;
  lVar14 = _DAT_145937080;
  *(undefined8 *)(unaff_RBP + -0x48) = 0xffffffffff800000;
  plVar16 = (longlong *)(unaff_RSI + 0x178 + (longlong)(int)uVar5 * 0xd0);
  *(undefined4 *)(unaff_RBP + -0x40) = 0x7f800000;
  *(undefined8 *)(unaff_RBP + -0x38) = 0xffffffffff800000;
  *(undefined8 *)(unaff_RBP + -0x30) = 0x7f800000;
  *(undefined8 *)(unaff_RBP + -4) = 0x3f000000;
  *(undefined8 *)(unaff_RBP + 0x10) = 0x3f800000;
  *(undefined4 *)(unaff_RBP + 0x28) = 0x7f800000;
  if (*plVar16 != 0) {
    FUN_14002df10(plVar16);
    *plVar16 = unaff_R15;
  }
  cVar18 = (char)unaff_R15;
  *(char *)(plVar16 + 1) = cVar18;
  plVar17 = (longlong *)((longlong)(int)uVar5 * 0xd0 + 0x228 + unaff_RSI);
  *(undefined8 *)((longlong)plVar16 + 0xc) = 0x447a0000;
  *(undefined4 *)((longlong)plVar16 + 0x14) = 0x3f000000;
  *(undefined4 *)(plVar16 + 3) = 0x3f800000;
  *(undefined4 *)((longlong)plVar16 + 0x1c) = 0x3dcccccd;
  *(undefined4 *)(plVar16 + 4) = 0x7fc00000;
  *(undefined4 *)((longlong)plVar16 + 0x24) = 0x7fc00000;
  *(undefined4 *)(plVar16 + 5) = 0x7f800000;
  *(undefined4 *)((longlong)plVar16 + 0x2c) = 0xffffffff;
  plVar16[6] = -0x800000;
  *(undefined4 *)(plVar16 + 7) = 0x7f800000;
  *(undefined4 *)((longlong)plVar16 + 0x3c) = 0xffffffff;
  plVar16[8] = -0x800000;
  plVar16[9] = 0x7f800000;
  plVar16[10] = unaff_R15;
  plVar16[0xb] = -1;
  plVar16[0xc] = 0x3e99999a;
  plVar16[0xd] = unaff_R15;
  uVar20 = (undefined4)unaff_R15;
  *(undefined4 *)(plVar16 + 0xe) = uVar20;
  *(undefined8 *)((longlong)plVar16 + 0x74) = 0x3f000000;
  *(undefined8 *)((longlong)plVar16 + 0x7c) = 0xffffffffffffffff;
  *(undefined4 *)((longlong)plVar16 + 0x84) = uVar20;
  plVar16[0x11] = 0x3f800000;
  *(undefined4 *)(plVar16 + 0x12) = 0xffffffff;
  *(longlong *)((longlong)plVar16 + 0x94) = unaff_R15;
  *(undefined4 *)((longlong)plVar16 + 0x9c) = uVar20;
  *(undefined4 *)(plVar16 + 0x14) = 0x7f800000;
  in_stack_00000060 = plVar17;
  if (*plVar17 != unaff_R15) {
    FUN_14002db00(plVar17);
    *plVar17 = unaff_R15;
  }
  plVar16[0x19] = unaff_R15;
  uStack0000000000000068 = &UNK_14619afa8;
  plVar16[0x17] = lVar14;
  plVar16[0x18] = lVar11;
  uStack0000000000000070 = 0xb;
  uStack0000000000000050 = unaff_R15;
  FUN_144d66330(&uStack0000000000000050,&uStack0000000000000068);
  uVar10 = FUN_140078b70(unaff_RBP + -0x80,&uStack0000000000000050,unaff_R12 & 0xffffffff);
  func_0x000144db47c0(unaff_RBP + 0x58,uVar10);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x70,&UNK_145930e60);
  uVar10 = FUN_144d8d890(uVar20,unaff_RBP + 0x88,unaff_RBP + 0x70,unaff_RBP + 0x58);
  plVar17 = (longlong *)FUN_144db7260(uVar10,&uStack0000000000000078);
  lVar14 = *plVar16;
  if (lVar14 != *plVar17) {
    if (lVar14 != 0) {
      LOCK();
      plVar1 = (longlong *)(lVar14 + -0x18);
      lVar14 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar14 == 1) {
        lVar14 = *plVar16;
        *plVar16 = unaff_R15;
        FUN_144d5e390(lVar14 + -0x18,0);
        if (*plVar16 != unaff_R15) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
        }
      }
      else {
        *plVar16 = unaff_R15;
      }
    }
    *plVar16 = *plVar17;
    *plVar17 = unaff_R15;
  }
  FUN_14002df10(&uStack0000000000000078);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x88)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x88);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x70)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x70);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  FUN_14002df10(unaff_RBP + -0x80);
  if (uStack0000000000000050 != 0) {
    LOCK();
    plVar17 = (longlong *)(uStack0000000000000050 + -0x18);
    lVar14 = *plVar17;
    *plVar17 = *plVar17 + -1;
    UNLOCK();
    if ((lVar14 == 1) &&
       (lVar14 = uStack0000000000000050 + -0x18, uStack0000000000000050 = unaff_R15,
       FUN_144d5e390(lVar14,0), uStack0000000000000050 != unaff_R15)) {
      FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
    }
  }
  FUN_144db4a10(unaff_RBP + 0x70,&UNK_14619afb4);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afbc);
  uVar10 = FUN_144d8d890(uVar20,unaff_RBP + 0x88,unaff_RBP + 0x58,unaff_RBP + 0x70);
  FUN_144db7260(uVar10,&uStack0000000000000058);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x88)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x88);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x70)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x70);
  }
  cVar8 = FUN_144d62fe0(&uStack0000000000000058,&UNK_14619afc4);
  if (cVar8 == '\0') {
    cVar8 = FUN_144d62fe0(&uStack0000000000000058,&UNK_14619afcc);
    if (cVar8 == '\0') {
      cVar8 = FUN_144d62fe0(&uStack0000000000000058,&UNK_14619afd4);
      bVar9 = -(cVar8 != '\0') & 3;
    }
    else {
      bVar9 = 2;
    }
  }
  else {
    bVar9 = 1;
  }
  *(byte *)(plVar16 + 1) = bVar9;
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afd8);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afd8);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0xc) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afe0);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afe0);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 2) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afec);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619afec);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0x14) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619aff8);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619aff8);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 3) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b008);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b008);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0x1c) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b018);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b018);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 4) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b028);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b028);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0x24) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b034);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b034);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 5) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b03c);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b03c);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 6) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b044);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b044);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 7) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b050);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b050);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 8) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b05c);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b05c);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 9) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b064);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b064);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0x4c) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b070);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b070);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 10) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b080);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b080);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 0xc) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b090);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b090);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 100) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0a0);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0a0);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 0xd) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_146157f50);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_146157f50);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0x6c) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0b0);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0b0);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 0xe) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0bc);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0bc);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0x74) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0c8);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0c8);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0x84) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0d8);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0d8);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 0x11) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0e8);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0e8);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0x8c) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0f0);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b0f0);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)((longlong)plVar16 + 0x94) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14613b298);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14613b298);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 0x13) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b100);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b100);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 0x14) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9c4a0);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9c4a0);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = FUN_144db7460(uVar10);
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 0x19) = uVar20;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b10c);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_14619b10c);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    lVar11 = FUN_144db5cf0(uVar10,&uStack0000000000000068);
    lVar14 = *in_stack_00000060;
    if (lVar14 != *(longlong *)(lVar11 + 8)) {
      if (lVar14 != 0) {
        LOCK();
        plVar17 = (longlong *)(lVar14 + -0x18);
        lVar14 = *plVar17;
        *plVar17 = *plVar17 + -1;
        UNLOCK();
        if (lVar14 == 1) {
          lVar14 = *in_stack_00000060;
          *in_stack_00000060 = unaff_R15;
          FUN_144d5e390(lVar14 + -0x18,0);
          if (*in_stack_00000060 != unaff_R15) {
            FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
          }
        }
        else {
          *in_stack_00000060 = unaff_R15;
        }
      }
      *in_stack_00000060 = *(longlong *)(lVar11 + 8);
      *(longlong *)(lVar11 + 8) = unaff_R15;
    }
    FUN_14002db00(&uStack0000000000000070);
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9cf30);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145d9cf30);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    puVar12 = (undefined4 *)FUN_144db51d0(uVar10,&uStack0000000000000068);
    uVar20 = puVar12[1];
    uVar6 = puVar12[2];
    uVar7 = puVar12[3];
    iVar2 = *(int *)(unaff_RBP + 0x58);
    *(undefined4 *)(plVar16 + 0x17) = *puVar12;
    *(undefined4 *)((longlong)plVar16 + 0xbc) = uVar20;
    *(undefined4 *)(plVar16 + 0x18) = uVar6;
    *(undefined4 *)((longlong)plVar16 + 0xc4) = uVar7;
    if ((&UNK_14592c548)[iVar2] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145dd3a04);
  cVar8 = FUN_144d8e330(uVar20,unaff_RBP + 0x58);
  if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
    FUN_144db7760(unaff_RBP + 0x58);
  }
  if (cVar8 != '\0') {
    uVar20 = FUN_144db4a10(unaff_RBP + 0x58,&UNK_145dd3a04);
    uVar10 = FUN_144d8a7f0(uVar20,unaff_RBP + 0x58);
    uVar20 = func_0x000144db73e0(uVar10);
    *(undefined4 *)((longlong)plVar16 + 0xcc) = uVar20;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0x58)] != cVar18) {
      FUN_144db7760(unaff_RBP + 0x58);
    }
  }
  puVar13 = (uint *)FUN_140023300(unaff_RSI + 0xd180,plVar16);
  *puVar13 = uVar5;
  uVar3 = *(uint *)(unaff_RSI + 0xd178);
  uVar15 = *(uint *)(unaff_RSI + 0xd278);
  if (uVar3 < uVar15) {
    uVar15 = uVar3;
    do {
      func_0x000144d88d50(*(longlong *)(unaff_RSI + 0xd280) + (ulonglong)uVar15 * 8);
      uVar15 = uVar15 + 1;
    } while (uVar15 < *(uint *)(unaff_RSI + 0xd278));
  }
  else {
    if (uVar3 <= uVar15) goto LAB_141843bef;
    uVar15 = *(uint *)(unaff_RSI + 0xd27c);
    if (uVar15 < uVar3) {
      uVar15 = uVar15 + (uVar15 + 1 >> 1);
      if (uVar15 < 2) {
        uVar15 = 2;
      }
      *(uint *)(unaff_RSI + 0xd27c) = uVar15;
      if (uVar15 < uVar3) {
        *(uint *)(unaff_RSI + 0xd27c) = uVar3;
        uVar15 = uVar3;
      }
      lVar14 = FUN_144d5e4c0(*(undefined8 *)(unaff_RSI + 0xd280),(ulonglong)uVar15 << 3,0);
      *(longlong *)(unaff_RSI + 0xd280) = lVar14;
      if (lVar14 == 0) {
        FUN_144d5cf20(&UNK_14619e1e8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
    }
    lVar14 = *(longlong *)(unaff_RSI + 0xd280) + (ulonglong)*(uint *)(unaff_RSI + 0xd278) * 8;
    uVar15 = uVar3 - *(uint *)(unaff_RSI + 0xd278);
    uVar19 = (ulonglong)uVar15;
    if (uVar15 != 0) {
      do {
        FUN_144d88c40(lVar14);
        lVar14 = lVar14 + 8;
        uVar19 = uVar19 - 1;
      } while (uVar19 != 0);
    }
  }
  *(uint *)(unaff_RSI + 0xd278) = uVar3;
  uVar15 = uVar3;
LAB_141843bef:
  if (uVar5 < uVar15) {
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


