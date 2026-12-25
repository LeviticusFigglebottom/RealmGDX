
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141868565(int param_1,float param_2,undefined8 param_3,longlong param_4)

{
  float fVar1;
  undefined8 uVar2;
  byte bVar3;
  char cVar4;
  uint uVar5;
  int *piVar6;
  uint *puVar7;
  float *pfVar8;
  code *pcVar9;
  float fVar10;
  float fVar11;
  uint uVar12;
  int iVar13;
  int iVar14;
  undefined4 *puVar15;
  ulonglong uVar16;
  int iVar17;
  int in_EDX;
  int iVar18;
  int unaff_EBX;
  int iVar19;
  undefined8 uVar20;
  int *unaff_RBP;
  int iVar21;
  longlong unaff_RDI;
  uint *puVar22;
  int in_R10D;
  int in_R11D;
  longlong lVar23;
  longlong lVar24;
  int *piVar25;
  float fVar26;
  undefined1 auVar27 [16];
  float fVar28;
  float fVar29;
  float fVar30;
  float fVar31;
  float fVar32;
  undefined1 uStack0000000000000000;
  int in_stack_00000050;
  int iStack0000000000000054;
  int iStack0000000000000058;
  undefined8 uStack0000000000000060;
  int in_stack_00000068;
  longlong in_stack_00000070;
  undefined4 uStack0000000000000078;
  
  fVar11 = _DAT_145d9473c;
  fVar10 = _DAT_145937014;
  auVar27 = ZEXT416(_DAT_145dd4194);
  fVar26 = _DAT_145d9e398;
  do {
    iStack0000000000000058 = unaff_EBX;
    if (unaff_EBX < in_R11D) {
      do {
        iVar19 = iStack0000000000000058;
        uStack0000000000000060._0_4_ = in_R10D;
        if (in_R10D < param_1) {
          do {
            uVar12 = (in_EDX * *(int *)(unaff_RDI + 0x158) + iVar19) * *(int *)(unaff_RDI + 0x150) +
                     (int)uStack0000000000000060;
            if (*(uint *)(unaff_RDI + 0x160) <= uVar12) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar12,*(uint *)(unaff_RDI + 0x160));
              FUN_144d5cf00();
              pcVar9 = (code *)swi(3);
              (*pcVar9)();
              return;
            }
            bVar3 = *(byte *)((ulonglong)uVar12 + *(longlong *)(unaff_RDI + 0x168));
            if (bVar3 != 0) {
              lVar23 = (ulonglong)bVar3 * 0x1c;
              if (*(char *)(lVar23 + 0x184 + unaff_RDI) == '\0') {
                uVar12 = (uint)(0.0 < *(float *)(lVar23 + unaff_RDI + 0x180));
              }
              else {
                uVar12 = 2;
              }
              fVar32 = *(float *)(lVar23 + unaff_RDI + 0x180);
              *(ulonglong *)(unaff_RBP + -10) = (ulonglong)uVar12 * 0x60 + param_4;
              in_stack_00000070 = lVar23;
              if (param_2 <= fVar32) {
                iVar19 = 0;
                while (iVar13 = (in_EDX - iVar19) + -1, -1 < iVar13) {
                  uVar12 = (iVar13 * *(int *)(unaff_RDI + 0x158) + iStack0000000000000058) *
                           *(int *)(unaff_RDI + 0x150) + (int)uStack0000000000000060;
                  if (*(uint *)(unaff_RDI + 0x160) <= uVar12) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar12,
                                  *(uint *)(unaff_RDI + 0x160));
                    FUN_144d5cf00();
                    pcVar9 = (code *)swi(3);
                    (*pcVar9)();
                    return;
                  }
                  bVar3 = *(byte *)((ulonglong)uVar12 + *(longlong *)(unaff_RDI + 0x168));
                  if (((bVar3 == 0) ||
                      (*(float *)((ulonglong)bVar3 * 0x1c + 0x180 + unaff_RDI) <= 0.0)) ||
                     (iVar19 = iVar19 + 1, 5 < iVar19)) break;
                }
                fVar26 = (float)(iVar19 + 1) / fVar26;
                fVar32 = fVar10;
                if (fVar26 <= fVar10) {
                  fVar32 = fVar26;
                }
                fVar32 = fVar32 * *(float *)(lVar23 + 0x180 + unaff_RDI);
                iVar19 = iStack0000000000000058;
              }
              piVar25 = (int *)&UNK_14619f2d0;
              *(undefined **)(unaff_RBP + -0x20) = &UNK_14619f2d0;
              do {
                iVar19 = iVar19 + piVar25[2];
                iVar13 = *piVar25 + (int)uStack0000000000000060;
                in_EDX = piVar25[1] + in_EDX;
                in_stack_00000068 = in_EDX;
                if (in_EDX < 0) {
LAB_1418688fd:
                  if ((*(float *)(lVar23 + 0x180 + unaff_RDI) <= 0.0) && (-1 < in_EDX)) {
                    uVar12 = (in_EDX * *(int *)(unaff_RDI + 0x158) + iVar19) *
                             *(int *)(unaff_RDI + 0x150) + iVar13;
                    if (*(uint *)(unaff_RDI + 0x160) <= uVar12) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar12,
                                    *(uint *)(unaff_RDI + 0x160));
                      FUN_144d5cf00();
                      pcVar9 = (code *)swi(3);
                      (*pcVar9)();
                      return;
                    }
                    if (0.0 < *(float *)((ulonglong)
                                         *(byte *)((ulonglong)uVar12 +
                                                  *(longlong *)(unaff_RDI + 0x168)) * 0x1c + 0x180 +
                                        unaff_RDI)) goto LAB_1418689bb;
                  }
                }
                else {
                  if (((-1 < iVar13) && (-1 < iVar19)) &&
                     ((iVar13 < *(int *)(unaff_RDI + 0x150) &&
                      ((in_EDX < *(int *)(unaff_RDI + 0x154) &&
                       (iVar19 < *(int *)(unaff_RDI + 0x158))))))) {
                    uVar12 = (*(int *)(unaff_RDI + 0x158) * in_EDX + iVar19) *
                             *(int *)(unaff_RDI + 0x150) + iVar13;
                    if (*(uint *)(unaff_RDI + 0x160) <= uVar12) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar12,
                                    *(uint *)(unaff_RDI + 0x160));
                      FUN_144d5cf00();
                      pcVar9 = (code *)swi(3);
                      (*pcVar9)();
                      return;
                    }
                    if (*(char *)((ulonglong)uVar12 + *(longlong *)(unaff_RDI + 0x168)) != '\0')
                    goto LAB_1418688fd;
                  }
LAB_1418689bb:
                  iVar14 = *piVar25;
                  lVar23 = 0;
                  uStack0000000000000060._4_4_ = -1;
                  uStack0000000000000078 = -1;
                  iVar21 = -1;
                  if (iVar14 == 0) {
                    uStack0000000000000060._4_4_ = 0;
                    iVar21 = 0;
                  }
                  iVar17 = piVar25[1];
                  if (iVar17 == 0) {
                    puVar15 = (undefined4 *)((longlong)&uStack0000000000000060 + 4);
                    if (-1 < iVar21) {
                      puVar15 = &uStack0000000000000078;
                    }
                    *puVar15 = 1;
                  }
                  iVar21 = piVar25[2];
                  if (iVar21 == 0) {
                    puVar15 = (undefined4 *)((longlong)&uStack0000000000000060 + 4);
                    if (-1 < uStack0000000000000060._4_4_) {
                      puVar15 = &uStack0000000000000078;
                    }
                    *puVar15 = 2;
                  }
                  fVar30 = (float)iVar21;
                  unaff_RBP[-0xc] = 0;
                  unaff_RBP[-0xb] = 0;
                  *(int **)(unaff_RBP + -0x1e) = unaff_RBP + -8;
                  fVar28 = (float)iVar17;
                  fVar26 = (float)iVar14;
                  unaff_RBP[-0xf] = (int)fVar28;
                  unaff_RBP[-0x10] = (int)fVar26;
                  unaff_RBP[-0xe] = (int)fVar30;
                  do {
                    unaff_RBP[0] = 0;
                    unaff_RBP[1] = 0;
                    iVar21 = 0;
                    unaff_RBP[2] = 0;
                    unaff_RBP[4] = 0;
                    unaff_RBP[5] = 0;
                    unaff_RBP[6] = 0;
                    iVar14 = -1;
                    if (piVar25[lVar23 + uStack0000000000000060._4_4_ + 3] != 0) {
                      iVar14 = 1;
                    }
                    unaff_RBP[uStack0000000000000060._4_4_] = iVar14;
                    iVar14 = unaff_RBP[1];
                    iVar17 = -1;
                    if (piVar25[lVar23 + uStack0000000000000078 + 3] != 0) {
                      iVar17 = 1;
                    }
                    unaff_RBP[(longlong)uStack0000000000000078 + 4] = iVar17;
                    iVar18 = unaff_RBP[2] + iVar19;
                    iVar17 = *unaff_RBP + iVar13;
                    iVar14 = iVar14 + in_EDX;
                    if (iVar14 < 0) {
                      iStack0000000000000054 = 1;
                    }
                    else {
                      if ((((-1 < iVar17) && (-1 < iVar18)) &&
                          (iVar17 < *(int *)(unaff_RDI + 0x150))) &&
                         ((iVar14 < *(int *)(unaff_RDI + 0x154) &&
                          (iVar18 < *(int *)(unaff_RDI + 0x158))))) {
                        uVar12 = (iVar14 * *(int *)(unaff_RDI + 0x158) + iVar18) *
                                 *(int *)(unaff_RDI + 0x150) + iVar17;
                        if (*(uint *)(unaff_RDI + 0x160) <= uVar12) {
                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar12,
                                        *(uint *)(unaff_RDI + 0x160));
                          FUN_144d5cf00();
                          pcVar9 = (code *)swi(3);
                          (*pcVar9)();
                          return;
                        }
                        iStack0000000000000054 = 1;
                        if (*(char *)((ulonglong)uVar12 + *(longlong *)(unaff_RDI + 0x168)) != '\0')
                        goto LAB_141868b98;
                      }
                      iStack0000000000000054 = 0;
                    }
LAB_141868b98:
                    iVar14 = unaff_RBP[5] + in_EDX;
                    iVar17 = unaff_RBP[6] + iVar19;
                    iVar18 = iVar13 + unaff_RBP[4];
                    if (iVar14 < 0) {
                      iVar21 = 1;
                    }
                    else if (((-1 < iVar18) && (-1 < iVar17)) &&
                            ((iVar18 < *(int *)(unaff_RDI + 0x150) &&
                             ((iVar14 < *(int *)(unaff_RDI + 0x154) &&
                              (iVar17 < *(int *)(unaff_RDI + 0x158))))))) {
                      uVar12 = (iVar14 * *(int *)(unaff_RDI + 0x158) + iVar17) *
                               *(int *)(unaff_RDI + 0x150) + iVar18;
                      if (*(uint *)(unaff_RDI + 0x160) <= uVar12) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar12,
                                      *(uint *)(unaff_RDI + 0x160));
                        FUN_144d5cf00();
                        pcVar9 = (code *)swi(3);
                        (*pcVar9)();
                        return;
                      }
                      if (*(char *)((ulonglong)uVar12 + *(longlong *)(unaff_RDI + 0x168)) != '\0') {
                        iVar21 = 1;
                      }
                    }
                    iVar18 = unaff_RBP[2] + unaff_RBP[6] + iVar19;
                    iVar14 = *unaff_RBP + unaff_RBP[4] + iVar13;
                    iVar17 = unaff_RBP[1] + unaff_RBP[5] + in_EDX;
                    if (iVar17 < 0) {
                      iVar14 = -1;
                    }
                    else {
                      if ((((-1 < iVar14) && (-1 < iVar18)) &&
                          (iVar14 < *(int *)(unaff_RDI + 0x150))) &&
                         ((iVar17 < *(int *)(unaff_RDI + 0x154) &&
                          (iVar18 < *(int *)(unaff_RDI + 0x158))))) {
                        uVar12 = iVar14 + (iVar17 * *(int *)(unaff_RDI + 0x158) + iVar18) *
                                          *(int *)(unaff_RDI + 0x150);
                        if (*(uint *)(unaff_RDI + 0x160) <= uVar12) {
                          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar12,
                                        *(uint *)(unaff_RDI + 0x160));
                          FUN_144d5cf00();
                          pcVar9 = (code *)swi(3);
                          (*pcVar9)();
                          return;
                        }
                        if (*(char *)((ulonglong)uVar12 + *(longlong *)(unaff_RDI + 0x168)) != '\0')
                        {
                          iVar14 = -1;
                          goto LAB_141868d74;
                        }
                      }
                      iVar14 = 0;
                    }
LAB_141868d74:
                    if ((iStack0000000000000054 == 0) || (iVar21 == 0)) {
                      iVar14 = ((iVar14 - iVar21) - iStack0000000000000054) + 3;
                    }
                    else {
                      iVar14 = 0;
                    }
                    lVar24 = 0;
                    piVar6 = *(int **)(unaff_RBP + -0x1e);
                    piVar25 = *(int **)(unaff_RBP + -0x20);
                    lVar23 = *(longlong *)(unaff_RBP + -0xc) + 3;
                    *(longlong *)(unaff_RBP + -0xc) = lVar23;
                    *piVar6 = iVar14;
                    *(int **)(unaff_RBP + -0x1e) = piVar6 + 1;
                  } while (lVar23 < 0xc);
                  fVar1 = (float)unaff_RBP[-0x1c];
                  puVar7 = *(uint **)(unaff_RBP + -10);
                  uVar12 = *puVar7;
                  fVar29 = (*(float **)(unaff_RBP + 0x58))[2];
                  cVar4 = *(char *)(in_stack_00000070 + 0x184 + unaff_RDI);
                  unaff_RBP[-0x16] =
                       (int)(((float)(int)uStack0000000000000060 + fVar11 +
                             **(float **)(unaff_RBP + 0x58)) * fVar1);
                  unaff_RBP[-0x15] =
                       (int)(((float)iStack0000000000000058 + fVar11 + fVar29) * fVar1);
                  auVar27._0_4_ = auVar27._0_4_ * fVar11 + fVar11;
                  unaff_RBP[-3] = (int)(fVar28 * auVar27._0_4_ + (float)in_stack_00000050 + fVar11);
                  unaff_RBP[-2] =
                       (int)(auVar27._0_4_ * fVar30 + (float)iStack0000000000000058 + fVar11);
                  unaff_RBP[-4] =
                       (int)(fVar26 * auVar27._0_4_ + (float)(int)uStack0000000000000060 + fVar11);
                  if (cVar4 == '\0') {
                    fVar26 = (float)FUN_14186aa40(auVar27._0_8_,unaff_RBP + -4);
                  }
                  else {
                    fVar26 = fVar10;
                  }
                  iVar19 = unaff_RBP[-0xe];
                  piVar25 = piVar25 + 4;
                  uVar2 = *(undefined8 *)(unaff_RBP + -0x10);
                  uVar20 = *(undefined8 *)(unaff_RBP + -0x16);
                  *(int **)(unaff_RBP + -0x1e) = piVar25;
                  unaff_RBP[-0x14] = (int)fVar32;
                  do {
                    fVar28 = fVar10;
                    if (*(char *)(in_stack_00000070 + 0x184 + unaff_RDI) == '\0') {
                      uVar20 = *(undefined8 *)(unaff_RBP + -0x16);
                      fVar28 = *(float *)(&UNK_14619f438 + (longlong)unaff_RBP[lVar24 + -8] * 4);
                    }
                    pfVar8 = *(float **)(unaff_RBP + 0x58);
                    uVar5 = *puVar7;
                    uVar16 = (ulonglong)uVar5;
                    fVar30 = ((float)(piVar25[1] + iStack0000000000000058) + pfVar8[2]) * fVar1;
                    fVar31 = ((float)(piVar25[-1] + (int)uStack0000000000000060) + *pfVar8) * fVar1;
                    fVar29 = ((float)(*piVar25 + in_stack_00000050) + pfVar8[1]) * fVar1;
                    if (uVar5 == puVar7[1]) {
                      FUN_14055c1c0(puVar7);
                      uVar16 = (ulonglong)*puVar7;
                      lVar23 = *(longlong *)(puVar7 + 2);
                      *puVar7 = *puVar7 + 1;
                      *(float *)(lVar23 + uVar16 * 0xc) = fVar31;
                      *(float *)(lVar23 + 4 + uVar16 * 0xc) = fVar29;
                      *(float *)(lVar23 + 8 + uVar16 * 0xc) = fVar30;
                    }
                    else {
                      *puVar7 = uVar5 + 1;
                      lVar23 = *(longlong *)(puVar7 + 2);
                      *(float *)(lVar23 + uVar16 * 0xc) = fVar31;
                      *(float *)(lVar23 + 4 + uVar16 * 0xc) = fVar29;
                      *(float *)(lVar23 + 8 + uVar16 * 0xc) = fVar30;
                    }
                    puVar22 = puVar7 + 4;
                    uVar5 = *puVar22;
                    if (uVar5 == puVar7[5]) {
                      FUN_14055c1c0(puVar22);
                      uVar5 = puVar7[4];
                      lVar23 = *(longlong *)(puVar7 + 6);
                      puVar7[4] = uVar5 + 1;
                      *(undefined8 *)(lVar23 + (ulonglong)uVar5 * 0xc) = uVar2;
                      *(int *)(lVar23 + 8 + (ulonglong)uVar5 * 0xc) = iVar19;
                    }
                    else {
                      *puVar22 = uVar5 + 1;
                      lVar23 = *(longlong *)(puVar7 + 6);
                      *(undefined8 *)(lVar23 + (ulonglong)uVar5 * 0xc) = uVar2;
                      *(int *)(lVar23 + 8 + (ulonglong)uVar5 * 0xc) = iVar19;
                    }
                    fVar30 = fVar28 * *(float *)(in_stack_00000070 + 0x178 + unaff_RDI);
                    fVar29 = fVar28 * *(float *)(in_stack_00000070 + 0x174 + unaff_RDI);
                    fVar28 = fVar28 * *(float *)(in_stack_00000070 + 0x170 + unaff_RDI);
                    uVar5 = puVar7[8];
                    uVar16 = (ulonglong)uVar5;
                    if (uVar5 == puVar7[9]) {
                      FUN_14133f350(puVar7 + 8);
                      lVar23 = *(longlong *)(puVar7 + 10);
                      uVar16 = (ulonglong)puVar7[8];
                      puVar7[8] = puVar7[8] + 1;
                      *(float *)(lVar23 + uVar16 * 0x10) = fVar28;
                      *(float *)(lVar23 + 4 + uVar16 * 0x10) = fVar29;
                      *(float *)(lVar23 + 8 + uVar16 * 0x10) = fVar30;
                      *(float *)(lVar23 + 0xc + uVar16 * 0x10) = fVar26;
                    }
                    else {
                      puVar7[8] = uVar5 + 1;
                      lVar23 = *(longlong *)(puVar7 + 10);
                      *(float *)(lVar23 + uVar16 * 0x10) = fVar28;
                      *(float *)(lVar23 + 4 + uVar16 * 0x10) = fVar29;
                      *(float *)(lVar23 + 8 + uVar16 * 0x10) = fVar30;
                      *(float *)(lVar23 + 0xc + uVar16 * 0x10) = fVar26;
                    }
                    uVar5 = puVar7[0xc];
                    unaff_RBP[-0x13] = *(int *)(in_stack_00000070 + 0x188 + unaff_RDI);
                    if (uVar5 == puVar7[0xd]) {
                      FUN_14027e2f0(puVar7 + 0xc,uVar5 + 1);
                      uVar5 = puVar7[0xc];
                      puVar7[0xc] = uVar5 + 1;
                    }
                    else {
                      puVar7[0xc] = uVar5 + 1;
                    }
                    *(undefined8 *)(*(longlong *)(puVar7 + 0xe) + (ulonglong)uVar5 * 8) =
                         *(undefined8 *)(unaff_RBP + -0x14);
                    uVar5 = puVar7[0x10];
                    if (uVar5 == puVar7[0x11]) {
                      FUN_14027e2f0(puVar7 + 0x10,uVar5 + 1);
                      uVar5 = puVar7[0x10];
                      puVar7[0x10] = uVar5 + 1;
                    }
                    else {
                      puVar7[0x10] = uVar5 + 1;
                    }
                    lVar24 = lVar24 + 1;
                    *(undefined8 *)(*(longlong *)(puVar7 + 0x12) + (ulonglong)uVar5 * 8) = uVar20;
                    piVar25 = (int *)(*(longlong *)(unaff_RBP + -0x1e) + 0xc);
                    *(int **)(unaff_RBP + -0x1e) = piVar25;
                  } while (lVar24 < 4);
                  iVar19 = uVar12 + 1;
                  iVar13 = uVar12 + 3;
                  iVar14 = uVar12 + 2;
                  if (unaff_RBP[-7] + unaff_RBP[-5] < unaff_RBP[-6] + unaff_RBP[-8]) {
                    unaff_RBP[8] = uVar12;
                    piVar25 = unaff_RBP + 8;
                    unaff_RBP[9] = iVar14;
                    unaff_RBP[10] = iVar19;
                    unaff_RBP[0xb] = uVar12;
                    unaff_RBP[0xc] = iVar13;
                    unaff_RBP[0xd] = iVar14;
                    do {
                      uVar12 = puVar7[0x14];
                      iVar19 = *piVar25;
                      if (uVar12 == puVar7[0x15]) {
                        FUN_1401b2620(puVar7 + 0x14,uVar12 + 1);
                        uVar12 = puVar7[0x14];
                        puVar7[0x14] = uVar12 + 1;
                      }
                      else {
                        puVar7[0x14] = uVar12 + 1;
                      }
                      piVar25 = piVar25 + 1;
                      *(int *)(*(longlong *)(puVar7 + 0x16) + (ulonglong)uVar12 * 4) = iVar19;
                    } while (piVar25 != unaff_RBP + 0xe);
                  }
                  else {
                    unaff_RBP[0xe] = iVar19;
                    piVar25 = unaff_RBP + 0xe;
                    unaff_RBP[0xf] = iVar13;
                    unaff_RBP[0x10] = iVar14;
                    unaff_RBP[0x11] = iVar19;
                    unaff_RBP[0x12] = uVar12;
                    unaff_RBP[0x13] = iVar13;
                    do {
                      uVar12 = puVar7[0x14];
                      iVar19 = *piVar25;
                      if (uVar12 == puVar7[0x15]) {
                        FUN_1401b2620(puVar7 + 0x14,uVar12 + 1);
                        uVar12 = puVar7[0x14];
                        puVar7[0x14] = uVar12 + 1;
                      }
                      else {
                        puVar7[0x14] = uVar12 + 1;
                      }
                      piVar25 = piVar25 + 1;
                      *(int *)(*(longlong *)(puVar7 + 0x16) + (ulonglong)uVar12 * 4) = iVar19;
                    } while (piVar25 != unaff_RBP + 0x14);
                  }
                  piVar25 = *(int **)(unaff_RBP + -0x20);
                  auVar27 = ZEXT416(_DAT_145dd4194);
                  lVar23 = in_stack_00000070;
                }
                piVar25 = piVar25 + 0xf;
                *(int **)(unaff_RBP + -0x20) = piVar25;
                in_EDX = in_stack_00000050;
                iVar19 = iStack0000000000000058;
              } while (piVar25 != (int *)&UNK_14619f438);
              fVar26 = _DAT_145d9e398;
            }
            param_1 = unaff_RBP[-0x1b];
            uStack0000000000000060._0_4_ = (int)uStack0000000000000060 + 1;
            param_4 = *(longlong *)(unaff_RBP + -0x12);
            param_2 = _DAT_145e72bc4;
            in_EDX = in_stack_00000050;
          } while ((int)uStack0000000000000060 < param_1);
          in_R10D = unaff_RBP[-0x1a];
          in_R11D = unaff_RBP[-0x19];
        }
        iStack0000000000000058 = iVar19 + 1;
      } while (iStack0000000000000058 < in_R11D);
      unaff_EBX = unaff_RBP[-0x18];
    }
    in_stack_00000050 = in_EDX + 1;
    in_EDX = in_stack_00000050;
    if (*(int *)(unaff_RDI + 0x154) <= in_stack_00000050) {
      FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x14) ^ (ulonglong)&uStack0000000000000000);
      return;
    }
  } while( true );
}


