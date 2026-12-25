
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_14185a0e0(float param_1,undefined8 param_2,longlong param_3)

{
  float fVar1;
  bool bVar2;
  code *pcVar3;
  float fVar4;
  float in_EAX;
  int iVar5;
  float fVar6;
  longlong lVar7;
  undefined8 uVar8;
  float fVar9;
  int iVar10;
  ulonglong uVar11;
  ulonglong uVar12;
  float *pfVar13;
  float unaff_EBX;
  float *unaff_RBP;
  int iVar14;
  int iVar15;
  uint uVar16;
  ulonglong unaff_R12;
  float unaff_R13D;
  int iVar17;
  float unaff_R14D;
  float fVar18;
  float fVar19;
  float fVar20;
  float fVar21;
  float fVar22;
  float fVar23;
  float fVar24;
  float unaff_XMM12_Da;
  float fStack0000000000000050;
  longlong in_stack_00000058;
  longlong lStack0000000000000060;
  longlong lStack0000000000000068;
  float in_stack_00000070;
  
  if ((int)in_EAX < (int)param_1) {
    in_EAX = param_1;
  }
  unaff_RBP[0xca] = in_EAX;
  *(ulonglong *)(unaff_RBP + -0x20) = unaff_R12;
  fStack0000000000000050 = 0.0;
  unaff_RBP[10] = 0.0;
  unaff_RBP[0xb] = 0.0;
  unaff_RBP[0xc] = 0.0;
  unaff_RBP[0xd] = 0.0;
  unaff_RBP[0xc4] = 0.0;
  unaff_RBP[8] = 0.0;
  unaff_RBP[9] = 0.0;
  if (unaff_R13D == 0.0) {
    unaff_R13D = 0.0;
    unaff_RBP[-0x1c] = 0.0;
    unaff_RBP[-0x1b] = 0.0;
    in_stack_00000070 = 0.0;
    uVar11 = unaff_R12;
  }
  else {
    FUN_14027e2f0((longlong)register0x00000020 + 0x78,unaff_R13D);
    FUN_1458e1290(*(longlong *)(unaff_RBP + -0x20) + (unaff_R12 & 0xffffffff) * 8,0,
                  (ulonglong)(uint)((int)unaff_R13D - (int)unaff_R12) << 3);
    fStack0000000000000050 = unaff_R13D;
    FUN_14027e2f0(unaff_RBP + 10,unaff_R13D);
    FUN_1458e1290(*(longlong *)(unaff_RBP + 0xc) + (ulonglong)(uint)unaff_RBP[10] * 8,0,
                  (ulonglong)(uint)((int)unaff_R13D - (int)unaff_RBP[10]) << 3);
    uVar11 = 2;
    if (2 < (uint)unaff_R13D) {
      uVar11 = (ulonglong)(uint)unaff_R13D;
    }
    lVar7 = FUN_144d5e4c0(0,uVar11 << 2,0);
    *(longlong *)(unaff_RBP + -0x1c) = lVar7;
    if (lVar7 == 0) {
      FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      uVar8 = (*pcVar3)();
      return uVar8;
    }
    unaff_RBP[0xc4] = unaff_R13D;
    uVar11 = 2;
    if (2 < (uint)unaff_R13D) {
      uVar11 = (ulonglong)(uint)unaff_R13D;
    }
    lVar7 = FUN_144d5e4c0(0,uVar11 << 2,0);
    *(longlong *)(unaff_RBP + 8) = lVar7;
    if (lVar7 == 0) {
      FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      uVar8 = (*pcVar3)();
      return uVar8;
    }
    param_3 = in_stack_00000058;
    uVar11 = (ulonglong)(uint)unaff_R13D;
  }
  fVar4 = _DAT_145d947c4;
  fVar22 = _DAT_145d9473c;
  fVar6 = _DAT_145937014;
  fVar24 = (float)uVar11;
  if (0 < (int)unaff_R14D) {
    do {
      iVar15 = 0;
      iVar14 = (int)unaff_R12;
      if (0 < (int)unaff_EBX) {
        fVar9 = -NAN;
        iVar10 = iVar14 * (int)unaff_EBX;
        unaff_RBP[-0x1d] = -NAN;
        do {
          fVar19 = (float)(iVar10 + iVar15);
          lStack0000000000000068 = 0;
          fVar23 = *(float *)(param_3 + (longlong)(int)fVar19 * 4);
          if (0.0 <= fVar23) {
            fVar18 = fVar4;
            if (iVar14 + 1 < (int)unaff_R14D) {
              fVar18 = *(float *)(param_3 + (longlong)((iVar14 + 1) * (int)unaff_EBX + iVar15) * 4);
            }
            iVar5 = iVar14 + -1;
            if (fVar18 < 0.0) {
              fVar18 = fVar23;
            }
            fVar20 = fVar4;
            if ((-1 < iVar5) && (iVar5 < (int)unaff_R14D)) {
              fVar20 = *(float *)(param_3 + (longlong)(iVar5 * (int)unaff_EBX + iVar15) * 4);
            }
            if (fVar20 < 0.0) {
              fVar20 = fVar23;
            }
            fVar21 = fVar4;
            if ((-1 < (int)fVar9 + 2) && (iVar15 + 1 < (int)unaff_EBX)) {
              fVar21 = *(float *)(param_3 + (longlong)(iVar15 + 1 + iVar10) * 4);
            }
            iVar5 = iVar15 + -1;
            if (fVar21 < 0.0) {
              fVar21 = fVar23;
            }
            fVar9 = fVar4;
            if ((-1 < iVar5) && (iVar5 < (int)unaff_EBX)) {
              fVar9 = *(float *)(param_3 + (longlong)(iVar5 + iVar10) * 4);
            }
            if (fVar9 < 0.0) {
              fVar9 = fVar23;
            }
            lStack0000000000000068 = CONCAT44((fVar20 - fVar18) * fVar22,(fVar9 - fVar21) * fVar22);
          }
          if ((uint)fVar24 <= (uint)fVar19) {
            FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar19,uVar11 & 0xffffffff);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            uVar8 = (*pcVar3)();
            return uVar8;
          }
          *(longlong *)(*(longlong *)(unaff_RBP + -0x20) + (ulonglong)(uint)fVar19 * 8) =
               lStack0000000000000068;
          if (fVar23 < 0.0) {
            fVar23 = 0.0;
          }
          else {
            fVar23 = fVar6;
          }
          if ((uint)unaff_R13D <= (uint)fVar19) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,fVar19,unaff_R13D);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            uVar8 = (*pcVar3)();
            return uVar8;
          }
          iVar15 = iVar15 + 1;
          fVar9 = (float)((int)unaff_RBP[-0x1d] + 1);
          *(float *)(*(longlong *)(unaff_RBP + -0x1c) + (ulonglong)(uint)fVar19 * 4) = fVar23;
          unaff_RBP[-0x1d] = fVar9;
          param_3 = in_stack_00000058;
        } while (iVar15 < (int)unaff_EBX);
      }
      unaff_R12 = (ulonglong)(iVar14 + 1U);
      param_3 = in_stack_00000058;
    } while ((int)(iVar14 + 1U) < (int)unaff_R14D);
  }
  lStack0000000000000068 = 2;
  do {
    iVar15 = 0;
    if (0 < (int)unaff_R14D) {
      do {
        iVar14 = -8;
        lStack0000000000000060 = 0;
        fVar22 = 0.0;
        fVar9 = 0.0;
        fVar23 = 0.0;
        if (-8 < (int)unaff_EBX) {
          do {
            if (iVar14 + 8 < (int)unaff_EBX) {
              fVar19 = (float)(iVar15 * (int)unaff_EBX + 8 + iVar14);
              uVar12 = (ulonglong)(uint)fVar19;
              if ((uint)fVar24 <= (uint)fVar19) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar19,uVar11 & 0xffffffff);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
              fVar9 = fVar9 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
              lStack0000000000000060 = CONCAT44(fVar9,fVar22);
              if ((uint)unaff_R13D <= (uint)fVar19) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,unaff_R13D);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar23 = fVar23 + *(float *)(*(longlong *)(unaff_RBP + -0x1c) + uVar12 * 4);
            }
            if (iVar14 + -9 < 0) {
              if (-1 < iVar14) goto LAB_14185a768;
            }
            else {
              fVar19 = (float)(iVar15 * (int)unaff_EBX + -9 + iVar14);
              uVar12 = (ulonglong)(uint)fVar19;
              if ((uint)fVar24 <= (uint)fVar19) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar19,uVar11 & 0xffffffff);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar22 = fVar22 - *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
              fVar9 = fVar9 - *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
              lStack0000000000000060 = CONCAT44(fVar9,fVar22);
              if ((uint)unaff_R13D <= (uint)fVar19) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,unaff_R13D);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar23 = fVar23 - *(float *)(*(longlong *)(unaff_RBP + -0x1c) + uVar12 * 4);
LAB_14185a768:
              fVar19 = (float)(iVar15 * (int)unaff_EBX + iVar14);
              uVar12 = (ulonglong)(uint)fVar19;
              if ((uint)fStack0000000000000050 <= (uint)fVar19) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar19,fStack0000000000000050);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              *(longlong *)(*(longlong *)(unaff_RBP + 0xc) + uVar12 * 8) = lStack0000000000000060;
              if ((uint)unaff_RBP[0xc4] <= (uint)fVar19) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,unaff_RBP[0xc4]);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              *(float *)(*(longlong *)(unaff_RBP + 8) + uVar12 * 4) = fVar23;
            }
            iVar14 = iVar14 + 1;
          } while (iVar14 < (int)unaff_EBX);
          unaff_R14D = unaff_RBP[0xc2];
        }
        iVar15 = iVar15 + 1;
      } while (iVar15 < (int)unaff_R14D);
    }
    iVar15 = 0;
    if (0 < (int)unaff_EBX) {
      do {
        iVar14 = -8;
        fVar9 = 0.0;
        fVar23 = 0.0;
        fVar22 = 0.0;
        if (-8 < (int)unaff_R14D) {
          do {
            if (iVar14 + 8 < (int)unaff_R14D) {
              fVar18 = (float)((iVar14 + 8) * (int)unaff_EBX + iVar15);
              uVar12 = (ulonglong)(uint)fVar18;
              if ((uint)fStack0000000000000050 <= (uint)fVar18) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar18,fStack0000000000000050);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar19 = unaff_RBP[0xc4];
              fVar9 = fVar9 + *(float *)(*(longlong *)(unaff_RBP + 0xc) + uVar12 * 8);
              fVar23 = fVar23 + *(float *)(*(longlong *)(unaff_RBP + 0xc) + 4 + uVar12 * 8);
              if ((uint)fVar19 <= (uint)fVar18) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,fVar19);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + 8) + uVar12 * 4);
            }
            else {
              fVar19 = unaff_RBP[0xc4];
            }
            if (-1 < iVar14 + -9) {
              fVar18 = (float)((iVar14 + -9) * (int)unaff_EBX + iVar15);
              uVar12 = (ulonglong)(uint)fVar18;
              if ((uint)fStack0000000000000050 <= (uint)fVar18) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar18,fStack0000000000000050);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar9 = fVar9 - *(float *)(*(longlong *)(unaff_RBP + 0xc) + uVar12 * 8);
              fVar23 = fVar23 - *(float *)(*(longlong *)(unaff_RBP + 0xc) + 4 + uVar12 * 8);
              if ((uint)fVar19 <= (uint)fVar18) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,fVar19);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar22 = fVar22 - *(float *)(*(longlong *)(unaff_RBP + 8) + uVar12 * 4);
            }
            if (-1 < iVar14) {
              fVar19 = (float)(iVar14 * (int)unaff_EBX + iVar15);
              bVar2 = *(float *)(in_stack_00000058 + (longlong)(int)fVar19 * 4) < 0.0;
              if ((bVar2) || (fVar22 <= 0.0)) {
                unaff_RBP[-0x1a] = 0.0;
                unaff_RBP[-0x19] = 0.0;
                uVar8 = *(undefined8 *)(unaff_RBP + -0x1a);
              }
              else {
                unaff_RBP[0xf] = fVar23 / fVar22;
                unaff_RBP[0xe] = fVar9 / fVar22;
                uVar8 = *(undefined8 *)(unaff_RBP + 0xe);
              }
              uVar12 = (ulonglong)(uint)fVar19;
              if ((uint)fVar24 <= (uint)fVar19) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar19,uVar11 & 0xffffffff);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              *(undefined8 *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8) = uVar8;
              if (bVar2) {
                fVar19 = 0.0;
              }
              else {
                fVar19 = fVar6;
              }
              if ((uint)in_stack_00000070 <= (uint)(iVar14 * (int)unaff_EBX + iVar15)) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,in_stack_00000070);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              *(float *)(*(longlong *)(unaff_RBP + -0x1c) + uVar12 * 4) = fVar19;
            }
            unaff_R14D = unaff_RBP[0xc2];
            iVar14 = iVar14 + 1;
          } while (iVar14 < (int)unaff_R14D);
        }
        iVar15 = iVar15 + 1;
      } while (iVar15 < (int)unaff_EBX);
    }
    fVar22 = _DAT_145d947ac;
    lStack0000000000000068 = lStack0000000000000068 + -1;
    unaff_R13D = in_stack_00000070;
  } while (lStack0000000000000068 != 0);
  fVar9 = unaff_RBP[0xc2];
  unaff_RBP[-0x1d] = 0.0;
  fVar19 = (float)((int)fVar9 * (int)unaff_EBX);
  lStack0000000000000060 = 0;
  fVar23 = 0.0;
  if (fVar19 != 0.0) {
    uVar12 = 2;
    if (2 < (uint)fVar19) {
      uVar12 = (ulonglong)(uint)fVar19;
    }
    lStack0000000000000060 = FUN_144d5e4c0(0,uVar12 << 2,0);
    if (lStack0000000000000060 == 0) {
      FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      uVar8 = (*pcVar3)();
      return uVar8;
    }
    unaff_RBP[-0x1d] = fVar19;
    fVar23 = fVar19;
  }
  uVar12 = 0;
  if (0 < (int)fVar9 * (int)unaff_EBX) {
    lVar7 = 0;
    do {
      if (0.0 < *(float *)(lVar7 + in_stack_00000058) ||
          *(float *)(lVar7 + in_stack_00000058) == 0.0) {
        fVar19 = fVar22;
      }
      else {
        fVar19 = 0.0;
      }
      if ((uint)fVar23 <= (uint)(float)uVar12) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,fVar23);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        uVar8 = (*pcVar3)();
        return uVar8;
      }
      *(float *)(lStack0000000000000060 + uVar12 * 4) = fVar19;
      lVar7 = lVar7 + 4;
      uVar16 = (int)(float)uVar12 + 1;
      uVar12 = (ulonglong)uVar16;
    } while ((int)uVar16 < (int)unaff_EBX * (int)fVar9);
    unaff_EBX = unaff_RBP[-0x1e];
    fVar9 = unaff_RBP[0xc2];
  }
  fVar18 = _DAT_14619f2c0;
  fVar19 = 0.0;
  unaff_RBP[0xc4] = 0.0;
  if (0 < (int)fVar9) {
    do {
      iVar15 = 0;
      if (0 < (int)unaff_EBX) {
        fVar19 = unaff_RBP[0xc4];
        fVar9 = (float)((int)unaff_EBX * (int)fVar19);
        unaff_RBP[-0x1e] = fVar9;
        do {
          fVar9 = (float)(iVar15 + (int)fVar9);
          uVar12 = (ulonglong)(uint)fVar9;
          if ((uint)fVar23 <= (uint)fVar9) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,fVar9,fVar23);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            uVar8 = (*pcVar3)();
            return uVar8;
          }
          if (iVar15 != 0) {
            fVar9 = (float)((int)fVar9 - 1);
            if ((uint)fVar23 <= (uint)fVar9) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              uVar8 = (*pcVar3)();
              return uVar8;
            }
            fVar20 = *(float *)(lStack0000000000000060 + uVar12 * 4);
            fVar9 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4) + fVar6;
            if (fVar9 <= fVar20) {
              fVar20 = fVar9;
            }
            *(float *)(lStack0000000000000060 + uVar12 * 4) = fVar20;
          }
          if (fVar19 != 0.0) {
            iVar14 = ((int)fVar19 + -1) * (int)unaff_EBX;
            fVar9 = (float)(iVar14 + iVar15);
            if ((uint)fVar23 <= (uint)fVar9) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              uVar8 = (*pcVar3)();
              return uVar8;
            }
            fVar20 = *(float *)(lStack0000000000000060 + uVar12 * 4);
            fVar21 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4) + fVar6;
            if (fVar21 <= fVar20) {
              fVar20 = fVar21;
            }
            *(float *)(lStack0000000000000060 + uVar12 * 4) = fVar20;
            if (iVar15 != 0) {
              fVar9 = (float)((int)fVar9 - 1);
              if ((uint)fVar23 <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar20 = *(float *)(lStack0000000000000060 + uVar12 * 4);
              fVar9 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4) + fVar18;
              if (fVar9 <= fVar20) {
                fVar20 = fVar9;
              }
              *(float *)(lStack0000000000000060 + uVar12 * 4) = fVar20;
            }
            if (iVar15 < (int)unaff_EBX + -1) {
              fVar9 = (float)(iVar15 + 1 + iVar14);
              if ((uint)fVar23 <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar20 = *(float *)(lStack0000000000000060 + uVar12 * 4);
              fVar9 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4) + fVar18;
              if (fVar9 <= fVar20) {
                fVar20 = fVar9;
              }
              *(float *)(lStack0000000000000060 + uVar12 * 4) = fVar20;
            }
          }
          fVar9 = unaff_RBP[-0x1e];
          iVar15 = iVar15 + 1;
        } while (iVar15 < (int)unaff_EBX);
        fVar9 = unaff_RBP[0xc2];
        fVar19 = unaff_RBP[0xc4];
      }
      fVar19 = (float)((int)fVar19 + 1);
      unaff_RBP[0xc4] = fVar19;
    } while ((int)fVar19 < (int)fVar9);
  }
  in_stack_00000070 = (float)((int)fVar9 + -1);
  if (-1 < (int)in_stack_00000070) {
    fStack0000000000000050 = fVar9;
    do {
      uVar16 = (int)unaff_EBX - 1;
      if (-1 < (int)uVar16) {
        unaff_RBP[-0x1e] = (float)((int)unaff_EBX * (int)in_stack_00000070);
        fVar9 = (float)((int)fVar9 + -1);
        fVar19 = unaff_RBP[-0x1e];
        unaff_RBP[0xc4] = fVar9;
        do {
          fVar20 = (float)(uVar16 + (int)fVar19);
          uVar12 = (ulonglong)(uint)fVar20;
          if ((uint)fVar23 <= (uint)fVar20) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,fVar20,fVar23);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            uVar8 = (*pcVar3)();
            return uVar8;
          }
          if (uVar16 < (int)unaff_EBX - 1U) {
            fVar20 = (float)((int)fVar20 + 1);
            if ((uint)fVar23 <= (uint)fVar20) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar20,fVar23);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              uVar8 = (*pcVar3)();
              return uVar8;
            }
            fVar9 = unaff_RBP[0xc4];
            fVar21 = *(float *)(lStack0000000000000060 + uVar12 * 4);
            fVar20 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar20 * 4) + fVar6;
            if (fVar20 <= fVar21) {
              fVar21 = fVar20;
            }
            *(float *)(lStack0000000000000060 + uVar12 * 4) = fVar21;
          }
          if ((int)in_stack_00000070 < (int)fVar9) {
            fVar9 = (float)(uVar16 + (int)fStack0000000000000050 * (int)unaff_EBX);
            if ((uint)fVar23 <= (uint)fVar9) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              uVar8 = (*pcVar3)();
              return uVar8;
            }
            fVar20 = *(float *)(lStack0000000000000060 + uVar12 * 4);
            fVar21 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4) + fVar6;
            if (fVar21 <= fVar20) {
              fVar20 = fVar21;
            }
            *(float *)(lStack0000000000000060 + uVar12 * 4) = fVar20;
            if (uVar16 < (int)unaff_EBX - 1U) {
              fVar9 = (float)((int)fVar9 + 1);
              if ((uint)fVar23 <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar20 = *(float *)(lStack0000000000000060 + uVar12 * 4);
              fVar9 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4) + fVar18;
              if (fVar9 <= fVar20) {
                fVar20 = fVar9;
              }
              *(float *)(lStack0000000000000060 + uVar12 * 4) = fVar20;
            }
            if (uVar16 != 0) {
              fVar9 = (float)((uVar16 - 1) + (int)fStack0000000000000050 * (int)unaff_EBX);
              if ((uint)fVar23 <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                uVar8 = (*pcVar3)();
                return uVar8;
              }
              fVar20 = *(float *)(lStack0000000000000060 + uVar12 * 4);
              fVar9 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4) + fVar18;
              if (fVar9 <= fVar20) {
                fVar20 = fVar9;
              }
              *(float *)(lStack0000000000000060 + uVar12 * 4) = fVar20;
            }
            fVar9 = unaff_RBP[0xc4];
          }
          uVar16 = uVar16 - 1;
        } while (-1 < (int)uVar16);
        fVar9 = unaff_RBP[0xc2];
      }
      in_stack_00000070 = (float)((int)in_stack_00000070 + -1);
      fStack0000000000000050 = (float)((int)fStack0000000000000050 + -1);
    } while (-1 < (int)in_stack_00000070);
  }
  unaff_RBP[-0x18] = 0.0;
  unaff_RBP[-0x17] = 0.0;
  unaff_RBP[-0x16] = 0.0;
  unaff_RBP[-0x15] = 0.0;
  unaff_RBP[-0x14] = 0.0;
  unaff_RBP[-0x13] = 0.0;
  unaff_RBP[-0x12] = 0.0;
  unaff_RBP[-0x11] = 0.0;
  unaff_RBP[-0x10] = 0.0;
  unaff_RBP[-0xf] = 0.0;
  unaff_RBP[-0xe] = 0.0;
  unaff_RBP[-0xd] = 0.0;
  unaff_RBP[-0xc] = 0.0;
  unaff_RBP[-0xb] = 0.0;
  unaff_RBP[-10] = 0.0;
  unaff_RBP[-9] = 0.0;
  unaff_RBP[-8] = 0.0;
  unaff_RBP[-7] = 0.0;
  unaff_RBP[-6] = 0.0;
  unaff_RBP[-5] = 0.0;
  unaff_RBP[-4] = 0.0;
  unaff_RBP[-3] = 0.0;
  unaff_RBP[-2] = 0.0;
  unaff_RBP[-1] = 0.0;
  unaff_RBP[0x78] = 0.0;
  unaff_RBP[0x79] = 0.0;
  unaff_RBP[0x7a] = 0.0;
  unaff_RBP[0x7b] = 0.0;
  unaff_RBP[0x7c] = 0.0;
  unaff_RBP[0x7d] = 0.0;
  unaff_RBP[0x7e] = 0.0;
  unaff_RBP[0x7f] = 0.0;
  unaff_RBP[0x80] = 0.0;
  unaff_RBP[0x81] = 0.0;
  unaff_RBP[0x82] = 0.0;
  unaff_RBP[0x83] = 0.0;
  unaff_RBP[0x84] = 0.0;
  unaff_RBP[0x85] = 0.0;
  unaff_RBP[0x86] = 0.0;
  unaff_RBP[0x87] = 0.0;
  unaff_RBP[0x88] = 0.0;
  unaff_RBP[0x89] = 0.0;
  unaff_RBP[0x8a] = 0.0;
  unaff_RBP[0x8b] = 0.0;
  unaff_RBP[0x8c] = 0.0;
  unaff_RBP[0x8d] = 0.0;
  unaff_RBP[0x8e] = 0.0;
  unaff_RBP[0x8f] = 0.0;
  fStack0000000000000050 = 0.0;
  if (0 < (int)fVar9) {
    do {
      in_stack_00000070 = 0.0;
      iVar15 = (int)fStack0000000000000050;
      if (0 < (int)unaff_EBX) {
        fVar6 = (float)((int)unaff_EBX * (int)fStack0000000000000050);
        unaff_RBP[-0x1e] = fVar6;
        do {
          iVar14 = (int)in_stack_00000070;
          iVar10 = (int)in_stack_00000070 + 1;
          fVar19 = *(float *)(in_stack_00000058 +
                             (longlong)((int)fVar6 + (int)in_stack_00000070) * 4);
          if (0.0 <= fVar19) {
            lVar7 = 1;
            unaff_RBP[0xc4] = 1.4013e-45;
            fVar20 = 1.4013e-45;
            fVar18 = 1.4013e-45;
            if (iVar10 < (int)unaff_EBX) {
              pfVar13 = (float *)(in_stack_00000058 +
                                 ((longlong)((int)fVar6 + (int)in_stack_00000070) + 1) * 4);
              do {
                fVar18 = fVar20;
                if (((int)unaff_RBP[0xca] <= lVar7) || (*pfVar13 != fVar19)) break;
                fVar20 = (float)((int)fVar20 + 1);
                iVar10 = iVar10 + 1;
                lVar7 = lVar7 + 1;
                pfVar13 = pfVar13 + 1;
                fVar18 = fVar20;
              } while (iVar10 < (int)unaff_EBX);
              unaff_RBP[0xc4] = fVar18;
            }
            pfVar13 = *(float **)(unaff_RBP + 200);
            iVar5 = (int)fVar18 + (int)in_stack_00000070;
            iVar10 = iVar15 + 1;
            unaff_RBP[0x6e] = 0.0;
            unaff_RBP[0x6f] = 1.0;
            unaff_RBP[0x70] = 0.0;
            unaff_RBP[0x10] = (float)iVar5;
            unaff_RBP[0x11] = (float)iVar10;
            unaff_RBP[0x13] = (float)iVar15;
            unaff_RBP[0x12] = (float)(int)in_stack_00000070;
            fVar6 = pfVar13[1];
            fVar18 = pfVar13[2];
            unaff_RBP[0x71] = ((float)iVar5 + *pfVar13) * unaff_XMM12_Da;
            unaff_RBP[0x72] = (fVar19 + fVar6) * unaff_XMM12_Da;
            fVar6 = pfVar13[1];
            unaff_RBP[0x74] = ((float)iVar5 + *pfVar13) * unaff_XMM12_Da;
            unaff_RBP[0x73] = ((float)iVar15 + fVar18) * unaff_XMM12_Da;
            unaff_RBP[0x75] = (fVar19 + fVar6) * unaff_XMM12_Da;
            fVar6 = pfVar13[1];
            fVar18 = pfVar13[2];
            unaff_RBP[0x2d] = (fVar19 + pfVar13[1]) * unaff_XMM12_Da;
            fVar20 = pfVar13[2];
            unaff_RBP[0x2c] = ((float)(int)in_stack_00000070 + *pfVar13) * unaff_XMM12_Da;
            fVar21 = pfVar13[2];
            unaff_RBP[0x2f] = ((float)(int)in_stack_00000070 + *pfVar13) * unaff_XMM12_Da;
            unaff_RBP[0x76] = ((float)iVar10 + fVar20) * unaff_XMM12_Da;
            unaff_RBP[0x2e] = ((float)iVar10 + fVar18) * unaff_XMM12_Da;
            unaff_RBP[0x30] = (fVar19 + fVar6) * unaff_XMM12_Da;
            unaff_RBP[0x31] = ((float)iVar15 + fVar21) * unaff_XMM12_Da;
            FUN_14185e1f0(unaff_RBP + -0x18,unaff_RBP + 0x2f,unaff_RBP + 0x2c,unaff_RBP + 0x74,
                          unaff_RBP + 0x71);
            iVar10 = (int)in_stack_00000070 + -1;
            lStack0000000000000068 = 2;
            iVar15 = iVar15 + -1;
            fVar6 = fVar22;
            do {
              if ((((iVar10 < 0) || (iVar15 < 0)) || ((int)unaff_EBX <= iVar10)) ||
                 ((int)fVar9 <= iVar15)) {
                fVar19 = 0.0;
              }
              else {
                fVar19 = (float)(iVar15 * (int)unaff_EBX + iVar10);
                if ((uint)fVar23 <= (uint)fVar19) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar19,fVar23);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                fVar19 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar19 * 4);
              }
              if (fVar19 <= fVar6) {
                fVar6 = fVar19;
              }
              if ((((int)in_stack_00000070 < 0) || (iVar15 < 0)) ||
                 (((int)unaff_EBX <= (int)in_stack_00000070 || ((int)fVar9 <= iVar15)))) {
                fVar19 = 0.0;
              }
              else {
                fVar19 = (float)(iVar15 * (int)unaff_EBX + (int)in_stack_00000070);
                if ((uint)fVar23 <= (uint)fVar19) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar19,fVar23);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                fVar19 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar19 * 4);
              }
              iVar15 = iVar15 + 1;
              if (fVar19 <= fVar6) {
                fVar6 = fVar19;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar19 = unaff_RBP[-8];
            uVar12 = (ulonglong)(uint)fVar19;
            if (fVar6 <= 0.0) {
              fVar6 = 0.0;
            }
            if (fVar19 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar19 + 1);
              lVar7 = *(longlong *)(unaff_RBP + -6);
              uVar12 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar7 + uVar12 * 0x10) = fVar6 / fVar22;
              *(undefined8 *)(lVar7 + 4 + uVar12 * 0x10) = 0;
              *(undefined4 *)(lVar7 + 0xc + uVar12 * 0x10) = 0x3f800000;
            }
            else {
              lVar7 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar19 + 1);
              *(float *)(lVar7 + uVar12 * 0x10) = fVar6 / fVar22;
              *(undefined8 *)(lVar7 + 4 + uVar12 * 0x10) = 0;
              *(undefined4 *)(lVar7 + 0xc + uVar12 * 0x10) = 0x3f800000;
            }
            iVar10 = (int)in_stack_00000070 + -1;
            lStack0000000000000068 = 2;
            fVar6 = fVar22;
            iVar15 = (int)fStack0000000000000050;
            do {
              if (((iVar10 < 0) || (iVar15 < 0)) ||
                 (((int)unaff_EBX <= iVar10 || ((int)fVar9 <= iVar15)))) {
                fVar19 = 0.0;
              }
              else {
                fVar19 = (float)(iVar15 * (int)unaff_EBX + iVar10);
                if ((uint)fVar23 <= (uint)fVar19) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar19,fVar23);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                fVar19 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar19 * 4);
              }
              if (fVar19 <= fVar6) {
                fVar6 = fVar19;
              }
              if (((((int)in_stack_00000070 < 0) || (iVar15 < 0)) ||
                  ((int)unaff_EBX <= (int)in_stack_00000070)) || ((int)fVar9 <= iVar15)) {
                fVar19 = 0.0;
              }
              else {
                fVar19 = (float)(iVar15 * (int)unaff_EBX + (int)in_stack_00000070);
                if ((uint)fVar23 <= (uint)fVar19) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar19,fVar23);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                fVar19 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar19 * 4);
              }
              iVar15 = iVar15 + 1;
              if (fVar19 <= fVar6) {
                fVar6 = fVar19;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar9 = unaff_RBP[-8];
            uVar12 = (ulonglong)(uint)fVar9;
            if (fVar6 <= 0.0) {
              fVar6 = 0.0;
            }
            if (fVar9 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar9 + 1);
              lVar7 = *(longlong *)(unaff_RBP + -6);
              uVar12 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar7 + uVar12 * 0x10) = fVar6 / fVar22;
              *(undefined8 *)(lVar7 + 4 + uVar12 * 0x10) = 0;
              *(undefined4 *)(lVar7 + 0xc + uVar12 * 0x10) = 0x3f800000;
            }
            else {
              lVar7 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar9 + 1);
              *(float *)(lVar7 + uVar12 * 0x10) = fVar6 / fVar22;
              *(undefined8 *)(lVar7 + 4 + uVar12 * 0x10) = 0;
              *(undefined4 *)(lVar7 + 0xc + uVar12 * 0x10) = 0x3f800000;
            }
            iVar5 = (int)unaff_RBP[0xc4] + (int)in_stack_00000070;
            iVar10 = (int)unaff_RBP[0xc4] + -1 + (int)in_stack_00000070;
            lStack0000000000000068 = 2;
            fVar6 = fVar22;
            iVar15 = (int)fStack0000000000000050;
            do {
              if (((iVar10 < 0) || (iVar15 < 0)) ||
                 (((int)unaff_EBX <= iVar10 || ((int)unaff_RBP[0xc2] <= iVar15)))) {
                fVar9 = 0.0;
              }
              else {
                fVar9 = (float)(iVar15 * (int)unaff_EBX + iVar10);
                if ((uint)fVar23 <= (uint)fVar9) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                fVar9 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4);
              }
              if (fVar9 <= fVar6) {
                fVar6 = fVar9;
              }
              if (((iVar5 < 0) || (iVar15 < 0)) ||
                 (((int)unaff_EBX <= iVar5 || ((int)unaff_RBP[0xc2] <= iVar15)))) {
                fVar9 = 0.0;
              }
              else {
                fVar9 = (float)(iVar15 * (int)unaff_EBX + iVar5);
                if ((uint)fVar23 <= (uint)fVar9) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                fVar9 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4);
              }
              iVar15 = iVar15 + 1;
              if (fVar9 <= fVar6) {
                fVar6 = fVar9;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar9 = unaff_RBP[-8];
            uVar12 = (ulonglong)(uint)fVar9;
            if (fVar6 <= 0.0) {
              fVar6 = 0.0;
            }
            if (fVar9 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar9 + 1);
              lVar7 = *(longlong *)(unaff_RBP + -6);
              uVar12 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar7 + uVar12 * 0x10) = fVar6 / fVar22;
              *(undefined8 *)(lVar7 + 4 + uVar12 * 0x10) = 0;
              *(undefined4 *)(lVar7 + 0xc + uVar12 * 0x10) = 0x3f800000;
            }
            else {
              lVar7 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar9 + 1);
              *(float *)(lVar7 + uVar12 * 0x10) = fVar6 / fVar22;
              *(undefined8 *)(lVar7 + 4 + uVar12 * 0x10) = 0;
              *(undefined4 *)(lVar7 + 0xc + uVar12 * 0x10) = 0x3f800000;
            }
            iVar5 = (int)in_stack_00000070 + -1 + (int)unaff_RBP[0xc4];
            iVar15 = (int)unaff_RBP[0xc4] + (int)in_stack_00000070;
            lStack0000000000000068 = 2;
            iVar10 = (int)fStack0000000000000050 + -1;
            fVar6 = fVar22;
            do {
              if ((((iVar5 < 0) || (iVar10 < 0)) || ((int)unaff_EBX <= iVar5)) ||
                 ((int)unaff_RBP[0xc2] <= iVar10)) {
                fVar9 = 0.0;
              }
              else {
                fVar9 = (float)(iVar10 * (int)unaff_EBX + iVar5);
                if ((uint)fVar23 <= (uint)fVar9) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                fVar9 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4);
              }
              if (fVar9 <= fVar6) {
                fVar6 = fVar9;
              }
              if (((iVar15 < 0) || (iVar10 < 0)) ||
                 (((int)unaff_EBX <= iVar15 || ((int)unaff_RBP[0xc2] <= iVar10)))) {
                fVar9 = 0.0;
              }
              else {
                fVar9 = (float)(iVar10 * (int)unaff_EBX + iVar15);
                if ((uint)fVar23 <= (uint)fVar9) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,fVar23);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                fVar9 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar9 * 4);
              }
              iVar10 = iVar10 + 1;
              if (fVar9 <= fVar6) {
                fVar6 = fVar9;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar9 = unaff_RBP[-8];
            uVar12 = (ulonglong)(uint)fVar9;
            if (fVar6 <= 0.0) {
              fVar6 = 0.0;
            }
            if (fVar9 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar9 + 1);
              lVar7 = *(longlong *)(unaff_RBP + -6);
              uVar12 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar7 + uVar12 * 0x10) = fVar6 / fVar22;
              *(undefined8 *)(lVar7 + 4 + uVar12 * 0x10) = 0;
              *(undefined4 *)(lVar7 + 0xc + uVar12 * 0x10) = 0x3f800000;
            }
            else {
              lVar7 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar9 + 1);
              *(float *)(lVar7 + uVar12 * 0x10) = fVar6 / fVar22;
              *(undefined8 *)(lVar7 + 4 + uVar12 * 0x10) = 0;
              *(undefined4 *)(lVar7 + 0xc + uVar12 * 0x10) = 0x3f800000;
            }
            iVar10 = 0;
            fVar6 = 0.0;
            fVar9 = 0.0;
            unaff_RBP[6] = 0.0;
            iVar15 = (int)fStack0000000000000050 + -1;
            iVar5 = (int)in_stack_00000070 + -1;
            unaff_RBP[7] = 0.0;
            unaff_RBP[-0x1a] = 2.8026e-45;
            unaff_RBP[-0x19] = 0.0;
            do {
              fVar23 = unaff_RBP[0xc2];
              if (((-1 < iVar5) && (-1 < iVar15)) &&
                 ((iVar5 < (int)unaff_EBX && (iVar15 < (int)fVar23)))) {
                if (0.0 <= *(float *)(in_stack_00000058 +
                                     (longlong)
                                     ((int)in_stack_00000070 + -1 + iVar15 * (int)unaff_EBX) * 4)) {
                  fVar23 = (float)(iVar15 * (int)unaff_EBX + iVar5);
                  uVar12 = (ulonglong)(uint)fVar23;
                  if ((uint)fVar24 <= (uint)fVar23) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar12,uVar11 & 0xffffffff);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    uVar8 = (*pcVar3)();
                    return uVar8;
                  }
                  iVar10 = iVar10 + 1;
                  fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
                  fVar9 = fVar9 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
                  fVar23 = unaff_RBP[0xc2];
                  unaff_RBP[6] = fVar6;
                  unaff_RBP[7] = fVar9;
                }
                else {
                  fVar23 = unaff_RBP[0xc2];
                }
              }
              if ((((-1 < (int)in_stack_00000070) && (-1 < iVar15)) &&
                  ((int)in_stack_00000070 < (int)unaff_EBX)) &&
                 ((iVar15 < (int)fVar23 &&
                  (fVar23 = (float)(iVar15 * (int)unaff_EBX + (int)in_stack_00000070),
                  0.0 <= *(float *)(in_stack_00000058 + (longlong)(int)fVar23 * 4))))) {
                uVar12 = (ulonglong)(uint)fVar23;
                if ((uint)fVar24 <= (uint)fVar23) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar12,uVar11 & 0xffffffff);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                iVar10 = iVar10 + 1;
                fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
                fVar9 = fVar9 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
                unaff_RBP[6] = fVar6;
                unaff_RBP[7] = fVar9;
              }
              iVar15 = iVar15 + 1;
              pfVar13 = unaff_RBP + -0x1a;
              *(longlong *)pfVar13 = *(longlong *)pfVar13 + -1;
            } while (*(longlong *)pfVar13 != 0);
            if (iVar10 == 0) {
              uVar8 = *(undefined8 *)(unaff_RBP + 6);
            }
            else {
              unaff_RBP[0x15] = fVar9 / (float)iVar10;
              unaff_RBP[0x14] = fVar6 / (float)iVar10;
              uVar8 = *(undefined8 *)(unaff_RBP + 0x14);
            }
            fVar6 = unaff_RBP[-0xc];
            if (fVar6 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar6 + 1);
              fVar6 = unaff_RBP[-0xc];
            }
            iVar5 = (int)in_stack_00000070 + -1;
            *unaff_RBP = 0.0;
            unaff_RBP[1] = 0.0;
            unaff_RBP[-0xc] = (float)((int)fVar6 + 1);
            fVar23 = 0.0;
            fVar9 = unaff_RBP[0xc2];
            fVar19 = 0.0;
            *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar6 * 8) = uVar8;
            iVar10 = 0;
            _in_stack_00000070 = 2;
            iVar15 = (int)fStack0000000000000050;
            do {
              if (((-1 < iVar5) && (-1 < iVar15)) &&
                 ((iVar5 < (int)unaff_EBX &&
                  ((iVar15 < (int)fVar9 &&
                   (0.0 <= *(float *)(in_stack_00000058 + -4 +
                                     (longlong)(iVar15 * (int)unaff_EBX + iVar14) * 4))))))) {
                fVar6 = (float)(iVar15 * (int)unaff_EBX + iVar5);
                uVar12 = (ulonglong)(uint)fVar6;
                if ((uint)fVar24 <= (uint)fVar6) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar12,uVar11 & 0xffffffff);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                iVar10 = iVar10 + 1;
                fVar23 = fVar23 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
                fVar19 = fVar19 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
                *unaff_RBP = fVar23;
                unaff_RBP[1] = fVar19;
              }
              if ((((-1 < iVar14) && (-1 < iVar15)) && (iVar14 < (int)unaff_EBX)) &&
                 ((iVar15 < (int)fVar9 &&
                  (fVar6 = (float)(iVar15 * (int)unaff_EBX + iVar14),
                  0.0 <= *(float *)(in_stack_00000058 + (longlong)(int)fVar6 * 4))))) {
                uVar12 = (ulonglong)(uint)fVar6;
                if ((uint)fVar24 <= (uint)fVar6) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar12,uVar11 & 0xffffffff);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                iVar10 = iVar10 + 1;
                fVar23 = fVar23 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
                fVar19 = fVar19 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
                *unaff_RBP = fVar23;
                unaff_RBP[1] = fVar19;
              }
              iVar15 = iVar15 + 1;
              _in_stack_00000070 = _in_stack_00000070 + -1;
            } while (_in_stack_00000070 != 0);
            if (iVar10 == 0) {
              uVar8 = *(undefined8 *)unaff_RBP;
            }
            else {
              unaff_RBP[0x17] = fVar19 / (float)iVar10;
              unaff_RBP[0x16] = fVar23 / (float)iVar10;
              uVar8 = *(undefined8 *)(unaff_RBP + 0x16);
            }
            fVar6 = unaff_RBP[-0xc];
            if (fVar6 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar6 + 1);
              fVar6 = unaff_RBP[-0xc];
            }
            fVar9 = unaff_RBP[0xc4];
            unaff_RBP[-0xc] = (float)((int)fVar6 + 1);
            iVar5 = 0;
            unaff_RBP[2] = 0.0;
            fVar23 = 0.0;
            unaff_RBP[3] = 0.0;
            *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar6 * 8) = uVar8;
            iVar10 = (int)fVar9 + iVar14;
            iVar17 = (int)fVar9 + -1 + iVar14;
            fVar6 = 0.0;
            unaff_RBP[-0x1a] = 2.8026e-45;
            unaff_RBP[-0x19] = 0.0;
            iVar15 = (int)fStack0000000000000050;
            do {
              fVar19 = unaff_RBP[0xc2];
              if (((-1 < iVar17) && (-1 < iVar15)) &&
                 ((iVar17 < (int)unaff_EBX && (iVar15 < (int)fVar19)))) {
                if (0.0 <= *(float *)(in_stack_00000058 +
                                     (longlong)(iVar15 * (int)unaff_EBX + -1 + (int)fVar9 + iVar14)
                                     * 4)) {
                  fVar19 = (float)(iVar15 * (int)unaff_EBX + iVar17);
                  uVar12 = (ulonglong)(uint)fVar19;
                  if ((uint)fVar24 <= (uint)fVar19) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar12,uVar11 & 0xffffffff);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    uVar8 = (*pcVar3)();
                    return uVar8;
                  }
                  iVar5 = iVar5 + 1;
                  fVar23 = fVar23 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
                  fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
                  fVar19 = unaff_RBP[0xc2];
                  unaff_RBP[2] = fVar23;
                  unaff_RBP[3] = fVar6;
                }
                else {
                  fVar19 = unaff_RBP[0xc2];
                }
              }
              if ((((-1 < iVar10) && (-1 < iVar15)) && (iVar10 < (int)unaff_EBX)) &&
                 ((iVar15 < (int)fVar19 &&
                  (0.0 <= *(float *)(in_stack_00000058 +
                                    (longlong)(iVar15 * (int)unaff_EBX + (int)fVar9 + iVar14) * 4)))
                 )) {
                fVar19 = (float)(iVar15 * (int)unaff_EBX + iVar10);
                uVar12 = (ulonglong)(uint)fVar19;
                if ((uint)fVar24 <= (uint)fVar19) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar12,uVar11 & 0xffffffff);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                iVar5 = iVar5 + 1;
                fVar23 = fVar23 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
                fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
                unaff_RBP[2] = fVar23;
                unaff_RBP[3] = fVar6;
              }
              iVar15 = iVar15 + 1;
              pfVar13 = unaff_RBP + -0x1a;
              *(longlong *)pfVar13 = *(longlong *)pfVar13 + -1;
            } while (*(longlong *)pfVar13 != 0);
            if (iVar5 == 0) {
              uVar8 = *(undefined8 *)(unaff_RBP + 2);
            }
            else {
              unaff_RBP[0x19] = fVar6 / (float)iVar5;
              unaff_RBP[0x18] = fVar23 / (float)iVar5;
              uVar8 = *(undefined8 *)(unaff_RBP + 0x18);
            }
            fVar6 = unaff_RBP[-0xc];
            if (fVar6 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar6 + 1);
              fVar6 = unaff_RBP[-0xc];
            }
            fVar9 = unaff_RBP[0xc4];
            iVar5 = 0;
            unaff_RBP[-0xc] = (float)((int)fVar6 + 1);
            fVar23 = unaff_RBP[0xc2];
            fVar19 = 0.0;
            unaff_RBP[4] = 0.0;
            *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar6 * 8) = uVar8;
            iVar10 = (int)fVar9 + iVar14;
            iVar17 = (int)fVar9 + -1 + iVar14;
            iVar15 = (int)fStack0000000000000050 + -1;
            unaff_RBP[5] = 0.0;
            fVar6 = 0.0;
            lStack0000000000000068 = 2;
            do {
              if (((-1 < iVar17) && (-1 < iVar15)) &&
                 ((iVar17 < (int)unaff_EBX &&
                  ((iVar15 < (int)fVar23 &&
                   (0.0 <= *(float *)(in_stack_00000058 +
                                     (longlong)(iVar15 * (int)unaff_EBX + -1 + (int)fVar9 + iVar14)
                                     * 4))))))) {
                fVar18 = (float)(iVar17 + iVar15 * (int)unaff_EBX);
                uVar12 = (ulonglong)(uint)fVar18;
                if ((uint)fVar24 <= (uint)fVar18) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar12,uVar11 & 0xffffffff);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                iVar5 = iVar5 + 1;
                fVar19 = fVar19 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
                fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
                unaff_RBP[4] = fVar19;
                unaff_RBP[5] = fVar6;
              }
              if ((((-1 < iVar10) && (-1 < iVar15)) && (iVar10 < (int)unaff_EBX)) &&
                 ((iVar15 < (int)fVar23 &&
                  (0.0 <= *(float *)(in_stack_00000058 +
                                    (longlong)(iVar15 * (int)unaff_EBX + (int)fVar9 + iVar14) * 4)))
                 )) {
                fVar18 = (float)(iVar15 * (int)unaff_EBX + iVar10);
                uVar12 = (ulonglong)(uint)fVar18;
                if ((uint)fVar24 <= (uint)fVar18) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar12,uVar11 & 0xffffffff);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  uVar8 = (*pcVar3)();
                  return uVar8;
                }
                iVar5 = iVar5 + 1;
                fVar19 = fVar19 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar12 * 8);
                fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar12 * 8);
                unaff_RBP[4] = fVar19;
                unaff_RBP[5] = fVar6;
              }
              iVar15 = iVar15 + 1;
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            if (iVar5 == 0) {
              uVar8 = *(undefined8 *)(unaff_RBP + 4);
            }
            else {
              unaff_RBP[0x1b] = fVar6 / (float)iVar5;
              unaff_RBP[0x1a] = fVar19 / (float)iVar5;
              uVar8 = *(undefined8 *)(unaff_RBP + 0x1a);
            }
            fVar6 = unaff_RBP[-0xc];
            if (fVar6 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar6 + 1);
              fVar6 = unaff_RBP[-0xc];
              unaff_RBP[-0xc] = (float)((int)fVar6 + 1);
              *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar6 * 8) = uVar8;
            }
            else {
              unaff_RBP[-0xc] = (float)((int)fVar6 + 1);
              *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar6 * 8) = uVar8;
            }
            in_stack_00000070 = (float)(iVar14 + (int)unaff_RBP[0xc4]);
            fVar23 = unaff_RBP[-0x1d];
            fVar9 = unaff_RBP[0xc2];
            iVar15 = (int)fStack0000000000000050;
          }
          else {
            in_stack_00000070 = (float)iVar10;
          }
          fVar6 = unaff_RBP[-0x1e];
        } while ((int)in_stack_00000070 < (int)unaff_EBX);
      }
      fStack0000000000000050 = (float)(iVar15 + 1);
    } while ((int)fStack0000000000000050 < (int)fVar9);
    iVar15 = 0;
    *(undefined8 *)(unaff_RBP + -0x1c) = *(undefined8 *)(unaff_RBP + -0x1c);
    pfVar13 = *(float **)(unaff_RBP + 200);
    do {
      iVar14 = 0;
      if (0 < (int)unaff_EBX) {
        iVar10 = 1;
        do {
          fVar6 = *(float *)(in_stack_00000058 + (longlong)(iVar15 * (int)unaff_EBX + iVar14) * 4);
          if (0.0 <= fVar6) {
            fVar22 = fVar4;
            if ((-1 < iVar10) && (iVar14 + 1 < (int)unaff_EBX)) {
              fVar22 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar15 * (int)unaff_EBX + iVar14 + 1) * 4);
            }
            iVar5 = iVar14 + -1;
            if ((iVar5 < 0) || ((int)unaff_EBX <= iVar5)) {
              fVar24 = fVar4;
            }
            else {
              fVar24 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar15 * (int)unaff_EBX + iVar5) * 4);
            }
            iVar5 = iVar15 + 1;
            if ((iVar5 < 0) || ((int)fVar9 <= iVar5)) {
              fVar23 = fVar4;
            }
            else {
              fVar23 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar5 * (int)unaff_EBX + iVar14) * 4);
            }
            iVar5 = iVar15 + -1;
            if ((iVar5 < 0) || ((int)fVar9 <= iVar5)) {
              fVar19 = fVar4;
            }
            else {
              fVar19 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar5 * (int)unaff_EBX + iVar14) * 4);
            }
            if ((0.0 <= fVar22) && (fVar22 < fVar6)) {
              unaff_RBP[0x32] = 1.0;
              unaff_RBP[0x33] = 0.0;
              unaff_RBP[0x34] = 0.0;
              unaff_RBP[0x1e] = (float)iVar15;
              unaff_RBP[0x1c] = (float)(iVar15 + 1);
              fVar18 = pfVar13[1];
              fVar20 = pfVar13[2];
              unaff_RBP[0x35] = ((float)(iVar14 + 1) + *pfVar13) * unaff_XMM12_Da;
              unaff_RBP[0x36] = (fVar22 + fVar18) * unaff_XMM12_Da;
              fVar18 = *pfVar13;
              fVar21 = pfVar13[1];
              unaff_RBP[0x1f] = fVar22;
              fVar1 = pfVar13[1];
              unaff_RBP[0x37] = ((float)(iVar15 + 1) + fVar20) * unaff_XMM12_Da;
              unaff_RBP[0x38] = ((float)(iVar14 + 1) + fVar18) * unaff_XMM12_Da;
              unaff_RBP[0x39] = (fVar6 + fVar21) * unaff_XMM12_Da;
              fVar18 = pfVar13[1];
              fVar20 = pfVar13[2];
              unaff_RBP[0x3b] = ((float)(iVar14 + 1) + *pfVar13) * unaff_XMM12_Da;
              unaff_RBP[0x3c] = (fVar6 + fVar18) * unaff_XMM12_Da;
              unaff_RBP[0x3a] = ((float)(iVar15 + 1) + fVar20) * unaff_XMM12_Da;
              fVar18 = *pfVar13;
              fVar20 = pfVar13[2];
              unaff_RBP[0x40] = ((float)iVar15 + pfVar13[2]) * unaff_XMM12_Da;
              unaff_RBP[0x1d] = fVar6;
              unaff_RBP[0x3e] = ((float)(iVar14 + 1) + fVar18) * unaff_XMM12_Da;
              unaff_RBP[0x3f] = (fVar22 + fVar1) * unaff_XMM12_Da;
              unaff_RBP[0x3d] = ((float)iVar15 + fVar20) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x3e,unaff_RBP + 0x3b,unaff_RBP + 0x38,
                            unaff_RBP + 0x35);
            }
            if ((0.0 <= fVar24) && (fVar24 < fVar6)) {
              unaff_RBP[0x41] = -1.0;
              unaff_RBP[0x42] = 0.0;
              unaff_RBP[0x43] = 0.0;
              unaff_RBP[0x22] = (float)iVar15;
              unaff_RBP[0x20] = (float)(iVar15 + 1);
              fVar22 = pfVar13[1];
              fVar18 = pfVar13[2];
              unaff_RBP[0x44] = ((float)iVar14 + *pfVar13) * unaff_XMM12_Da;
              unaff_RBP[0x45] = (fVar24 + fVar22) * unaff_XMM12_Da;
              fVar22 = *pfVar13;
              fVar20 = pfVar13[1];
              unaff_RBP[0x23] = fVar24;
              fVar21 = pfVar13[1];
              unaff_RBP[0x46] = ((float)iVar15 + fVar18) * unaff_XMM12_Da;
              unaff_RBP[0x47] = ((float)iVar14 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x48] = (fVar6 + fVar20) * unaff_XMM12_Da;
              fVar22 = pfVar13[2];
              fVar18 = *pfVar13;
              unaff_RBP[0x4b] = (fVar6 + pfVar13[1]) * unaff_XMM12_Da;
              unaff_RBP[0x49] = ((float)iVar15 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x4a] = ((float)iVar14 + fVar18) * unaff_XMM12_Da;
              fVar22 = pfVar13[2];
              fVar18 = pfVar13[2];
              fVar20 = *pfVar13;
              unaff_RBP[0x21] = fVar6;
              unaff_RBP[0x4c] = ((float)(iVar15 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x4d] = ((float)iVar14 + fVar20) * unaff_XMM12_Da;
              unaff_RBP[0x4e] = (fVar24 + fVar21) * unaff_XMM12_Da;
              unaff_RBP[0x4f] = ((float)(iVar15 + 1) + fVar18) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x4d,unaff_RBP + 0x4a,unaff_RBP + 0x47,
                            unaff_RBP + 0x44);
            }
            if ((0.0 <= fVar23) && (fVar23 < fVar6)) {
              unaff_RBP[0x50] = 0.0;
              unaff_RBP[0x51] = 0.0;
              unaff_RBP[0x52] = 1.0;
              unaff_RBP[0x26] = (float)iVar14;
              unaff_RBP[0x24] = (float)(iVar14 + 1);
              fVar22 = pfVar13[2];
              unaff_RBP[0x54] = (fVar23 + pfVar13[1]) * unaff_XMM12_Da;
              fVar24 = *pfVar13;
              fVar18 = pfVar13[1];
              unaff_RBP[0x27] = fVar23;
              fVar20 = pfVar13[1];
              unaff_RBP[0x55] = ((float)(iVar15 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x53] = ((float)iVar14 + fVar24) * unaff_XMM12_Da;
              unaff_RBP[0x57] = (fVar6 + fVar18) * unaff_XMM12_Da;
              fVar22 = pfVar13[1];
              fVar24 = *pfVar13;
              unaff_RBP[0x58] = ((float)(iVar15 + 1) + pfVar13[2]) * unaff_XMM12_Da;
              unaff_RBP[0x5a] = (fVar6 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x25] = fVar6;
              unaff_RBP[0x56] = ((float)iVar14 + fVar24) * unaff_XMM12_Da;
              fVar22 = pfVar13[2];
              unaff_RBP[0x59] = ((float)(iVar14 + 1) + *pfVar13) * unaff_XMM12_Da;
              fVar24 = *pfVar13;
              fVar18 = pfVar13[2];
              unaff_RBP[0x5b] = ((float)(iVar15 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x5d] = (fVar23 + fVar20) * unaff_XMM12_Da;
              unaff_RBP[0x5c] = ((float)(iVar14 + 1) + fVar24) * unaff_XMM12_Da;
              unaff_RBP[0x5e] = ((float)(iVar15 + 1) + fVar18) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x5c,unaff_RBP + 0x59,unaff_RBP + 0x56,
                            unaff_RBP + 0x53);
            }
            if ((0.0 <= fVar19) && (fVar19 < fVar6)) {
              unaff_RBP[0x5f] = 0.0;
              unaff_RBP[0x60] = 0.0;
              unaff_RBP[0x61] = -1.0;
              unaff_RBP[0x2a] = (float)iVar14;
              unaff_RBP[0x28] = (float)(iVar14 + 1);
              fVar22 = *pfVar13;
              fVar24 = pfVar13[1];
              unaff_RBP[0x29] = fVar6;
              unaff_RBP[0x2b] = fVar19;
              fVar23 = pfVar13[1];
              unaff_RBP[0x62] = ((float)(iVar14 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[99] = (fVar19 + fVar24) * unaff_XMM12_Da;
              fVar22 = pfVar13[1];
              fVar24 = *pfVar13;
              unaff_RBP[0x66] = (fVar6 + pfVar13[1]) * unaff_XMM12_Da;
              fVar18 = pfVar13[2];
              unaff_RBP[0x65] = ((float)(iVar14 + 1) + fVar24) * unaff_XMM12_Da;
              fVar24 = pfVar13[2];
              fVar20 = *pfVar13;
              unaff_RBP[100] = ((float)iVar15 + fVar18) * unaff_XMM12_Da;
              unaff_RBP[0x6a] = ((float)iVar15 + fVar24) * unaff_XMM12_Da;
              fVar24 = pfVar13[2];
              unaff_RBP[0x68] = ((float)iVar14 + fVar20) * unaff_XMM12_Da;
              fVar18 = *pfVar13;
              unaff_RBP[0x6d] = ((float)iVar15 + pfVar13[2]) * unaff_XMM12_Da;
              unaff_RBP[0x67] = ((float)iVar15 + fVar24) * unaff_XMM12_Da;
              unaff_RBP[0x69] = (fVar6 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x6b] = ((float)iVar14 + fVar18) * unaff_XMM12_Da;
              unaff_RBP[0x6c] = (fVar19 + fVar23) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x6b,unaff_RBP + 0x68,unaff_RBP + 0x65,
                            unaff_RBP + 0x62);
            }
          }
          iVar14 = iVar14 + 1;
          iVar10 = iVar10 + 1;
        } while (iVar14 < (int)unaff_EBX);
      }
      iVar15 = iVar15 + 1;
    } while (iVar15 < (int)fVar9);
  }
  uVar8 = *(undefined8 *)(unaff_RBP + 0xc0);
  lVar7 = *(longlong *)(unaff_RBP + -0x1c);
  FUN_14185d100(unaff_RBP + -0x18,uVar8,&UNK_14619f248);
  FUN_14185d100(unaff_RBP + 0x78,uVar8,&UNK_14619f24c);
  FUN_141859af0(unaff_RBP + 0x78);
  FUN_141859af0(unaff_RBP + -0x18);
  if (lStack0000000000000060 != 0) {
    FUN_144d5e390(lStack0000000000000060,0);
  }
  if (*(longlong *)(unaff_RBP + 8) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + 8),0);
  }
  if (lVar7 != 0) {
    FUN_144d5e390(lVar7,0);
  }
  if (*(longlong *)(unaff_RBP + 0xc) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + 0xc),0);
  }
  if (*(longlong *)(unaff_RBP + -0x20) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + -0x20),0);
  }
  return uVar8;
}


