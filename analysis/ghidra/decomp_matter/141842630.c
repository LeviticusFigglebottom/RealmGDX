
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141842630(longlong param_1,undefined8 param_2)

{
  longlong *plVar1;
  uint uVar2;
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
  uint uVar14;
  longlong *plVar15;
  ulonglong uVar16;
  longlong *plVar17;
  ulonglong uVar18;
  undefined4 uVar19;
  undefined1 auStack_1f8 [32];
  undefined *puStack_1d8;
  undefined *puStack_1d0;
  undefined *puStack_1c8;
  undefined *puStack_1c0;
  undefined1 uStack_1b8;
  undefined1 uStack_1b0;
  longlong lStack_1a8;
  undefined1 auStack_1a0 [8];
  longlong *plStack_198;
  undefined *puStack_190;
  undefined8 uStack_188;
  undefined1 auStack_180 [8];
  undefined1 auStack_178 [56];
  undefined8 uStack_140;
  undefined4 uStack_138;
  undefined8 uStack_130;
  undefined8 uStack_128;
  undefined8 uStack_fc;
  undefined8 uStack_e8;
  undefined4 uStack_d0;
  int aiStack_a0 [6];
  int aiStack_88 [6];
  int aiStack_70 [6];
  ulonglong uStack_58;
  
  uStack_58 = _DAT_1492dbf00 ^ (ulonglong)auStack_1f8;
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  uVar2 = *(uint *)(param_1 + 0xd178);
  uVar16 = (ulonglong)uVar2;
  if (0xff < (int)uVar2) {
    puStack_1c8 = (undefined *)((ulonglong)puStack_1c8 & 0xffffffff00000000);
    puStack_1d0 = (undefined *)((ulonglong)puStack_1d0 & 0xffffffffffffff00);
    puStack_1d8 = &UNK_14619af20;
    FUN_144d5cf20(&UNK_14619af88,&UNK_14619ae60,0xc4,&UNK_14619af40);
    goto code_r0x000141843c79;
  }
  *(uint *)(param_1 + 0xd178) = uVar2 + 1;
  lVar10 = _UNK_145937088;
  lVar13 = _DAT_145937080;
  uStack_140 = 0xffffffffff800000;
  plVar15 = (longlong *)(param_1 + 0x178 + (longlong)(int)uVar2 * 0xd0);
  uStack_138 = 0x7f800000;
  uStack_130 = 0xffffffffff800000;
  uStack_128 = 0x7f800000;
  uStack_fc = 0x3f000000;
  uStack_e8 = 0x3f800000;
  uStack_d0 = 0x7f800000;
  if (*plVar15 != 0) {
    FUN_14002df10(plVar15);
    *plVar15 = 0;
  }
  *(undefined1 *)(plVar15 + 1) = 0;
  plVar17 = (longlong *)((longlong)(int)uVar2 * 0xd0 + 0x228 + param_1);
  *(undefined8 *)((longlong)plVar15 + 0xc) = 0x447a0000;
  *(undefined4 *)((longlong)plVar15 + 0x14) = 0x3f000000;
  *(undefined4 *)(plVar15 + 3) = 0x3f800000;
  *(undefined4 *)((longlong)plVar15 + 0x1c) = 0x3dcccccd;
  *(undefined4 *)(plVar15 + 4) = 0x7fc00000;
  *(undefined4 *)((longlong)plVar15 + 0x24) = 0x7fc00000;
  *(undefined4 *)(plVar15 + 5) = 0x7f800000;
  *(undefined4 *)((longlong)plVar15 + 0x2c) = 0xffffffff;
  plVar15[6] = -0x800000;
  *(undefined4 *)(plVar15 + 7) = 0x7f800000;
  *(undefined4 *)((longlong)plVar15 + 0x3c) = 0xffffffff;
  plVar15[8] = -0x800000;
  plVar15[9] = 0x7f800000;
  plVar15[10] = 0;
  plVar15[0xb] = -1;
  plVar15[0xc] = 0x3e99999a;
  plVar15[0xd] = 0;
  *(undefined4 *)(plVar15 + 0xe) = 0;
  *(undefined8 *)((longlong)plVar15 + 0x74) = 0x3f000000;
  *(undefined8 *)((longlong)plVar15 + 0x7c) = 0xffffffffffffffff;
  *(undefined4 *)((longlong)plVar15 + 0x84) = 0;
  plVar15[0x11] = 0x3f800000;
  *(undefined4 *)(plVar15 + 0x12) = 0xffffffff;
  *(undefined8 *)((longlong)plVar15 + 0x94) = 0;
  *(undefined4 *)((longlong)plVar15 + 0x9c) = 0;
  *(undefined4 *)(plVar15 + 0x14) = 0x7f800000;
  plStack_198 = plVar17;
  if (*plVar17 != 0) {
    FUN_14002db00(plVar17);
    *plVar17 = 0;
  }
  plVar15[0x19] = 0;
  puStack_190 = &UNK_14619afa8;
  lStack_1a8 = 0;
  plVar15[0x17] = lVar13;
  plVar15[0x18] = lVar10;
  uStack_188 = 0xb;
  FUN_144d66330(&lStack_1a8,&puStack_190);
  uVar9 = FUN_140078b70(auStack_178,&lStack_1a8,uVar16);
  func_0x000144db47c0(aiStack_a0,uVar9);
  FUN_144db4a10(aiStack_88,&UNK_145930e60);
  uVar9 = FUN_144d8d890(param_2,aiStack_70,aiStack_88,aiStack_a0);
  plVar17 = (longlong *)FUN_144db7260(uVar9,auStack_180);
  lVar13 = *plVar15;
  if (lVar13 != *plVar17) {
    if (lVar13 != 0) {
      LOCK();
      plVar1 = (longlong *)(lVar13 + -0x18);
      lVar13 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar13 == 1) {
        lVar13 = *plVar15;
        *plVar15 = 0;
        FUN_144d5e390(lVar13 + -0x18,0);
        if (*plVar15 != 0) {
          puStack_1c8 = (undefined *)((ulonglong)puStack_1c8 & 0xffffffff00000000);
          puStack_1d0 = (undefined *)((ulonglong)puStack_1d0 & 0xffffffffffffff00);
          puStack_1d8 = &UNK_14592f530;
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578);
        }
      }
      else {
        *plVar15 = 0;
      }
    }
    *plVar15 = *plVar17;
    *plVar17 = 0;
  }
  FUN_14002df10(auStack_180);
  if ((&UNK_14592c548)[aiStack_70[0]] != '\0') {
    FUN_144db7760(aiStack_70);
  }
  if ((&UNK_14592c548)[aiStack_88[0]] != '\0') {
    FUN_144db7760(aiStack_88);
  }
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  FUN_14002df10(auStack_178);
  if (lStack_1a8 != 0) {
    LOCK();
    plVar17 = (longlong *)(lStack_1a8 + -0x18);
    lVar13 = *plVar17;
    *plVar17 = *plVar17 + -1;
    UNLOCK();
    if (lVar13 == 1) {
      lVar13 = lStack_1a8 + -0x18;
      lStack_1a8 = 0;
      FUN_144d5e390(lVar13,0);
      if (lStack_1a8 != 0) {
        puStack_1c8 = (undefined *)((ulonglong)puStack_1c8 & 0xffffffff00000000);
        puStack_1d0 = (undefined *)((ulonglong)puStack_1d0 & 0xffffffffffffff00);
        puStack_1d8 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      lStack_1a8 = 0;
    }
  }
  FUN_144db4a10(aiStack_88,&UNK_14619afb4);
  FUN_144db4a10(aiStack_a0,&UNK_14619afbc);
  uVar9 = FUN_144d8d890(param_2,aiStack_70,aiStack_a0,aiStack_88);
  FUN_144db7260(uVar9,auStack_1a0);
  if ((&UNK_14592c548)[aiStack_70[0]] != '\0') {
    FUN_144db7760(aiStack_70);
  }
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if ((&UNK_14592c548)[aiStack_88[0]] != '\0') {
    FUN_144db7760(aiStack_88);
  }
  cVar7 = FUN_144d62fe0(auStack_1a0,&UNK_14619afc4);
  if (cVar7 == '\0') {
    cVar7 = FUN_144d62fe0(auStack_1a0,&UNK_14619afcc);
    if (cVar7 == '\0') {
      cVar7 = FUN_144d62fe0(auStack_1a0,&UNK_14619afd4);
      bVar8 = -(cVar7 != '\0') & 3;
    }
    else {
      bVar8 = 2;
    }
  }
  else {
    bVar8 = 1;
  }
  *(byte *)(plVar15 + 1) = bVar8;
  FUN_144db4a10(aiStack_a0,&UNK_14619afd8);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619afd8);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0xc) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619afe0);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619afe0);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 2) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619afec);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619afec);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0x14) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619aff8);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619aff8);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 3) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b008);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b008);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0x1c) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b018);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b018);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 4) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b028);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b028);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0x24) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b034);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b034);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 5) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b03c);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b03c);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 6) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b044);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b044);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 7) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b050);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b050);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 8) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b05c);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b05c);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 9) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b064);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b064);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0x4c) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b070);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b070);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 10) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b080);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b080);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 0xc) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b090);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b090);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 100) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b0a0);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b0a0);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 0xd) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_146157f50);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_146157f50);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0x6c) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b0b0);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b0b0);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 0xe) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b0bc);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b0bc);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0x74) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b0c8);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b0c8);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0x84) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b0d8);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b0d8);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 0x11) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b0e8);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b0e8);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0x8c) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b0f0);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b0f0);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0x94) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14613b298);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14613b298);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 0x13) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b100);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b100);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 0x14) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_145d9c4a0);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_145d9c4a0);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = FUN_144db7460(uVar9);
    *(undefined4 *)(plVar15 + 0x19) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_14619b10c);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_14619b10c);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    lVar10 = FUN_144db5cf0(uVar9,&puStack_190);
    lVar13 = *plStack_198;
    if (lVar13 != *(longlong *)(lVar10 + 8)) {
      if (lVar13 != 0) {
        LOCK();
        plVar17 = (longlong *)(lVar13 + -0x18);
        lVar13 = *plVar17;
        *plVar17 = *plVar17 + -1;
        UNLOCK();
        if (lVar13 == 1) {
          lVar13 = *plStack_198;
          *plStack_198 = 0;
          FUN_144d5e390(lVar13 + -0x18,0);
          if (*plStack_198 != 0) {
            puStack_1c8 = (undefined *)((ulonglong)puStack_1c8 & 0xffffffff00000000);
            puStack_1d0 = (undefined *)((ulonglong)puStack_1d0 & 0xffffffffffffff00);
            puStack_1d8 = &UNK_14592f530;
            FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578);
          }
        }
        else {
          *plStack_198 = 0;
        }
      }
      *plStack_198 = *(longlong *)(lVar10 + 8);
      *(undefined8 *)(lVar10 + 8) = 0;
    }
    FUN_14002db00(&uStack_188);
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_145d9cf30);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_145d9cf30);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    puVar11 = (undefined4 *)FUN_144db51d0(uVar9,&puStack_190);
    uVar19 = puVar11[1];
    uVar5 = puVar11[2];
    uVar6 = puVar11[3];
    *(undefined4 *)(plVar15 + 0x17) = *puVar11;
    *(undefined4 *)((longlong)plVar15 + 0xbc) = uVar19;
    *(undefined4 *)(plVar15 + 0x18) = uVar5;
    *(undefined4 *)((longlong)plVar15 + 0xc4) = uVar6;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  FUN_144db4a10(aiStack_a0,&UNK_145dd3a04);
  cVar7 = FUN_144d8e330(param_2,aiStack_a0);
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if (cVar7 != '\0') {
    FUN_144db4a10(aiStack_a0,&UNK_145dd3a04);
    uVar9 = FUN_144d8a7f0(param_2,aiStack_a0);
    uVar19 = func_0x000144db73e0(uVar9);
    *(undefined4 *)((longlong)plVar15 + 0xcc) = uVar19;
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
  }
  puVar12 = (uint *)FUN_140023300(param_1 + 0xd180,plVar15);
  *puVar12 = uVar2;
  uVar3 = *(uint *)(param_1 + 0xd178);
  uVar14 = *(uint *)(param_1 + 0xd278);
  if (uVar3 < uVar14) {
    uVar14 = uVar3;
    do {
      func_0x000144d88d50(*(longlong *)(param_1 + 0xd280) + (ulonglong)uVar14 * 8);
      uVar14 = uVar14 + 1;
    } while (uVar14 < *(uint *)(param_1 + 0xd278));
LAB_141843be5:
    *(uint *)(param_1 + 0xd278) = uVar3;
    uVar14 = uVar3;
  }
  else if (uVar14 < uVar3) {
    uVar14 = *(uint *)(param_1 + 0xd27c);
    if (uVar14 < uVar3) {
      uVar14 = uVar14 + (uVar14 + 1 >> 1);
      if (uVar14 < 2) {
        uVar14 = 2;
      }
      *(uint *)(param_1 + 0xd27c) = uVar14;
      if (uVar14 < uVar3) {
        *(uint *)(param_1 + 0xd27c) = uVar3;
        uVar14 = uVar3;
      }
      lVar13 = FUN_144d5e4c0(*(undefined8 *)(param_1 + 0xd280),(ulonglong)uVar14 << 3,0);
      *(longlong *)(param_1 + 0xd280) = lVar13;
      if (lVar13 == 0) {
        puStack_1c8 = (undefined *)((ulonglong)puStack_1c8 & 0xffffffff00000000);
        puStack_1d0 = (undefined *)((ulonglong)puStack_1d0 & 0xffffffffffffff00);
        puStack_1d8 = &UNK_14592f848;
        FUN_144d5cf20(&UNK_14619e1e8,&UNK_14592f2a8,0xd7,&UNK_14592f858);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
    }
    lVar13 = *(longlong *)(param_1 + 0xd280) + (ulonglong)*(uint *)(param_1 + 0xd278) * 8;
    uVar14 = uVar3 - *(uint *)(param_1 + 0xd278);
    uVar18 = (ulonglong)uVar14;
    if (uVar14 != 0) {
      do {
        FUN_144d88c40(lVar13);
        lVar13 = lVar13 + 8;
        uVar18 = uVar18 - 1;
      } while (uVar18 != 0);
    }
    goto LAB_141843be5;
  }
  if (uVar14 <= uVar2) {
    uStack_1b0 = 1;
    uStack_1b8 = 0;
    puStack_1c0 = &UNK_14592c57b;
    puStack_1c8 = &UNK_14592f2a0;
    puStack_1d0 = &UNK_14592f1f8;
    puStack_1d8 = (undefined *)(ulonglong)uVar14;
    FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xf2,uVar16);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  func_0x000144d89070(*(longlong *)(param_1 + 0xd280) + uVar16 * 8,param_2);
  FUN_14002df10(auStack_1a0);
code_r0x000141843c79:
  FUN_14588fce0(uStack_58 ^ (ulonglong)auStack_1f8);
  return;
}


