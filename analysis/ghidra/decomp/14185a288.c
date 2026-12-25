
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_14185a288(undefined8 param_1,undefined8 param_2,longlong param_3)

{
  float fVar1;
  float fVar2;
  float fVar3;
  bool bVar4;
  code *pcVar5;
  int iVar6;
  undefined8 uVar7;
  float fVar8;
  int iVar9;
  ulonglong uVar10;
  float *pfVar11;
  float unaff_EBX;
  float *unaff_RBP;
  longlong lVar12;
  int iVar13;
  int unaff_R12D;
  uint unaff_R13D;
  int iVar14;
  int iVar15;
  float unaff_R14D;
  float fVar16;
  float fVar17;
  uint uVar18;
  float fVar19;
  float fVar20;
  float fVar21;
  float fVar22;
  float unaff_XMM11_Da;
  float unaff_XMM12_Da;
  float unaff_XMM13_Da;
  float in_stack_00000050;
  longlong in_stack_00000058;
  longlong lStack0000000000000060;
  longlong lStack0000000000000068;
  uint in_stack_00000070;
  uint in_stack_00000078;
  
  fVar21 = _DAT_145d9473c;
  if (0 < (int)unaff_R14D) {
    do {
      iVar13 = 0;
      if (0 < (int)unaff_EBX) {
        fVar8 = -NAN;
        iVar9 = unaff_R12D * (int)unaff_EBX;
        unaff_RBP[-0x1d] = -NAN;
        do {
          uVar18 = iVar9 + iVar13;
          lStack0000000000000068 = 0;
          fVar22 = *(float *)(param_3 + (longlong)(int)uVar18 * 4);
          if (0.0 <= fVar22) {
            if (unaff_R12D + 1 < (int)unaff_R14D) {
              fVar16 = *(float *)(param_3 +
                                 (longlong)((unaff_R12D + 1) * (int)unaff_EBX + iVar13) * 4);
            }
            else {
              fVar16 = unaff_XMM13_Da;
            }
            iVar6 = unaff_R12D + -1;
            if (fVar16 < 0.0) {
              fVar16 = fVar22;
            }
            if ((iVar6 < 0) || ((int)unaff_R14D <= iVar6)) {
              fVar17 = unaff_XMM13_Da;
            }
            else {
              fVar17 = *(float *)(param_3 + (longlong)(iVar6 * (int)unaff_EBX + iVar13) * 4);
            }
            if (fVar17 < 0.0) {
              fVar17 = fVar22;
            }
            if (((int)fVar8 + 2 < 0) || ((int)unaff_EBX <= iVar13 + 1)) {
              fVar8 = unaff_XMM13_Da;
            }
            else {
              fVar8 = *(float *)(param_3 + (longlong)(iVar13 + 1 + iVar9) * 4);
            }
            iVar6 = iVar13 + -1;
            if (fVar8 < 0.0) {
              fVar8 = fVar22;
            }
            if ((iVar6 < 0) || ((int)unaff_EBX <= iVar6)) {
              fVar19 = unaff_XMM13_Da;
            }
            else {
              fVar19 = *(float *)(param_3 + (longlong)(iVar6 + iVar9) * 4);
            }
            if (fVar19 < 0.0) {
              fVar19 = fVar22;
            }
            lStack0000000000000068 = CONCAT44((fVar17 - fVar16) * fVar21,(fVar19 - fVar8) * fVar21);
          }
          if (in_stack_00000078 <= uVar18) {
            FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar18,in_stack_00000078);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            uVar7 = (*pcVar5)();
            return uVar7;
          }
          *(longlong *)(*(longlong *)(unaff_RBP + -0x20) + (ulonglong)uVar18 * 8) =
               lStack0000000000000068;
          if (fVar22 < 0.0) {
            fVar22 = 0.0;
          }
          else {
            fVar22 = unaff_XMM11_Da;
          }
          if (unaff_R13D <= uVar18) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar18,unaff_R13D);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            uVar7 = (*pcVar5)();
            return uVar7;
          }
          iVar13 = iVar13 + 1;
          fVar8 = (float)((int)unaff_RBP[-0x1d] + 1);
          *(float *)(*(longlong *)(unaff_RBP + -0x1c) + (ulonglong)uVar18 * 4) = fVar22;
          unaff_RBP[-0x1d] = fVar8;
          param_3 = in_stack_00000058;
        } while (iVar13 < (int)unaff_EBX);
      }
      unaff_R12D = unaff_R12D + 1;
      param_3 = in_stack_00000058;
    } while (unaff_R12D < (int)unaff_R14D);
  }
  lStack0000000000000068 = 2;
  do {
    iVar13 = 0;
    if (0 < (int)unaff_R14D) {
      do {
        iVar9 = -8;
        lStack0000000000000060 = 0;
        fVar21 = 0.0;
        fVar8 = 0.0;
        fVar22 = 0.0;
        if (-8 < (int)unaff_EBX) {
          do {
            if (iVar9 + 8 < (int)unaff_EBX) {
              uVar18 = iVar13 * (int)unaff_EBX + 8 + iVar9;
              uVar10 = (ulonglong)uVar18;
              if (in_stack_00000078 <= uVar18) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar18,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
              fVar8 = fVar8 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
              lStack0000000000000060 = CONCAT44(fVar8,fVar21);
              if (unaff_R13D <= uVar18) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,unaff_R13D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + -0x1c) + uVar10 * 4);
            }
            if (iVar9 + -9 < 0) {
              if (-1 < iVar9) goto LAB_14185a768;
            }
            else {
              uVar18 = iVar13 * (int)unaff_EBX + -9 + iVar9;
              uVar10 = (ulonglong)uVar18;
              if (in_stack_00000078 <= uVar18) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar18,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar21 = fVar21 - *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
              fVar8 = fVar8 - *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
              lStack0000000000000060 = CONCAT44(fVar8,fVar21);
              if (unaff_R13D <= uVar18) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,unaff_R13D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar22 = fVar22 - *(float *)(*(longlong *)(unaff_RBP + -0x1c) + uVar10 * 4);
LAB_14185a768:
              fVar16 = (float)(iVar13 * (int)unaff_EBX + iVar9);
              uVar10 = (ulonglong)(uint)fVar16;
              if ((uint)in_stack_00000050 <= (uint)fVar16) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar16,in_stack_00000050);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              *(longlong *)(*(longlong *)(unaff_RBP + 0xc) + uVar10 * 8) = lStack0000000000000060;
              if ((uint)unaff_RBP[0xc4] <= (uint)fVar16) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,unaff_RBP[0xc4]);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              *(float *)(*(longlong *)(unaff_RBP + 8) + uVar10 * 4) = fVar22;
            }
            iVar9 = iVar9 + 1;
          } while (iVar9 < (int)unaff_EBX);
          unaff_R14D = unaff_RBP[0xc2];
        }
        iVar13 = iVar13 + 1;
      } while (iVar13 < (int)unaff_R14D);
    }
    iVar13 = 0;
    if (0 < (int)unaff_EBX) {
      do {
        iVar9 = -8;
        fVar8 = 0.0;
        fVar22 = 0.0;
        fVar21 = 0.0;
        if (-8 < (int)unaff_R14D) {
          do {
            if (iVar9 + 8 < (int)unaff_R14D) {
              fVar17 = (float)((iVar9 + 8) * (int)unaff_EBX + iVar13);
              uVar10 = (ulonglong)(uint)fVar17;
              if ((uint)in_stack_00000050 <= (uint)fVar17) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar17,in_stack_00000050);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar16 = unaff_RBP[0xc4];
              fVar8 = fVar8 + *(float *)(*(longlong *)(unaff_RBP + 0xc) + uVar10 * 8);
              fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + 0xc) + 4 + uVar10 * 8);
              if ((uint)fVar16 <= (uint)fVar17) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,fVar16);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + 8) + uVar10 * 4);
            }
            else {
              fVar16 = unaff_RBP[0xc4];
            }
            if (-1 < iVar9 + -9) {
              fVar17 = (float)((iVar9 + -9) * (int)unaff_EBX + iVar13);
              uVar10 = (ulonglong)(uint)fVar17;
              if ((uint)in_stack_00000050 <= (uint)fVar17) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar17,in_stack_00000050);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar8 = fVar8 - *(float *)(*(longlong *)(unaff_RBP + 0xc) + uVar10 * 8);
              fVar22 = fVar22 - *(float *)(*(longlong *)(unaff_RBP + 0xc) + 4 + uVar10 * 8);
              if ((uint)fVar16 <= (uint)fVar17) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,fVar16);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar21 = fVar21 - *(float *)(*(longlong *)(unaff_RBP + 8) + uVar10 * 4);
            }
            if (-1 < iVar9) {
              uVar18 = iVar9 * (int)unaff_EBX + iVar13;
              bVar4 = *(float *)(in_stack_00000058 + (longlong)(int)uVar18 * 4) < 0.0;
              if ((bVar4) || (fVar21 <= 0.0)) {
                unaff_RBP[-0x1a] = 0.0;
                unaff_RBP[-0x19] = 0.0;
                uVar7 = *(undefined8 *)(unaff_RBP + -0x1a);
              }
              else {
                unaff_RBP[0xf] = fVar22 / fVar21;
                unaff_RBP[0xe] = fVar8 / fVar21;
                uVar7 = *(undefined8 *)(unaff_RBP + 0xe);
              }
              uVar10 = (ulonglong)uVar18;
              if (in_stack_00000078 <= uVar18) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar18,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              *(undefined8 *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8) = uVar7;
              if (bVar4) {
                fVar16 = 0.0;
              }
              else {
                fVar16 = unaff_XMM11_Da;
              }
              if (in_stack_00000070 <= (uint)(iVar9 * (int)unaff_EBX + iVar13)) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,in_stack_00000070);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              *(float *)(*(longlong *)(unaff_RBP + -0x1c) + uVar10 * 4) = fVar16;
            }
            unaff_R14D = unaff_RBP[0xc2];
            iVar9 = iVar9 + 1;
          } while (iVar9 < (int)unaff_R14D);
        }
        iVar13 = iVar13 + 1;
      } while (iVar13 < (int)unaff_EBX);
    }
    fVar21 = _DAT_145d947ac;
    lStack0000000000000068 = lStack0000000000000068 + -1;
    unaff_R13D = in_stack_00000070;
  } while (lStack0000000000000068 != 0);
  fVar8 = unaff_RBP[0xc2];
  unaff_RBP[-0x1d] = 0.0;
  fVar16 = (float)((int)fVar8 * (int)unaff_EBX);
  lStack0000000000000060 = 0;
  fVar22 = 0.0;
  if (fVar16 != 0.0) {
    uVar10 = 2;
    if (2 < (uint)fVar16) {
      uVar10 = (ulonglong)(uint)fVar16;
    }
    lStack0000000000000060 = FUN_144d5e4c0(0,uVar10 << 2,0);
    if (lStack0000000000000060 == 0) {
      FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      uVar7 = (*pcVar5)();
      return uVar7;
    }
    unaff_RBP[-0x1d] = fVar16;
    fVar22 = fVar16;
  }
  uVar10 = 0;
  if (0 < (int)fVar8 * (int)unaff_EBX) {
    lVar12 = 0;
    do {
      if (0.0 < *(float *)(lVar12 + in_stack_00000058) ||
          *(float *)(lVar12 + in_stack_00000058) == 0.0) {
        fVar16 = fVar21;
      }
      else {
        fVar16 = 0.0;
      }
      if ((uint)fVar22 <= (uint)(float)uVar10) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,fVar22);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        uVar7 = (*pcVar5)();
        return uVar7;
      }
      *(float *)(lStack0000000000000060 + uVar10 * 4) = fVar16;
      lVar12 = lVar12 + 4;
      uVar18 = (int)(float)uVar10 + 1;
      uVar10 = (ulonglong)uVar18;
    } while ((int)uVar18 < (int)unaff_EBX * (int)fVar8);
    unaff_EBX = unaff_RBP[-0x1e];
    fVar8 = unaff_RBP[0xc2];
  }
  fVar17 = _DAT_14619f2c0;
  fVar16 = 0.0;
  unaff_RBP[0xc4] = 0.0;
  if (0 < (int)fVar8) {
    do {
      iVar13 = 0;
      if (0 < (int)unaff_EBX) {
        fVar16 = unaff_RBP[0xc4];
        fVar8 = (float)((int)unaff_EBX * (int)fVar16);
        unaff_RBP[-0x1e] = fVar8;
        do {
          fVar8 = (float)(iVar13 + (int)fVar8);
          uVar10 = (ulonglong)(uint)fVar8;
          if ((uint)fVar22 <= (uint)fVar8) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,fVar8,fVar22);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            uVar7 = (*pcVar5)();
            return uVar7;
          }
          if (iVar13 != 0) {
            fVar8 = (float)((int)fVar8 - 1);
            if ((uint)fVar22 <= (uint)fVar8) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar8,fVar22);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              uVar7 = (*pcVar5)();
              return uVar7;
            }
            fVar19 = *(float *)(lStack0000000000000060 + uVar10 * 4);
            fVar8 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar8 * 4) + unaff_XMM11_Da
            ;
            if (fVar8 <= fVar19) {
              fVar19 = fVar8;
            }
            *(float *)(lStack0000000000000060 + uVar10 * 4) = fVar19;
          }
          if (fVar16 != 0.0) {
            iVar9 = ((int)fVar16 + -1) * (int)unaff_EBX;
            fVar8 = (float)(iVar9 + iVar13);
            if ((uint)fVar22 <= (uint)fVar8) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar8,fVar22);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              uVar7 = (*pcVar5)();
              return uVar7;
            }
            fVar19 = *(float *)(lStack0000000000000060 + uVar10 * 4);
            fVar20 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar8 * 4) +
                     unaff_XMM11_Da;
            if (fVar20 <= fVar19) {
              fVar19 = fVar20;
            }
            *(float *)(lStack0000000000000060 + uVar10 * 4) = fVar19;
            if (iVar13 != 0) {
              fVar8 = (float)((int)fVar8 - 1);
              if ((uint)fVar22 <= (uint)fVar8) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar8,fVar22);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar19 = *(float *)(lStack0000000000000060 + uVar10 * 4);
              fVar8 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar8 * 4) + fVar17;
              if (fVar8 <= fVar19) {
                fVar19 = fVar8;
              }
              *(float *)(lStack0000000000000060 + uVar10 * 4) = fVar19;
            }
            if (iVar13 < (int)unaff_EBX + -1) {
              fVar8 = (float)(iVar13 + 1 + iVar9);
              if ((uint)fVar22 <= (uint)fVar8) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar8,fVar22);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar19 = *(float *)(lStack0000000000000060 + uVar10 * 4);
              fVar8 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar8 * 4) + fVar17;
              if (fVar8 <= fVar19) {
                fVar19 = fVar8;
              }
              *(float *)(lStack0000000000000060 + uVar10 * 4) = fVar19;
            }
          }
          fVar8 = unaff_RBP[-0x1e];
          iVar13 = iVar13 + 1;
        } while (iVar13 < (int)unaff_EBX);
        fVar8 = unaff_RBP[0xc2];
        fVar16 = unaff_RBP[0xc4];
      }
      fVar16 = (float)((int)fVar16 + 1);
      unaff_RBP[0xc4] = fVar16;
    } while ((int)fVar16 < (int)fVar8);
  }
  in_stack_00000070 = (int)fVar8 + -1;
  if (-1 < (int)in_stack_00000070) {
    in_stack_00000050 = fVar8;
    do {
      uVar18 = (int)unaff_EBX - 1;
      if (-1 < (int)uVar18) {
        unaff_RBP[-0x1e] = (float)((int)unaff_EBX * in_stack_00000070);
        fVar8 = (float)((int)fVar8 + -1);
        fVar16 = unaff_RBP[-0x1e];
        unaff_RBP[0xc4] = fVar8;
        do {
          fVar19 = (float)(uVar18 + (int)fVar16);
          uVar10 = (ulonglong)(uint)fVar19;
          if ((uint)fVar22 <= (uint)fVar19) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,fVar19,fVar22);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            uVar7 = (*pcVar5)();
            return uVar7;
          }
          if (uVar18 < (int)unaff_EBX - 1U) {
            fVar19 = (float)((int)fVar19 + 1);
            if ((uint)fVar22 <= (uint)fVar19) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar19,fVar22);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              uVar7 = (*pcVar5)();
              return uVar7;
            }
            fVar8 = unaff_RBP[0xc4];
            fVar20 = *(float *)(lStack0000000000000060 + uVar10 * 4);
            fVar19 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar19 * 4) +
                     unaff_XMM11_Da;
            if (fVar19 <= fVar20) {
              fVar20 = fVar19;
            }
            *(float *)(lStack0000000000000060 + uVar10 * 4) = fVar20;
          }
          if ((int)in_stack_00000070 < (int)fVar8) {
            fVar8 = (float)(uVar18 + (int)in_stack_00000050 * (int)unaff_EBX);
            if ((uint)fVar22 <= (uint)fVar8) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar8,fVar22);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              uVar7 = (*pcVar5)();
              return uVar7;
            }
            fVar19 = *(float *)(lStack0000000000000060 + uVar10 * 4);
            fVar20 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar8 * 4) +
                     unaff_XMM11_Da;
            if (fVar20 <= fVar19) {
              fVar19 = fVar20;
            }
            *(float *)(lStack0000000000000060 + uVar10 * 4) = fVar19;
            if (uVar18 < (int)unaff_EBX - 1U) {
              fVar8 = (float)((int)fVar8 + 1);
              if ((uint)fVar22 <= (uint)fVar8) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar8,fVar22);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar19 = *(float *)(lStack0000000000000060 + uVar10 * 4);
              fVar8 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar8 * 4) + fVar17;
              if (fVar8 <= fVar19) {
                fVar19 = fVar8;
              }
              *(float *)(lStack0000000000000060 + uVar10 * 4) = fVar19;
            }
            if (uVar18 != 0) {
              fVar8 = (float)((uVar18 - 1) + (int)in_stack_00000050 * (int)unaff_EBX);
              if ((uint)fVar22 <= (uint)fVar8) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar8,fVar22);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar7 = (*pcVar5)();
                return uVar7;
              }
              fVar19 = *(float *)(lStack0000000000000060 + uVar10 * 4);
              fVar8 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar8 * 4) + fVar17;
              if (fVar8 <= fVar19) {
                fVar19 = fVar8;
              }
              *(float *)(lStack0000000000000060 + uVar10 * 4) = fVar19;
            }
            fVar8 = unaff_RBP[0xc4];
          }
          uVar18 = uVar18 - 1;
        } while (-1 < (int)uVar18);
        fVar8 = unaff_RBP[0xc2];
      }
      in_stack_00000070 = in_stack_00000070 + -1;
      in_stack_00000050 = (float)((int)in_stack_00000050 + -1);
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
  in_stack_00000050 = 0.0;
  if (0 < (int)fVar8) {
    do {
      in_stack_00000070 = 0;
      if (0 < (int)unaff_EBX) {
        fVar16 = (float)((int)unaff_EBX * (int)in_stack_00000050);
        unaff_RBP[-0x1e] = fVar16;
        do {
          iVar13 = in_stack_00000070;
          iVar9 = in_stack_00000070 + 1;
          fVar17 = *(float *)(in_stack_00000058 +
                             (longlong)(int)((int)fVar16 + in_stack_00000070) * 4);
          if (0.0 <= fVar17) {
            lVar12 = 1;
            unaff_RBP[0xc4] = 1.4013e-45;
            fVar20 = 1.4013e-45;
            fVar19 = 1.4013e-45;
            if (iVar9 < (int)unaff_EBX) {
              pfVar11 = (float *)(in_stack_00000058 +
                                 ((longlong)(int)((int)fVar16 + in_stack_00000070) + 1) * 4);
              do {
                fVar19 = fVar20;
                if (((int)unaff_RBP[0xca] <= lVar12) || (*pfVar11 != fVar17)) break;
                fVar20 = (float)((int)fVar20 + 1);
                iVar9 = iVar9 + 1;
                lVar12 = lVar12 + 1;
                pfVar11 = pfVar11 + 1;
                fVar19 = fVar20;
              } while (iVar9 < (int)unaff_EBX);
              unaff_RBP[0xc4] = fVar19;
            }
            pfVar11 = *(float **)(unaff_RBP + 200);
            iVar6 = (int)fVar19 + in_stack_00000070;
            iVar9 = (int)in_stack_00000050 + 1;
            unaff_RBP[0x6e] = 0.0;
            unaff_RBP[0x6f] = 1.0;
            unaff_RBP[0x70] = 0.0;
            unaff_RBP[0x10] = (float)iVar6;
            unaff_RBP[0x11] = (float)iVar9;
            unaff_RBP[0x13] = (float)(int)in_stack_00000050;
            unaff_RBP[0x12] = (float)(int)in_stack_00000070;
            fVar16 = pfVar11[1];
            fVar19 = pfVar11[2];
            unaff_RBP[0x71] = ((float)iVar6 + *pfVar11) * unaff_XMM12_Da;
            unaff_RBP[0x72] = (fVar17 + fVar16) * unaff_XMM12_Da;
            fVar16 = pfVar11[1];
            unaff_RBP[0x74] = ((float)iVar6 + *pfVar11) * unaff_XMM12_Da;
            unaff_RBP[0x73] = ((float)(int)in_stack_00000050 + fVar19) * unaff_XMM12_Da;
            unaff_RBP[0x75] = (fVar17 + fVar16) * unaff_XMM12_Da;
            fVar16 = pfVar11[1];
            fVar19 = pfVar11[2];
            unaff_RBP[0x2d] = (fVar17 + pfVar11[1]) * unaff_XMM12_Da;
            fVar20 = pfVar11[2];
            unaff_RBP[0x2c] = ((float)(int)in_stack_00000070 + *pfVar11) * unaff_XMM12_Da;
            fVar1 = pfVar11[2];
            unaff_RBP[0x2f] = ((float)(int)in_stack_00000070 + *pfVar11) * unaff_XMM12_Da;
            unaff_RBP[0x76] = ((float)iVar9 + fVar20) * unaff_XMM12_Da;
            unaff_RBP[0x2e] = ((float)iVar9 + fVar19) * unaff_XMM12_Da;
            unaff_RBP[0x30] = (fVar17 + fVar16) * unaff_XMM12_Da;
            unaff_RBP[0x31] = ((float)(int)in_stack_00000050 + fVar1) * unaff_XMM12_Da;
            FUN_14185e1f0(unaff_RBP + -0x18,unaff_RBP + 0x2f,unaff_RBP + 0x2c,unaff_RBP + 0x74,
                          unaff_RBP + 0x71);
            iVar6 = in_stack_00000070 + -1;
            lStack0000000000000068 = 2;
            iVar9 = (int)in_stack_00000050 + -1;
            fVar16 = fVar21;
            do {
              if ((((iVar6 < 0) || (iVar9 < 0)) || ((int)unaff_EBX <= iVar6)) ||
                 ((int)fVar8 <= iVar9)) {
                fVar17 = 0.0;
              }
              else {
                fVar17 = (float)(iVar9 * (int)unaff_EBX + iVar6);
                if ((uint)fVar22 <= (uint)fVar17) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar17,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                fVar17 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar17 * 4);
              }
              if (fVar17 <= fVar16) {
                fVar16 = fVar17;
              }
              if ((((int)in_stack_00000070 < 0) || (iVar9 < 0)) ||
                 (((int)unaff_EBX <= (int)in_stack_00000070 || ((int)fVar8 <= iVar9)))) {
                fVar17 = 0.0;
              }
              else {
                fVar17 = (float)(iVar9 * (int)unaff_EBX + in_stack_00000070);
                if ((uint)fVar22 <= (uint)fVar17) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar17,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                fVar17 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar17 * 4);
              }
              iVar9 = iVar9 + 1;
              if (fVar17 <= fVar16) {
                fVar16 = fVar17;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar17 = unaff_RBP[-8];
            uVar10 = (ulonglong)(uint)fVar17;
            if (fVar16 <= 0.0) {
              fVar16 = 0.0;
            }
            if (fVar17 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar17 + 1);
              lVar12 = *(longlong *)(unaff_RBP + -6);
              uVar10 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar12 + uVar10 * 0x10) = fVar16 / fVar21;
              *(undefined8 *)(lVar12 + 4 + uVar10 * 0x10) = 0;
              *(undefined4 *)(lVar12 + 0xc + uVar10 * 0x10) = 0x3f800000;
            }
            else {
              lVar12 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar17 + 1);
              *(float *)(lVar12 + uVar10 * 0x10) = fVar16 / fVar21;
              *(undefined8 *)(lVar12 + 4 + uVar10 * 0x10) = 0;
              *(undefined4 *)(lVar12 + 0xc + uVar10 * 0x10) = 0x3f800000;
            }
            iVar6 = in_stack_00000070 + -1;
            lStack0000000000000068 = 2;
            fVar16 = fVar21;
            iVar9 = (int)in_stack_00000050;
            do {
              if (((iVar6 < 0) || (iVar9 < 0)) ||
                 (((int)unaff_EBX <= iVar6 || ((int)fVar8 <= iVar9)))) {
                fVar17 = 0.0;
              }
              else {
                fVar17 = (float)(iVar9 * (int)unaff_EBX + iVar6);
                if ((uint)fVar22 <= (uint)fVar17) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar17,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                fVar17 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar17 * 4);
              }
              if (fVar17 <= fVar16) {
                fVar16 = fVar17;
              }
              if (((((int)in_stack_00000070 < 0) || (iVar9 < 0)) ||
                  ((int)unaff_EBX <= (int)in_stack_00000070)) || ((int)fVar8 <= iVar9)) {
                fVar17 = 0.0;
              }
              else {
                fVar17 = (float)(iVar9 * (int)unaff_EBX + in_stack_00000070);
                if ((uint)fVar22 <= (uint)fVar17) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar17,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                fVar17 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar17 * 4);
              }
              iVar9 = iVar9 + 1;
              if (fVar17 <= fVar16) {
                fVar16 = fVar17;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar8 = unaff_RBP[-8];
            uVar10 = (ulonglong)(uint)fVar8;
            if (fVar16 <= 0.0) {
              fVar16 = 0.0;
            }
            if (fVar8 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar8 + 1);
              lVar12 = *(longlong *)(unaff_RBP + -6);
              uVar10 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar12 + uVar10 * 0x10) = fVar16 / fVar21;
              *(undefined8 *)(lVar12 + 4 + uVar10 * 0x10) = 0;
              *(undefined4 *)(lVar12 + 0xc + uVar10 * 0x10) = 0x3f800000;
            }
            else {
              lVar12 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar8 + 1);
              *(float *)(lVar12 + uVar10 * 0x10) = fVar16 / fVar21;
              *(undefined8 *)(lVar12 + 4 + uVar10 * 0x10) = 0;
              *(undefined4 *)(lVar12 + 0xc + uVar10 * 0x10) = 0x3f800000;
            }
            iVar14 = (int)unaff_RBP[0xc4] + in_stack_00000070;
            iVar6 = (int)unaff_RBP[0xc4] + -1 + in_stack_00000070;
            lStack0000000000000068 = 2;
            fVar8 = fVar21;
            iVar9 = (int)in_stack_00000050;
            do {
              if (((iVar6 < 0) || (iVar9 < 0)) ||
                 (((int)unaff_EBX <= iVar6 || ((int)unaff_RBP[0xc2] <= iVar9)))) {
                fVar16 = 0.0;
              }
              else {
                fVar16 = (float)(iVar9 * (int)unaff_EBX + iVar6);
                if ((uint)fVar22 <= (uint)fVar16) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar16,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                fVar16 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar16 * 4);
              }
              if (fVar16 <= fVar8) {
                fVar8 = fVar16;
              }
              if (((iVar14 < 0) || (iVar9 < 0)) ||
                 (((int)unaff_EBX <= iVar14 || ((int)unaff_RBP[0xc2] <= iVar9)))) {
                fVar16 = 0.0;
              }
              else {
                fVar16 = (float)(iVar9 * (int)unaff_EBX + iVar14);
                if ((uint)fVar22 <= (uint)fVar16) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar16,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                fVar16 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar16 * 4);
              }
              iVar9 = iVar9 + 1;
              if (fVar16 <= fVar8) {
                fVar8 = fVar16;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar16 = unaff_RBP[-8];
            uVar10 = (ulonglong)(uint)fVar16;
            if (fVar8 <= 0.0) {
              fVar8 = 0.0;
            }
            if (fVar16 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar16 + 1);
              lVar12 = *(longlong *)(unaff_RBP + -6);
              uVar10 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar12 + uVar10 * 0x10) = fVar8 / fVar21;
              *(undefined8 *)(lVar12 + 4 + uVar10 * 0x10) = 0;
              *(undefined4 *)(lVar12 + 0xc + uVar10 * 0x10) = 0x3f800000;
            }
            else {
              lVar12 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar16 + 1);
              *(float *)(lVar12 + uVar10 * 0x10) = fVar8 / fVar21;
              *(undefined8 *)(lVar12 + 4 + uVar10 * 0x10) = 0;
              *(undefined4 *)(lVar12 + 0xc + uVar10 * 0x10) = 0x3f800000;
            }
            iVar14 = in_stack_00000070 + -1 + (int)unaff_RBP[0xc4];
            iVar9 = (int)unaff_RBP[0xc4] + in_stack_00000070;
            lStack0000000000000068 = 2;
            iVar6 = (int)in_stack_00000050 + -1;
            fVar8 = fVar21;
            do {
              if ((((iVar14 < 0) || (iVar6 < 0)) || ((int)unaff_EBX <= iVar14)) ||
                 ((int)unaff_RBP[0xc2] <= iVar6)) {
                fVar16 = 0.0;
              }
              else {
                fVar16 = (float)(iVar6 * (int)unaff_EBX + iVar14);
                if ((uint)fVar22 <= (uint)fVar16) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar16,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                fVar16 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar16 * 4);
              }
              if (fVar16 <= fVar8) {
                fVar8 = fVar16;
              }
              if (((iVar9 < 0) || (iVar6 < 0)) ||
                 (((int)unaff_EBX <= iVar9 || ((int)unaff_RBP[0xc2] <= iVar6)))) {
                fVar16 = 0.0;
              }
              else {
                fVar16 = (float)(iVar6 * (int)unaff_EBX + iVar9);
                if ((uint)fVar22 <= (uint)fVar16) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar16,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                fVar16 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar16 * 4);
              }
              iVar6 = iVar6 + 1;
              if (fVar16 <= fVar8) {
                fVar8 = fVar16;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar22 = unaff_RBP[-8];
            uVar10 = (ulonglong)(uint)fVar22;
            if (fVar8 <= 0.0) {
              fVar8 = 0.0;
            }
            if (fVar22 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar22 + 1);
              lVar12 = *(longlong *)(unaff_RBP + -6);
              uVar10 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar12 + uVar10 * 0x10) = fVar8 / fVar21;
              *(undefined8 *)(lVar12 + 4 + uVar10 * 0x10) = 0;
              *(undefined4 *)(lVar12 + 0xc + uVar10 * 0x10) = 0x3f800000;
            }
            else {
              lVar12 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar22 + 1);
              *(float *)(lVar12 + uVar10 * 0x10) = fVar8 / fVar21;
              *(undefined8 *)(lVar12 + 4 + uVar10 * 0x10) = 0;
              *(undefined4 *)(lVar12 + 0xc + uVar10 * 0x10) = 0x3f800000;
            }
            iVar6 = 0;
            fVar8 = 0.0;
            fVar22 = 0.0;
            unaff_RBP[6] = 0.0;
            iVar9 = (int)in_stack_00000050 + -1;
            iVar14 = in_stack_00000070 + -1;
            unaff_RBP[7] = 0.0;
            unaff_RBP[-0x1a] = 2.8026e-45;
            unaff_RBP[-0x19] = 0.0;
            do {
              fVar16 = unaff_RBP[0xc2];
              if (((-1 < iVar14) && (-1 < iVar9)) &&
                 ((iVar14 < (int)unaff_EBX && (iVar9 < (int)fVar16)))) {
                if (0.0 <= *(float *)(in_stack_00000058 +
                                     (longlong)
                                     (int)(in_stack_00000070 + -1 + iVar9 * (int)unaff_EBX) * 4)) {
                  uVar18 = iVar9 * (int)unaff_EBX + iVar14;
                  uVar10 = (ulonglong)uVar18;
                  if (in_stack_00000078 <= uVar18) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar10,in_stack_00000078);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    uVar7 = (*pcVar5)();
                    return uVar7;
                  }
                  iVar6 = iVar6 + 1;
                  fVar8 = fVar8 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
                  fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
                  fVar16 = unaff_RBP[0xc2];
                  unaff_RBP[6] = fVar8;
                  unaff_RBP[7] = fVar22;
                }
                else {
                  fVar16 = unaff_RBP[0xc2];
                }
              }
              if ((((-1 < (int)in_stack_00000070) && (-1 < iVar9)) &&
                  ((int)in_stack_00000070 < (int)unaff_EBX)) &&
                 ((iVar9 < (int)fVar16 &&
                  (uVar18 = iVar9 * (int)unaff_EBX + in_stack_00000070,
                  0.0 <= *(float *)(in_stack_00000058 + (longlong)(int)uVar18 * 4))))) {
                uVar10 = (ulonglong)uVar18;
                if (in_stack_00000078 <= uVar18) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar10,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                iVar6 = iVar6 + 1;
                fVar8 = fVar8 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
                fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
                unaff_RBP[6] = fVar8;
                unaff_RBP[7] = fVar22;
              }
              iVar9 = iVar9 + 1;
              pfVar11 = unaff_RBP + -0x1a;
              *(longlong *)pfVar11 = *(longlong *)pfVar11 + -1;
            } while (*(longlong *)pfVar11 != 0);
            if (iVar6 == 0) {
              uVar7 = *(undefined8 *)(unaff_RBP + 6);
            }
            else {
              unaff_RBP[0x15] = fVar22 / (float)iVar6;
              unaff_RBP[0x14] = fVar8 / (float)iVar6;
              uVar7 = *(undefined8 *)(unaff_RBP + 0x14);
            }
            fVar8 = unaff_RBP[-0xc];
            if (fVar8 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar8 + 1);
              fVar8 = unaff_RBP[-0xc];
            }
            iVar14 = in_stack_00000070 + -1;
            *unaff_RBP = 0.0;
            unaff_RBP[1] = 0.0;
            unaff_RBP[-0xc] = (float)((int)fVar8 + 1);
            fVar16 = 0.0;
            fVar22 = unaff_RBP[0xc2];
            fVar17 = 0.0;
            *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar8 * 8) = uVar7;
            iVar6 = 0;
            _in_stack_00000070 = 2;
            iVar9 = (int)in_stack_00000050;
            do {
              if (((-1 < iVar14) && (-1 < iVar9)) &&
                 ((iVar14 < (int)unaff_EBX &&
                  ((iVar9 < (int)fVar22 &&
                   (0.0 <= *(float *)(in_stack_00000058 + -4 +
                                     (longlong)(iVar9 * (int)unaff_EBX + iVar13) * 4))))))) {
                uVar18 = iVar9 * (int)unaff_EBX + iVar14;
                uVar10 = (ulonglong)uVar18;
                if (in_stack_00000078 <= uVar18) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar10,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                iVar6 = iVar6 + 1;
                fVar16 = fVar16 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
                fVar17 = fVar17 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
                *unaff_RBP = fVar16;
                unaff_RBP[1] = fVar17;
              }
              if ((((-1 < iVar13) && (-1 < iVar9)) && (iVar13 < (int)unaff_EBX)) &&
                 ((iVar9 < (int)fVar22 &&
                  (uVar18 = iVar9 * (int)unaff_EBX + iVar13,
                  0.0 <= *(float *)(in_stack_00000058 + (longlong)(int)uVar18 * 4))))) {
                uVar10 = (ulonglong)uVar18;
                if (in_stack_00000078 <= uVar18) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar10,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                iVar6 = iVar6 + 1;
                fVar16 = fVar16 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
                fVar17 = fVar17 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
                *unaff_RBP = fVar16;
                unaff_RBP[1] = fVar17;
              }
              iVar9 = iVar9 + 1;
              _in_stack_00000070 = _in_stack_00000070 + -1;
            } while (_in_stack_00000070 != 0);
            if (iVar6 == 0) {
              uVar7 = *(undefined8 *)unaff_RBP;
            }
            else {
              unaff_RBP[0x17] = fVar17 / (float)iVar6;
              unaff_RBP[0x16] = fVar16 / (float)iVar6;
              uVar7 = *(undefined8 *)(unaff_RBP + 0x16);
            }
            fVar8 = unaff_RBP[-0xc];
            if (fVar8 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar8 + 1);
              fVar8 = unaff_RBP[-0xc];
            }
            fVar22 = unaff_RBP[0xc4];
            unaff_RBP[-0xc] = (float)((int)fVar8 + 1);
            iVar14 = 0;
            unaff_RBP[2] = 0.0;
            fVar16 = 0.0;
            unaff_RBP[3] = 0.0;
            *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar8 * 8) = uVar7;
            iVar6 = (int)fVar22 + iVar13;
            iVar15 = (int)fVar22 + -1 + iVar13;
            fVar8 = 0.0;
            unaff_RBP[-0x1a] = 2.8026e-45;
            unaff_RBP[-0x19] = 0.0;
            iVar9 = (int)in_stack_00000050;
            do {
              fVar17 = unaff_RBP[0xc2];
              if (((-1 < iVar15) && (-1 < iVar9)) &&
                 ((iVar15 < (int)unaff_EBX && (iVar9 < (int)fVar17)))) {
                if (0.0 <= *(float *)(in_stack_00000058 +
                                     (longlong)(iVar9 * (int)unaff_EBX + -1 + (int)fVar22 + iVar13)
                                     * 4)) {
                  uVar18 = iVar9 * (int)unaff_EBX + iVar15;
                  uVar10 = (ulonglong)uVar18;
                  if (in_stack_00000078 <= uVar18) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar10,in_stack_00000078);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    uVar7 = (*pcVar5)();
                    return uVar7;
                  }
                  iVar14 = iVar14 + 1;
                  fVar16 = fVar16 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
                  fVar8 = fVar8 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
                  fVar17 = unaff_RBP[0xc2];
                  unaff_RBP[2] = fVar16;
                  unaff_RBP[3] = fVar8;
                }
                else {
                  fVar17 = unaff_RBP[0xc2];
                }
              }
              if ((((-1 < iVar6) && (-1 < iVar9)) && (iVar6 < (int)unaff_EBX)) &&
                 ((iVar9 < (int)fVar17 &&
                  (0.0 <= *(float *)(in_stack_00000058 +
                                    (longlong)(iVar9 * (int)unaff_EBX + (int)fVar22 + iVar13) * 4)))
                 )) {
                uVar18 = iVar9 * (int)unaff_EBX + iVar6;
                uVar10 = (ulonglong)uVar18;
                if (in_stack_00000078 <= uVar18) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar10,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                iVar14 = iVar14 + 1;
                fVar16 = fVar16 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
                fVar8 = fVar8 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
                unaff_RBP[2] = fVar16;
                unaff_RBP[3] = fVar8;
              }
              iVar9 = iVar9 + 1;
              pfVar11 = unaff_RBP + -0x1a;
              *(longlong *)pfVar11 = *(longlong *)pfVar11 + -1;
            } while (*(longlong *)pfVar11 != 0);
            if (iVar14 == 0) {
              uVar7 = *(undefined8 *)(unaff_RBP + 2);
            }
            else {
              unaff_RBP[0x19] = fVar8 / (float)iVar14;
              unaff_RBP[0x18] = fVar16 / (float)iVar14;
              uVar7 = *(undefined8 *)(unaff_RBP + 0x18);
            }
            fVar8 = unaff_RBP[-0xc];
            if (fVar8 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar8 + 1);
              fVar8 = unaff_RBP[-0xc];
            }
            fVar22 = unaff_RBP[0xc4];
            iVar14 = 0;
            unaff_RBP[-0xc] = (float)((int)fVar8 + 1);
            fVar16 = unaff_RBP[0xc2];
            fVar17 = 0.0;
            unaff_RBP[4] = 0.0;
            *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar8 * 8) = uVar7;
            iVar6 = (int)fVar22 + iVar13;
            iVar15 = (int)fVar22 + -1 + iVar13;
            iVar9 = (int)in_stack_00000050 + -1;
            unaff_RBP[5] = 0.0;
            fVar8 = 0.0;
            lStack0000000000000068 = 2;
            do {
              if (((-1 < iVar15) && (-1 < iVar9)) &&
                 ((iVar15 < (int)unaff_EBX &&
                  ((iVar9 < (int)fVar16 &&
                   (0.0 <= *(float *)(in_stack_00000058 +
                                     (longlong)(iVar9 * (int)unaff_EBX + -1 + (int)fVar22 + iVar13)
                                     * 4))))))) {
                uVar18 = iVar15 + iVar9 * (int)unaff_EBX;
                uVar10 = (ulonglong)uVar18;
                if (in_stack_00000078 <= uVar18) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar10,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                iVar14 = iVar14 + 1;
                fVar17 = fVar17 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
                fVar8 = fVar8 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
                unaff_RBP[4] = fVar17;
                unaff_RBP[5] = fVar8;
              }
              if ((((-1 < iVar6) && (-1 < iVar9)) && (iVar6 < (int)unaff_EBX)) &&
                 ((iVar9 < (int)fVar16 &&
                  (0.0 <= *(float *)(in_stack_00000058 +
                                    (longlong)(iVar9 * (int)unaff_EBX + (int)fVar22 + iVar13) * 4)))
                 )) {
                uVar18 = iVar9 * (int)unaff_EBX + iVar6;
                uVar10 = (ulonglong)uVar18;
                if (in_stack_00000078 <= uVar18) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar10,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar7 = (*pcVar5)();
                  return uVar7;
                }
                iVar14 = iVar14 + 1;
                fVar17 = fVar17 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar10 * 8);
                fVar8 = fVar8 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar10 * 8);
                unaff_RBP[4] = fVar17;
                unaff_RBP[5] = fVar8;
              }
              iVar9 = iVar9 + 1;
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            if (iVar14 == 0) {
              uVar7 = *(undefined8 *)(unaff_RBP + 4);
            }
            else {
              unaff_RBP[0x1b] = fVar8 / (float)iVar14;
              unaff_RBP[0x1a] = fVar17 / (float)iVar14;
              uVar7 = *(undefined8 *)(unaff_RBP + 0x1a);
            }
            fVar8 = unaff_RBP[-0xc];
            if (fVar8 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar8 + 1);
              fVar8 = unaff_RBP[-0xc];
              unaff_RBP[-0xc] = (float)((int)fVar8 + 1);
              *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar8 * 8) = uVar7;
            }
            else {
              unaff_RBP[-0xc] = (float)((int)fVar8 + 1);
              *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar8 * 8) = uVar7;
            }
            in_stack_00000070 = iVar13 + (int)unaff_RBP[0xc4];
            fVar22 = unaff_RBP[-0x1d];
            fVar8 = unaff_RBP[0xc2];
          }
          else {
            in_stack_00000070 = iVar9;
          }
          fVar16 = unaff_RBP[-0x1e];
        } while ((int)in_stack_00000070 < (int)unaff_EBX);
      }
      in_stack_00000050 = (float)((int)in_stack_00000050 + 1);
    } while ((int)in_stack_00000050 < (int)fVar8);
    iVar13 = 0;
    *(undefined8 *)(unaff_RBP + -0x1c) = *(undefined8 *)(unaff_RBP + -0x1c);
    pfVar11 = *(float **)(unaff_RBP + 200);
    do {
      iVar9 = 0;
      if (0 < (int)unaff_EBX) {
        iVar6 = 1;
        do {
          fVar21 = *(float *)(in_stack_00000058 + (longlong)(iVar13 * (int)unaff_EBX + iVar9) * 4);
          if (0.0 <= fVar21) {
            if ((iVar6 < 0) || ((int)unaff_EBX <= iVar9 + 1)) {
              fVar22 = unaff_XMM13_Da;
            }
            else {
              fVar22 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar13 * (int)unaff_EBX + iVar9 + 1) * 4);
            }
            iVar14 = iVar9 + -1;
            if ((iVar14 < 0) || ((int)unaff_EBX <= iVar14)) {
              fVar16 = unaff_XMM13_Da;
            }
            else {
              fVar16 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar13 * (int)unaff_EBX + iVar14) * 4);
            }
            iVar14 = iVar13 + 1;
            if ((iVar14 < 0) || ((int)fVar8 <= iVar14)) {
              fVar17 = unaff_XMM13_Da;
            }
            else {
              fVar17 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar14 * (int)unaff_EBX + iVar9) * 4);
            }
            iVar14 = iVar13 + -1;
            if ((iVar14 < 0) || ((int)fVar8 <= iVar14)) {
              fVar19 = unaff_XMM13_Da;
            }
            else {
              fVar19 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar14 * (int)unaff_EBX + iVar9) * 4);
            }
            if ((0.0 <= fVar22) && (fVar22 < fVar21)) {
              unaff_RBP[0x32] = 1.0;
              unaff_RBP[0x33] = 0.0;
              unaff_RBP[0x34] = 0.0;
              unaff_RBP[0x1e] = (float)iVar13;
              unaff_RBP[0x1c] = (float)(iVar13 + 1);
              fVar20 = pfVar11[1];
              fVar1 = pfVar11[2];
              unaff_RBP[0x35] = ((float)(iVar9 + 1) + *pfVar11) * unaff_XMM12_Da;
              unaff_RBP[0x36] = (fVar22 + fVar20) * unaff_XMM12_Da;
              fVar20 = *pfVar11;
              fVar2 = pfVar11[1];
              unaff_RBP[0x1f] = fVar22;
              fVar3 = pfVar11[1];
              unaff_RBP[0x37] = ((float)(iVar13 + 1) + fVar1) * unaff_XMM12_Da;
              unaff_RBP[0x38] = ((float)(iVar9 + 1) + fVar20) * unaff_XMM12_Da;
              unaff_RBP[0x39] = (fVar21 + fVar2) * unaff_XMM12_Da;
              fVar20 = pfVar11[1];
              fVar1 = pfVar11[2];
              unaff_RBP[0x3b] = ((float)(iVar9 + 1) + *pfVar11) * unaff_XMM12_Da;
              unaff_RBP[0x3c] = (fVar21 + fVar20) * unaff_XMM12_Da;
              unaff_RBP[0x3a] = ((float)(iVar13 + 1) + fVar1) * unaff_XMM12_Da;
              fVar20 = *pfVar11;
              fVar1 = pfVar11[2];
              unaff_RBP[0x40] = ((float)iVar13 + pfVar11[2]) * unaff_XMM12_Da;
              unaff_RBP[0x1d] = fVar21;
              unaff_RBP[0x3e] = ((float)(iVar9 + 1) + fVar20) * unaff_XMM12_Da;
              unaff_RBP[0x3f] = (fVar22 + fVar3) * unaff_XMM12_Da;
              unaff_RBP[0x3d] = ((float)iVar13 + fVar1) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x3e,unaff_RBP + 0x3b,unaff_RBP + 0x38,
                            unaff_RBP + 0x35);
            }
            if ((0.0 <= fVar16) && (fVar16 < fVar21)) {
              unaff_RBP[0x41] = -1.0;
              unaff_RBP[0x42] = 0.0;
              unaff_RBP[0x43] = 0.0;
              unaff_RBP[0x22] = (float)iVar13;
              unaff_RBP[0x20] = (float)(iVar13 + 1);
              fVar22 = pfVar11[1];
              fVar20 = pfVar11[2];
              unaff_RBP[0x44] = ((float)iVar9 + *pfVar11) * unaff_XMM12_Da;
              unaff_RBP[0x45] = (fVar16 + fVar22) * unaff_XMM12_Da;
              fVar22 = *pfVar11;
              fVar1 = pfVar11[1];
              unaff_RBP[0x23] = fVar16;
              fVar2 = pfVar11[1];
              unaff_RBP[0x46] = ((float)iVar13 + fVar20) * unaff_XMM12_Da;
              unaff_RBP[0x47] = ((float)iVar9 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x48] = (fVar21 + fVar1) * unaff_XMM12_Da;
              fVar22 = pfVar11[2];
              fVar20 = *pfVar11;
              unaff_RBP[0x4b] = (fVar21 + pfVar11[1]) * unaff_XMM12_Da;
              unaff_RBP[0x49] = ((float)iVar13 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x4a] = ((float)iVar9 + fVar20) * unaff_XMM12_Da;
              fVar22 = pfVar11[2];
              fVar20 = pfVar11[2];
              fVar1 = *pfVar11;
              unaff_RBP[0x21] = fVar21;
              unaff_RBP[0x4c] = ((float)(iVar13 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x4d] = ((float)iVar9 + fVar1) * unaff_XMM12_Da;
              unaff_RBP[0x4e] = (fVar16 + fVar2) * unaff_XMM12_Da;
              unaff_RBP[0x4f] = ((float)(iVar13 + 1) + fVar20) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x4d,unaff_RBP + 0x4a,unaff_RBP + 0x47,
                            unaff_RBP + 0x44);
            }
            if ((0.0 <= fVar17) && (fVar17 < fVar21)) {
              unaff_RBP[0x50] = 0.0;
              unaff_RBP[0x51] = 0.0;
              unaff_RBP[0x52] = 1.0;
              unaff_RBP[0x26] = (float)iVar9;
              unaff_RBP[0x24] = (float)(iVar9 + 1);
              fVar22 = pfVar11[2];
              unaff_RBP[0x54] = (fVar17 + pfVar11[1]) * unaff_XMM12_Da;
              fVar16 = *pfVar11;
              fVar20 = pfVar11[1];
              unaff_RBP[0x27] = fVar17;
              fVar1 = pfVar11[1];
              unaff_RBP[0x55] = ((float)(iVar13 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x53] = ((float)iVar9 + fVar16) * unaff_XMM12_Da;
              unaff_RBP[0x57] = (fVar21 + fVar20) * unaff_XMM12_Da;
              fVar22 = pfVar11[1];
              fVar16 = *pfVar11;
              unaff_RBP[0x58] = ((float)(iVar13 + 1) + pfVar11[2]) * unaff_XMM12_Da;
              unaff_RBP[0x5a] = (fVar21 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x25] = fVar21;
              unaff_RBP[0x56] = ((float)iVar9 + fVar16) * unaff_XMM12_Da;
              fVar22 = pfVar11[2];
              unaff_RBP[0x59] = ((float)(iVar9 + 1) + *pfVar11) * unaff_XMM12_Da;
              fVar16 = *pfVar11;
              fVar20 = pfVar11[2];
              unaff_RBP[0x5b] = ((float)(iVar13 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x5d] = (fVar17 + fVar1) * unaff_XMM12_Da;
              unaff_RBP[0x5c] = ((float)(iVar9 + 1) + fVar16) * unaff_XMM12_Da;
              unaff_RBP[0x5e] = ((float)(iVar13 + 1) + fVar20) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x5c,unaff_RBP + 0x59,unaff_RBP + 0x56,
                            unaff_RBP + 0x53);
            }
            if ((0.0 <= fVar19) && (fVar19 < fVar21)) {
              unaff_RBP[0x5f] = 0.0;
              unaff_RBP[0x60] = 0.0;
              unaff_RBP[0x61] = -1.0;
              unaff_RBP[0x2a] = (float)iVar9;
              unaff_RBP[0x28] = (float)(iVar9 + 1);
              fVar22 = *pfVar11;
              fVar16 = pfVar11[1];
              unaff_RBP[0x29] = fVar21;
              unaff_RBP[0x2b] = fVar19;
              fVar17 = pfVar11[1];
              unaff_RBP[0x62] = ((float)(iVar9 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[99] = (fVar19 + fVar16) * unaff_XMM12_Da;
              fVar22 = pfVar11[1];
              fVar16 = *pfVar11;
              unaff_RBP[0x66] = (fVar21 + pfVar11[1]) * unaff_XMM12_Da;
              fVar20 = pfVar11[2];
              unaff_RBP[0x65] = ((float)(iVar9 + 1) + fVar16) * unaff_XMM12_Da;
              fVar16 = pfVar11[2];
              fVar1 = *pfVar11;
              unaff_RBP[100] = ((float)iVar13 + fVar20) * unaff_XMM12_Da;
              unaff_RBP[0x6a] = ((float)iVar13 + fVar16) * unaff_XMM12_Da;
              fVar16 = pfVar11[2];
              unaff_RBP[0x68] = ((float)iVar9 + fVar1) * unaff_XMM12_Da;
              fVar20 = *pfVar11;
              unaff_RBP[0x6d] = ((float)iVar13 + pfVar11[2]) * unaff_XMM12_Da;
              unaff_RBP[0x67] = ((float)iVar13 + fVar16) * unaff_XMM12_Da;
              unaff_RBP[0x69] = (fVar21 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x6b] = ((float)iVar9 + fVar20) * unaff_XMM12_Da;
              unaff_RBP[0x6c] = (fVar19 + fVar17) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x6b,unaff_RBP + 0x68,unaff_RBP + 0x65,
                            unaff_RBP + 0x62);
            }
          }
          iVar9 = iVar9 + 1;
          iVar6 = iVar6 + 1;
        } while (iVar9 < (int)unaff_EBX);
      }
      iVar13 = iVar13 + 1;
    } while (iVar13 < (int)fVar8);
  }
  uVar7 = *(undefined8 *)(unaff_RBP + 0xc0);
  lVar12 = *(longlong *)(unaff_RBP + -0x1c);
  FUN_14185d100(unaff_RBP + -0x18,uVar7,&UNK_14619f248);
  FUN_14185d100(unaff_RBP + 0x78,uVar7,&UNK_14619f24c);
  FUN_141859af0(unaff_RBP + 0x78);
  FUN_141859af0(unaff_RBP + -0x18);
  if (lStack0000000000000060 != 0) {
    FUN_144d5e390(lStack0000000000000060,0);
  }
  if (*(longlong *)(unaff_RBP + 8) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + 8),0);
  }
  if (lVar12 != 0) {
    FUN_144d5e390(lVar12,0);
  }
  if (*(longlong *)(unaff_RBP + 0xc) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + 0xc),0);
  }
  if (*(longlong *)(unaff_RBP + -0x20) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + -0x20),0);
  }
  return uVar7;
}


