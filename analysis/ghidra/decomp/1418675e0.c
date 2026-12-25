
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418675e0(longlong param_1,int *param_2,int *param_3,float param_4,float *param_5,
                  uint *param_6)

{
  undefined8 uVar1;
  code *pcVar2;
  uint *puVar3;
  uint uVar4;
  int iVar5;
  uint uVar6;
  uint uVar7;
  byte bVar8;
  int iVar9;
  longlong lVar10;
  longlong lVar11;
  int iVar12;
  ulonglong uVar13;
  bool bVar14;
  int iVar15;
  int iVar16;
  int iVar17;
  longlong lVar18;
  float fVar19;
  float fVar20;
  float fVar21;
  float fVar22;
  undefined1 auStack_1e8 [32];
  undefined *puStack_1c8;
  undefined *puStack_1c0;
  undefined *puStack_1b8;
  undefined *puStack_1b0;
  undefined1 uStack_1a8;
  undefined1 uStack_1a0;
  uint uStack_198;
  float afStack_190 [4];
  int iStack_180;
  int iStack_17c;
  uint uStack_178;
  int iStack_174;
  int iStack_170;
  int iStack_16c;
  longlong lStack_168;
  int iStack_160;
  longlong lStack_158;
  longlong lStack_150;
  int aiStack_148 [4];
  int iStack_138;
  uint uStack_134;
  longlong lStack_130;
  int aiStack_128 [4];
  int aiStack_118 [4];
  int iStack_108;
  longlong lStack_100;
  longlong lStack_f8;
  uint *puStack_f0;
  float fStack_e8;
  float fStack_e4;
  float fStack_e0;
  float fStack_dc;
  float fStack_d8;
  float fStack_d4;
  float fStack_d0;
  float fStack_cc;
  float fStack_c8;
  float fStack_c4;
  float fStack_c0;
  float fStack_bc;
  int aiStack_b8 [4];
  ulonglong uStack_a8;
  
  uStack_a8 = _DAT_1492dbf00 ^ (ulonglong)auStack_1e8;
  lStack_f8 = param_1;
  puStack_f0 = param_6;
  aiStack_148[1] = 0;
  aiStack_148[0] = 0;
  if (0 < *param_2) {
    aiStack_148[0] = *param_2;
  }
  aiStack_148[2] = 0;
  if (0 < param_2[1]) {
    aiStack_148[2] = param_2[1];
  }
  aiStack_118[0] = *(int *)(param_1 + 0x150);
  if (*param_3 < *(int *)(param_1 + 0x150)) {
    aiStack_118[0] = *param_3;
  }
  aiStack_118[1] = *(undefined4 *)(param_1 + 0x154);
  aiStack_118[2] = *(int *)(param_1 + 0x158);
  if (param_3[1] < *(int *)(param_1 + 0x158)) {
    aiStack_118[2] = param_3[1];
  }
  puStack_1c8 = (undefined *)0x0;
  uStack_198 = 0;
  uStack_134 = 0;
  lStack_168 = 0;
  iStack_138 = 0;
  lStack_100 = 0;
  lStack_150 = 0;
code_r0x0001418676e4:
  lVar18 = lStack_100;
  lVar10 = (longlong)((iStack_138 + 1) % 3);
  iStack_180 = aiStack_118[lVar10] - aiStack_148[lVar10];
  lStack_130 = lVar10;
  lStack_158 = (longlong)((iStack_138 + 2) % 3);
  iStack_17c = aiStack_118[lStack_158] - aiStack_148[lStack_158];
  uVar6 = iStack_17c * iStack_180;
  if ((uint)puStack_1c8 <= uVar6) {
    if (uVar6 <= (uint)puStack_1c8) goto code_r0x0001418677d3;
    if (uStack_134 < uVar6) {
      uStack_134 = (uStack_134 + 1 >> 1) + uStack_134;
      if (uStack_134 < 2) {
        uStack_134 = 2;
      }
      if (uStack_134 < uVar6) {
        uStack_134 = uVar6;
      }
      lStack_168 = FUN_144d5e4c0(lStack_168,uStack_134,0);
      if (lStack_168 == 0) {
        puStack_1b8 = (undefined *)((ulonglong)puStack_1b8 & 0xffffffff00000000);
        puStack_1c0 = (undefined *)((ulonglong)puStack_1c0 & 0xffffffffffffff00);
        puStack_1c8 = &UNK_14592f848;
        FUN_144d5cf20(&UNK_145ef5920,&UNK_14592f2a8,0xd7,&UNK_14592f858);
        FUN_144d5cf00();
        pcVar2 = (code *)swi(3);
        (*pcVar2)();
        return;
      }
    }
  }
  puStack_1c8 = (undefined *)(ulonglong)uVar6;
  uStack_198 = uVar6;
code_r0x0001418677d3:
  iStack_170 = -1;
  lVar11 = lStack_150;
  iVar17 = iStack_17c;
  iVar16 = iStack_180;
code_r0x0001418677e0:
  iStack_16c = *(int *)((longlong)aiStack_148 + lVar18);
  iVar9 = iStack_170;
  if (iStack_16c < aiStack_118[lVar11]) {
code_r0x000141867800:
    lVar18 = lStack_f8;
    iVar15 = 0;
    iVar12 = 0;
    if (0 < iVar17) {
      do {
        if (0 < iVar16) {
          uVar6 = iVar12 * iVar16;
          iVar16 = -uVar6;
          do {
            iVar17 = aiStack_148[lVar10];
            aiStack_b8[lVar11] = iStack_16c;
            iVar5 = aiStack_148[lStack_158];
            aiStack_b8[lVar10] = iVar17 + iVar16 + uVar6;
            aiStack_b8[lStack_158] = iVar5 + iVar12;
            iVar5 = aiStack_b8[2];
            iVar17 = aiStack_b8[0];
            aiStack_128[0] = aiStack_b8[0];
            aiStack_128[1] = aiStack_b8[1];
            aiStack_128[2] = aiStack_b8[2];
            aiStack_128[lVar11] = aiStack_128[lVar11] + iVar9;
            if (((((iVar17 < 0) || (aiStack_b8[1] < 0)) || (iVar5 < 0)) ||
                ((*(int *)(lVar18 + 0x150) <= iVar17 || (*(int *)(lVar18 + 0x154) <= aiStack_b8[1]))
                )) || (*(int *)(lVar18 + 0x158) <= iVar5)) {
code_r0x000141867a19:
              bVar8 = 0;
            }
            else {
              uVar4 = (aiStack_b8[1] * *(int *)(lVar18 + 0x158) + iVar5) * *(int *)(lVar18 + 0x150)
                      + iVar17;
              if (*(uint *)(lVar18 + 0x160) <= uVar4) {
                puStack_1c8 = (undefined *)(ulonglong)*(uint *)(lVar18 + 0x160);
                uStack_1a0 = 1;
                uStack_1a8 = 0;
                puStack_1b0 = &UNK_14592c57b;
                puStack_1b8 = &UNK_14592f2a0;
                puStack_1c0 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar4);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              bVar8 = *(byte *)((ulonglong)uVar4 + *(longlong *)(lVar18 + 0x168));
              if ((bVar8 == 0) || (0.0 < *(float *)((ulonglong)bVar8 * 0x1c + 0x180 + lVar18)))
              goto code_r0x000141867a19;
              if (((-1 < aiStack_128[0]) &&
                  (((-1 < aiStack_128[1] && (-1 < aiStack_128[2])) &&
                   (aiStack_128[0] < *(int *)(lVar18 + 0x150))))) &&
                 ((aiStack_128[1] < *(int *)(lVar18 + 0x154) &&
                  (aiStack_128[2] < *(int *)(lVar18 + 0x158))))) {
                uVar4 = (*(int *)(lVar18 + 0x158) * aiStack_128[1] + aiStack_128[2]) *
                        *(int *)(lVar18 + 0x150) + aiStack_128[0];
                if (*(uint *)(lVar18 + 0x160) <= uVar4) {
                  puStack_1c8 = (undefined *)(ulonglong)*(uint *)(lVar18 + 0x160);
                  uStack_1a0 = 1;
                  uStack_1a8 = 0;
                  puStack_1b0 = &UNK_14592c57b;
                  puStack_1b8 = &UNK_14592f2a0;
                  puStack_1c0 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar4);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                bVar8 = *(byte *)((ulonglong)uVar4 + *(longlong *)(lVar18 + 0x168));
                if ((bVar8 != 0) && (*(float *)((ulonglong)bVar8 * 0x1c + 0x180 + lVar18) <= 0.0))
                goto code_r0x000141867a19;
              }
              bVar8 = 1;
            }
            puStack_1c8 = (undefined *)(ulonglong)uStack_198;
            if (uStack_198 <= uVar6) {
              uStack_1a0 = 1;
              uStack_1a8 = 0;
              puStack_1b0 = &UNK_14592c57b;
              puStack_1b8 = &UNK_14592f2a0;
              puStack_1c0 = &UNK_14592f1f8;
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,(ulonglong)uVar6);
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              (*pcVar2)();
              return;
            }
            *(byte *)((ulonglong)uVar6 + lStack_168) = bVar8;
            uVar6 = uVar6 + 1;
            iVar15 = iVar15 + (uint)bVar8;
            lVar10 = lStack_130;
            lVar11 = lStack_150;
            iVar9 = iStack_170;
          } while ((int)(iVar16 + uVar6) < iStack_180);
          iVar17 = iStack_17c;
          iVar16 = iStack_180;
        }
        puVar3 = puStack_f0;
        iVar12 = iVar12 + 1;
      } while (iVar12 < iVar17);
      if (iVar15 != 0) {
        iVar17 = iStack_16c + 1;
        if (iVar9 < 1) {
          iVar17 = iStack_16c;
        }
        fVar22 = (float)iVar17;
        iStack_160 = 0;
        iVar17 = iStack_17c;
code_r0x000141867b00:
        iStack_174 = 0;
        iVar9 = iStack_160;
        if (0 < iVar16) {
          iVar17 = iStack_160 * iVar16;
          iStack_108 = iVar17;
code_r0x000141867b20:
          lVar11 = lStack_130;
          lVar10 = lStack_150;
          lVar18 = lStack_158;
          iVar15 = iStack_160;
          iVar12 = iStack_174;
          uVar6 = iVar17 + iStack_174;
          uVar4 = (uint)puStack_1c8;
          if (uVar4 <= uVar6) {
            uStack_1a0 = 1;
            uStack_1a8 = 0;
            puStack_1b0 = &UNK_14592c57b;
            puStack_1b8 = &UNK_14592f2a0;
            puStack_1c0 = &UNK_14592f1f8;
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar6);
            FUN_144d5cf00();
            pcVar2 = (code *)swi(3);
            (*pcVar2)();
            return;
          }
          if (*(char *)((ulonglong)uVar6 + lStack_168) != '\0') {
            uStack_178 = 1;
            if (iStack_174 + 1 < iVar16) {
              uVar6 = uVar6 + 1;
              do {
                if (uVar4 <= uVar6) {
                  uStack_1a0 = 1;
                  uStack_1a8 = 0;
                  puStack_1b0 = &UNK_14592c57b;
                  puStack_1b8 = &UNK_14592f2a0;
                  puStack_1c0 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,(ulonglong)uVar6);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                if (*(char *)((ulonglong)uVar6 + lStack_168) == '\0') break;
                uVar6 = uVar6 + 1;
                uStack_178 = uStack_178 + 1;
              } while ((int)(uVar6 - iVar17) < iVar16);
            }
            iVar9 = iVar9 + 1;
            iVar17 = 1;
            bVar14 = true;
joined_r0x000141867c5e:
            do {
              if ((iStack_17c <= iVar9) || (!bVar14)) goto code_r0x000141867d24;
              if (0 < (int)uStack_178) {
                uVar7 = iVar9 * iVar16 + iStack_174;
                uVar6 = uVar7;
                do {
                  if (uVar4 <= uVar6) {
                    uStack_1a0 = 1;
                    uStack_1a8 = 0;
                    puStack_1b0 = &UNK_14592c57b;
                    puStack_1b8 = &UNK_14592f2a0;
                    puStack_1c0 = &UNK_14592f1f8;
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,(ulonglong)uVar6);
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  if (*(char *)((ulonglong)uVar6 + lStack_168) == '\0') {
                    bVar14 = false;
                    iVar16 = iStack_180;
                    goto joined_r0x000141867c5e;
                  }
                  uVar6 = uVar6 + 1;
                } while ((int)(uVar6 - uVar7) < (int)uStack_178);
              }
              iVar17 = iVar17 + 1;
              iVar9 = iVar9 + 1;
              iVar16 = iStack_180;
            } while( true );
          }
          iStack_174 = iStack_174 + 1;
          goto code_r0x0001418683d4;
        }
        goto code_r0x0001418683e6;
      }
    }
    goto code_r0x000141868408;
  }
  goto code_r0x00014186842a;
code_r0x000141867d24:
  iVar16 = 0;
  if (0 < iVar17) {
    do {
      if (0 < (int)uStack_178) {
        uVar6 = (iStack_160 + iVar16) * iStack_180 + iStack_174;
        uVar13 = (ulonglong)uStack_178;
        do {
          if (uVar4 <= uVar6) {
            uStack_1a0 = 1;
            uStack_1a8 = 0;
            puStack_1b0 = &UNK_14592c57b;
            puStack_1b8 = &UNK_14592f2a0;
            puStack_1c0 = &UNK_14592f1f8;
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,(ulonglong)uVar6);
            FUN_144d5cf00();
            pcVar2 = (code *)swi(3);
            (*pcVar2)();
            return;
          }
          *(undefined1 *)((ulonglong)uVar6 + lStack_168) = 0;
          uVar6 = uVar6 + 1;
          uVar13 = uVar13 - 1;
        } while (uVar13 != 0);
      }
      iVar16 = iVar16 + 1;
    } while (iVar16 < iVar17);
  }
  afStack_190[0] = 0.0;
  afStack_190[1] = 0.0;
  afStack_190[2] = 0.0;
  iVar9 = uStack_178 + aiStack_148[lStack_130] + iStack_174;
  iVar5 = aiStack_148[lStack_130] + iStack_174;
  iVar16 = aiStack_148[lStack_158] + iStack_160;
  iVar17 = aiStack_148[lStack_158] + iVar17 + iStack_160;
  afStack_190[lStack_150] = fVar22;
  afStack_190[lVar11] = (float)iVar5;
  afStack_190[lVar18] = (float)iVar16;
  fVar21 = afStack_190[2] + param_5[2];
  fVar20 = afStack_190[1] + param_5[1];
  fVar19 = afStack_190[0] + *param_5;
  afStack_190[0] = 0.0;
  afStack_190[1] = 0.0;
  afStack_190[2] = 0.0;
  afStack_190[lVar10] = fVar22;
  afStack_190[lVar11] = (float)iVar9;
  fStack_e4 = fVar20 * param_4;
  fStack_e0 = fVar21 * param_4;
  fStack_e8 = fVar19 * param_4;
  afStack_190[lVar18] = (float)iVar16;
  fVar21 = afStack_190[2] + param_5[2];
  fVar20 = afStack_190[1] + param_5[1];
  fVar19 = afStack_190[0] + *param_5;
  afStack_190[0] = 0.0;
  afStack_190[1] = 0.0;
  afStack_190[2] = 0.0;
  afStack_190[lVar10] = fVar22;
  afStack_190[lVar11] = (float)iVar9;
  afStack_190[lVar18] = (float)iVar17;
  iVar16 = iStack_170;
  fStack_d8 = fVar20 * param_4;
  fVar20 = afStack_190[1] + param_5[1];
  fStack_dc = fVar19 * param_4;
  fVar19 = afStack_190[0] + *param_5;
  fStack_d4 = fVar21 * param_4;
  afStack_190[0] = 0.0;
  afStack_190[1] = 0.0;
  fStack_d0 = fVar19 * param_4;
  fStack_cc = fVar20 * param_4;
  fStack_c8 = (afStack_190[2] + param_5[2]) * param_4;
  afStack_190[2] = 0.0;
  afStack_190[lVar10] = fVar22;
  uVar6 = *puVar3;
  uVar13 = (ulonglong)uVar6;
  afStack_190[lVar11] = (float)iVar5;
  afStack_190[lVar18] = (float)iVar17;
  fVar19 = fStack_e0;
  uVar4 = uVar6 + 1;
  fStack_c0 = (afStack_190[1] + param_5[1]) * param_4;
  fStack_bc = (afStack_190[2] + param_5[2]) * param_4;
  fStack_c4 = (afStack_190[0] + *param_5) * param_4;
  if (iVar16 < 1) {
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar4);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_e4,fStack_e8);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar4;
      *(ulonglong *)(lVar18 + uVar13 * 0xc) = CONCAT44(fStack_e4,fStack_e8);
      *(float *)(lVar18 + 8 + uVar13 * 0xc) = fStack_e0;
    }
    fVar19 = fStack_c8;
    uVar6 = *puVar3;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar6 + 1);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_cc,fStack_d0);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_cc,fStack_d0);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fStack_c8;
    }
    fVar19 = fStack_d4;
    uVar6 = *puVar3;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar6 + 1);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_d8,fStack_dc);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_d8,fStack_dc);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fStack_d4;
    }
    fVar19 = fStack_e0;
    uVar6 = *puVar3;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar6 + 1);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_e4,fStack_e8);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_e4,fStack_e8);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fStack_e0;
    }
    fVar19 = fStack_bc;
    uVar6 = *puVar3;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar6 + 1);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_c0,fStack_c4);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_c0,fStack_c4);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fStack_bc;
    }
    fVar19 = fStack_c8;
    uVar6 = *puVar3;
    uVar4 = uVar6 + 1;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar4);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_cc,fStack_d0);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
      goto code_r0x0001418683c1;
    }
    uVar1 = CONCAT44(fStack_cc,fStack_d0);
  }
  else {
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar4);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_e4,fStack_e8);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar4;
      *(ulonglong *)(lVar18 + uVar13 * 0xc) = CONCAT44(fStack_e4,fStack_e8);
      *(float *)(lVar18 + 8 + uVar13 * 0xc) = fStack_e0;
    }
    fVar19 = fStack_d4;
    uVar6 = *puVar3;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar6 + 1);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_d8,fStack_dc);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_d8,fStack_dc);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fStack_d4;
    }
    fVar19 = fStack_c8;
    uVar6 = *puVar3;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar6 + 1);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_cc,fStack_d0);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_cc,fStack_d0);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fStack_c8;
    }
    fVar19 = fStack_e0;
    uVar6 = *puVar3;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar6 + 1);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_e4,fStack_e8);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_e4,fStack_e8);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fStack_e0;
    }
    fVar19 = fStack_c8;
    uVar6 = *puVar3;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar6 + 1);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_cc,fStack_d0);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
    }
    else {
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_cc,fStack_d0);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fStack_c8;
    }
    fVar19 = fStack_bc;
    uVar6 = *puVar3;
    uVar4 = uVar6 + 1;
    if (uVar6 == puVar3[1]) {
      FUN_14055c1c0(puVar3,uVar4);
      uVar6 = *puVar3;
      lVar18 = *(longlong *)(puVar3 + 2);
      *puVar3 = uVar6 + 1;
      *(ulonglong *)(lVar18 + (ulonglong)uVar6 * 0xc) = CONCAT44(fStack_c0,fStack_c4);
      *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
      goto code_r0x0001418683c1;
    }
    uVar1 = CONCAT44(fStack_c0,fStack_c4);
  }
  lVar18 = *(longlong *)(puVar3 + 2);
  *puVar3 = uVar4;
  *(undefined8 *)(lVar18 + (ulonglong)uVar6 * 0xc) = uVar1;
  *(float *)(lVar18 + 8 + (ulonglong)uVar6 * 0xc) = fVar19;
code_r0x0001418683c1:
  iStack_174 = iVar12 + uStack_178;
  iVar17 = iStack_108;
  iVar16 = iStack_180;
  iVar9 = iVar15;
code_r0x0001418683d4:
  puStack_1c8 = (undefined *)(ulonglong)uStack_198;
  if (iVar16 <= iStack_174) goto code_r0x0001418683e2;
  goto code_r0x000141867b20;
code_r0x0001418683e2:
  iVar17 = iStack_17c;
code_r0x0001418683e6:
  puStack_1c8 = (undefined *)(ulonglong)uStack_198;
  iStack_160 = iVar9 + 1;
  if (iVar17 <= iStack_160) goto code_r0x0001418683fb;
  goto code_r0x000141867b00;
code_r0x0001418683fb:
  lVar11 = lStack_150;
  iVar9 = iStack_170;
code_r0x000141868408:
  puStack_1c8 = (undefined *)(ulonglong)uStack_198;
  iStack_16c = iStack_16c + 1;
  lVar10 = lStack_130;
  if (aiStack_118[lVar11] <= iStack_16c) goto code_r0x000141868426;
  goto code_r0x000141867800;
code_r0x000141868426:
  lVar18 = lStack_100;
code_r0x00014186842a:
  puStack_1c8 = (undefined *)(ulonglong)uStack_198;
  iStack_170 = iVar9 + 2;
  if (1 < iStack_170) goto code_r0x000141868446;
  goto code_r0x0001418677e0;
code_r0x000141868446:
  lStack_150 = lVar11 + 1;
  iStack_138 = iStack_138 + 1;
  lStack_100 = lVar18 + 4;
  if (2 < lStack_150) {
    if (lStack_168 != 0) {
      FUN_144d5e390(lStack_168,0);
    }
    FUN_14588fce0(uStack_a8 ^ (ulonglong)auStack_1e8);
    return;
  }
  goto code_r0x0001418676e4;
}


