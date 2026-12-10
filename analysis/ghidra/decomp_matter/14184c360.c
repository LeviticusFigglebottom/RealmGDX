
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14184c360(longlong param_1,undefined8 param_2,float *param_3)

{
  code *pcVar1;
  undefined8 uVar2;
  int *piVar3;
  byte bVar4;
  longlong lVar5;
  uint uVar6;
  ulonglong uVar7;
  byte bVar8;
  int iVar9;
  float fVar10;
  float fVar11;
  undefined1 auVar12 [16];
  undefined1 in_XMM3 [16];
  undefined1 auVar13 [16];
  float fVar14;
  undefined1 auVar15 [16];
  float fVar16;
  float fVar17;
  float fVar18;
  undefined1 auStack_228 [32];
  ulonglong uStack_208;
  undefined *puStack_200;
  undefined *puStack_1f8;
  undefined *puStack_1f0;
  undefined1 uStack_1e8;
  undefined1 uStack_1e0;
  int iStack_1d8;
  int iStack_1d4;
  int iStack_1d0;
  int iStack_1cc;
  int iStack_1c8;
  int iStack_1c4;
  uint uStack_1c0;
  int iStack_1bc;
  int iStack_1b8;
  int iStack_1b4;
  undefined4 uStack_1b0;
  undefined4 uStack_1ac;
  undefined4 uStack_1a8;
  undefined4 uStack_1a4;
  undefined4 uStack_1a0;
  undefined4 uStack_19c;
  undefined8 uStack_198;
  undefined1 auStack_190 [16];
  int aiStack_180 [6];
  int aiStack_168 [2];
  undefined8 uStack_160;
  undefined8 uStack_158;
  int aiStack_150 [2];
  undefined8 uStack_148;
  undefined8 uStack_140;
  int aiStack_138 [2];
  undefined8 uStack_130;
  undefined8 uStack_128;
  int aiStack_120 [2];
  undefined8 uStack_118;
  undefined8 uStack_110;
  int aiStack_108 [2];
  undefined8 uStack_100;
  undefined8 uStack_f8;
  int aiStack_f0 [2];
  undefined8 uStack_e8;
  undefined8 uStack_e0;
  int aiStack_d8 [2];
  undefined8 uStack_d0;
  undefined8 uStack_c8;
  int aiStack_c0 [2];
  undefined8 uStack_b8;
  undefined8 uStack_b0;
  ulonglong uStack_a8;
  
  uStack_a8 = _DAT_1492dbf00 ^ (ulonglong)auStack_228;
  fVar10 = in_XMM3._0_4_;
  uStack_198 = param_2;
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  fVar16 = _UNK_145ee64e0;
  fVar14 = _DAT_145e775dc;
  auVar12 = roundss(ZEXT816(0),ZEXT416((uint)(param_3[1] - fVar10)),1);
  uStack_1ac = auVar12._0_4_;
  auVar12 = roundss(ZEXT816(0),ZEXT416((uint)(*param_3 - fVar10)),1);
  auVar13 = roundss(ZEXT816(0),ZEXT416((uint)(param_3[2] - fVar10)),1);
  uStack_1b0 = auVar12._0_4_;
  uStack_1a8 = auVar13._0_4_;
  iStack_1d4 = 0;
  iStack_1cc = 0;
  fVar18 = 0.0;
  uStack_1c0 = 0xffffffff;
  fVar17 = 0.0;
  bVar4 = 0;
  piVar3 = (int *)func_0x0001450ee7d0(&uStack_1b0,auStack_190);
  auVar13._4_12_ = in_XMM3._4_12_;
  auVar13._0_4_ = fVar10 + param_3[1];
  auVar12._0_4_ = fVar10 + param_3[2];
  auVar12._4_12_ = auVar13._4_12_;
  auVar15._0_4_ = fVar10 + *param_3;
  auVar15._4_12_ = auVar13._4_12_;
  auVar13 = roundss(ZEXT816(0),auVar13,2);
  iStack_1c8 = 0;
  if (0 < *piVar3) {
    iStack_1c8 = *piVar3;
  }
  uStack_1a0 = auVar13._0_4_;
  auVar12 = roundss(ZEXT816(0),auVar12,2);
  iStack_1d8 = 0;
  if (0 < piVar3[1]) {
    iStack_1d8 = piVar3[1];
  }
  uStack_19c = auVar12._0_4_;
  auVar12 = roundss(ZEXT816(0),auVar15,2);
  iStack_1c4 = 0;
  if (0 < piVar3[2]) {
    iStack_1c4 = piVar3[2];
  }
  uStack_1a4 = auVar12._0_4_;
  piVar3 = (int *)func_0x0001450ee7d0(&uStack_1a4,aiStack_180);
  uVar2 = uStack_198;
  iStack_1bc = *(int *)(param_1 + 0x150) + -1;
  iStack_1b4 = *(int *)(param_1 + 0x154) + -1;
  iStack_1b8 = *(int *)(param_1 + 0x158) + -1;
  if (*piVar3 < iStack_1bc) {
    iStack_1bc = *piVar3;
  }
  if (piVar3[1] < iStack_1b4) {
    iStack_1b4 = piVar3[1];
  }
  if (piVar3[2] < iStack_1b8) {
    iStack_1b8 = piVar3[2];
  }
  uVar6 = 0xffffffff;
  if (iStack_1d8 <= iStack_1b4) {
    do {
      iStack_1d0 = iStack_1c4;
      if (iStack_1c4 <= iStack_1b8) {
        do {
          if (iStack_1c8 <= iStack_1bc) {
            iStack_1cc = iStack_1cc + 1 + (iStack_1bc - iStack_1c8);
            iVar9 = iStack_1c8;
            bVar8 = bVar4;
            do {
              uStack_208 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
              uVar6 = (iStack_1d8 * *(int *)(param_1 + 0x158) + iStack_1d0) *
                      *(int *)(param_1 + 0x150) + iVar9;
              uVar7 = (ulonglong)uVar6;
              if (*(uint *)(param_1 + 0xd1b8) <= uVar6) {
                uStack_1e0 = 1;
                uStack_1e8 = 0;
                puStack_1f0 = &UNK_14592c57b;
                puStack_1f8 = &UNK_14592f2a0;
                puStack_200 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar6);
                FUN_144d5cf00();
                pcVar1 = (code *)swi(3);
                (*pcVar1)();
                return;
              }
              uStack_208 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
              lVar5 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar7) * 0xd0 + param_1
              ;
              if (*(uint *)(param_1 + 0xd1d8) <= uVar6) {
                uStack_1e0 = 1;
                uStack_1e8 = 0;
                puStack_1f0 = &UNK_14592c57b;
                puStack_1f8 = &UNK_14592f2a0;
                puStack_200 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uVar6);
                FUN_144d5cf00();
                pcVar1 = (code *)swi(3);
                (*pcVar1)();
                return;
              }
              fVar10 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar7 * 4);
              if (fVar16 <= fVar10) {
                fVar16 = fVar10;
              }
              uStack_208 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
              if (*(uint *)(param_1 + 0xd1d8) <= uVar6) {
                uStack_1e0 = 1;
                uStack_1e8 = 0;
                puStack_1f0 = &UNK_14592c57b;
                puStack_1f8 = &UNK_14592f2a0;
                puStack_200 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uVar6);
                FUN_144d5cf00();
                pcVar1 = (code *)swi(3);
                (*pcVar1)();
                return;
              }
              fVar10 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar7 * 4);
              if (fVar10 <= fVar14) {
                fVar14 = fVar10;
              }
              uStack_208 = (ulonglong)*(uint *)(param_1 + 0xd248);
              if (*(uint *)(param_1 + 0xd248) <= uVar6) {
                uStack_1e0 = 1;
                uStack_1e8 = 0;
                puStack_1f0 = &UNK_14592c57b;
                puStack_1f8 = &UNK_14592f2a0;
                puStack_200 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar6);
                FUN_144d5cf00();
                pcVar1 = (code *)swi(3);
                (*pcVar1)();
                return;
              }
              if (fVar18 <= *(float *)(lVar5 + 0x1e8)) {
                fVar18 = *(float *)(lVar5 + 0x1e8);
              }
              bVar4 = *(byte *)(uVar7 + *(longlong *)(param_1 + 0xd250));
              if (bVar4 < bVar8) {
                bVar4 = bVar8;
              }
              if (*(float *)(lVar5 + 0x20c) == 0.0) {
                fVar10 = 0.0;
              }
              else {
                fVar10 = (float)((uint)*(float *)(lVar5 + 0x20c) & _DAT_145937090);
              }
              if (fVar17 == 0.0) {
                fVar11 = 0.0;
              }
              else {
                fVar11 = (float)((uint)fVar17 & _DAT_145937090);
              }
              if (fVar11 < fVar10) {
                fVar17 = *(float *)(lVar5 + 0x20c);
              }
              if (*(char *)(lVar5 + 0x180) == '\x02') {
                uStack_208 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                iStack_1d4 = iStack_1d4 + 1;
                if (*(uint *)(param_1 + 0xd1b8) <= uVar6) {
                  uStack_1e0 = 1;
                  uStack_1e8 = 0;
                  puStack_1f0 = &UNK_14592c57b;
                  puStack_1f8 = &UNK_14592f2a0;
                  puStack_200 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar6);
                  FUN_144d5cf00();
                  pcVar1 = (code *)swi(3);
                  (*pcVar1)();
                  return;
                }
                uStack_1c0 = (uint)*(byte *)(uVar7 + *(longlong *)(param_1 + 0xd1c0));
              }
              uStack_208 = (ulonglong)*(uint *)(param_1 + 0xd228);
              if (*(uint *)(param_1 + 0xd228) <= uVar6) {
                uStack_1e0 = 1;
                uStack_1e8 = 0;
                puStack_1f0 = &UNK_14592c57b;
                puStack_1f8 = &UNK_14592f2a0;
                puStack_200 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar6);
                FUN_144d5cf00();
                pcVar1 = (code *)swi(3);
                (*pcVar1)();
                return;
              }
              iVar9 = iVar9 + 1;
              bVar8 = bVar4;
            } while (iVar9 <= iStack_1bc);
          }
          iStack_1d0 = iStack_1d0 + 1;
        } while (iStack_1d0 <= iStack_1b8);
      }
      iStack_1d8 = iStack_1d8 + 1;
    } while (iStack_1d8 <= iStack_1b4);
    uVar6 = uStack_1c0;
  }
  FUN_144d88c40(uStack_198);
  func_0x000144db4910(aiStack_168);
  FUN_144db4a10(aiStack_180,&UNK_14619b438);
  piVar3 = (int *)FUN_144d89320(uVar2);
  if (piVar3 != aiStack_168) {
    if ((&UNK_14592c548)[*piVar3] != '\0') {
      FUN_144db7760(piVar3);
    }
    *piVar3 = 0;
    *piVar3 = aiStack_168[0];
    *(undefined8 *)(piVar3 + 2) = uStack_160;
    *(undefined8 *)(piVar3 + 4) = uStack_158;
    aiStack_168[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_180[0]] != '\0') {
    FUN_144db7760(aiStack_180);
  }
  if ((&UNK_14592c548)[aiStack_168[0]] != '\0') {
    FUN_144db7760(aiStack_168);
  }
  func_0x000144db4910(aiStack_150);
  FUN_144db4a10(aiStack_180,&UNK_14619b440);
  piVar3 = (int *)FUN_144d89320(uVar2,aiStack_180);
  if (piVar3 != aiStack_150) {
    if ((&UNK_14592c548)[*piVar3] != '\0') {
      FUN_144db7760();
    }
    *piVar3 = 0;
    *piVar3 = aiStack_150[0];
    *(undefined8 *)(piVar3 + 2) = uStack_148;
    *(undefined8 *)(piVar3 + 4) = uStack_140;
    aiStack_150[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_180[0]] != '\0') {
    FUN_144db7760(aiStack_180);
  }
  if ((&UNK_14592c548)[aiStack_150[0]] != '\0') {
    FUN_144db7760(aiStack_150);
  }
  func_0x000144db48d0(aiStack_138,bVar4);
  FUN_144db4a10(aiStack_180,&UNK_14619b448);
  piVar3 = (int *)FUN_144d89320(uVar2,aiStack_180);
  if (piVar3 != aiStack_138) {
    if ((&UNK_14592c548)[*piVar3] != '\0') {
      FUN_144db7760();
    }
    *piVar3 = 0;
    *piVar3 = aiStack_138[0];
    *(undefined8 *)(piVar3 + 2) = uStack_130;
    *(undefined8 *)(piVar3 + 4) = uStack_128;
    aiStack_138[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_180[0]] != '\0') {
    FUN_144db7760(aiStack_180);
  }
  if ((&UNK_14592c548)[aiStack_138[0]] != '\0') {
    FUN_144db7760(aiStack_138);
  }
  func_0x000144db4910(aiStack_120);
  FUN_144db4a10(aiStack_180,&UNK_14619b0b0);
  piVar3 = (int *)FUN_144d89320(uVar2,aiStack_180);
  if (piVar3 != aiStack_120) {
    if ((&UNK_14592c548)[*piVar3] != '\0') {
      FUN_144db7760();
    }
    *piVar3 = 0;
    *piVar3 = aiStack_120[0];
    *(undefined8 *)(piVar3 + 2) = uStack_118;
    *(undefined8 *)(piVar3 + 4) = uStack_110;
    aiStack_120[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_180[0]] != '\0') {
    FUN_144db7760(aiStack_180);
  }
  if ((&UNK_14592c548)[aiStack_120[0]] != '\0') {
    FUN_144db7760(aiStack_120);
  }
  func_0x000144db4910(aiStack_108);
  FUN_144db4a10(aiStack_180,&UNK_14619b0f0);
  piVar3 = (int *)FUN_144d89320(uVar2,aiStack_180);
  if (piVar3 != aiStack_108) {
    if ((&UNK_14592c548)[*piVar3] != '\0') {
      FUN_144db7760();
    }
    *piVar3 = 0;
    *piVar3 = aiStack_108[0];
    *(undefined8 *)(piVar3 + 2) = uStack_100;
    *(undefined8 *)(piVar3 + 4) = uStack_f8;
    aiStack_108[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_180[0]] != '\0') {
    FUN_144db7760(aiStack_180);
  }
  if ((&UNK_14592c548)[aiStack_108[0]] != '\0') {
    FUN_144db7760(aiStack_108);
  }
  func_0x000144db4910(aiStack_f0);
  FUN_144db4a10(aiStack_180,&UNK_14619afcc);
  piVar3 = (int *)FUN_144d89320(uVar2,aiStack_180);
  if (piVar3 != aiStack_f0) {
    if ((&UNK_14592c548)[*piVar3] != '\0') {
      FUN_144db7760(piVar3);
    }
    *piVar3 = 0;
    *piVar3 = aiStack_f0[0];
    *(undefined8 *)(piVar3 + 2) = uStack_e8;
    *(undefined8 *)(piVar3 + 4) = uStack_e0;
    aiStack_f0[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_180[0]] != '\0') {
    FUN_144db7760(aiStack_180);
  }
  if ((&UNK_14592c548)[aiStack_f0[0]] != '\0') {
    FUN_144db7760(aiStack_f0);
  }
  func_0x000144db48d0(aiStack_d8,uVar6);
  FUN_144db4a10(aiStack_180,&UNK_14619b450);
  piVar3 = (int *)FUN_144d89320(uVar2,aiStack_180);
  if (piVar3 != aiStack_d8) {
    if ((&UNK_14592c548)[*piVar3] != '\0') {
      FUN_144db7760(piVar3);
    }
    *piVar3 = 0;
    *piVar3 = aiStack_d8[0];
    *(undefined8 *)(piVar3 + 2) = uStack_d0;
    *(undefined8 *)(piVar3 + 4) = uStack_c8;
    aiStack_d8[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_180[0]] != '\0') {
    FUN_144db7760(aiStack_180);
  }
  if ((&UNK_14592c548)[aiStack_d8[0]] != '\0') {
    FUN_144db7760(aiStack_d8);
  }
  func_0x000144db4910(aiStack_c0);
  FUN_144db4a10(aiStack_180,&UNK_14619b460);
  piVar3 = (int *)FUN_144d89320(uVar2,aiStack_180);
  if (piVar3 != aiStack_c0) {
    if ((&UNK_14592c548)[*piVar3] != '\0') {
      FUN_144db7760(piVar3);
    }
    *piVar3 = 0;
    *piVar3 = aiStack_c0[0];
    *(undefined8 *)(piVar3 + 2) = uStack_b8;
    *(undefined8 *)(piVar3 + 4) = uStack_b0;
    aiStack_c0[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_180[0]] != '\0') {
    FUN_144db7760(aiStack_180);
  }
  if ((&UNK_14592c548)[aiStack_c0[0]] != '\0') {
    FUN_144db7760(aiStack_c0);
  }
  FUN_14588fce0(uStack_a8 ^ (ulonglong)auStack_228);
  return;
}


