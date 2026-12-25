
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418684d0(longlong param_1,int *param_2,int *param_3,float param_4,float *param_5,
                  longlong param_6)

{
  byte bVar1;
  uint uVar2;
  longlong lVar3;
  code *pcVar4;
  undefined8 uVar5;
  float fVar6;
  float fVar7;
  int *piVar8;
  uint *puVar9;
  uint uVar10;
  int iVar11;
  int iVar12;
  int *piVar13;
  ulonglong uVar14;
  int iVar15;
  int iVar16;
  undefined8 uVar17;
  uint *puVar18;
  ulonglong *puVar19;
  int iVar20;
  longlong lVar21;
  float fVar22;
  float fVar23;
  float fVar24;
  float fVar25;
  float fVar26;
  float fVar27;
  float fVar28;
  undefined1 auStack_238 [32];
  ulonglong uStack_218;
  undefined *puStack_210;
  undefined *puStack_208;
  undefined *puStack_200;
  undefined1 uStack_1f8;
  undefined1 uStack_1f0;
  int iStack_1e8;
  float fStack_1e4;
  int iStack_1e0;
  uint uStack_1dc;
  int iStack_1d8;
  int iStack_1d4;
  int iStack_1d0;
  longlong lStack_1c8;
  int aiStack_1c0 [2];
  int *piStack_1b8;
  int *piStack_1b0;
  float fStack_1a8;
  int iStack_1a4;
  int iStack_1a0;
  int iStack_19c;
  int iStack_198;
  float fStack_190;
  float fStack_18c;
  float fStack_188;
  undefined4 uStack_184;
  longlong lStack_180;
  float fStack_178;
  float fStack_174;
  float fStack_170;
  longlong lStack_168;
  uint *puStack_160;
  int aiStack_158 [4];
  float fStack_148;
  float fStack_144;
  float fStack_140;
  int aiStack_138 [4];
  int aiStack_128 [4];
  uint auStack_118 [6];
  undefined8 uStack_100;
  int iStack_f8;
  uint uStack_f4;
  uint uStack_f0;
  int iStack_ec;
  ulonglong auStack_e8 [22];
  
  fVar7 = _DAT_145d9473c;
  fVar6 = _DAT_145937014;
  auStack_e8[0] = _DAT_1492dbf00 ^ (ulonglong)auStack_238;
  iVar12 = 0;
  if (0 < *param_2) {
    iVar12 = *param_2;
  }
  iVar16 = *(int *)(param_1 + 0x150);
  if (*param_3 < *(int *)(param_1 + 0x150)) {
    iVar16 = *param_3;
  }
  lStack_180 = param_6;
  iVar11 = 0;
  if (0 < param_2[1]) {
    iVar11 = param_2[1];
  }
  iVar15 = *(int *)(param_1 + 0x158);
  if (param_3[1] < *(int *)(param_1 + 0x158)) {
    iVar15 = param_3[1];
  }
  iStack_1e8 = 0;
  fStack_1a8 = param_4;
  iStack_1a4 = iVar16;
  iStack_1a0 = iVar12;
  iStack_19c = iVar15;
  iStack_198 = iVar11;
  if (0 < *(int *)(param_1 + 0x154)) {
    fVar23 = _DAT_145e72bc4;
    fVar22 = _DAT_145d9e398;
    fVar26 = _DAT_145dd4194;
    do {
      iVar20 = iStack_1e8;
      iStack_1e0 = iVar11;
      if (iVar11 < iVar15) {
        do {
          iVar11 = iStack_1e0;
          iStack_1d8 = iVar12;
          if (iVar12 < iVar16) {
            do {
              uStack_218 = (ulonglong)*(uint *)(param_1 + 0x160);
              uVar10 = (iVar20 * *(int *)(param_1 + 0x158) + iVar11) * *(int *)(param_1 + 0x150) +
                       iStack_1d8;
              if (*(uint *)(param_1 + 0x160) <= uVar10) {
                uStack_1f0 = 1;
                uStack_1f8 = 0;
                puStack_200 = &UNK_14592c57b;
                puStack_208 = &UNK_14592f2a0;
                puStack_210 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10);
                FUN_144d5cf00();
                pcVar4 = (code *)swi(3);
                (*pcVar4)();
                return;
              }
              bVar1 = *(byte *)((ulonglong)uVar10 + *(longlong *)(param_1 + 0x168));
              iVar12 = iStack_1d8;
              if (bVar1 != 0) {
                lVar21 = (ulonglong)bVar1 * 0x1c;
                if (*(char *)(lVar21 + 0x184 + param_1) == '\0') {
                  uVar10 = (uint)(0.0 < *(float *)(lVar21 + param_1 + 0x180));
                }
                else {
                  uVar10 = 2;
                }
                fVar28 = *(float *)(lVar21 + param_1 + 0x180);
                puStack_160 = (uint *)((ulonglong)uVar10 * 0x60 + param_6);
                lStack_1c8 = lVar21;
                if (fVar23 <= fVar28) {
                  iVar16 = 0;
                  while (iVar11 = (iVar20 - iVar16) + -1, -1 < iVar11) {
                    uVar10 = (iVar11 * *(int *)(param_1 + 0x158) + iStack_1e0) *
                             *(int *)(param_1 + 0x150) + iStack_1d8;
                    if (*(uint *)(param_1 + 0x160) <= uVar10) {
                      uStack_1f0 = 1;
                      uStack_1f8 = 0;
                      uStack_218 = (ulonglong)*(uint *)(param_1 + 0x160);
                      puStack_200 = &UNK_14592c57b;
                      puStack_208 = &UNK_14592f2a0;
                      puStack_210 = &UNK_14592f1f8;
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10);
                      FUN_144d5cf00();
                      pcVar4 = (code *)swi(3);
                      (*pcVar4)();
                      return;
                    }
                    bVar1 = *(byte *)((ulonglong)uVar10 + *(longlong *)(param_1 + 0x168));
                    if (((bVar1 == 0) ||
                        (*(float *)((ulonglong)bVar1 * 0x1c + 0x180 + param_1) <= 0.0)) ||
                       (iVar16 = iVar16 + 1, 5 < iVar16)) break;
                  }
                  fVar22 = (float)(iVar16 + 1) / fVar22;
                  fVar28 = fVar6;
                  if (fVar22 <= fVar6) {
                    fVar28 = fVar22;
                  }
                  fVar28 = fVar28 * *(float *)(lVar21 + 0x180 + param_1);
                  iVar11 = iStack_1e0;
                }
                piStack_1b8 = (int *)&UNK_14619f2d0;
                do {
                  puVar9 = puStack_160;
                  fVar23 = fStack_1a8;
                  piVar8 = piStack_1b8;
                  fVar22 = (float)(iVar11 + piStack_1b8[2]);
                  uStack_1dc = *piStack_1b8 + iVar12;
                  iVar20 = piStack_1b8[1] + iVar20;
                  fStack_1e4 = fVar22;
                  iStack_1d0 = iVar20;
                  if (iVar20 < 0) {
LAB_1418688fd:
                    if (*(float *)(lVar21 + 0x180 + param_1) <= 0.0) {
                      if (-1 < iVar20) {
                        uVar10 = (iVar20 * *(int *)(param_1 + 0x158) + (int)fVar22) *
                                 *(int *)(param_1 + 0x150) + uStack_1dc;
                        if (*(uint *)(param_1 + 0x160) <= uVar10) {
                          uStack_218 = (ulonglong)*(uint *)(param_1 + 0x160);
                          uStack_1f0 = 1;
                          uStack_1f8 = 0;
                          puStack_200 = &UNK_14592c57b;
                          puStack_208 = &UNK_14592f2a0;
                          puStack_210 = &UNK_14592f1f8;
                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10);
                          FUN_144d5cf00();
                          pcVar4 = (code *)swi(3);
                          (*pcVar4)();
                          return;
                        }
                        if (0.0 < *(float *)((ulonglong)
                                             *(byte *)((ulonglong)uVar10 +
                                                      *(longlong *)(param_1 + 0x168)) * 0x1c + 0x180
                                            + param_1)) goto LAB_1418689bb;
                      }
                    }
                  }
                  else {
                    if (((-1 < (int)uStack_1dc) && (-1 < (int)fVar22)) &&
                       (((int)uStack_1dc < *(int *)(param_1 + 0x150) &&
                        ((iVar20 < *(int *)(param_1 + 0x154) &&
                         ((int)fVar22 < *(int *)(param_1 + 0x158))))))) {
                      uVar10 = (*(int *)(param_1 + 0x158) * iVar20 + (int)fVar22) *
                               *(int *)(param_1 + 0x150) + uStack_1dc;
                      if (*(uint *)(param_1 + 0x160) <= uVar10) {
                        uStack_218 = (ulonglong)*(uint *)(param_1 + 0x160);
                        uStack_1f0 = 1;
                        uStack_1f8 = 0;
                        puStack_200 = &UNK_14592c57b;
                        puStack_208 = &UNK_14592f2a0;
                        puStack_210 = &UNK_14592f1f8;
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10);
                        FUN_144d5cf00();
                        pcVar4 = (code *)swi(3);
                        (*pcVar4)();
                        return;
                      }
                      if (*(char *)((ulonglong)uVar10 + *(longlong *)(param_1 + 0x168)) != '\0')
                      goto LAB_1418688fd;
                    }
LAB_1418689bb:
                    iVar12 = *piStack_1b8;
                    iStack_1d4 = -1;
                    aiStack_1c0[0] = -1;
                    iVar16 = -1;
                    if (iVar12 == 0) {
                      iStack_1d4 = 0;
                      iVar16 = 0;
                    }
                    iVar11 = piStack_1b8[1];
                    if (iVar11 == 0) {
                      piVar13 = &iStack_1d4;
                      if (-1 < iVar16) {
                        piVar13 = aiStack_1c0;
                      }
                      *piVar13 = 1;
                    }
                    iVar16 = piStack_1b8[2];
                    if (iVar16 == 0) {
                      piVar13 = &iStack_1d4;
                      if (-1 < iStack_1d4) {
                        piVar13 = aiStack_1c0;
                      }
                      *piVar13 = 2;
                    }
                    piStack_1b0 = aiStack_158;
                    fStack_170 = (float)iVar16;
                    lStack_168 = 0;
                    fStack_174 = (float)iVar11;
                    fStack_178 = (float)iVar12;
                    do {
                      aiStack_138[0] = 0;
                      aiStack_138[1] = 0;
                      iVar16 = 0;
                      aiStack_138[2] = 0;
                      aiStack_128[0] = 0;
                      aiStack_128[1] = 0;
                      aiStack_128[2] = 0;
                      iVar12 = -1;
                      if (piStack_1b8[lStack_168 + iStack_1d4 + 3] != 0) {
                        iVar12 = 1;
                      }
                      aiStack_138[iStack_1d4] = iVar12;
                      iVar12 = -1;
                      if (piStack_1b8[lStack_168 + aiStack_1c0[0] + 3] != 0) {
                        iVar12 = 1;
                      }
                      aiStack_128[aiStack_1c0[0]] = iVar12;
                      iVar11 = aiStack_138[0] + uStack_1dc;
                      iVar12 = aiStack_138[1] + iVar20;
                      if (iVar12 < 0) {
                        fStack_1e4 = 1.4013e-45;
                      }
                      else {
                        if ((((-1 < iVar11) && (-1 < (int)fVar22)) &&
                            (iVar11 < *(int *)(param_1 + 0x150))) &&
                           ((iVar12 < *(int *)(param_1 + 0x154) &&
                            ((int)fVar22 < *(int *)(param_1 + 0x158))))) {
                          uVar10 = (iVar12 * *(int *)(param_1 + 0x158) + (int)fVar22) *
                                   *(int *)(param_1 + 0x150) + iVar11;
                          if (*(uint *)(param_1 + 0x160) <= uVar10) {
                            uStack_218 = (ulonglong)*(uint *)(param_1 + 0x160);
                            uStack_1f0 = 1;
                            uStack_1f8 = 0;
                            puStack_200 = &UNK_14592c57b;
                            puStack_208 = &UNK_14592f2a0;
                            puStack_210 = &UNK_14592f1f8;
                            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10);
                            FUN_144d5cf00();
                            pcVar4 = (code *)swi(3);
                            (*pcVar4)();
                            return;
                          }
                          fStack_1e4 = 1.4013e-45;
                          if (*(char *)((ulonglong)uVar10 + *(longlong *)(param_1 + 0x168)) != '\0')
                          goto LAB_141868b98;
                        }
                        fStack_1e4 = 0.0;
                      }
LAB_141868b98:
                      iVar12 = aiStack_128[1] + iVar20;
                      iVar11 = aiStack_128[2] + (int)fVar22;
                      iVar15 = uStack_1dc + aiStack_128[0];
                      if (iVar12 < 0) {
                        iVar16 = 1;
                      }
                      else if (((-1 < iVar15) && (-1 < iVar11)) &&
                              ((iVar15 < *(int *)(param_1 + 0x150) &&
                               ((iVar12 < *(int *)(param_1 + 0x154) &&
                                (iVar11 < *(int *)(param_1 + 0x158))))))) {
                        uVar10 = (iVar12 * *(int *)(param_1 + 0x158) + iVar11) *
                                 *(int *)(param_1 + 0x150) + iVar15;
                        if (*(uint *)(param_1 + 0x160) <= uVar10) {
                          uStack_218 = (ulonglong)*(uint *)(param_1 + 0x160);
                          uStack_1f0 = 1;
                          uStack_1f8 = 0;
                          puStack_200 = &UNK_14592c57b;
                          puStack_208 = &UNK_14592f2a0;
                          puStack_210 = &UNK_14592f1f8;
                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10);
                          FUN_144d5cf00();
                          pcVar4 = (code *)swi(3);
                          (*pcVar4)();
                          return;
                        }
                        if (*(char *)((ulonglong)uVar10 + *(longlong *)(param_1 + 0x168)) != '\0') {
                          iVar16 = 1;
                        }
                      }
                      iVar15 = aiStack_128[2] + (int)fVar22;
                      iVar12 = aiStack_138[0] + aiStack_128[0] + uStack_1dc;
                      iVar11 = aiStack_138[1] + aiStack_128[1] + iVar20;
                      if (iVar11 < 0) {
                        iVar12 = -1;
                      }
                      else {
                        if ((((-1 < iVar12) && (-1 < iVar15)) &&
                            (iVar12 < *(int *)(param_1 + 0x150))) &&
                           ((iVar11 < *(int *)(param_1 + 0x154) &&
                            (iVar15 < *(int *)(param_1 + 0x158))))) {
                          uVar10 = iVar12 + (iVar11 * *(int *)(param_1 + 0x158) + iVar15) *
                                            *(int *)(param_1 + 0x150);
                          if (*(uint *)(param_1 + 0x160) <= uVar10) {
                            uStack_218 = (ulonglong)*(uint *)(param_1 + 0x160);
                            uStack_1f0 = 1;
                            uStack_1f8 = 0;
                            puStack_200 = &UNK_14592c57b;
                            puStack_208 = &UNK_14592f2a0;
                            puStack_210 = &UNK_14592f1f8;
                            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10);
                            FUN_144d5cf00();
                            pcVar4 = (code *)swi(3);
                            (*pcVar4)();
                            return;
                          }
                          if (*(char *)((ulonglong)uVar10 + *(longlong *)(param_1 + 0x168)) != '\0')
                          {
                            iVar12 = -1;
                            goto LAB_141868d74;
                          }
                        }
                        iVar12 = 0;
                      }
LAB_141868d74:
                      if ((fStack_1e4 == 0.0) || (iVar16 == 0)) {
                        iVar12 = ((iVar12 - iVar16) - (int)fStack_1e4) + 3;
                      }
                      else {
                        iVar12 = 0;
                      }
                      lVar21 = 0;
                      lStack_168 = lStack_168 + 3;
                      *piStack_1b0 = iVar12;
                      piStack_1b0 = piStack_1b0 + 1;
                    } while (lStack_168 < 0xc);
                    uStack_1dc = *puStack_160;
                    fStack_190 = ((float)iStack_1d8 + fVar7 + *param_5) * fStack_1a8;
                    fStack_18c = ((float)iStack_1e0 + fVar7 + param_5[2]) * fStack_1a8;
                    fVar22 = fVar26 * fVar7 + fVar7;
                    fStack_144 = fStack_174 * fVar22 + (float)iStack_1e8 + fVar7;
                    fStack_140 = fVar22 * fStack_170 + (float)iStack_1e0 + fVar7;
                    fStack_148 = fStack_178 * fVar22 + (float)iStack_1d8 + fVar7;
                    if (*(char *)(lStack_1c8 + 0x184 + param_1) == '\0') {
                      fVar22 = (float)FUN_14186aa40(param_1,&fStack_148);
                    }
                    else {
                      fVar22 = fVar6;
                    }
                    piStack_1b0 = piVar8 + 4;
                    uVar5 = CONCAT44(fStack_174,fStack_178);
                    uVar17 = CONCAT44(fStack_18c,fStack_190);
                    fStack_1e4 = fStack_170;
                    fStack_188 = fVar28;
                    do {
                      fVar26 = fVar6;
                      if (*(char *)(lStack_1c8 + 0x184 + param_1) == '\0') {
                        uVar17 = CONCAT44(fStack_18c,fStack_190);
                        fVar26 = *(float *)(&UNK_14619f438 + (longlong)aiStack_158[lVar21] * 4);
                      }
                      uVar10 = *puVar9;
                      uVar14 = (ulonglong)uVar10;
                      fVar24 = ((float)(piStack_1b0[1] + iStack_1e0) + param_5[2]) * fVar23;
                      fVar27 = ((float)(piStack_1b0[-1] + iStack_1d8) + *param_5) * fVar23;
                      fVar25 = ((float)(*piStack_1b0 + iStack_1e8) + param_5[1]) * fVar23;
                      if (uVar10 == puVar9[1]) {
                        FUN_14055c1c0(puVar9);
                        uVar14 = (ulonglong)*puVar9;
                        lVar3 = *(longlong *)(puVar9 + 2);
                        *puVar9 = *puVar9 + 1;
                        *(float *)(lVar3 + uVar14 * 0xc) = fVar27;
                        *(float *)(lVar3 + 4 + uVar14 * 0xc) = fVar25;
                        *(float *)(lVar3 + 8 + uVar14 * 0xc) = fVar24;
                      }
                      else {
                        *puVar9 = uVar10 + 1;
                        lVar3 = *(longlong *)(puVar9 + 2);
                        *(float *)(lVar3 + uVar14 * 0xc) = fVar27;
                        *(float *)(lVar3 + 4 + uVar14 * 0xc) = fVar25;
                        *(float *)(lVar3 + 8 + uVar14 * 0xc) = fVar24;
                      }
                      puVar18 = puVar9 + 4;
                      uVar10 = *puVar18;
                      if (uVar10 == puVar9[5]) {
                        FUN_14055c1c0(puVar18);
                        uVar10 = puVar9[4];
                        lVar3 = *(longlong *)(puVar9 + 6);
                        puVar9[4] = uVar10 + 1;
                        *(undefined8 *)(lVar3 + (ulonglong)uVar10 * 0xc) = uVar5;
                        *(float *)(lVar3 + 8 + (ulonglong)uVar10 * 0xc) = fStack_1e4;
                      }
                      else {
                        *puVar18 = uVar10 + 1;
                        lVar3 = *(longlong *)(puVar9 + 6);
                        *(undefined8 *)(lVar3 + (ulonglong)uVar10 * 0xc) = uVar5;
                        *(float *)(lVar3 + 8 + (ulonglong)uVar10 * 0xc) = fStack_1e4;
                      }
                      fVar24 = fVar26 * *(float *)(lStack_1c8 + 0x178 + param_1);
                      fVar25 = fVar26 * *(float *)(lStack_1c8 + 0x174 + param_1);
                      fVar26 = fVar26 * *(float *)(lStack_1c8 + 0x170 + param_1);
                      uVar10 = puVar9[8];
                      uVar14 = (ulonglong)uVar10;
                      if (uVar10 == puVar9[9]) {
                        FUN_14133f350(puVar9 + 8);
                        lVar3 = *(longlong *)(puVar9 + 10);
                        uVar14 = (ulonglong)puVar9[8];
                        puVar9[8] = puVar9[8] + 1;
                        *(float *)(lVar3 + uVar14 * 0x10) = fVar26;
                        *(float *)(lVar3 + 4 + uVar14 * 0x10) = fVar25;
                        *(float *)(lVar3 + 8 + uVar14 * 0x10) = fVar24;
                        *(float *)(lVar3 + 0xc + uVar14 * 0x10) = fVar22;
                      }
                      else {
                        puVar9[8] = uVar10 + 1;
                        lVar3 = *(longlong *)(puVar9 + 10);
                        *(float *)(lVar3 + uVar14 * 0x10) = fVar26;
                        *(float *)(lVar3 + 4 + uVar14 * 0x10) = fVar25;
                        *(float *)(lVar3 + 8 + uVar14 * 0x10) = fVar24;
                        *(float *)(lVar3 + 0xc + uVar14 * 0x10) = fVar22;
                      }
                      uStack_184 = *(undefined4 *)(lStack_1c8 + 0x188 + param_1);
                      uVar10 = puVar9[0xc];
                      if (uVar10 == puVar9[0xd]) {
                        FUN_14027e2f0(puVar9 + 0xc,uVar10 + 1);
                        uVar10 = puVar9[0xc];
                        puVar9[0xc] = uVar10 + 1;
                      }
                      else {
                        puVar9[0xc] = uVar10 + 1;
                      }
                      *(ulonglong *)(*(longlong *)(puVar9 + 0xe) + (ulonglong)uVar10 * 8) =
                           CONCAT44(uStack_184,fStack_188);
                      uVar10 = puVar9[0x10];
                      if (uVar10 == puVar9[0x11]) {
                        FUN_14027e2f0(puVar9 + 0x10,uVar10 + 1);
                        uVar10 = puVar9[0x10];
                        puVar9[0x10] = uVar10 + 1;
                      }
                      else {
                        puVar9[0x10] = uVar10 + 1;
                      }
                      lVar21 = lVar21 + 1;
                      *(undefined8 *)(*(longlong *)(puVar9 + 0x12) + (ulonglong)uVar10 * 8) = uVar17
                      ;
                      piStack_1b0 = piStack_1b0 + 3;
                    } while (lVar21 < 4);
                    uVar10 = uStack_1dc + 1;
                    iVar12 = uStack_1dc + 3;
                    iVar16 = uStack_1dc + 2;
                    if (aiStack_158[1] + aiStack_158[3] < aiStack_158[2] + aiStack_158[0]) {
                      auStack_118[0] = uStack_1dc;
                      puVar18 = auStack_118;
                      auStack_118[1] = iVar16;
                      auStack_118[2] = uVar10;
                      auStack_118[3] = uStack_1dc;
                      auStack_118[4] = iVar12;
                      auStack_118[5] = iVar16;
                      do {
                        uVar2 = puVar9[0x14];
                        uVar10 = *puVar18;
                        if (uVar2 == puVar9[0x15]) {
                          FUN_1401b2620(puVar9 + 0x14,uVar2 + 1);
                          uVar2 = puVar9[0x14];
                          puVar9[0x14] = uVar2 + 1;
                        }
                        else {
                          puVar9[0x14] = uVar2 + 1;
                        }
                        puVar18 = puVar18 + 1;
                        *(uint *)(*(longlong *)(puVar9 + 0x16) + (ulonglong)uVar2 * 4) = uVar10;
                      } while (puVar18 != (uint *)&uStack_100);
                    }
                    else {
                      uStack_100._0_4_ = uVar10;
                      puVar19 = &uStack_100;
                      uStack_100._4_4_ = iVar12;
                      iStack_f8 = iVar16;
                      uStack_f4 = uVar10;
                      uStack_f0 = uStack_1dc;
                      iStack_ec = iVar12;
                      do {
                        uVar10 = puVar9[0x14];
                        uVar14 = *puVar19;
                        if (uVar10 == puVar9[0x15]) {
                          FUN_1401b2620(puVar9 + 0x14,uVar10 + 1);
                          uVar10 = puVar9[0x14];
                          puVar9[0x14] = uVar10 + 1;
                        }
                        else {
                          puVar9[0x14] = uVar10 + 1;
                        }
                        puVar19 = (ulonglong *)((longlong)puVar19 + 4);
                        *(int *)(*(longlong *)(puVar9 + 0x16) + (ulonglong)uVar10 * 4) = (int)uVar14
                        ;
                      } while (puVar19 != auStack_e8);
                    }
                    lVar21 = lStack_1c8;
                    fVar26 = _DAT_145dd4194;
                    iVar12 = iStack_1d8;
                  }
                  piStack_1b8 = piStack_1b8 + 0xf;
                  iVar20 = iStack_1e8;
                  iVar11 = iStack_1e0;
                } while (piStack_1b8 != (int *)&UNK_14619f438);
                piStack_1b8 = (int *)&UNK_14619f438;
                fVar22 = _DAT_145d9e398;
              }
              iStack_1d8 = iVar12 + 1;
              param_6 = lStack_180;
              fVar23 = _DAT_145e72bc4;
              iVar20 = iStack_1e8;
            } while (iStack_1d8 < iStack_1a4);
            iVar12 = iStack_1a0;
            iVar16 = iStack_1a4;
            iVar15 = iStack_19c;
          }
          iStack_1e0 = iVar11 + 1;
        } while (iStack_1e0 < iVar15);
        iVar11 = iStack_198;
      }
      iStack_1e8 = iVar20 + 1;
    } while (iStack_1e8 < *(int *)(param_1 + 0x154));
  }
  FUN_14588fce0(auStack_e8[0] ^ (ulonglong)auStack_238);
  return;
}


