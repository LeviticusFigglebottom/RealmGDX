
undefined8 FUN_14185b410(void)

{
  float fVar1;
  float fVar2;
  float fVar3;
  float fVar4;
  code *pcVar5;
  float fVar6;
  int iVar7;
  undefined8 uVar8;
  float fVar9;
  uint uVar10;
  int iVar11;
  longlong lVar12;
  float *pfVar13;
  ulonglong uVar14;
  int unaff_EBX;
  float *unaff_RBP;
  int unaff_ESI;
  float fVar15;
  float unaff_R13D;
  int iVar16;
  float unaff_R14D;
  int iVar17;
  int unaff_R15D;
  float unaff_XMM6_Da;
  float fVar18;
  float fVar19;
  float unaff_XMM9_Da;
  float unaff_XMM12_Da;
  float unaff_XMM13_Da;
  int in_stack_00000050;
  longlong in_stack_00000058;
  longlong in_stack_00000060;
  longlong lStack0000000000000068;
  longlong lStack0000000000000070;
  uint in_stack_00000078;
  
  do {
    if (0 < unaff_EBX) {
      fVar6 = (float)(unaff_EBX * unaff_ESI);
      unaff_RBP[-0x1e] = fVar6;
      do {
        iVar7 = unaff_R15D + 1;
        fVar9 = *(float *)(in_stack_00000058 + (longlong)((int)fVar6 + unaff_R15D) * 4);
        if (unaff_XMM6_Da <= fVar9) {
          lVar12 = 1;
          unaff_RBP[0xc4] = 1.4013e-45;
          fVar15 = 1.4013e-45;
          fVar18 = 1.4013e-45;
          if (iVar7 < unaff_EBX) {
            pfVar13 = (float *)(in_stack_00000058 + ((longlong)((int)fVar6 + unaff_R15D) + 1) * 4);
            do {
              fVar18 = fVar15;
              if (((int)unaff_RBP[0xca] <= lVar12) || (*pfVar13 != fVar9)) break;
              fVar15 = (float)((int)fVar15 + 1);
              iVar7 = iVar7 + 1;
              lVar12 = lVar12 + 1;
              pfVar13 = pfVar13 + 1;
              fVar18 = fVar15;
            } while (iVar7 < unaff_EBX);
            unaff_RBP[0xc4] = fVar18;
          }
          pfVar13 = *(float **)(unaff_RBP + 200);
          iVar17 = (int)fVar18 + unaff_R15D;
          iVar7 = unaff_ESI + 1;
          unaff_RBP[0x6e] = 0.0;
          unaff_RBP[0x6f] = 1.0;
          unaff_RBP[0x70] = 0.0;
          unaff_RBP[0x10] = (float)iVar17;
          unaff_RBP[0x11] = (float)iVar7;
          unaff_RBP[0x13] = (float)unaff_ESI;
          unaff_RBP[0x12] = (float)unaff_R15D;
          fVar6 = pfVar13[1];
          fVar18 = pfVar13[2];
          unaff_RBP[0x71] = ((float)iVar17 + *pfVar13) * unaff_XMM12_Da;
          unaff_RBP[0x72] = (fVar9 + fVar6) * unaff_XMM12_Da;
          fVar6 = pfVar13[1];
          unaff_RBP[0x74] = ((float)iVar17 + *pfVar13) * unaff_XMM12_Da;
          unaff_RBP[0x73] = ((float)unaff_ESI + fVar18) * unaff_XMM12_Da;
          unaff_RBP[0x75] = (fVar9 + fVar6) * unaff_XMM12_Da;
          fVar6 = pfVar13[1];
          fVar18 = pfVar13[2];
          unaff_RBP[0x2d] = (fVar9 + pfVar13[1]) * unaff_XMM12_Da;
          fVar15 = pfVar13[2];
          unaff_RBP[0x2c] = ((float)unaff_R15D + *pfVar13) * unaff_XMM12_Da;
          fVar19 = pfVar13[2];
          unaff_RBP[0x2f] = ((float)unaff_R15D + *pfVar13) * unaff_XMM12_Da;
          unaff_RBP[0x76] = ((float)iVar7 + fVar15) * unaff_XMM12_Da;
          unaff_RBP[0x2e] = ((float)iVar7 + fVar18) * unaff_XMM12_Da;
          unaff_RBP[0x30] = (fVar9 + fVar6) * unaff_XMM12_Da;
          unaff_RBP[0x31] = ((float)unaff_ESI + fVar19) * unaff_XMM12_Da;
          FUN_14185e1f0(unaff_RBP + -0x18,unaff_RBP + 0x2f,unaff_RBP + 0x2c,unaff_RBP + 0x74,
                        unaff_RBP + 0x71);
          iVar17 = unaff_R15D + -1;
          lStack0000000000000068 = 2;
          iVar7 = unaff_ESI + -1;
          fVar6 = unaff_XMM9_Da;
          do {
            if ((((iVar17 < 0) || (iVar7 < 0)) || (unaff_EBX <= iVar17)) ||
               ((int)unaff_R13D <= iVar7)) {
              fVar9 = unaff_XMM6_Da;
            }
            else {
              fVar9 = (float)(iVar7 * unaff_EBX + iVar17);
              if ((uint)unaff_R14D <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,unaff_R14D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              fVar9 = *(float *)(in_stack_00000060 + (ulonglong)(uint)fVar9 * 4);
            }
            if (fVar9 <= fVar6) {
              fVar6 = fVar9;
            }
            if (((unaff_R15D < 0) || (iVar7 < 0)) ||
               ((unaff_EBX <= unaff_R15D || ((int)unaff_R13D <= iVar7)))) {
              fVar9 = unaff_XMM6_Da;
            }
            else {
              fVar9 = (float)(iVar7 * unaff_EBX + unaff_R15D);
              if ((uint)unaff_R14D <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,unaff_R14D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              fVar9 = *(float *)(in_stack_00000060 + (ulonglong)(uint)fVar9 * 4);
            }
            iVar7 = iVar7 + 1;
            if (fVar9 <= fVar6) {
              fVar6 = fVar9;
            }
            lStack0000000000000068 = lStack0000000000000068 + -1;
          } while (lStack0000000000000068 != 0);
          fVar9 = unaff_RBP[-8];
          uVar14 = (ulonglong)(uint)fVar9;
          if (fVar6 <= unaff_XMM6_Da) {
            fVar6 = unaff_XMM6_Da;
          }
          if (fVar9 == unaff_RBP[-7]) {
            FUN_14133f350(unaff_RBP + -8,(int)fVar9 + 1);
            lVar12 = *(longlong *)(unaff_RBP + -6);
            uVar14 = (ulonglong)(uint)unaff_RBP[-8];
            unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
            *(float *)(lVar12 + uVar14 * 0x10) = fVar6 / unaff_XMM9_Da;
            *(undefined8 *)(lVar12 + 4 + uVar14 * 0x10) = 0;
            *(undefined4 *)(lVar12 + 0xc + uVar14 * 0x10) = 0x3f800000;
          }
          else {
            lVar12 = *(longlong *)(unaff_RBP + -6);
            unaff_RBP[-8] = (float)((int)fVar9 + 1);
            *(float *)(lVar12 + uVar14 * 0x10) = fVar6 / unaff_XMM9_Da;
            *(undefined8 *)(lVar12 + 4 + uVar14 * 0x10) = 0;
            *(undefined4 *)(lVar12 + 0xc + uVar14 * 0x10) = 0x3f800000;
          }
          iVar17 = unaff_R15D + -1;
          lStack0000000000000068 = 2;
          fVar6 = unaff_XMM9_Da;
          iVar7 = in_stack_00000050;
          do {
            if (((iVar17 < 0) || (iVar7 < 0)) ||
               ((unaff_EBX <= iVar17 || ((int)unaff_R13D <= iVar7)))) {
              fVar9 = unaff_XMM6_Da;
            }
            else {
              fVar9 = (float)(iVar7 * unaff_EBX + iVar17);
              if ((uint)unaff_R14D <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,unaff_R14D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              fVar9 = *(float *)(in_stack_00000060 + (ulonglong)(uint)fVar9 * 4);
            }
            if (fVar9 <= fVar6) {
              fVar6 = fVar9;
            }
            if ((((unaff_R15D < 0) || (iVar7 < 0)) || (unaff_EBX <= unaff_R15D)) ||
               ((int)unaff_R13D <= iVar7)) {
              fVar9 = unaff_XMM6_Da;
            }
            else {
              fVar9 = (float)(iVar7 * unaff_EBX + unaff_R15D);
              if ((uint)unaff_R14D <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,unaff_R14D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              fVar9 = *(float *)(in_stack_00000060 + (ulonglong)(uint)fVar9 * 4);
            }
            iVar7 = iVar7 + 1;
            if (fVar9 <= fVar6) {
              fVar6 = fVar9;
            }
            lStack0000000000000068 = lStack0000000000000068 + -1;
          } while (lStack0000000000000068 != 0);
          fVar9 = unaff_RBP[-8];
          uVar14 = (ulonglong)(uint)fVar9;
          if (fVar6 <= unaff_XMM6_Da) {
            fVar6 = unaff_XMM6_Da;
          }
          if (fVar9 == unaff_RBP[-7]) {
            FUN_14133f350(unaff_RBP + -8,(int)fVar9 + 1);
            lVar12 = *(longlong *)(unaff_RBP + -6);
            uVar14 = (ulonglong)(uint)unaff_RBP[-8];
            unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
            *(float *)(lVar12 + uVar14 * 0x10) = fVar6 / unaff_XMM9_Da;
            *(undefined8 *)(lVar12 + 4 + uVar14 * 0x10) = 0;
            *(undefined4 *)(lVar12 + 0xc + uVar14 * 0x10) = 0x3f800000;
          }
          else {
            lVar12 = *(longlong *)(unaff_RBP + -6);
            unaff_RBP[-8] = (float)((int)fVar9 + 1);
            *(float *)(lVar12 + uVar14 * 0x10) = fVar6 / unaff_XMM9_Da;
            *(undefined8 *)(lVar12 + 4 + uVar14 * 0x10) = 0;
            *(undefined4 *)(lVar12 + 0xc + uVar14 * 0x10) = 0x3f800000;
          }
          iVar11 = (int)unaff_RBP[0xc4] + unaff_R15D;
          iVar17 = (int)unaff_RBP[0xc4] + -1 + unaff_R15D;
          lStack0000000000000068 = 2;
          fVar6 = unaff_XMM9_Da;
          iVar7 = in_stack_00000050;
          do {
            if (((iVar17 < 0) || (iVar7 < 0)) ||
               ((unaff_EBX <= iVar17 || ((int)unaff_RBP[0xc2] <= iVar7)))) {
              fVar9 = unaff_XMM6_Da;
            }
            else {
              fVar9 = (float)(iVar7 * unaff_EBX + iVar17);
              if ((uint)unaff_R14D <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,unaff_R14D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              fVar9 = *(float *)(in_stack_00000060 + (ulonglong)(uint)fVar9 * 4);
            }
            if (fVar9 <= fVar6) {
              fVar6 = fVar9;
            }
            if (((iVar11 < 0) || (iVar7 < 0)) ||
               ((unaff_EBX <= iVar11 || ((int)unaff_RBP[0xc2] <= iVar7)))) {
              fVar9 = unaff_XMM6_Da;
            }
            else {
              fVar9 = (float)(iVar7 * unaff_EBX + iVar11);
              if ((uint)unaff_R14D <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,unaff_R14D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              fVar9 = *(float *)(in_stack_00000060 + (ulonglong)(uint)fVar9 * 4);
            }
            iVar7 = iVar7 + 1;
            if (fVar9 <= fVar6) {
              fVar6 = fVar9;
            }
            lStack0000000000000068 = lStack0000000000000068 + -1;
          } while (lStack0000000000000068 != 0);
          fVar9 = unaff_RBP[-8];
          uVar14 = (ulonglong)(uint)fVar9;
          if (fVar6 <= unaff_XMM6_Da) {
            fVar6 = unaff_XMM6_Da;
          }
          if (fVar9 == unaff_RBP[-7]) {
            FUN_14133f350(unaff_RBP + -8,(int)fVar9 + 1);
            lVar12 = *(longlong *)(unaff_RBP + -6);
            uVar14 = (ulonglong)(uint)unaff_RBP[-8];
            unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
            *(float *)(lVar12 + uVar14 * 0x10) = fVar6 / unaff_XMM9_Da;
            *(undefined8 *)(lVar12 + 4 + uVar14 * 0x10) = 0;
            *(undefined4 *)(lVar12 + 0xc + uVar14 * 0x10) = 0x3f800000;
          }
          else {
            lVar12 = *(longlong *)(unaff_RBP + -6);
            unaff_RBP[-8] = (float)((int)fVar9 + 1);
            *(float *)(lVar12 + uVar14 * 0x10) = fVar6 / unaff_XMM9_Da;
            *(undefined8 *)(lVar12 + 4 + uVar14 * 0x10) = 0;
            *(undefined4 *)(lVar12 + 0xc + uVar14 * 0x10) = 0x3f800000;
          }
          iVar11 = unaff_R15D + -1 + (int)unaff_RBP[0xc4];
          iVar7 = (int)unaff_RBP[0xc4] + unaff_R15D;
          lStack0000000000000068 = 2;
          iVar17 = in_stack_00000050 + -1;
          fVar6 = unaff_XMM9_Da;
          do {
            if ((((iVar11 < 0) || (iVar17 < 0)) || (unaff_EBX <= iVar11)) ||
               ((int)unaff_RBP[0xc2] <= iVar17)) {
              fVar9 = unaff_XMM6_Da;
            }
            else {
              fVar9 = (float)(iVar17 * unaff_EBX + iVar11);
              if ((uint)unaff_R14D <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,unaff_R14D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              fVar9 = *(float *)(in_stack_00000060 + (ulonglong)(uint)fVar9 * 4);
            }
            if (fVar9 <= fVar6) {
              fVar6 = fVar9;
            }
            if (((iVar7 < 0) || (iVar17 < 0)) ||
               ((unaff_EBX <= iVar7 || ((int)unaff_RBP[0xc2] <= iVar17)))) {
              fVar9 = unaff_XMM6_Da;
            }
            else {
              fVar9 = (float)(iVar17 * unaff_EBX + iVar7);
              if ((uint)unaff_R14D <= (uint)fVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,(ulonglong)(uint)fVar9,unaff_R14D);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              fVar9 = *(float *)(in_stack_00000060 + (ulonglong)(uint)fVar9 * 4);
            }
            iVar17 = iVar17 + 1;
            if (fVar9 <= fVar6) {
              fVar6 = fVar9;
            }
            lStack0000000000000068 = lStack0000000000000068 + -1;
          } while (lStack0000000000000068 != 0);
          fVar9 = unaff_RBP[-8];
          uVar14 = (ulonglong)(uint)fVar9;
          if (fVar6 <= unaff_XMM6_Da) {
            fVar6 = unaff_XMM6_Da;
          }
          if (fVar9 == unaff_RBP[-7]) {
            FUN_14133f350(unaff_RBP + -8,(int)fVar9 + 1);
            lVar12 = *(longlong *)(unaff_RBP + -6);
            uVar14 = (ulonglong)(uint)unaff_RBP[-8];
            unaff_RBP[-8] = (float)((int)unaff_RBP[-8] + 1);
            *(float *)(lVar12 + uVar14 * 0x10) = fVar6 / unaff_XMM9_Da;
            *(undefined8 *)(lVar12 + 4 + uVar14 * 0x10) = 0;
            *(undefined4 *)(lVar12 + 0xc + uVar14 * 0x10) = 0x3f800000;
          }
          else {
            lVar12 = *(longlong *)(unaff_RBP + -6);
            unaff_RBP[-8] = (float)((int)fVar9 + 1);
            *(float *)(lVar12 + uVar14 * 0x10) = fVar6 / unaff_XMM9_Da;
            *(undefined8 *)(lVar12 + 4 + uVar14 * 0x10) = 0;
            *(undefined4 *)(lVar12 + 0xc + uVar14 * 0x10) = 0x3f800000;
          }
          iVar17 = 0;
          unaff_RBP[6] = unaff_XMM6_Da;
          iVar7 = in_stack_00000050 + -1;
          iVar11 = unaff_R15D + -1;
          unaff_RBP[7] = unaff_XMM6_Da;
          unaff_RBP[-0x1a] = 2.8026e-45;
          unaff_RBP[-0x19] = 0.0;
          fVar6 = unaff_XMM6_Da;
          fVar9 = unaff_XMM6_Da;
          do {
            fVar18 = unaff_RBP[0xc2];
            if (((-1 < iVar11) && (-1 < iVar7)) && ((iVar11 < unaff_EBX && (iVar7 < (int)fVar18))))
            {
              if (unaff_XMM6_Da <=
                  *(float *)(in_stack_00000058 + (longlong)(unaff_R15D + -1 + iVar7 * unaff_EBX) * 4
                            )) {
                uVar10 = iVar7 * unaff_EBX + iVar11;
                uVar14 = (ulonglong)uVar10;
                if (in_stack_00000078 <= uVar10) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar8 = (*pcVar5)();
                  return uVar8;
                }
                iVar17 = iVar17 + 1;
                fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar14 * 8);
                fVar9 = fVar9 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar14 * 8);
                fVar18 = unaff_RBP[0xc2];
                unaff_RBP[6] = fVar6;
                unaff_RBP[7] = fVar9;
              }
              else {
                fVar18 = unaff_RBP[0xc2];
              }
            }
            if ((((-1 < unaff_R15D) && (-1 < iVar7)) && (unaff_R15D < unaff_EBX)) &&
               ((iVar7 < (int)fVar18 &&
                (uVar10 = iVar7 * unaff_EBX + unaff_R15D,
                unaff_XMM6_Da <= *(float *)(in_stack_00000058 + (longlong)(int)uVar10 * 4))))) {
              uVar14 = (ulonglong)uVar10;
              if (in_stack_00000078 <= uVar10) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              iVar17 = iVar17 + 1;
              fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar14 * 8);
              fVar9 = fVar9 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar14 * 8);
              unaff_RBP[6] = fVar6;
              unaff_RBP[7] = fVar9;
            }
            iVar7 = iVar7 + 1;
            pfVar13 = unaff_RBP + -0x1a;
            *(longlong *)pfVar13 = *(longlong *)pfVar13 + -1;
          } while (*(longlong *)pfVar13 != 0);
          if (iVar17 == 0) {
            uVar8 = *(undefined8 *)(unaff_RBP + 6);
          }
          else {
            unaff_RBP[0x15] = fVar9 / (float)iVar17;
            unaff_RBP[0x14] = fVar6 / (float)iVar17;
            uVar8 = *(undefined8 *)(unaff_RBP + 0x14);
          }
          fVar6 = unaff_RBP[-0xc];
          if (fVar6 == unaff_RBP[-0xb]) {
            FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar6 + 1);
            fVar6 = unaff_RBP[-0xc];
          }
          iVar11 = unaff_R15D + -1;
          *unaff_RBP = unaff_XMM6_Da;
          unaff_RBP[1] = unaff_XMM6_Da;
          unaff_RBP[-0xc] = (float)((int)fVar6 + 1);
          fVar9 = unaff_RBP[0xc2];
          *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar6 * 8) = uVar8;
          iVar17 = 0;
          lStack0000000000000070 = 2;
          fVar6 = unaff_XMM6_Da;
          fVar18 = unaff_XMM6_Da;
          iVar7 = in_stack_00000050;
          do {
            if (((-1 < iVar11) && (-1 < iVar7)) &&
               ((iVar11 < unaff_EBX &&
                ((iVar7 < (int)fVar9 &&
                 (unaff_XMM6_Da <=
                  *(float *)(in_stack_00000058 + -4 + (longlong)(iVar7 * unaff_EBX + unaff_R15D) * 4
                            ))))))) {
              uVar10 = iVar7 * unaff_EBX + iVar11;
              uVar14 = (ulonglong)uVar10;
              if (in_stack_00000078 <= uVar10) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              iVar17 = iVar17 + 1;
              fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar14 * 8);
              fVar18 = fVar18 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar14 * 8);
              *unaff_RBP = fVar6;
              unaff_RBP[1] = fVar18;
            }
            if ((((-1 < unaff_R15D) && (-1 < iVar7)) && (unaff_R15D < unaff_EBX)) &&
               ((iVar7 < (int)fVar9 &&
                (uVar10 = iVar7 * unaff_EBX + unaff_R15D,
                unaff_XMM6_Da <= *(float *)(in_stack_00000058 + (longlong)(int)uVar10 * 4))))) {
              uVar14 = (ulonglong)uVar10;
              if (in_stack_00000078 <= uVar10) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              iVar17 = iVar17 + 1;
              fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar14 * 8);
              fVar18 = fVar18 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar14 * 8);
              *unaff_RBP = fVar6;
              unaff_RBP[1] = fVar18;
            }
            iVar7 = iVar7 + 1;
            lStack0000000000000070 = lStack0000000000000070 + -1;
          } while (lStack0000000000000070 != 0);
          if (iVar17 == 0) {
            uVar8 = *(undefined8 *)unaff_RBP;
          }
          else {
            unaff_RBP[0x17] = fVar18 / (float)iVar17;
            unaff_RBP[0x16] = fVar6 / (float)iVar17;
            uVar8 = *(undefined8 *)(unaff_RBP + 0x16);
          }
          fVar6 = unaff_RBP[-0xc];
          if (fVar6 == unaff_RBP[-0xb]) {
            FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar6 + 1);
            fVar6 = unaff_RBP[-0xc];
          }
          fVar9 = unaff_RBP[0xc4];
          unaff_RBP[-0xc] = (float)((int)fVar6 + 1);
          iVar11 = 0;
          unaff_RBP[2] = unaff_XMM6_Da;
          unaff_RBP[3] = unaff_XMM6_Da;
          *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar6 * 8) = uVar8;
          iVar17 = (int)fVar9 + unaff_R15D;
          iVar16 = (int)fVar9 + -1 + unaff_R15D;
          unaff_RBP[-0x1a] = 2.8026e-45;
          unaff_RBP[-0x19] = 0.0;
          fVar6 = unaff_XMM6_Da;
          fVar18 = unaff_XMM6_Da;
          iVar7 = in_stack_00000050;
          do {
            fVar15 = unaff_RBP[0xc2];
            if (((-1 < iVar16) && (-1 < iVar7)) && ((iVar16 < unaff_EBX && (iVar7 < (int)fVar15))))
            {
              if (unaff_XMM6_Da <=
                  *(float *)(in_stack_00000058 +
                            (longlong)(iVar7 * unaff_EBX + -1 + (int)fVar9 + unaff_R15D) * 4)) {
                uVar10 = iVar7 * unaff_EBX + iVar16;
                uVar14 = (ulonglong)uVar10;
                if (in_stack_00000078 <= uVar10) {
                  FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  uVar8 = (*pcVar5)();
                  return uVar8;
                }
                iVar11 = iVar11 + 1;
                fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar14 * 8);
                fVar18 = fVar18 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar14 * 8);
                fVar15 = unaff_RBP[0xc2];
                unaff_RBP[2] = fVar6;
                unaff_RBP[3] = fVar18;
              }
              else {
                fVar15 = unaff_RBP[0xc2];
              }
            }
            if ((((-1 < iVar17) && (-1 < iVar7)) && (iVar17 < unaff_EBX)) &&
               ((iVar7 < (int)fVar15 &&
                (unaff_XMM6_Da <=
                 *(float *)(in_stack_00000058 +
                           (longlong)(iVar7 * unaff_EBX + (int)fVar9 + unaff_R15D) * 4))))) {
              uVar10 = iVar7 * unaff_EBX + iVar17;
              uVar14 = (ulonglong)uVar10;
              if (in_stack_00000078 <= uVar10) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              iVar11 = iVar11 + 1;
              fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar14 * 8);
              fVar18 = fVar18 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar14 * 8);
              unaff_RBP[2] = fVar6;
              unaff_RBP[3] = fVar18;
            }
            iVar7 = iVar7 + 1;
            pfVar13 = unaff_RBP + -0x1a;
            *(longlong *)pfVar13 = *(longlong *)pfVar13 + -1;
          } while (*(longlong *)pfVar13 != 0);
          if (iVar11 == 0) {
            uVar8 = *(undefined8 *)(unaff_RBP + 2);
          }
          else {
            unaff_RBP[0x19] = fVar18 / (float)iVar11;
            unaff_RBP[0x18] = fVar6 / (float)iVar11;
            uVar8 = *(undefined8 *)(unaff_RBP + 0x18);
          }
          fVar6 = unaff_RBP[-0xc];
          if (fVar6 == unaff_RBP[-0xb]) {
            FUN_14027e2f0(unaff_RBP + -0xc,(int)fVar6 + 1);
            fVar6 = unaff_RBP[-0xc];
          }
          fVar9 = unaff_RBP[0xc4];
          iVar11 = 0;
          unaff_RBP[-0xc] = (float)((int)fVar6 + 1);
          fVar18 = unaff_RBP[0xc2];
          unaff_RBP[4] = unaff_XMM6_Da;
          *(undefined8 *)(*(longlong *)(unaff_RBP + -10) + (ulonglong)(uint)fVar6 * 8) = uVar8;
          iVar17 = (int)fVar9 + unaff_R15D;
          iVar16 = (int)fVar9 + -1 + unaff_R15D;
          iVar7 = in_stack_00000050 + -1;
          unaff_RBP[5] = unaff_XMM6_Da;
          lStack0000000000000068 = 2;
          fVar6 = unaff_XMM6_Da;
          fVar15 = unaff_XMM6_Da;
          do {
            if (((-1 < iVar16) && (-1 < iVar7)) &&
               ((iVar16 < unaff_EBX &&
                ((iVar7 < (int)fVar18 &&
                 (unaff_XMM6_Da <=
                  *(float *)(in_stack_00000058 +
                            (longlong)(iVar7 * unaff_EBX + -1 + (int)fVar9 + unaff_R15D) * 4)))))))
            {
              uVar10 = iVar16 + iVar7 * unaff_EBX;
              uVar14 = (ulonglong)uVar10;
              if (in_stack_00000078 <= uVar10) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              iVar11 = iVar11 + 1;
              fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar14 * 8);
              fVar15 = fVar15 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar14 * 8);
              unaff_RBP[4] = fVar6;
              unaff_RBP[5] = fVar15;
            }
            if ((((-1 < iVar17) && (-1 < iVar7)) && (iVar17 < unaff_EBX)) &&
               ((iVar7 < (int)fVar18 &&
                (unaff_XMM6_Da <=
                 *(float *)(in_stack_00000058 +
                           (longlong)(iVar7 * unaff_EBX + (int)fVar9 + unaff_R15D) * 4))))) {
              uVar10 = iVar7 * unaff_EBX + iVar17;
              uVar14 = (ulonglong)uVar10;
              if (in_stack_00000078 <= uVar10) {
                FUN_144d5d680(&UNK_145db36d8,&UNK_14592f2a8,0xf2,uVar14,in_stack_00000078);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                uVar8 = (*pcVar5)();
                return uVar8;
              }
              iVar11 = iVar11 + 1;
              fVar6 = fVar6 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + uVar14 * 8);
              fVar15 = fVar15 + *(float *)(*(longlong *)(unaff_RBP + -0x20) + 4 + uVar14 * 8);
              unaff_RBP[4] = fVar6;
              unaff_RBP[5] = fVar15;
            }
            iVar7 = iVar7 + 1;
            lStack0000000000000068 = lStack0000000000000068 + -1;
          } while (lStack0000000000000068 != 0);
          if (iVar11 == 0) {
            uVar8 = *(undefined8 *)(unaff_RBP + 4);
          }
          else {
            unaff_RBP[0x1b] = fVar15 / (float)iVar11;
            unaff_RBP[0x1a] = fVar6 / (float)iVar11;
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
          unaff_R15D = unaff_R15D + (int)unaff_RBP[0xc4];
          unaff_R14D = unaff_RBP[-0x1d];
          unaff_R13D = unaff_RBP[0xc2];
          unaff_ESI = in_stack_00000050;
        }
        else {
          unaff_R15D = iVar7;
        }
        fVar6 = unaff_RBP[-0x1e];
      } while (unaff_R15D < unaff_EBX);
      unaff_R15D = 0;
    }
    unaff_ESI = unaff_ESI + 1;
    in_stack_00000050 = unaff_ESI;
    if ((int)unaff_R13D <= unaff_ESI) {
      *(undefined8 *)(unaff_RBP + -0x1c) = *(undefined8 *)(unaff_RBP + -0x1c);
      pfVar13 = *(float **)(unaff_RBP + 200);
      iVar7 = unaff_R15D;
      do {
        if (0 < unaff_EBX) {
          iVar17 = 1;
          do {
            fVar6 = *(float *)(in_stack_00000058 + (longlong)(iVar7 * unaff_EBX + unaff_R15D) * 4);
            if (unaff_XMM6_Da <= fVar6) {
              if ((iVar17 < 0) || (unaff_EBX <= unaff_R15D + 1)) {
                fVar9 = unaff_XMM13_Da;
              }
              else {
                fVar9 = *(float *)(in_stack_00000058 +
                                  (longlong)(iVar7 * unaff_EBX + unaff_R15D + 1) * 4);
              }
              iVar11 = unaff_R15D + -1;
              if ((iVar11 < 0) || (unaff_EBX <= iVar11)) {
                fVar18 = unaff_XMM13_Da;
              }
              else {
                fVar18 = *(float *)(in_stack_00000058 + (longlong)(iVar7 * unaff_EBX + iVar11) * 4);
              }
              iVar11 = iVar7 + 1;
              if ((iVar11 < 0) || ((int)unaff_R13D <= iVar11)) {
                fVar15 = unaff_XMM13_Da;
              }
              else {
                fVar15 = *(float *)(in_stack_00000058 +
                                   (longlong)(iVar11 * unaff_EBX + unaff_R15D) * 4);
              }
              iVar11 = iVar7 + -1;
              if ((iVar11 < 0) || ((int)unaff_R13D <= iVar11)) {
                fVar19 = unaff_XMM13_Da;
              }
              else {
                fVar19 = *(float *)(in_stack_00000058 +
                                   (longlong)(iVar11 * unaff_EBX + unaff_R15D) * 4);
              }
              if ((unaff_XMM6_Da <= fVar9) && (fVar9 < fVar6)) {
                unaff_RBP[0x32] = 1.0;
                unaff_RBP[0x33] = 0.0;
                unaff_RBP[0x34] = 0.0;
                unaff_RBP[0x1e] = (float)iVar7;
                unaff_RBP[0x1c] = (float)(iVar7 + 1);
                fVar1 = pfVar13[1];
                fVar2 = pfVar13[2];
                unaff_RBP[0x35] = ((float)(unaff_R15D + 1) + *pfVar13) * unaff_XMM12_Da;
                unaff_RBP[0x36] = (fVar9 + fVar1) * unaff_XMM12_Da;
                fVar1 = *pfVar13;
                fVar3 = pfVar13[1];
                unaff_RBP[0x1f] = fVar9;
                fVar4 = pfVar13[1];
                unaff_RBP[0x37] = ((float)(iVar7 + 1) + fVar2) * unaff_XMM12_Da;
                unaff_RBP[0x38] = ((float)(unaff_R15D + 1) + fVar1) * unaff_XMM12_Da;
                unaff_RBP[0x39] = (fVar6 + fVar3) * unaff_XMM12_Da;
                fVar1 = pfVar13[1];
                fVar2 = pfVar13[2];
                unaff_RBP[0x3b] = ((float)(unaff_R15D + 1) + *pfVar13) * unaff_XMM12_Da;
                unaff_RBP[0x3c] = (fVar6 + fVar1) * unaff_XMM12_Da;
                unaff_RBP[0x3a] = ((float)(iVar7 + 1) + fVar2) * unaff_XMM12_Da;
                fVar1 = *pfVar13;
                fVar2 = pfVar13[2];
                unaff_RBP[0x40] = ((float)iVar7 + pfVar13[2]) * unaff_XMM12_Da;
                unaff_RBP[0x1d] = fVar6;
                unaff_RBP[0x3e] = ((float)(unaff_R15D + 1) + fVar1) * unaff_XMM12_Da;
                unaff_RBP[0x3f] = (fVar9 + fVar4) * unaff_XMM12_Da;
                unaff_RBP[0x3d] = ((float)iVar7 + fVar2) * unaff_XMM12_Da;
                FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x3e,unaff_RBP + 0x3b,unaff_RBP + 0x38,
                              unaff_RBP + 0x35);
              }
              if ((unaff_XMM6_Da <= fVar18) && (fVar18 < fVar6)) {
                unaff_RBP[0x41] = -1.0;
                unaff_RBP[0x42] = 0.0;
                unaff_RBP[0x43] = 0.0;
                unaff_RBP[0x22] = (float)iVar7;
                unaff_RBP[0x20] = (float)(iVar7 + 1);
                fVar9 = pfVar13[1];
                fVar1 = pfVar13[2];
                unaff_RBP[0x44] = ((float)unaff_R15D + *pfVar13) * unaff_XMM12_Da;
                unaff_RBP[0x45] = (fVar18 + fVar9) * unaff_XMM12_Da;
                fVar9 = *pfVar13;
                fVar2 = pfVar13[1];
                unaff_RBP[0x23] = fVar18;
                fVar3 = pfVar13[1];
                unaff_RBP[0x46] = ((float)iVar7 + fVar1) * unaff_XMM12_Da;
                unaff_RBP[0x47] = ((float)unaff_R15D + fVar9) * unaff_XMM12_Da;
                unaff_RBP[0x48] = (fVar6 + fVar2) * unaff_XMM12_Da;
                fVar9 = pfVar13[2];
                fVar1 = *pfVar13;
                unaff_RBP[0x4b] = (fVar6 + pfVar13[1]) * unaff_XMM12_Da;
                unaff_RBP[0x49] = ((float)iVar7 + fVar9) * unaff_XMM12_Da;
                unaff_RBP[0x4a] = ((float)unaff_R15D + fVar1) * unaff_XMM12_Da;
                fVar9 = pfVar13[2];
                fVar1 = pfVar13[2];
                fVar2 = *pfVar13;
                unaff_RBP[0x21] = fVar6;
                unaff_RBP[0x4c] = ((float)(iVar7 + 1) + fVar9) * unaff_XMM12_Da;
                unaff_RBP[0x4d] = ((float)unaff_R15D + fVar2) * unaff_XMM12_Da;
                unaff_RBP[0x4e] = (fVar18 + fVar3) * unaff_XMM12_Da;
                unaff_RBP[0x4f] = ((float)(iVar7 + 1) + fVar1) * unaff_XMM12_Da;
                FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x4d,unaff_RBP + 0x4a,unaff_RBP + 0x47,
                              unaff_RBP + 0x44);
              }
              if ((unaff_XMM6_Da <= fVar15) && (fVar15 < fVar6)) {
                unaff_RBP[0x50] = 0.0;
                unaff_RBP[0x51] = 0.0;
                unaff_RBP[0x52] = 1.0;
                unaff_RBP[0x26] = (float)unaff_R15D;
                unaff_RBP[0x24] = (float)(unaff_R15D + 1);
                fVar9 = pfVar13[2];
                unaff_RBP[0x54] = (fVar15 + pfVar13[1]) * unaff_XMM12_Da;
                fVar18 = *pfVar13;
                fVar1 = pfVar13[1];
                unaff_RBP[0x27] = fVar15;
                fVar2 = pfVar13[1];
                unaff_RBP[0x55] = ((float)(iVar7 + 1) + fVar9) * unaff_XMM12_Da;
                unaff_RBP[0x53] = ((float)unaff_R15D + fVar18) * unaff_XMM12_Da;
                unaff_RBP[0x57] = (fVar6 + fVar1) * unaff_XMM12_Da;
                fVar9 = pfVar13[1];
                fVar18 = *pfVar13;
                unaff_RBP[0x58] = ((float)(iVar7 + 1) + pfVar13[2]) * unaff_XMM12_Da;
                unaff_RBP[0x5a] = (fVar6 + fVar9) * unaff_XMM12_Da;
                unaff_RBP[0x25] = fVar6;
                unaff_RBP[0x56] = ((float)unaff_R15D + fVar18) * unaff_XMM12_Da;
                fVar9 = pfVar13[2];
                unaff_RBP[0x59] = ((float)(unaff_R15D + 1) + *pfVar13) * unaff_XMM12_Da;
                fVar18 = *pfVar13;
                fVar1 = pfVar13[2];
                unaff_RBP[0x5b] = ((float)(iVar7 + 1) + fVar9) * unaff_XMM12_Da;
                unaff_RBP[0x5d] = (fVar15 + fVar2) * unaff_XMM12_Da;
                unaff_RBP[0x5c] = ((float)(unaff_R15D + 1) + fVar18) * unaff_XMM12_Da;
                unaff_RBP[0x5e] = ((float)(iVar7 + 1) + fVar1) * unaff_XMM12_Da;
                FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x5c,unaff_RBP + 0x59,unaff_RBP + 0x56,
                              unaff_RBP + 0x53);
              }
              if ((unaff_XMM6_Da <= fVar19) && (fVar19 < fVar6)) {
                unaff_RBP[0x5f] = 0.0;
                unaff_RBP[0x60] = 0.0;
                unaff_RBP[0x61] = -1.0;
                unaff_RBP[0x2a] = (float)unaff_R15D;
                unaff_RBP[0x28] = (float)(unaff_R15D + 1);
                fVar9 = *pfVar13;
                fVar18 = pfVar13[1];
                unaff_RBP[0x29] = fVar6;
                unaff_RBP[0x2b] = fVar19;
                fVar15 = pfVar13[1];
                unaff_RBP[0x62] = ((float)(unaff_R15D + 1) + fVar9) * unaff_XMM12_Da;
                unaff_RBP[99] = (fVar19 + fVar18) * unaff_XMM12_Da;
                fVar9 = pfVar13[1];
                fVar18 = *pfVar13;
                unaff_RBP[0x66] = (fVar6 + pfVar13[1]) * unaff_XMM12_Da;
                fVar1 = pfVar13[2];
                unaff_RBP[0x65] = ((float)(unaff_R15D + 1) + fVar18) * unaff_XMM12_Da;
                fVar18 = pfVar13[2];
                fVar2 = *pfVar13;
                unaff_RBP[100] = ((float)iVar7 + fVar1) * unaff_XMM12_Da;
                unaff_RBP[0x6a] = ((float)iVar7 + fVar18) * unaff_XMM12_Da;
                fVar18 = pfVar13[2];
                unaff_RBP[0x68] = ((float)unaff_R15D + fVar2) * unaff_XMM12_Da;
                fVar1 = *pfVar13;
                unaff_RBP[0x6d] = ((float)iVar7 + pfVar13[2]) * unaff_XMM12_Da;
                unaff_RBP[0x67] = ((float)iVar7 + fVar18) * unaff_XMM12_Da;
                unaff_RBP[0x69] = (fVar6 + fVar9) * unaff_XMM12_Da;
                unaff_RBP[0x6b] = ((float)unaff_R15D + fVar1) * unaff_XMM12_Da;
                unaff_RBP[0x6c] = (fVar19 + fVar15) * unaff_XMM12_Da;
                FUN_14185e1f0(unaff_RBP + 0x78,unaff_RBP + 0x6b,unaff_RBP + 0x68,unaff_RBP + 0x65,
                              unaff_RBP + 0x62);
              }
            }
            unaff_R15D = unaff_R15D + 1;
            iVar17 = iVar17 + 1;
          } while (unaff_R15D < unaff_EBX);
          unaff_R15D = 0;
        }
        iVar7 = iVar7 + 1;
      } while (iVar7 < (int)unaff_R13D);
      uVar8 = *(undefined8 *)(unaff_RBP + 0xc0);
      lVar12 = *(longlong *)(unaff_RBP + -0x1c);
      FUN_14185d100(unaff_RBP + -0x18,uVar8,&UNK_14619f248);
      FUN_14185d100(unaff_RBP + 0x78,uVar8,&UNK_14619f24c);
      FUN_141859af0(unaff_RBP + 0x78);
      FUN_141859af0(unaff_RBP + -0x18);
      if (in_stack_00000060 != 0) {
        FUN_144d5e390(in_stack_00000060,0);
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
      return uVar8;
    }
  } while( true );
}


