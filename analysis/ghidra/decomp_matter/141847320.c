
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141847320(longlong param_1,undefined8 param_2,int *param_3)

{
  longlong lVar1;
  longlong *plVar2;
  longlong lVar3;
  int iVar4;
  int iVar5;
  int iVar6;
  code *pcVar7;
  bool bVar8;
  int *piVar9;
  longlong lVar10;
  ulonglong uVar11;
  uint uVar12;
  ulonglong *puVar13;
  longlong lVar14;
  uint uVar15;
  longlong lVar16;
  ulonglong uVar17;
  bool bVar18;
  undefined1 auStack_328 [32];
  undefined *puStack_308;
  undefined *puStack_300;
  undefined *puStack_2f8;
  undefined *puStack_2f0;
  undefined1 uStack_2e8;
  undefined1 uStack_2e0;
  ulonglong uStack_2d8;
  longlong lStack_2d0;
  ulonglong uStack_2c8;
  longlong lStack_2c0;
  undefined8 uStack_2b8;
  int aiStack_2b0 [2];
  int iStack_2a8;
  int iStack_2a4;
  int iStack_2a0;
  int iStack_29c;
  int aiStack_298 [2];
  int iStack_290;
  int iStack_28c;
  int iStack_288;
  int iStack_284;
  int aiStack_280 [2];
  int iStack_278;
  int iStack_274;
  int iStack_270;
  int iStack_26c;
  int aiStack_268 [2];
  int iStack_260;
  int iStack_25c;
  int iStack_258;
  int iStack_254;
  int aiStack_250 [2];
  int iStack_248;
  int iStack_244;
  int iStack_240;
  int iStack_23c;
  int aiStack_238 [2];
  int iStack_230;
  int iStack_22c;
  int iStack_228;
  int iStack_224;
  int aiStack_220 [2];
  int iStack_218;
  int iStack_214;
  int iStack_210;
  int iStack_20c;
  int aiStack_208 [2];
  int iStack_200;
  int iStack_1fc;
  int iStack_1f8;
  int iStack_1f4;
  int aiStack_1f0 [2];
  int iStack_1e8;
  int iStack_1e4;
  int iStack_1e0;
  int iStack_1dc;
  int aiStack_1d8 [2];
  int iStack_1d0;
  int iStack_1cc;
  int iStack_1c8;
  int iStack_1c4;
  int aiStack_1c0 [2];
  int iStack_1b8;
  int iStack_1b4;
  int iStack_1b0;
  int iStack_1ac;
  int aiStack_1a8 [2];
  int iStack_1a0;
  int iStack_19c;
  int iStack_198;
  int iStack_194;
  int aiStack_190 [2];
  int iStack_188;
  int iStack_184;
  int iStack_180;
  int iStack_17c;
  int aiStack_178 [6];
  int aiStack_160 [6];
  int aiStack_148 [6];
  int aiStack_130 [6];
  int aiStack_118 [6];
  int aiStack_100 [6];
  int aiStack_e8 [6];
  int aiStack_d0 [6];
  int aiStack_b8 [6];
  int aiStack_a0 [6];
  int aiStack_88 [6];
  int aiStack_70 [6];
  int aiStack_58 [6];
  ulonglong uStack_40;
  
  uStack_40 = _DAT_1492dbf00 ^ (ulonglong)auStack_328;
  uStack_2d8 = uStack_2d8 & 0xffffffff00000000;
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  FUN_144d88c40(param_2);
  iVar4 = *param_3;
  iVar5 = param_3[2];
  iVar6 = param_3[1];
  if (((((iVar4 < 0) || (iVar6 < 0)) || (iVar5 < 0)) ||
      ((*(int *)(param_1 + 0x150) <= iVar4 || (*(int *)(param_1 + 0x154) <= iVar6)))) ||
     (*(int *)(param_1 + 0x158) <= iVar5)) goto LAB_1418483ff;
  uVar15 = (iVar5 + *(int *)(param_1 + 0x158) * iVar6) * *(int *)(param_1 + 0x150) + iVar4;
  uVar11 = (ulonglong)uVar15;
  uVar17 = (ulonglong)uVar15;
  if (*(uint *)(param_1 + 0xd1b8) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd1b8);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  lVar16 = (ulonglong)*(byte *)(uVar11 + *(longlong *)(param_1 + 0xd1c0)) * 0xd0;
  func_0x000144db47c0(aiStack_2b0,param_1 + 0x178 + lVar16);
  FUN_144db4a10(aiStack_178,&UNK_145d9eb20);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_178);
  if (piVar9 != aiStack_2b0) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = aiStack_2b0[0];
    piVar9[2] = iStack_2a8;
    piVar9[3] = iStack_2a4;
    piVar9[4] = iStack_2a0;
    piVar9[5] = iStack_29c;
    aiStack_2b0[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_178[0]] != '\0') {
    FUN_144db7760(aiStack_178);
  }
  if ((&UNK_14592c548)[aiStack_2b0[0]] != '\0') {
    FUN_144db7760(aiStack_2b0);
  }
  func_0x000144db4870(aiStack_298,*(undefined1 *)(lVar16 + 0x180 + param_1));
  FUN_144db4a10(aiStack_160,&UNK_14619afbc);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_160);
  if (piVar9 != aiStack_298) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_298[0];
    piVar9[2] = iStack_290;
    piVar9[3] = iStack_28c;
    piVar9[4] = iStack_288;
    piVar9[5] = iStack_284;
    aiStack_298[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_160[0]] != '\0') {
    FUN_144db7760(aiStack_160);
  }
  if ((&UNK_14592c548)[aiStack_298[0]] != '\0') {
    FUN_144db7760(aiStack_298);
  }
  if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd1d8);
    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  func_0x000144db4910(aiStack_280);
  FUN_144db4a10(aiStack_148,&UNK_14619b4f8);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_148);
  if (piVar9 != aiStack_280) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_280[0];
    piVar9[2] = iStack_278;
    piVar9[3] = iStack_274;
    piVar9[4] = iStack_270;
    piVar9[5] = iStack_26c;
    aiStack_280[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_148[0]] != '\0') {
    FUN_144db7760(aiStack_148);
  }
  if ((&UNK_14592c548)[aiStack_280[0]] != '\0') {
    FUN_144db7760(aiStack_280);
  }
  if (*(uint *)(param_1 + 0xd208) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd208);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  func_0x000144db4870(aiStack_268,*(undefined1 *)(*(longlong *)(param_1 + 0xd210) + uVar11));
  FUN_144db4a10(aiStack_130,&UNK_14619b508);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_130);
  if (piVar9 != aiStack_268) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_268[0];
    piVar9[2] = iStack_260;
    piVar9[3] = iStack_25c;
    piVar9[4] = iStack_258;
    piVar9[5] = iStack_254;
    aiStack_268[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_130[0]] != '\0') {
    FUN_144db7760(aiStack_130);
  }
  if ((&UNK_14592c548)[aiStack_268[0]] != '\0') {
    FUN_144db7760(aiStack_268);
  }
  if (*(uint *)(param_1 + 0xd228) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd228);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  func_0x000144db4ab0(aiStack_250,*(byte *)(uVar11 + *(longlong *)(param_1 + 0xd230)) & 1);
  FUN_144db4a10(aiStack_118,&UNK_14619b518);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_118);
  if (piVar9 != aiStack_250) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_250[0];
    piVar9[2] = iStack_248;
    piVar9[3] = iStack_244;
    piVar9[4] = iStack_240;
    piVar9[5] = iStack_23c;
    aiStack_250[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_118[0]] != '\0') {
    FUN_144db7760(aiStack_118);
  }
  if ((&UNK_14592c548)[aiStack_250[0]] != '\0') {
    FUN_144db7760(aiStack_250);
  }
  if (*(uint *)(param_1 + 0xd228) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd228);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  func_0x000144db4ab0(aiStack_238,*(byte *)(uVar11 + *(longlong *)(param_1 + 0xd230)) >> 1 & 1);
  FUN_144db4a10(aiStack_100,&UNK_145f00548);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_100);
  if (piVar9 != aiStack_238) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_238[0];
    piVar9[2] = iStack_230;
    piVar9[3] = iStack_22c;
    piVar9[4] = iStack_228;
    piVar9[5] = iStack_224;
    aiStack_238[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_100[0]] != '\0') {
    FUN_144db7760(aiStack_100);
  }
  if ((&UNK_14592c548)[aiStack_238[0]] != '\0') {
    FUN_144db7760(aiStack_238);
  }
  if (*(uint *)(param_1 + 0xd248) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd248);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  func_0x000144db4870(aiStack_220,*(undefined1 *)(*(longlong *)(param_1 + 0xd250) + uVar11));
  FUN_144db4a10(aiStack_e8,&UNK_14619b448);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_e8);
  if (piVar9 != aiStack_220) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_220[0];
    piVar9[2] = iStack_218;
    piVar9[3] = iStack_214;
    piVar9[4] = iStack_210;
    piVar9[5] = iStack_20c;
    aiStack_220[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_e8[0]] != '\0') {
    FUN_144db7760(aiStack_e8);
  }
  if ((&UNK_14592c548)[aiStack_220[0]] != '\0') {
    FUN_144db7760(aiStack_220);
  }
  FUN_14182e460(param_1,uVar15);
  func_0x000144db4910(aiStack_208);
  FUN_144db4a10(aiStack_d0,&UNK_14619b520);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_d0);
  if (piVar9 != aiStack_208) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_208[0];
    piVar9[2] = iStack_200;
    piVar9[3] = iStack_1fc;
    piVar9[4] = iStack_1f8;
    piVar9[5] = iStack_1f4;
    aiStack_208[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_d0[0]] != '\0') {
    FUN_144db7760(aiStack_d0);
  }
  if ((&UNK_14592c548)[aiStack_208[0]] != '\0') {
    FUN_144db7760(aiStack_208);
  }
  if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd1e8);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  func_0x000144db4910(aiStack_1f0,
                      (float)*(byte *)(uVar11 + *(longlong *)(param_1 + 0xd1f0)) / _DAT_14593704c);
  FUN_144db4a10(aiStack_b8,&UNK_14619b52c);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_b8);
  if (piVar9 != aiStack_1f0) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_1f0[0];
    piVar9[2] = iStack_1e8;
    piVar9[3] = iStack_1e4;
    piVar9[4] = iStack_1e0;
    piVar9[5] = iStack_1dc;
    aiStack_1f0[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_b8[0]] != '\0') {
    FUN_144db7760(aiStack_b8);
  }
  if ((&UNK_14592c548)[aiStack_1f0[0]] != '\0') {
    FUN_144db7760(aiStack_1f0);
  }
  if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd1e8);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  if (*(char *)(uVar11 + *(longlong *)(param_1 + 0xd1f0)) == '\0') {
    uStack_2c8 = 0;
    puVar13 = &uStack_2c8;
    bVar8 = false;
    bVar18 = true;
  }
  else {
    if (*(uint *)(param_1 + 0xd1f8) <= uVar15) {
      uStack_2e0 = 1;
      uStack_2e8 = 0;
      puStack_2f0 = &UNK_14592c57b;
      puStack_2f8 = &UNK_14592f2a0;
      puStack_300 = &UNK_14592f1f8;
      puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd1f8);
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
      FUN_144d5cf00();
      pcVar7 = (code *)swi(3);
      (*pcVar7)();
      return;
    }
    lVar14 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd200) + uVar11) * 0xd0;
    lVar16 = *(longlong *)(lVar14 + 0x178 + param_1);
    if (lVar16 != 0) {
      lVar10 = *(longlong *)(lVar16 + -0x18);
      do {
        if (lVar10 == 0) goto LAB_141847da6;
        lVar1 = lVar10 + 1;
        LOCK();
        lVar3 = *(longlong *)(lVar16 + -0x18);
        bVar18 = lVar10 == lVar3;
        if (bVar18) {
          *(longlong *)(lVar16 + -0x18) = lVar1;
        }
        else {
          lVar10 = lVar3;
        }
        UNLOCK();
      } while (!bVar18);
      if (lVar1 != 0) {
        uStack_2d8 = *(ulonglong *)(lVar14 + 0x178 + param_1);
        puVar13 = &uStack_2d8;
        bVar8 = true;
        bVar18 = false;
        goto LAB_141847de5;
      }
    }
LAB_141847da6:
    uStack_2d8 = 0;
    puVar13 = &uStack_2d8;
    bVar8 = true;
    bVar18 = false;
  }
LAB_141847de5:
  func_0x000144db47c0(aiStack_1d8,puVar13);
  FUN_144db4a10(aiStack_a0,&UNK_14619b538);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_a0);
  if (piVar9 != aiStack_1d8) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = aiStack_1d8[0];
    piVar9[2] = iStack_1d0;
    piVar9[3] = iStack_1cc;
    piVar9[4] = iStack_1c8;
    piVar9[5] = iStack_1c4;
    aiStack_1d8[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
    FUN_144db7760(aiStack_a0);
  }
  if ((&UNK_14592c548)[aiStack_1d8[0]] != '\0') {
    FUN_144db7760(aiStack_1d8);
  }
  if ((bVar18) && (uStack_2c8 != 0)) {
    LOCK();
    plVar2 = (longlong *)(uStack_2c8 - 0x18);
    lVar16 = *plVar2;
    *plVar2 = *plVar2 + -1;
    UNLOCK();
    if (lVar16 == 1) {
      lVar16 = uStack_2c8 - 0x18;
      uStack_2c8 = 0;
      FUN_144d5e390(lVar16,0);
      if (uStack_2c8 != 0) {
        puStack_2f8 = (undefined *)((ulonglong)puStack_2f8 & 0xffffffff00000000);
        puStack_300 = (undefined *)((ulonglong)puStack_300 & 0xffffffffffffff00);
        puStack_308 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      uStack_2c8 = 0;
    }
  }
  if ((bVar8) && (uStack_2d8 != 0)) {
    LOCK();
    plVar2 = (longlong *)(uStack_2d8 - 0x18);
    lVar16 = *plVar2;
    *plVar2 = *plVar2 + -1;
    UNLOCK();
    if (lVar16 == 1) {
      lVar16 = uStack_2d8 - 0x18;
      uStack_2d8 = 0;
      FUN_144d5e390(lVar16,0);
      if (uStack_2d8 != 0) {
        puStack_2f8 = (undefined *)((ulonglong)puStack_2f8 & 0xffffffff00000000);
        puStack_300 = (undefined *)((ulonglong)puStack_300 & 0xffffffffffffff00);
        puStack_308 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      uStack_2d8 = 0;
    }
  }
  if (*(uint *)(param_1 + 0xd218) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd218);
    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  func_0x000144db4910(aiStack_1c0,
                      (float)*(ushort *)(*(longlong *)(param_1 + 0xd220) + uVar11 * 2) /
                      _DAT_145dd42f0);
  FUN_144db4a10(aiStack_88,&UNK_14619b544);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_88);
  if (piVar9 != aiStack_1c0) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = aiStack_1c0[0];
    piVar9[2] = iStack_1b8;
    piVar9[3] = iStack_1b4;
    piVar9[4] = iStack_1b0;
    piVar9[5] = iStack_1ac;
    aiStack_1c0[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_88[0]] != '\0') {
    FUN_144db7760(aiStack_88);
  }
  if ((&UNK_14592c548)[aiStack_1c0[0]] != '\0') {
    FUN_144db7760(aiStack_1c0);
  }
  if (*(uint *)(param_1 + 0xd238) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd238);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  uVar12 = (uint)*(byte *)(*(longlong *)(param_1 + 0xd240) + uVar11);
  uVar11 = 0x11;
  if (uVar12 < 0x11) {
    uVar11 = (ulonglong)uVar12;
  }
  lVar16 = *(longlong *)(uVar11 * 8 + 0x149289b80);
  uStack_2b8 = 0;
  lStack_2d0 = 0;
  if (lVar16 != 0) {
    uStack_2b8 = FUN_1458e1830(lVar16);
  }
  lStack_2c0 = lVar16;
  FUN_144d66330(&lStack_2d0,&lStack_2c0);
  func_0x000144db47c0(aiStack_1a8,&lStack_2d0);
  FUN_144db4a10(aiStack_70,&UNK_14619b54c);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_70);
  if (piVar9 != aiStack_1a8) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = aiStack_1a8[0];
    piVar9[2] = iStack_1a0;
    piVar9[3] = iStack_19c;
    piVar9[4] = iStack_198;
    piVar9[5] = iStack_194;
    aiStack_1a8[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_70[0]] != '\0') {
    FUN_144db7760(aiStack_70);
  }
  if ((&UNK_14592c548)[aiStack_1a8[0]] != '\0') {
    FUN_144db7760(aiStack_1a8);
  }
  if (lStack_2d0 != 0) {
    LOCK();
    plVar2 = (longlong *)(lStack_2d0 + -0x18);
    lVar16 = *plVar2;
    *plVar2 = *plVar2 + -1;
    UNLOCK();
    if (lVar16 == 1) {
      lVar16 = lStack_2d0 + -0x18;
      lStack_2d0 = 0;
      FUN_144d5e390(lVar16,0);
      if (lStack_2d0 != 0) {
        puStack_2f8 = (undefined *)((ulonglong)puStack_2f8 & 0xffffffff00000000);
        puStack_300 = (undefined *)((ulonglong)puStack_300 & 0xffffffffffffff00);
        puStack_308 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
  }
  if (*(uint *)(param_1 + 0xd1b8) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd1b8);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar17);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  uVar15 = (uint)*(byte *)(uVar17 + *(longlong *)(param_1 + 0xd1c0));
  if (*(uint *)(param_1 + 0xd278) <= uVar15) {
    uStack_2e0 = 1;
    uStack_2e8 = 0;
    puStack_2f0 = &UNK_14592c57b;
    puStack_2f8 = &UNK_14592f2a0;
    puStack_300 = &UNK_14592f1f8;
    puStack_308 = (undefined *)(ulonglong)*(uint *)(param_1 + 0xd278);
    FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xee,uVar15);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  FUN_144db46d0(aiStack_190,*(longlong *)(param_1 + 0xd280) + (ulonglong)uVar15 * 8);
  FUN_144db4a10(aiStack_58,&UNK_14613d5c0);
  piVar9 = (int *)FUN_144d89320(param_2,aiStack_58);
  if (piVar9 != aiStack_190) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = aiStack_190[0];
    piVar9[2] = iStack_188;
    piVar9[3] = iStack_184;
    piVar9[4] = iStack_180;
    piVar9[5] = iStack_17c;
    aiStack_190[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_58[0]] != '\0') {
    FUN_144db7760(aiStack_58);
  }
  if ((&UNK_14592c548)[aiStack_190[0]] != '\0') {
    FUN_144db7760(aiStack_190);
  }
LAB_1418483ff:
  FUN_14588fce0(uStack_40 ^ (ulonglong)auStack_328);
  return;
}


