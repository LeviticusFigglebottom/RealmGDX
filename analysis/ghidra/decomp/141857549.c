
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141857549(undefined8 param_1,undefined8 param_2,int param_3)

{
  code *pcVar1;
  undefined4 uVar2;
  float fVar3;
  undefined4 uVar4;
  uint uVar5;
  int iVar6;
  int iVar7;
  int iVar8;
  int *unaff_RBX;
  longlong unaff_RBP;
  int iVar9;
  int iVar10;
  int iVar11;
  int unaff_R12D;
  int iVar12;
  longlong unaff_R14;
  float fVar13;
  undefined4 uVar14;
  float fVar15;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  longlong in_stack_00000050;
  int in_stack_00000108;
  int *in_stack_00000110;
  int in_stack_00000118;
  
  uVar4 = _DAT_146008c34;
  fVar3 = _DAT_145d947c4;
  uVar2 = _DAT_145937014;
  do {
    iVar12 = 0;
    if (0 < *(int *)(unaff_R14 + 0x150)) {
      do {
        iVar7 = *(int *)(unaff_R14 + 0x15c);
        iVar8 = iVar7 * param_3 - unaff_R12D;
        iVar9 = iVar7 * (param_3 + 1) + unaff_R12D;
        fVar15 = fVar3;
        if (iVar8 < iVar9) {
          iVar10 = (iVar12 + 1) * iVar7 + unaff_R12D;
          do {
            iVar6 = iVar7 * iVar12 - unaff_R12D;
            if (iVar6 < iVar10) {
              if (3 < iVar10 - iVar6) {
                iVar11 = iVar6 + 2;
                do {
                  if ((-1 < iVar6) && (-1 < iVar8)) {
                    if ((iVar6 < *unaff_RBX) && (iVar8 < unaff_RBX[1])) {
                      fVar13 = *(float *)(unaff_RBP + (longlong)(*unaff_RBX * iVar8 + iVar6) * 4);
                      if (fVar15 <= fVar13) {
                        fVar15 = fVar13;
                      }
                    }
                  }
                  if ((-1 < iVar11 + -1) && (-1 < iVar8)) {
                    if ((iVar11 + -1 < *unaff_RBX) && (iVar8 < unaff_RBX[1])) {
                      fVar13 = *(float *)(unaff_RBP + 4 + (longlong)(*unaff_RBX * iVar8 + iVar6) * 4
                                         );
                      if (fVar15 <= fVar13) {
                        fVar15 = fVar13;
                      }
                    }
                  }
                  if ((-1 < iVar11) && (-1 < iVar8)) {
                    if ((iVar11 < *unaff_RBX) && (iVar8 < unaff_RBX[1])) {
                      fVar13 = *(float *)(unaff_RBP + 8 + (longlong)(*unaff_RBX * iVar8 + iVar6) * 4
                                         );
                      if (fVar15 <= fVar13) {
                        fVar15 = fVar13;
                      }
                    }
                  }
                  if ((-1 < iVar11 + 1) && (-1 < iVar8)) {
                    if ((iVar11 + 1 < *unaff_RBX) && (iVar8 < unaff_RBX[1])) {
                      fVar13 = *(float *)(unaff_RBP + 0xc +
                                         (longlong)(*unaff_RBX * iVar8 + iVar6) * 4);
                      if (fVar15 <= fVar13) {
                        fVar15 = fVar13;
                      }
                    }
                  }
                  iVar6 = iVar6 + 4;
                  iVar11 = iVar11 + 4;
                } while (iVar6 < iVar10 + -3);
                if (iVar10 <= iVar6) goto LAB_14185770b;
              }
              do {
                if ((-1 < iVar6) && (-1 < iVar8)) {
                  if ((iVar6 < *unaff_RBX) && (iVar8 < unaff_RBX[1])) {
                    fVar13 = *(float *)(unaff_RBP + (longlong)(*unaff_RBX * iVar8 + iVar6) * 4);
                    if (fVar15 <= fVar13) {
                      fVar15 = fVar13;
                    }
                  }
                }
                iVar6 = iVar6 + 1;
              } while (iVar6 < iVar10);
            }
LAB_14185770b:
            iVar8 = iVar8 + 1;
          } while (iVar8 < iVar9);
          param_3 = in_stack_00000108;
        }
        iVar7 = *(int *)(unaff_R14 + 0x154);
        iVar8 = 0;
        if (0 < iVar7) {
          do {
            fVar13 = (float)(*(int *)(unaff_R14 + 0x15c) * iVar8);
            uVar14 = 0;
            if (0.0 <= fVar15) {
              if (fVar15 < fVar13) {
                if (fVar13 - (float)*(int *)(unaff_R14 + 0x15c) <= fVar15) {
                  uVar14 = uVar4;
                }
              }
              else {
                uVar14 = uVar2;
              }
            }
            uVar5 = (iVar8 + iVar7 * param_3) * *(int *)(unaff_R14 + 0x150) + iVar12;
            if (*(uint *)(unaff_R14 + 0x180) <= uVar5) {
              uStack0000000000000048 = 1;
              uStack0000000000000040 = 0;
              puStack0000000000000038 = &UNK_14592c57b;
              puStack0000000000000030 = &UNK_14592f2a0;
              puStack0000000000000028 = &UNK_14592f1f8;
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar5,*(uint *)(unaff_R14 + 0x180));
              FUN_144d5cf00();
              pcVar1 = (code *)swi(3);
              (*pcVar1)();
              return;
            }
            iVar8 = iVar8 + 1;
            *(undefined4 *)(*(longlong *)(unaff_R14 + 0x188) + (ulonglong)uVar5 * 4) = uVar14;
            iVar7 = *(int *)(unaff_R14 + 0x154);
          } while (iVar8 < iVar7);
          unaff_RBX = in_stack_00000110;
          unaff_RBP = in_stack_00000050;
          unaff_R12D = in_stack_00000118;
        }
        iVar12 = iVar12 + 1;
      } while (iVar12 < *(int *)(unaff_R14 + 0x150));
    }
    param_3 = param_3 + 1;
    in_stack_00000108 = param_3;
    if (*(int *)(unaff_R14 + 0x158) <= param_3) {
      return;
    }
  } while( true );
}


