
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418448d0(longlong param_1,undefined8 param_2,int param_3)

{
  float *pfVar1;
  float fVar2;
  float fVar3;
  code *pcVar4;
  int iVar5;
  ulonglong uVar6;
  char cVar7;
  uint uVar8;
  float *pfVar9;
  ulonglong uVar10;
  int *piVar11;
  longlong lVar12;
  ulonglong uVar13;
  uint uVar14;
  float *pfVar15;
  ulonglong uVar16;
  uint uVar17;
  longlong lVar18;
  ulonglong uVar19;
  uint uVar20;
  uint uVar21;
  ulonglong uVar22;
  ulonglong uVar23;
  longlong lVar24;
  undefined1 auStack_148 [32];
  undefined *puStack_128;
  undefined *puStack_120;
  undefined *puStack_118;
  undefined *puStack_110;
  undefined1 uStack_108;
  undefined1 uStack_100;
  undefined1 auStack_f8 [4];
  uint uStack_f4;
  longlong lStack_f0;
  undefined8 uStack_e8;
  float fStack_e0;
  undefined8 uStack_d8;
  int iStack_d0;
  undefined8 uStack_c8;
  float fStack_c0;
  float fStack_bc;
  float fStack_b8;
  undefined4 uStack_b4;
  int aiStack_b0 [6];
  int aiStack_98 [2];
  int iStack_90;
  int iStack_8c;
  int iStack_88;
  int iStack_84;
  int aiStack_80 [2];
  int iStack_78;
  int iStack_74;
  int iStack_70;
  int iStack_6c;
  int aiStack_68 [2];
  int iStack_60;
  int iStack_5c;
  int iStack_58;
  int iStack_54;
  ulonglong uStack_50;
  
  uStack_50 = _DAT_1492dbf00 ^ (ulonglong)auStack_148;
  lStack_f0 = param_1;
  iStack_d0 = param_3;
  uStack_c8 = param_2;
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(lStack_f0 + 0xd3b8) = 0;
  }
  fVar2 = _DAT_145d9473c;
  uVar17 = 0;
  uStack_e8 = 0;
  pfVar9 = (float *)0x0;
  uVar21 = 0;
  uStack_f4 = 0;
  uVar20 = *(int *)(lStack_f0 + 0x164) * *(int *)(lStack_f0 + 0x160) * *(int *)(lStack_f0 + 0x15c);
  uStack_d8 = (float *)0x0;
  uVar16 = 1;
  if (uVar20 != 0) {
    lVar24 = 0;
    lVar18 = 0;
    lVar12 = lStack_f0;
    do {
      if (*(uint *)(lVar12 + 0xd2e8) <= uVar21) {
        uStack_100 = 1;
        uStack_108 = 0;
        puStack_110 = &UNK_14592c57b;
        puStack_118 = &UNK_14592f2a0;
        puStack_120 = &UNK_14592f1f8;
        puStack_128 = (undefined *)(ulonglong)*(uint *)(lVar12 + 0xd2e8);
        FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,lVar18);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
      if (fVar2 < *(float *)(lVar24 + 0x1c + *(longlong *)(lVar12 + 54000))) {
        if (*(uint *)(lVar12 + 0xd2e8) <= uVar21) {
          uStack_100 = 1;
          uStack_108 = 0;
          puStack_110 = &UNK_14592c57b;
          puStack_118 = &UNK_14592f2a0;
          puStack_120 = &UNK_14592f1f8;
          puStack_128 = (undefined *)(ulonglong)*(uint *)(lVar12 + 0xd2e8);
          FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,lVar18);
          FUN_144d5cf00();
          pcVar4 = (code *)swi(3);
          (*pcVar4)();
          return;
        }
        uVar17 = uVar17 + 1;
        uStack_d8 = (float *)CONCAT44(uVar21,*(undefined4 *)
                                              (lVar24 + 0x1c + *(longlong *)(lVar12 + 54000)));
        uVar14 = (uint)uStack_e8;
        if (uStack_f4 == uVar14) {
          if (uVar14 < uVar17) {
            uVar14 = (uVar14 + 1 >> 1) + uVar14;
            if (uVar14 < 2) {
              uVar14 = 2;
            }
            uVar8 = uVar17;
            if (uVar17 <= uVar14) {
              uVar8 = uVar14;
            }
            uStack_e8 = (ulonglong)uVar8;
            pfVar9 = (float *)FUN_144d5e4c0(pfVar9,uStack_e8 << 3,0);
            if (pfVar9 == (float *)0x0) {
              puStack_118 = (undefined *)((ulonglong)puStack_118 & 0xffffffff00000000);
              puStack_120 = (undefined *)((ulonglong)puStack_120 & 0xffffffffffffff00);
              puStack_128 = &UNK_14592f848;
              FUN_144d5cf20(&UNK_14619c520,&UNK_14592f2a8,0xd7,&UNK_14592f858);
              FUN_144d5cf00();
              pcVar4 = (code *)swi(3);
              (*pcVar4)();
              return;
            }
          }
          else if ((uVar17 < uStack_f4) && (cVar7 = FUN_144d5ff70(), cVar7 != '\0')) {
            puStack_120 = (undefined *)CONCAT44(puStack_120._4_4_,1);
            puStack_128 = (undefined *)((ulonglong)puStack_128 & 0xffffffffffffff00);
            FUN_144d5d2d0(&UNK_14619c520,&UNK_14592f2a8,0xd9,&UNK_14592f100);
          }
        }
        *(float **)(pfVar9 + (ulonglong)uStack_f4 * 2) = uStack_d8;
        lVar12 = lStack_f0;
        uStack_f4 = uVar17;
      }
      uVar21 = uVar21 + 1;
      lVar18 = lVar18 + 1;
      lVar24 = lVar24 + 0x20;
    } while (uVar21 < uVar20);
    uStack_d8 = pfVar9;
  }
  pfVar9 = uStack_d8;
  if (uVar17 == 0) {
LAB_141844d3e:
    FUN_144e664a0(uStack_c8);
    if (uVar17 == 0) goto LAB_14184505a;
  }
  else {
    lVar12 = 0;
    uVar19 = (ulonglong)uVar17;
    for (uVar10 = uVar19; uVar10 != 1; uVar10 = (longlong)uVar10 >> 1) {
      lVar12 = lVar12 + 1;
    }
    puStack_128 = (undefined *)(lVar12 * 2);
    FUN_141845fb0(auStack_f8,0,uVar19,uStack_d8);
    if (uVar17 < 0x11) {
      if (uVar19 != 1) {
        do {
          uStack_e8 = *(ulonglong *)(pfVar9 + uVar16 * 2);
          uVar10 = uVar16;
          if ((float)uStack_e8 < *pfVar9 || (float)uStack_e8 == *pfVar9) {
            FUN_14184dc70(auStack_f8,uVar16,uStack_e8,pfVar9);
          }
          else {
            for (; 0 < (longlong)uVar10; uVar10 = uVar10 - 1) {
              *(undefined8 *)(pfVar9 + uVar10 * 2) = *(undefined8 *)(pfVar9 + uVar10 * 2 + -2);
            }
            *(ulonglong *)pfVar9 = uStack_e8;
          }
          uVar16 = uVar16 + 1;
        } while (uVar16 != uVar19);
      }
      goto LAB_141844d3e;
    }
    do {
      uStack_e8 = *(ulonglong *)(pfVar9 + uVar16 * 2);
      uVar10 = uVar16;
      if ((float)uStack_e8 < *pfVar9 || (float)uStack_e8 == *pfVar9) {
        FUN_14184dc70(auStack_f8,uVar16,uStack_e8,pfVar9);
      }
      else {
        for (; 0 < (longlong)uVar10; uVar10 = uVar10 - 1) {
          *(undefined8 *)(pfVar9 + uVar10 * 2) = *(undefined8 *)(pfVar9 + uVar10 * 2 + -2);
        }
        *(ulonglong *)pfVar9 = uStack_e8;
      }
      uVar16 = uVar16 + 1;
    } while (uVar16 != 0x10);
    if (uVar19 != 0x10) {
      uVar16 = 0x10;
      pfVar15 = pfVar9 + 0x1e;
      do {
        uVar10 = *(ulonglong *)(pfVar15 + 2);
        pfVar1 = pfVar15 + 2;
        uStack_e8._0_4_ = (float)uVar10;
        uVar23 = uVar16;
        uVar6 = uVar10;
        if (*pfVar15 <= (float)uStack_e8 && (float)uStack_e8 != *pfVar15) {
          lVar12 = (longlong)pfVar15 + (8 - (longlong)pfVar9);
          uVar13 = uVar16 - 1;
          uVar22 = uVar16;
          do {
            uVar23 = uVar13;
            if (uVar23 == 0) {
              puStack_120 = (undefined *)((ulonglong)puStack_120 & 0xffffffff00000000);
              puStack_128 = (undefined *)((ulonglong)puStack_128 & 0xffffffffffffff00);
              uStack_e8 = uVar10;
              FUN_144d5d2d0(&UNK_14619e330,&UNK_145d94648,0xfc,&UNK_145d94618);
              uVar23 = uVar22;
              uVar6 = uStack_e8;
              break;
            }
            *(undefined8 *)(lVar12 + (longlong)pfVar9) = *(undefined8 *)pfVar15;
            lVar12 = uVar23 * 8;
            uVar13 = uVar23 - 1;
            pfVar15 = pfVar9 + uVar13 * 2;
            uVar22 = uVar23;
          } while (pfVar9[uVar13 * 2] <= (float)uStack_e8 && (float)uStack_e8 != pfVar9[uVar13 * 2])
          ;
        }
        uStack_e8 = uVar6;
        uVar16 = uVar16 + 1;
        *(ulonglong *)(pfVar9 + uVar23 * 2) = uVar10;
        pfVar15 = pfVar1;
      } while (uVar16 != uVar19);
    }
    FUN_144e664a0(uStack_c8);
  }
  iVar5 = iStack_d0;
  lVar12 = lStack_f0;
  uVar17 = 0;
  pfVar9 = pfVar9 + 1;
  do {
    if (iVar5 <= (int)uVar17) break;
    fVar2 = *pfVar9;
    fVar3 = *(float *)(lVar12 + 0xd2e8);
    if ((uint)fVar3 <= (uint)fVar2) {
      uStack_100 = 1;
      uStack_108 = 0;
      puStack_110 = &UNK_14592c57b;
      puStack_118 = &UNK_14592f2a0;
      puStack_120 = &UNK_14592f1f8;
      puStack_128 = (undefined *)(ulonglong)(uint)fVar3;
      FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,fVar2);
      FUN_144d5cf00();
      pcVar4 = (code *)swi(3);
      (*pcVar4)();
      return;
    }
    lVar18 = *(longlong *)(lVar12 + 54000);
    lVar24 = (ulonglong)(uint)fVar2 * 0x20;
    FUN_144d88c40(&lStack_f0);
    fVar2 = *(float *)(lVar18 + 0x1c + lVar24);
    fStack_e0 = *(float *)(lVar18 + 8 + lVar24) / fVar2;
    uStack_e8 = CONCAT44(*(float *)(lVar18 + 4 + lVar24) / fVar2,*(float *)(lVar18 + lVar24) / fVar2
                        );
    func_0x000144db3110(aiStack_98,&uStack_e8);
    FUN_144db4a10(aiStack_b0,&UNK_14615769c);
    piVar11 = (int *)FUN_144d89320(&lStack_f0,aiStack_b0);
    if (piVar11 != aiStack_98) {
      if ((&UNK_14592c548)[*piVar11] != '\0') {
        FUN_144db7760();
      }
      *piVar11 = 0;
      *piVar11 = aiStack_98[0];
      piVar11[2] = iStack_90;
      piVar11[3] = iStack_8c;
      piVar11[4] = iStack_88;
      piVar11[5] = iStack_84;
      aiStack_98[0] = 0;
    }
    if ((&UNK_14592c548)[aiStack_b0[0]] != '\0') {
      FUN_144db7760(aiStack_b0);
    }
    if ((&UNK_14592c548)[aiStack_98[0]] != '\0') {
      FUN_144db7760(aiStack_98);
    }
    fStack_c0 = *(float *)(lVar18 + 0x1c + lVar24);
    fStack_b8 = *(float *)(lVar18 + 0x14 + lVar24) / fStack_c0;
    uStack_b4 = 0x3f800000;
    fStack_bc = *(float *)(lVar18 + 0x10 + lVar24) / fStack_c0;
    fStack_c0 = *(float *)(lVar18 + 0xc + lVar24) / fStack_c0;
    func_0x000144db2f00(aiStack_80,&fStack_c0);
    FUN_144db4a10(aiStack_b0,&UNK_145d9cf30);
    piVar11 = (int *)FUN_144d89320(&lStack_f0,aiStack_b0);
    if (piVar11 != aiStack_80) {
      if ((&UNK_14592c548)[*piVar11] != '\0') {
        FUN_144db7760();
      }
      *piVar11 = 0;
      *piVar11 = aiStack_80[0];
      piVar11[2] = iStack_78;
      piVar11[3] = iStack_74;
      piVar11[4] = iStack_70;
      piVar11[5] = iStack_6c;
      aiStack_80[0] = 0;
    }
    if ((&UNK_14592c548)[aiStack_b0[0]] != '\0') {
      FUN_144db7760(aiStack_b0);
    }
    if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
      FUN_144db7760(aiStack_80);
    }
    func_0x000144db4910(aiStack_68,*(undefined4 *)(lVar18 + 0x1c + lVar24));
    FUN_144db4a10(aiStack_b0,&UNK_14619b65c);
    piVar11 = (int *)FUN_144d89320(&lStack_f0,aiStack_b0);
    if (piVar11 != aiStack_68) {
      if ((&UNK_14592c548)[*piVar11] != '\0') {
        FUN_144db7760();
      }
      *piVar11 = 0;
      *piVar11 = aiStack_68[0];
      piVar11[2] = iStack_60;
      piVar11[3] = iStack_5c;
      piVar11[4] = iStack_58;
      piVar11[5] = iStack_54;
      aiStack_68[0] = 0;
    }
    if ((&UNK_14592c548)[aiStack_b0[0]] != '\0') {
      FUN_144db7760(aiStack_b0);
    }
    if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
      FUN_144db7760(aiStack_68);
    }
    FUN_144db46d0(aiStack_b0,&lStack_f0);
    FUN_144e6c7a0(uStack_c8,aiStack_b0);
    if ((&UNK_14592c548)[aiStack_b0[0]] != '\0') {
      FUN_144db7760(aiStack_b0);
    }
    func_0x000144d88d50(&lStack_f0);
    uVar17 = uVar17 + 1;
    pfVar9 = pfVar9 + 2;
  } while (uVar17 < uStack_f4);
  pfVar9 = uStack_d8;
LAB_14184505a:
  if (pfVar9 != (float *)0x0) {
    FUN_144d5e390(pfVar9,0);
  }
  FUN_14588fce0(uStack_50 ^ (ulonglong)auStack_148);
  return;
}


