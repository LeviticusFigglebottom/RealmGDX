
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_14185a4d5(void)

{
  float fVar1;
  float fVar2;
  float fVar3;
  bool bVar4;
  code *pcVar5;
  longlong in_RAX;
  undefined8 uVar6;
  ulonglong uVar7;
  float *pfVar8;
  float unaff_EBX;
  float *unaff_RBP;
  int iVar9;
  longlong lVar10;
  int iVar11;
  uint unaff_R13D;
  int iVar12;
  int iVar13;
  float unaff_R14D;
  uint uVar14;
  float fVar15;
  float fVar16;
  int iVar17;
  float fVar18;
  float fVar19;
  float unaff_XMM6_Da;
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
  
  lStack0000000000000068 = in_RAX;
  do {
    iVar11 = 0;
    if (0 < (int)unaff_R14D) {
      do {
        iVar9 = -8;
        lStack0000000000000060 = CONCAT44(unaff_XMM6_Da,unaff_XMM6_Da);
        fVar20 = unaff_XMM6_Da;
        fVar21 = unaff_XMM6_Da;
        fVar22 = unaff_XMM6_Da;
        if (-8 < (int)unaff_EBX) {
          do {
            if (iVar9 + 8 < (int)unaff_EBX) {
              uVar14 = iVar11 * (int)unaff_EBX + 8 + iVar9;
              uVar7 = (ulonglong)uVar14;
              if (in_stack_00000078 <= uVar14) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar20 = fVar20 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
              fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
              lStack0000000000000060 = CONCAT44(fVar21,fVar20);
              if (unaff_R13D <= uVar14) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,unaff_R13D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + -0x1c) + uVar7 * 4);
            }
            if (iVar9 + -9 < 0) {
              if (-1 < iVar9) goto LAB_14185a768;
            }
            else {
              uVar14 = iVar11 * (int)unaff_EBX + -9 + iVar9;
              uVar7 = (ulonglong)uVar14;
              if (in_stack_00000078 <= uVar14) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar20 = fVar20 - *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
              fVar21 = fVar21 - *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
              lStack0000000000000060 = CONCAT44(fVar21,fVar20);
              if (unaff_R13D <= uVar14) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,unaff_R13D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar22 = fVar22 - *(float *)(*(longlong *)(unaff_RBP + -0x1c) + uVar7 * 4);
LAB_14185a768:
              fVar15 = (float)(iVar11 * (int)unaff_EBX + iVar9);
              uVar7 = (ulonglong)(uint)fVar15;
              if ((uint)in_stack_00000050 <= (uint)fVar15) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar15,in_stack_00000050);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              *(longlong *)(*(longlong *)(unaff_RBP + 0xc) + uVar7 * 8) = lStack0000000000000060;
              if ((uint)unaff_RBP[0xc4] <= (uint)fVar15) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,unaff_RBP[0xc4]);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              *(float *)(*(longlong *)(unaff_RBP + 8) + uVar7 * 4) = fVar22;
            }
            iVar9 = iVar9 + 1;
          } while (iVar9 < (int)unaff_EBX);
          unaff_R14D = unaff_RBP[0xc2];
        }
        iVar11 = iVar11 + 1;
      } while (iVar11 < (int)unaff_R14D);
    }
    iVar11 = 0;
    if (0 < (int)unaff_EBX) {
      do {
        iVar9 = -8;
        fVar20 = unaff_XMM6_Da;
        fVar21 = unaff_XMM6_Da;
        fVar22 = unaff_XMM6_Da;
        if (-8 < (int)unaff_R14D) {
          do {
            if (iVar9 + 8 < (int)unaff_R14D) {
              fVar16 = (float)((iVar9 + 8) * (int)unaff_EBX + iVar11);
              uVar7 = (ulonglong)(uint)fVar16;
              if ((uint)in_stack_00000050 <= (uint)fVar16) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar16,in_stack_00000050);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar15 = unaff_RBP[0xc4];
              fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + 0xc) + uVar7 * 8);
              fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + 0xc) + 4 + uVar7 * 8);
              if ((uint)fVar15 <= (uint)fVar16) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,fVar15);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar20 = fVar20 + *(float *)(*(longlong *)(unaff_RBP + 8) + uVar7 * 4);
            }
            else {
              fVar15 = unaff_RBP[0xc4];
            }
            if (-1 < iVar9 + -9) {
              fVar16 = (float)((iVar9 + -9) * (int)unaff_EBX + iVar11);
              uVar7 = (ulonglong)(uint)fVar16;
              if ((uint)in_stack_00000050 <= (uint)fVar16) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,fVar16,in_stack_00000050);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar21 = fVar21 - *(float *)(*(longlong *)(unaff_RBP + 0xc) + uVar7 * 8);
              fVar22 = fVar22 - *(float *)(*(longlong *)(unaff_RBP + 0xc) + 4 + uVar7 * 8);
              if ((uint)fVar15 <= (uint)fVar16) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,fVar15);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar20 = fVar20 - *(float *)(*(longlong *)(unaff_RBP + 8) + uVar7 * 4);
            }
            if (-1 < iVar9) {
              uVar14 = iVar9 * (int)unaff_EBX + iVar11;
              bVar4 = *(float *)(in_stack_00000058 + (longlong)(int)uVar14 * 4) < unaff_XMM6_Da;
              if ((bVar4) || (fVar20 <= unaff_XMM6_Da)) {
                unaff_RBP[-0x1a] = 0.0;
                unaff_RBP[-0x19] = 0.0;
                uVar6 = *(undefined8 *)(unaff_RBP + -0x1a);
              }
              else {
                unaff_RBP[0xf] = fVar22 / fVar20;
                unaff_RBP[0xe] = fVar21 / fVar20;
                uVar6 = *(undefined8 *)(unaff_RBP + 0xe);
              }
              uVar7 = (ulonglong)uVar14;
              if (in_stack_00000078 <= uVar14) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              *(undefined8 *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8) = uVar6;
              if (bVar4) {
                fVar15 = unaff_XMM6_Da;
              }
              else {
                fVar15 = unaff_XMM11_Da;
              }
              if (in_stack_00000070 <= (uint)(iVar9 * (int)unaff_EBX + iVar11)) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,in_stack_00000070);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              *(float *)(*(longlong *)(unaff_RBP + -0x1c) + uVar7 * 4) = fVar15;
            }
            unaff_R14D = unaff_RBP[0xc2];
            iVar9 = iVar9 + 1;
          } while (iVar9 < (int)unaff_R14D);
        }
        iVar11 = iVar11 + 1;
      } while (iVar11 < (int)unaff_EBX);
    }
    fVar20 = _DAT_145d947ac;
    lStack0000000000000068 = lStack0000000000000068 + -1;
    unaff_R13D = in_stack_00000070;
  } while (lStack0000000000000068 != 0);
  fVar21 = unaff_RBP[0xc2];
  unaff_RBP[-0x1d] = 0.0;
  fVar15 = (float)((int)fVar21 * (int)unaff_EBX);
  lStack0000000000000060 = 0;
  fVar22 = 0.0;
  if (fVar15 != 0.0) {
    uVar7 = 2;
    if (2 < (uint)fVar15) {
      uVar7 = (ulonglong)(uint)fVar15;
    }
    lStack0000000000000060 = FUN_144d5e4c0(0,uVar7 << 2,0);
    if (lStack0000000000000060 == 0) {
      FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      uVar6 = (*pcVar5)();
      return uVar6;
    }
    unaff_RBP[-0x1d] = fVar15;
    fVar22 = fVar15;
  }
  uVar7 = 0;
  if (0 < (int)fVar21 * (int)unaff_EBX) {
    lVar10 = 0;
    do {
      if (unaff_XMM6_Da < *(float *)(lVar10 + in_stack_00000058) ||
          unaff_XMM6_Da == *(float *)(lVar10 + in_stack_00000058)) {
        fVar15 = fVar20;
      }
      else {
        fVar15 = unaff_XMM6_Da;
      }
      if ((uint)fVar22 <= (uint)(float)uVar7) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,fVar22);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        uVar6 = (*pcVar5)();
        return uVar6;
      }
      *(float *)(lStack0000000000000060 + uVar7 * 4) = fVar15;
      lVar10 = lVar10 + 4;
      uVar14 = (int)(float)uVar7 + 1;
      uVar7 = (ulonglong)uVar14;
    } while ((int)uVar14 < (int)unaff_EBX * (int)fVar21);
    unaff_EBX = unaff_RBP[-0x1e];
    fVar21 = unaff_RBP[0xc2];
  }
  fVar16 = _DAT_14619f2c0;
  fVar15 = 0.0;
  unaff_RBP[0xc4] = 0.0;
  if (0 < (int)fVar21) {
    do {
      iVar11 = 0;
      if (0 < (int)unaff_EBX) {
        fVar15 = unaff_RBP[0xc4];
        fVar21 = (float)((int)unaff_EBX * (int)fVar15);
        unaff_RBP[-0x1e] = fVar21;
        do {
          fVar21 = (float)(iVar11 + (int)fVar21);
          uVar7 = (ulonglong)(uint)fVar21;
          if ((uint)fVar22 <= (uint)fVar21) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,fVar21,fVar22);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            uVar6 = (*pcVar5)();
            return uVar6;
          }
          if (iVar11 != 0) {
            fVar21 = (float)((int)fVar21 - 1);
            if ((uint)fVar22 <= (uint)fVar21) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar21,fVar22);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              uVar6 = (*pcVar5)();
              return uVar6;
            }
            fVar18 = *(float *)(lStack0000000000000060 + uVar7 * 4);
            fVar21 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar21 * 4) +
                     unaff_XMM11_Da;
            if (fVar21 <= fVar18) {
              fVar18 = fVar21;
            }
            *(float *)(lStack0000000000000060 + uVar7 * 4) = fVar18;
          }
          if (fVar15 != 0.0) {
            iVar9 = ((int)fVar15 + -1) * (int)unaff_EBX;
            fVar21 = (float)(iVar9 + iVar11);
            if ((uint)fVar22 <= (uint)fVar21) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar21,fVar22);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              uVar6 = (*pcVar5)();
              return uVar6;
            }
            fVar18 = *(float *)(lStack0000000000000060 + uVar7 * 4);
            fVar19 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar21 * 4) +
                     unaff_XMM11_Da;
            if (fVar19 <= fVar18) {
              fVar18 = fVar19;
            }
            *(float *)(lStack0000000000000060 + uVar7 * 4) = fVar18;
            if (iVar11 != 0) {
              fVar21 = (float)((int)fVar21 - 1);
              if ((uint)fVar22 <= (uint)fVar21) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar21,fVar22);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar18 = *(float *)(lStack0000000000000060 + uVar7 * 4);
              fVar21 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar21 * 4) + fVar16;
              if (fVar21 <= fVar18) {
                fVar18 = fVar21;
              }
              *(float *)(lStack0000000000000060 + uVar7 * 4) = fVar18;
            }
            if (iVar11 < (int)unaff_EBX + -1) {
              fVar21 = (float)(iVar11 + 1 + iVar9);
              if ((uint)fVar22 <= (uint)fVar21) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar21,fVar22);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar18 = *(float *)(lStack0000000000000060 + uVar7 * 4);
              fVar21 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar21 * 4) + fVar16;
              if (fVar21 <= fVar18) {
                fVar18 = fVar21;
              }
              *(float *)(lStack0000000000000060 + uVar7 * 4) = fVar18;
            }
          }
          fVar21 = unaff_RBP[-0x1e];
          iVar11 = iVar11 + 1;
        } while (iVar11 < (int)unaff_EBX);
        fVar21 = unaff_RBP[0xc2];
        fVar15 = unaff_RBP[0xc4];
      }
      fVar15 = (float)((int)fVar15 + 1);
      unaff_RBP[0xc4] = fVar15;
    } while ((int)fVar15 < (int)fVar21);
  }
  in_stack_00000070 = (int)fVar21 + -1;
  if (-1 < (int)in_stack_00000070) {
    in_stack_00000050 = fVar21;
    do {
      uVar14 = (int)unaff_EBX - 1;
      if (-1 < (int)uVar14) {
        unaff_RBP[-0x1e] = (float)((int)unaff_EBX * in_stack_00000070);
        fVar21 = (float)((int)fVar21 + -1);
        fVar15 = unaff_RBP[-0x1e];
        unaff_RBP[0xc4] = fVar21;
        do {
          fVar18 = (float)(uVar14 + (int)fVar15);
          uVar7 = (ulonglong)(uint)fVar18;
          if ((uint)fVar22 <= (uint)fVar18) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,fVar18,fVar22);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            uVar6 = (*pcVar5)();
            return uVar6;
          }
          if (uVar14 < (int)unaff_EBX - 1U) {
            fVar18 = (float)((int)fVar18 + 1);
            if ((uint)fVar22 <= (uint)fVar18) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar18,fVar22);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              uVar6 = (*pcVar5)();
              return uVar6;
            }
            fVar21 = unaff_RBP[0xc4];
            fVar19 = *(float *)(lStack0000000000000060 + uVar7 * 4);
            fVar18 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar18 * 4) +
                     unaff_XMM11_Da;
            if (fVar18 <= fVar19) {
              fVar19 = fVar18;
            }
            *(float *)(lStack0000000000000060 + uVar7 * 4) = fVar19;
          }
          if ((int)in_stack_00000070 < (int)fVar21) {
            fVar21 = (float)(uVar14 + (int)in_stack_00000050 * (int)unaff_EBX);
            if ((uint)fVar22 <= (uint)fVar21) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar21,fVar22);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              uVar6 = (*pcVar5)();
              return uVar6;
            }
            fVar18 = *(float *)(lStack0000000000000060 + uVar7 * 4);
            fVar19 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar21 * 4) +
                     unaff_XMM11_Da;
            if (fVar19 <= fVar18) {
              fVar18 = fVar19;
            }
            *(float *)(lStack0000000000000060 + uVar7 * 4) = fVar18;
            if (uVar14 < (int)unaff_EBX - 1U) {
              fVar21 = (float)((int)fVar21 + 1);
              if ((uint)fVar22 <= (uint)fVar21) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar21,fVar22);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar18 = *(float *)(lStack0000000000000060 + uVar7 * 4);
              fVar21 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar21 * 4) + fVar16;
              if (fVar21 <= fVar18) {
                fVar18 = fVar21;
              }
              *(float *)(lStack0000000000000060 + uVar7 * 4) = fVar18;
            }
            if (uVar14 != 0) {
              fVar21 = (float)((uVar14 - 1) + (int)in_stack_00000050 * (int)unaff_EBX);
              if ((uint)fVar22 <= (uint)fVar21) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar21,fVar22);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar6 = (*pcVar5)();
                return uVar6;
              }
              fVar18 = *(float *)(lStack0000000000000060 + uVar7 * 4);
              fVar21 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar21 * 4) + fVar16;
              if (fVar21 <= fVar18) {
                fVar18 = fVar21;
              }
              *(float *)(lStack0000000000000060 + uVar7 * 4) = fVar18;
            }
            fVar21 = unaff_RBP[0xc4];
          }
          uVar14 = uVar14 - 1;
        } while (-1 < (int)uVar14);
        fVar21 = unaff_RBP[0xc2];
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
  if (0 < (int)fVar21) {
    do {
      in_stack_00000070 = 0;
      if (0 < (int)unaff_EBX) {
        fVar15 = (float)((int)unaff_EBX * (int)in_stack_00000050);
        unaff_RBP[-0x1e] = fVar15;
        do {
          iVar11 = in_stack_00000070;
          iVar9 = in_stack_00000070 + 1;
          fVar16 = *(float *)(in_stack_00000058 +
                             (longlong)(int)((int)fVar15 + in_stack_00000070) * 4);
          if (unaff_XMM6_Da <= fVar16) {
            lVar10 = 1;
            unaff_RBP[0xc4] = 1.4013e-45;
            fVar19 = 1.4013e-45;
            fVar18 = 1.4013e-45;
            if (iVar9 < (int)unaff_EBX) {
              pfVar8 = (float *)(in_stack_00000058 +
                                ((longlong)(int)((int)fVar15 + in_stack_00000070) + 1) * 4);
              do {
                fVar18 = fVar19;
                if (((int)unaff_RBP[0xca] <= lVar10) || (*pfVar8 != fVar16)) break;
                fVar19 = (float)((int)fVar19 + 1);
                iVar9 = iVar9 + 1;
                lVar10 = lVar10 + 1;
                pfVar8 = pfVar8 + 1;
                fVar18 = fVar19;
              } while (iVar9 < (int)unaff_EBX);
              unaff_RBP[0xc4] = fVar18;
            }
            pfVar8 = *(float **)(unaff_RBP + 200);
            iVar17 = (int)fVar18 + in_stack_00000070;
            iVar9 = (int)in_stack_00000050 + 1;
            unaff_RBP[0x6e] = 0.0;
            unaff_RBP[0x6f] = 1.0;
            unaff_RBP[0x70] = 0.0;
            unaff_RBP[0x10] = (float)iVar17;
            unaff_RBP[0x11] = (float)iVar9;
            unaff_RBP[0x13] = (float)(int)in_stack_00000050;
            unaff_RBP[0x12] = (float)(int)in_stack_00000070;
            fVar15 = pfVar8[1];
            fVar18 = pfVar8[2];
            unaff_RBP[0x71] = ((float)iVar17 + *pfVar8) * unaff_XMM12_Da;
            unaff_RBP[0x72] = (fVar16 + fVar15) * unaff_XMM12_Da;
            fVar15 = pfVar8[1];
            unaff_RBP[0x74] = ((float)iVar17 + *pfVar8) * unaff_XMM12_Da;
            unaff_RBP[0x73] = ((float)(int)in_stack_00000050 + fVar18) * unaff_XMM12_Da;
            unaff_RBP[0x75] = (fVar16 + fVar15) * unaff_XMM12_Da;
            fVar15 = pfVar8[1];
            fVar18 = pfVar8[2];
            unaff_RBP[0x2d] = (fVar16 + pfVar8[1]) * unaff_XMM12_Da;
            fVar19 = pfVar8[2];
            unaff_RBP[0x2c] = ((float)(int)in_stack_00000070 + *pfVar8) * unaff_XMM12_Da;
            fVar1 = pfVar8[2];
            unaff_RBP[0x2f] = ((float)(int)in_stack_00000070 + *pfVar8) * unaff_XMM12_Da;
            unaff_RBP[0x76] = ((float)iVar9 + fVar19) * unaff_XMM12_Da;
            unaff_RBP[0x2e] = ((float)iVar9 + fVar18) * unaff_XMM12_Da;
            unaff_RBP[0x30] = (fVar16 + fVar15) * unaff_XMM12_Da;
            unaff_RBP[0x31] = ((float)(int)in_stack_00000050 + fVar1) * unaff_XMM12_Da;
            FUN_14185e1f0(unaff_RBP + -0x18,unaff_RBP + 0x2f,unaff_RBP + 0x2c,unaff_RBP + 0x74,
                          unaff_RBP + 0x71);
            iVar17 = in_stack_00000070 + -1;
            lStack0000000000000068 = 2;
            iVar9 = (int)in_stack_00000050 + -1;
            fVar15 = fVar20;
            do {
              if ((((iVar17 < 0) || (iVar9 < 0)) || ((int)unaff_EBX <= iVar17)) ||
                 ((int)fVar21 <= iVar9)) {
                fVar16 = unaff_XMM6_Da;
              }
              else {
                fVar16 = (float)(iVar9 * (int)unaff_EBX + iVar17);
                if ((uint)fVar22 <= (uint)fVar16) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar16,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                fVar16 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar16 * 4);
              }
              if (fVar16 <= fVar15) {
                fVar15 = fVar16;
              }
              if ((((int)in_stack_00000070 < 0) || (iVar9 < 0)) ||
                 (((int)unaff_EBX <= (int)in_stack_00000070 || ((int)fVar21 <= iVar9)))) {
                fVar16 = unaff_XMM6_Da;
              }
              else {
                fVar16 = (float)(iVar9 * (int)unaff_EBX + in_stack_00000070);
                if ((uint)fVar22 <= (uint)fVar16) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar16,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                fVar16 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar16 * 4);
              }
              iVar9 = iVar9 + 1;
              if (fVar16 <= fVar15) {
                fVar15 = fVar16;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar16 = unaff_RBP[-8];
            uVar7 = (ulonglong)(uint)fVar16;
            if (fVar15 <= unaff_XMM6_Da) {
              fVar15 = unaff_XMM6_Da;
            }
            if (fVar16 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar16 + 1);
              lVar10 = *(longlong *)(unaff_RBP + -6);
              uVar7 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar10 + uVar7 * 0x10) = fVar15 / fVar20;
              *(undefined8 *)(lVar10 + 4 + uVar7 * 0x10) = 0;
              *(undefined4 *)(lVar10 + 0xc + uVar7 * 0x10) = 0x3f800000;
            }
            else {
              lVar10 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar16 + 1);
              *(float *)(lVar10 + uVar7 * 0x10) = fVar15 / fVar20;
              *(undefined8 *)(lVar10 + 4 + uVar7 * 0x10) = 0;
              *(undefined4 *)(lVar10 + 0xc + uVar7 * 0x10) = 0x3f800000;
            }
            iVar17 = in_stack_00000070 + -1;
            lStack0000000000000068 = 2;
            fVar15 = fVar20;
            iVar9 = (int)in_stack_00000050;
            do {
              if (((iVar17 < 0) || (iVar9 < 0)) ||
                 (((int)unaff_EBX <= iVar17 || ((int)fVar21 <= iVar9)))) {
                fVar16 = unaff_XMM6_Da;
              }
              else {
                fVar16 = (float)(iVar9 * (int)unaff_EBX + iVar17);
                if ((uint)fVar22 <= (uint)fVar16) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar16,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                fVar16 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar16 * 4);
              }
              if (fVar16 <= fVar15) {
                fVar15 = fVar16;
              }
              if (((((int)in_stack_00000070 < 0) || (iVar9 < 0)) ||
                  ((int)unaff_EBX <= (int)in_stack_00000070)) || ((int)fVar21 <= iVar9)) {
                fVar16 = unaff_XMM6_Da;
              }
              else {
                fVar16 = (float)(iVar9 * (int)unaff_EBX + in_stack_00000070);
                if ((uint)fVar22 <= (uint)fVar16) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar16,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                fVar16 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar16 * 4);
              }
              iVar9 = iVar9 + 1;
              if (fVar16 <= fVar15) {
                fVar15 = fVar16;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar21 = unaff_RBP[-8];
            uVar7 = (ulonglong)(uint)fVar21;
            if (fVar15 <= unaff_XMM6_Da) {
              fVar15 = unaff_XMM6_Da;
            }
            if (fVar21 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar21 + 1);
              lVar10 = *(longlong *)(unaff_RBP + -6);
              uVar7 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar10 + uVar7 * 0x10) = fVar15 / fVar20;
              *(undefined8 *)(lVar10 + 4 + uVar7 * 0x10) = 0;
              *(undefined4 *)(lVar10 + 0xc + uVar7 * 0x10) = 0x3f800000;
            }
            else {
              lVar10 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar21 + 1);
              *(float *)(lVar10 + uVar7 * 0x10) = fVar15 / fVar20;
              *(undefined8 *)(lVar10 + 4 + uVar7 * 0x10) = 0;
              *(undefined4 *)(lVar10 + 0xc + uVar7 * 0x10) = 0x3f800000;
            }
            iVar12 = (int)unaff_RBP[0xc4] + in_stack_00000070;
            iVar17 = (int)unaff_RBP[0xc4] + -1 + in_stack_00000070;
            lStack0000000000000068 = 2;
            fVar21 = fVar20;
            iVar9 = (int)in_stack_00000050;
            do {
              if (((iVar17 < 0) || (iVar9 < 0)) ||
                 (((int)unaff_EBX <= iVar17 || ((int)unaff_RBP[0xc2] <= iVar9)))) {
                fVar15 = unaff_XMM6_Da;
              }
              else {
                fVar15 = (float)(iVar9 * (int)unaff_EBX + iVar17);
                if ((uint)fVar22 <= (uint)fVar15) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar15,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                fVar15 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar15 * 4);
              }
              if (fVar15 <= fVar21) {
                fVar21 = fVar15;
              }
              if (((iVar12 < 0) || (iVar9 < 0)) ||
                 (((int)unaff_EBX <= iVar12 || ((int)unaff_RBP[0xc2] <= iVar9)))) {
                fVar15 = unaff_XMM6_Da;
              }
              else {
                fVar15 = (float)(iVar9 * (int)unaff_EBX + iVar12);
                if ((uint)fVar22 <= (uint)fVar15) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar15,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                fVar15 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar15 * 4);
              }
              iVar9 = iVar9 + 1;
              if (fVar15 <= fVar21) {
                fVar21 = fVar15;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar15 = unaff_RBP[-8];
            uVar7 = (ulonglong)(uint)fVar15;
            if (fVar21 <= unaff_XMM6_Da) {
              fVar21 = unaff_XMM6_Da;
            }
            if (fVar15 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar15 + 1);
              lVar10 = *(longlong *)(unaff_RBP + -6);
              uVar7 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar10 + uVar7 * 0x10) = fVar21 / fVar20;
              *(undefined8 *)(lVar10 + 4 + uVar7 * 0x10) = 0;
              *(undefined4 *)(lVar10 + 0xc + uVar7 * 0x10) = 0x3f800000;
            }
            else {
              lVar10 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar15 + 1);
              *(float *)(lVar10 + uVar7 * 0x10) = fVar21 / fVar20;
              *(undefined8 *)(lVar10 + 4 + uVar7 * 0x10) = 0;
              *(undefined4 *)(lVar10 + 0xc + uVar7 * 0x10) = 0x3f800000;
            }
            iVar12 = in_stack_00000070 + -1 + (int)unaff_RBP[0xc4];
            iVar9 = (int)unaff_RBP[0xc4] + in_stack_00000070;
            lStack0000000000000068 = 2;
            iVar17 = (int)in_stack_00000050 + -1;
            fVar21 = fVar20;
            do {
              if ((((iVar12 < 0) || (iVar17 < 0)) || ((int)unaff_EBX <= iVar12)) ||
                 ((int)unaff_RBP[0xc2] <= iVar17)) {
                fVar15 = unaff_XMM6_Da;
              }
              else {
                fVar15 = (float)(iVar17 * (int)unaff_EBX + iVar12);
                if ((uint)fVar22 <= (uint)fVar15) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar15,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                fVar15 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar15 * 4);
              }
              if (fVar15 <= fVar21) {
                fVar21 = fVar15;
              }
              if (((iVar9 < 0) || (iVar17 < 0)) ||
                 (((int)unaff_EBX <= iVar9 || ((int)unaff_RBP[0xc2] <= iVar17)))) {
                fVar15 = unaff_XMM6_Da;
              }
              else {
                fVar15 = (float)(iVar17 * (int)unaff_EBX + iVar9);
                if ((uint)fVar22 <= (uint)fVar15) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar15,fVar22);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                fVar15 = *(float *)(lStack0000000000000060 + (ulonglong)(uint)fVar15 * 4);
              }
              iVar17 = iVar17 + 1;
              if (fVar15 <= fVar21) {
                fVar21 = fVar15;
              }
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            fVar22 = unaff_RBP[-8];
            uVar7 = (ulonglong)(uint)fVar22;
            if (fVar21 <= unaff_XMM6_Da) {
              fVar21 = unaff_XMM6_Da;
            }
            if (fVar22 == unaff_RBP[-7]) {
              FUN_14133f350(unaff_RBP + -8,(int)fVar22 + 1);
              lVar10 = *(longlong *)(unaff_RBP + -6);
              uVar7 = (ulonglong)(uint)unaff_RBP[-8];
              unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
              *(float *)(lVar10 + uVar7 * 0x10) = fVar21 / fVar20;
              *(undefined8 *)(lVar10 + 4 + uVar7 * 0x10) = 0;
              *(undefined4 *)(lVar10 + 0xc + uVar7 * 0x10) = 0x3f800000;
            }
            else {
              lVar10 = *(longlong *)(unaff_RBP + -6);
              unaff_RBP[-8] = (float)((int)fVar22 + 1);
              *(float *)(lVar10 + uVar7 * 0x10) = fVar21 / fVar20;
              *(undefined8 *)(lVar10 + 4 + uVar7 * 0x10) = 0;
              *(undefined4 *)(lVar10 + 0xc + uVar7 * 0x10) = 0x3f800000;
            }
            iVar17 = 0;
            unaff_RBP[6] = unaff_XMM6_Da;
            iVar9 = (int)in_stack_00000050 + -1;
            iVar12 = in_stack_00000070 + -1;
            unaff_RBP[7] = unaff_XMM6_Da;
            unaff_RBP[-0x1a] = 2.8026e-45;
            unaff_RBP[-0x19] = 0.0;
            fVar21 = unaff_XMM6_Da;
            fVar22 = unaff_XMM6_Da;
            do {
              fVar15 = unaff_RBP[0xc2];
              if (((-1 < iVar12) && (-1 < iVar9)) &&
                 ((iVar12 < (int)unaff_EBX && (iVar9 < (int)fVar15)))) {
                if (unaff_XMM6_Da <=
                    *(float *)(in_stack_00000058 +
                              (longlong)(int)(in_stack_00000070 + -1 + iVar9 * (int)unaff_EBX) * 4))
                {
                  uVar14 = iVar9 * (int)unaff_EBX + iVar12;
                  uVar7 = (ulonglong)uVar14;
                  if (in_stack_00000078 <= uVar14) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar7,in_stack_00000078);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    uVar6 = (*pcVar5)();
                    return uVar6;
                  }
                  iVar17 = iVar17 + 1;
                  fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
                  fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
                  fVar15 = unaff_RBP[0xc2];
                  unaff_RBP[6] = fVar21;
                  unaff_RBP[7] = fVar22;
                }
                else {
                  fVar15 = unaff_RBP[0xc2];
                }
              }
              if ((((-1 < (int)in_stack_00000070) && (-1 < iVar9)) &&
                  ((int)in_stack_00000070 < (int)unaff_EBX)) &&
                 ((iVar9 < (int)fVar15 &&
                  (uVar14 = iVar9 * (int)unaff_EBX + in_stack_00000070,
                  unaff_XMM6_Da <= *(float *)(in_stack_00000058 + (longlong)(int)uVar14 * 4))))) {
                uVar7 = (ulonglong)uVar14;
                if (in_stack_00000078 <= uVar14) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar7,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                iVar17 = iVar17 + 1;
                fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
                fVar22 = fVar22 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
                unaff_RBP[6] = fVar21;
                unaff_RBP[7] = fVar22;
              }
              iVar9 = iVar9 + 1;
              pfVar8 = unaff_RBP + -0x1a;
              *(longlong *)pfVar8 = *(longlong *)pfVar8 + -1;
            } while (*(longlong *)pfVar8 != 0);
            if (iVar17 == 0) {
              uVar6 = *(undefined8 *)(unaff_RBP + 6);
            }
            else {
              unaff_RBP[0x15] = fVar22 / (float)iVar17;
              unaff_RBP[0x14] = fVar21 / (float)iVar17;
              uVar6 = *(undefined8 *)(unaff_RBP + 0x14);
            }
            fVar21 = unaff_RBP[-0xc];
            if (fVar21 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar21 + 1);
              fVar21 = unaff_RBP[-0xc];
            }
            iVar12 = in_stack_00000070 + -1;
            *unaff_RBP = unaff_XMM6_Da;
            unaff_RBP[1] = unaff_XMM6_Da;
            unaff_RBP[-0xc] = (float)((int)fVar21 + 1);
            fVar22 = unaff_RBP[0xc2];
            *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar21 * 8) = uVar6;
            iVar17 = 0;
            _in_stack_00000070 = 2;
            fVar21 = unaff_XMM6_Da;
            fVar15 = unaff_XMM6_Da;
            iVar9 = (int)in_stack_00000050;
            do {
              if (((-1 < iVar12) && (-1 < iVar9)) &&
                 ((iVar12 < (int)unaff_EBX &&
                  ((iVar9 < (int)fVar22 &&
                   (unaff_XMM6_Da <=
                    *(float *)(in_stack_00000058 + -4 +
                              (longlong)(iVar9 * (int)unaff_EBX + iVar11) * 4))))))) {
                uVar14 = iVar9 * (int)unaff_EBX + iVar12;
                uVar7 = (ulonglong)uVar14;
                if (in_stack_00000078 <= uVar14) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar7,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                iVar17 = iVar17 + 1;
                fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
                fVar15 = fVar15 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
                *unaff_RBP = fVar21;
                unaff_RBP[1] = fVar15;
              }
              if ((((-1 < iVar11) && (-1 < iVar9)) && (iVar11 < (int)unaff_EBX)) &&
                 ((iVar9 < (int)fVar22 &&
                  (uVar14 = iVar9 * (int)unaff_EBX + iVar11,
                  unaff_XMM6_Da <= *(float *)(in_stack_00000058 + (longlong)(int)uVar14 * 4))))) {
                uVar7 = (ulonglong)uVar14;
                if (in_stack_00000078 <= uVar14) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar7,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                iVar17 = iVar17 + 1;
                fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
                fVar15 = fVar15 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
                *unaff_RBP = fVar21;
                unaff_RBP[1] = fVar15;
              }
              iVar9 = iVar9 + 1;
              _in_stack_00000070 = _in_stack_00000070 + -1;
            } while (_in_stack_00000070 != 0);
            if (iVar17 == 0) {
              uVar6 = *(undefined8 *)unaff_RBP;
            }
            else {
              unaff_RBP[0x17] = fVar15 / (float)iVar17;
              unaff_RBP[0x16] = fVar21 / (float)iVar17;
              uVar6 = *(undefined8 *)(unaff_RBP + 0x16);
            }
            fVar21 = unaff_RBP[-0xc];
            if (fVar21 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar21 + 1);
              fVar21 = unaff_RBP[-0xc];
            }
            fVar22 = unaff_RBP[0xc4];
            unaff_RBP[-0xc] = (float)((int)fVar21 + 1);
            iVar12 = 0;
            unaff_RBP[2] = unaff_XMM6_Da;
            unaff_RBP[3] = unaff_XMM6_Da;
            *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar21 * 8) = uVar6;
            iVar17 = (int)fVar22 + iVar11;
            iVar13 = (int)fVar22 + -1 + iVar11;
            unaff_RBP[-0x1a] = 2.8026e-45;
            unaff_RBP[-0x19] = 0.0;
            fVar21 = unaff_XMM6_Da;
            fVar15 = unaff_XMM6_Da;
            iVar9 = (int)in_stack_00000050;
            do {
              fVar16 = unaff_RBP[0xc2];
              if (((-1 < iVar13) && (-1 < iVar9)) &&
                 ((iVar13 < (int)unaff_EBX && (iVar9 < (int)fVar16)))) {
                if (unaff_XMM6_Da <=
                    *(float *)(in_stack_00000058 +
                              (longlong)(iVar9 * (int)unaff_EBX + -1 + (int)fVar22 + iVar11) * 4)) {
                  uVar14 = iVar9 * (int)unaff_EBX + iVar13;
                  uVar7 = (ulonglong)uVar14;
                  if (in_stack_00000078 <= uVar14) {
                    FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar7,in_stack_00000078);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    uVar6 = (*pcVar5)();
                    return uVar6;
                  }
                  iVar12 = iVar12 + 1;
                  fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
                  fVar15 = fVar15 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
                  fVar16 = unaff_RBP[0xc2];
                  unaff_RBP[2] = fVar21;
                  unaff_RBP[3] = fVar15;
                }
                else {
                  fVar16 = unaff_RBP[0xc2];
                }
              }
              if ((((-1 < iVar17) && (-1 < iVar9)) && (iVar17 < (int)unaff_EBX)) &&
                 ((iVar9 < (int)fVar16 &&
                  (unaff_XMM6_Da <=
                   *(float *)(in_stack_00000058 +
                             (longlong)(iVar9 * (int)unaff_EBX + (int)fVar22 + iVar11) * 4))))) {
                uVar14 = iVar9 * (int)unaff_EBX + iVar17;
                uVar7 = (ulonglong)uVar14;
                if (in_stack_00000078 <= uVar14) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar7,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                iVar12 = iVar12 + 1;
                fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
                fVar15 = fVar15 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
                unaff_RBP[2] = fVar21;
                unaff_RBP[3] = fVar15;
              }
              iVar9 = iVar9 + 1;
              pfVar8 = unaff_RBP + -0x1a;
              *(longlong *)pfVar8 = *(longlong *)pfVar8 + -1;
            } while (*(longlong *)pfVar8 != 0);
            if (iVar12 == 0) {
              uVar6 = *(undefined8 *)(unaff_RBP + 2);
            }
            else {
              unaff_RBP[0x19] = fVar15 / (float)iVar12;
              unaff_RBP[0x18] = fVar21 / (float)iVar12;
              uVar6 = *(undefined8 *)(unaff_RBP + 0x18);
            }
            fVar21 = unaff_RBP[-0xc];
            if (fVar21 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar21 + 1);
              fVar21 = unaff_RBP[-0xc];
            }
            fVar22 = unaff_RBP[0xc4];
            iVar12 = 0;
            unaff_RBP[-0xc] = (float)((int)fVar21 + 1);
            fVar15 = unaff_RBP[0xc2];
            unaff_RBP[4] = unaff_XMM6_Da;
            *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar21 * 8) = uVar6;
            iVar17 = (int)fVar22 + iVar11;
            iVar13 = (int)fVar22 + -1 + iVar11;
            iVar9 = (int)in_stack_00000050 + -1;
            unaff_RBP[5] = unaff_XMM6_Da;
            lStack0000000000000068 = 2;
            fVar21 = unaff_XMM6_Da;
            fVar16 = unaff_XMM6_Da;
            do {
              if (((-1 < iVar13) && (-1 < iVar9)) &&
                 ((iVar13 < (int)unaff_EBX &&
                  ((iVar9 < (int)fVar15 &&
                   (unaff_XMM6_Da <=
                    *(float *)(in_stack_00000058 +
                              (longlong)(iVar9 * (int)unaff_EBX + -1 + (int)fVar22 + iVar11) * 4))))
                  ))) {
                uVar14 = iVar13 + iVar9 * (int)unaff_EBX;
                uVar7 = (ulonglong)uVar14;
                if (in_stack_00000078 <= uVar14) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar7,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                iVar12 = iVar12 + 1;
                fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
                fVar16 = fVar16 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
                unaff_RBP[4] = fVar21;
                unaff_RBP[5] = fVar16;
              }
              if ((((-1 < iVar17) && (-1 < iVar9)) && (iVar17 < (int)unaff_EBX)) &&
                 ((iVar9 < (int)fVar15 &&
                  (unaff_XMM6_Da <=
                   *(float *)(in_stack_00000058 +
                             (longlong)(iVar9 * (int)unaff_EBX + (int)fVar22 + iVar11) * 4))))) {
                uVar14 = iVar9 * (int)unaff_EBX + iVar17;
                uVar7 = (ulonglong)uVar14;
                if (in_stack_00000078 <= uVar14) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar7,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar6 = (*pcVar5)();
                  return uVar6;
                }
                iVar12 = iVar12 + 1;
                fVar21 = fVar21 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar7 * 8);
                fVar16 = fVar16 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar7 * 8);
                unaff_RBP[4] = fVar21;
                unaff_RBP[5] = fVar16;
              }
              iVar9 = iVar9 + 1;
              lStack0000000000000068 = lStack0000000000000068 + -1;
            } while (lStack0000000000000068 != 0);
            if (iVar12 == 0) {
              uVar6 = *(undefined8 *)(unaff_RBP + 4);
            }
            else {
              unaff_RBP[0x1b] = fVar16 / (float)iVar12;
              unaff_RBP[0x1a] = fVar21 / (float)iVar12;
              uVar6 = *(undefined8 *)(unaff_RBP + 0x1a);
            }
            fVar21 = unaff_RBP[-0xc];
            if (fVar21 == unaff_RBP[-0xb]) {
              FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar21 + 1);
              fVar21 = unaff_RBP[-0xc];
              unaff_RBP[-0xc] = (float)((int)fVar21 + 1);
              *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar21 * 8) = uVar6;
            }
            else {
              unaff_RBP[-0xc] = (float)((int)fVar21 + 1);
              *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar21 * 8) = uVar6;
            }
            in_stack_00000070 = iVar11 + (int)unaff_RBP[0xc4];
            fVar22 = unaff_RBP[-0x1d];
            fVar21 = unaff_RBP[0xc2];
          }
          else {
            in_stack_00000070 = iVar9;
          }
          fVar15 = unaff_RBP[-0x1e];
        } while ((int)in_stack_00000070 < (int)unaff_EBX);
      }
      in_stack_00000050 = (float)((int)in_stack_00000050 + 1);
    } while ((int)in_stack_00000050 < (int)fVar21);
    iVar11 = 0;
    *(undefined8 *)(unaff_RBP + -0x1c) = *(undefined8 *)(unaff_RBP + -0x1c);
    pfVar8 = *(float **)(unaff_RBP + 200);
    do {
      iVar9 = 0;
      if (0 < (int)unaff_EBX) {
        iVar17 = 1;
        do {
          fVar20 = *(float *)(in_stack_00000058 + (longlong)(iVar11 * (int)unaff_EBX + iVar9) * 4);
          if (unaff_XMM6_Da <= fVar20) {
            if ((iVar17 < 0) || ((int)unaff_EBX <= iVar9 + 1)) {
              fVar22 = unaff_XMM13_Da;
            }
            else {
              fVar22 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar11 * (int)unaff_EBX + iVar9 + 1) * 4);
            }
            iVar12 = iVar9 + -1;
            if ((iVar12 < 0) || ((int)unaff_EBX <= iVar12)) {
              fVar15 = unaff_XMM13_Da;
            }
            else {
              fVar15 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar11 * (int)unaff_EBX + iVar12) * 4);
            }
            iVar12 = iVar11 + 1;
            if ((iVar12 < 0) || ((int)fVar21 <= iVar12)) {
              fVar16 = unaff_XMM13_Da;
            }
            else {
              fVar16 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar12 * (int)unaff_EBX + iVar9) * 4);
            }
            iVar12 = iVar11 + -1;
            if ((iVar12 < 0) || ((int)fVar21 <= iVar12)) {
              fVar18 = unaff_XMM13_Da;
            }
            else {
              fVar18 = *(float *)(in_stack_00000058 +
                                 (longlong)(iVar12 * (int)unaff_EBX + iVar9) * 4);
            }
            if ((unaff_XMM6_Da <= fVar22) && (fVar22 < fVar20)) {
              unaff_RBP[0x32] = 1.0;
              unaff_RBP[0x33] = 0.0;
              unaff_RBP[0x34] = 0.0;
              unaff_RBP[0x1e] = (float)iVar11;
              unaff_RBP[0x1c] = (float)(iVar11 + 1);
              fVar19 = pfVar8[1];
              fVar1 = pfVar8[2];
              unaff_RBP[0x35] = ((float)(iVar9 + 1) + *pfVar8) * unaff_XMM12_Da;
              unaff_RBP[0x36] = (fVar22 + fVar19) * unaff_XMM12_Da;
              fVar19 = *pfVar8;
              fVar2 = pfVar8[1];
              unaff_RBP[0x1f] = fVar22;
              fVar3 = pfVar8[1];
              unaff_RBP[0x37] = ((float)(iVar11 + 1) + fVar1) * unaff_XMM12_Da;
              unaff_RBP[0x38] = ((float)(iVar9 + 1) + fVar19) * unaff_XMM12_Da;
              unaff_RBP[0x39] = (fVar20 + fVar2) * unaff_XMM12_Da;
              fVar19 = pfVar8[1];
              fVar1 = pfVar8[2];
              unaff_RBP[0x3b] = ((float)(iVar9 + 1) + *pfVar8) * unaff_XMM12_Da;
              unaff_RBP[0x3c] = (fVar20 + fVar19) * unaff_XMM12_Da;
              unaff_RBP[0x3a] = ((float)(iVar11 + 1) + fVar1) * unaff_XMM12_Da;
              fVar19 = *pfVar8;
              fVar1 = pfVar8[2];
              unaff_RBP[0x40] = ((float)iVar11 + pfVar8[2]) * unaff_XMM12_Da;
              unaff_RBP[0x1d] = fVar20;
              unaff_RBP[0x3e] = ((float)(iVar9 + 1) + fVar19) * unaff_XMM12_Da;
              unaff_RBP[0x3f] = (fVar22 + fVar3) * unaff_XMM12_Da;
              unaff_RBP[0x3d] = ((float)iVar11 + fVar1) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x3e,unaff_RBP + 0x3b,unaff_RBP + 0x38,
                            unaff_RBP + 0x35);
            }
            if ((unaff_XMM6_Da <= fVar15) && (fVar15 < fVar20)) {
              unaff_RBP[0x41] = -1.0;
              unaff_RBP[0x42] = 0.0;
              unaff_RBP[0x43] = 0.0;
              unaff_RBP[0x22] = (float)iVar11;
              unaff_RBP[0x20] = (float)(iVar11 + 1);
              fVar22 = pfVar8[1];
              fVar19 = pfVar8[2];
              unaff_RBP[0x44] = ((float)iVar9 + *pfVar8) * unaff_XMM12_Da;
              unaff_RBP[0x45] = (fVar15 + fVar22) * unaff_XMM12_Da;
              fVar22 = *pfVar8;
              fVar1 = pfVar8[1];
              unaff_RBP[0x23] = fVar15;
              fVar2 = pfVar8[1];
              unaff_RBP[0x46] = ((float)iVar11 + fVar19) * unaff_XMM12_Da;
              unaff_RBP[0x47] = ((float)iVar9 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x48] = (fVar20 + fVar1) * unaff_XMM12_Da;
              fVar22 = pfVar8[2];
              fVar19 = *pfVar8;
              unaff_RBP[0x4b] = (fVar20 + pfVar8[1]) * unaff_XMM12_Da;
              unaff_RBP[0x49] = ((float)iVar11 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x4a] = ((float)iVar9 + fVar19) * unaff_XMM12_Da;
              fVar22 = pfVar8[2];
              fVar19 = pfVar8[2];
              fVar1 = *pfVar8;
              unaff_RBP[0x21] = fVar20;
              unaff_RBP[0x4c] = ((float)(iVar11 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x4d] = ((float)iVar9 + fVar1) * unaff_XMM12_Da;
              unaff_RBP[0x4e] = (fVar15 + fVar2) * unaff_XMM12_Da;
              unaff_RBP[0x4f] = ((float)(iVar11 + 1) + fVar19) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x4d,unaff_RBP + 0x4a,unaff_RBP + 0x47,
                            unaff_RBP + 0x44);
            }
            if ((unaff_XMM6_Da <= fVar16) && (fVar16 < fVar20)) {
              unaff_RBP[0x50] = 0.0;
              unaff_RBP[0x51] = 0.0;
              unaff_RBP[0x52] = 1.0;
              unaff_RBP[0x26] = (float)iVar9;
              unaff_RBP[0x24] = (float)(iVar9 + 1);
              fVar22 = pfVar8[2];
              unaff_RBP[0x54] = (fVar16 + pfVar8[1]) * unaff_XMM12_Da;
              fVar15 = *pfVar8;
              fVar19 = pfVar8[1];
              unaff_RBP[0x27] = fVar16;
              fVar1 = pfVar8[1];
              unaff_RBP[0x55] = ((float)(iVar11 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x53] = ((float)iVar9 + fVar15) * unaff_XMM12_Da;
              unaff_RBP[0x57] = (fVar20 + fVar19) * unaff_XMM12_Da;
              fVar22 = pfVar8[1];
              fVar15 = *pfVar8;
              unaff_RBP[0x58] = ((float)(iVar11 + 1) + pfVar8[2]) * unaff_XMM12_Da;
              unaff_RBP[0x5a] = (fVar20 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x25] = fVar20;
              unaff_RBP[0x56] = ((float)iVar9 + fVar15) * unaff_XMM12_Da;
              fVar22 = pfVar8[2];
              unaff_RBP[0x59] = ((float)(iVar9 + 1) + *pfVar8) * unaff_XMM12_Da;
              fVar15 = *pfVar8;
              fVar19 = pfVar8[2];
              unaff_RBP[0x5b] = ((float)(iVar11 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x5d] = (fVar16 + fVar1) * unaff_XMM12_Da;
              unaff_RBP[0x5c] = ((float)(iVar9 + 1) + fVar15) * unaff_XMM12_Da;
              unaff_RBP[0x5e] = ((float)(iVar11 + 1) + fVar19) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x5c,unaff_RBP + 0x59,unaff_RBP + 0x56,
                            unaff_RBP + 0x53);
            }
            if ((unaff_XMM6_Da <= fVar18) && (fVar18 < fVar20)) {
              unaff_RBP[0x5f] = 0.0;
              unaff_RBP[0x60] = 0.0;
              unaff_RBP[0x61] = -1.0;
              unaff_RBP[0x2a] = (float)iVar9;
              unaff_RBP[0x28] = (float)(iVar9 + 1);
              fVar22 = *pfVar8;
              fVar15 = pfVar8[1];
              unaff_RBP[0x29] = fVar20;
              unaff_RBP[0x2b] = fVar18;
              fVar16 = pfVar8[1];
              unaff_RBP[0x62] = ((float)(iVar9 + 1) + fVar22) * unaff_XMM12_Da;
              unaff_RBP[99] = (fVar18 + fVar15) * unaff_XMM12_Da;
              fVar22 = pfVar8[1];
              fVar15 = *pfVar8;
              unaff_RBP[0x66] = (fVar20 + pfVar8[1]) * unaff_XMM12_Da;
              fVar19 = pfVar8[2];
              unaff_RBP[0x65] = ((float)(iVar9 + 1) + fVar15) * unaff_XMM12_Da;
              fVar15 = pfVar8[2];
              fVar1 = *pfVar8;
              unaff_RBP[100] = ((float)iVar11 + fVar19) * unaff_XMM12_Da;
              unaff_RBP[0x6a] = ((float)iVar11 + fVar15) * unaff_XMM12_Da;
              fVar15 = pfVar8[2];
              unaff_RBP[0x68] = ((float)iVar9 + fVar1) * unaff_XMM12_Da;
              fVar19 = *pfVar8;
              unaff_RBP[0x6d] = ((float)iVar11 + pfVar8[2]) * unaff_XMM12_Da;
              unaff_RBP[0x67] = ((float)iVar11 + fVar15) * unaff_XMM12_Da;
              unaff_RBP[0x69] = (fVar20 + fVar22) * unaff_XMM12_Da;
              unaff_RBP[0x6b] = ((float)iVar9 + fVar19) * unaff_XMM12_Da;
              unaff_RBP[0x6c] = (fVar18 + fVar16) * unaff_XMM12_Da;
              FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x6b,unaff_RBP + 0x68,unaff_RBP + 0x65,
                            unaff_RBP + 0x62);
            }
          }
          iVar9 = iVar9 + 1;
          iVar17 = iVar17 + 1;
        } while (iVar9 < (int)unaff_EBX);
      }
      iVar11 = iVar11 + 1;
    } while (iVar11 < (int)fVar21);
  }
  uVar6 = *(undefined8 *)(unaff_RBP + 0xc0);
  lVar10 = *(longlong *)(unaff_RBP + -0x1c);
  FUN_14185d100(unaff_RBP + -0x18,uVar6,&UNK_14619f248);
  FUN_14185d100(unaff_RBP + 0x78,uVar6,&UNK_14619f24c);
  FUN_141859af0(unaff_RBP + 0x78);
  FUN_141859af0(unaff_RBP + -0x18);
  if (lStack0000000000000060 != 0) {
    FUN_144d5e390(lStack0000000000000060,0);
  }
  if (*(longlong *)(unaff_RBP + 8) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + 8),0);
  }
  if (lVar10 != 0) {
    FUN_144d5e390(lVar10,0);
  }
  if (*(longlong *)(unaff_RBP + 0xc) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + 0xc),0);
  }
  if (*(longlong *)(unaff_RBP + -0x20) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + -0x20),0);
  }
  return uVar6;
}


