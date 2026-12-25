
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418574a0(longlong param_1,longlong param_2,int *param_3)

{
  longlong lVar1;
  code *pcVar2;
  undefined4 uVar3;
  float fVar4;
  undefined4 uVar5;
  int iVar6;
  uint uVar7;
  int iVar8;
  int iVar9;
  int iVar10;
  longlong lVar11;
  int iVar12;
  int iVar13;
  int iVar14;
  int iVar15;
  float fVar16;
  undefined4 uVar17;
  float fVar18;
  int iStackX_10;
  ulonglong in_stack_ffffffffffffff28;
  ulonglong in_stack_ffffffffffffff30;
  
  uVar5 = _DAT_146008c34;
  fVar4 = _DAT_145d947c4;
  uVar3 = _DAT_145937014;
  lVar1 = *(longlong *)(param_2 + 8);
  if (lVar1 == 0) {
    lVar11 = 0;
  }
  else {
    lVar11 = *(longlong *)(lVar1 + -8);
  }
  if (lVar11 < param_3[1] * *param_3) {
    FUN_144d5d2d0(&UNK_14619e530,&UNK_14619e480,0x2d,&UNK_14619e4f0,
                  in_stack_ffffffffffffff28 & 0xffffffffffffff00,
                  in_stack_ffffffffffffff30 & 0xffffffff00000000);
    return;
  }
  iStackX_10 = 0;
  iVar6 = *(int *)(param_1 + 0x15c) / 2;
  if (0 < *(int *)(param_1 + 0x158)) {
    do {
      iVar15 = 0;
      if (0 < *(int *)(param_1 + 0x150)) {
        do {
          iVar9 = *(int *)(param_1 + 0x15c);
          iVar10 = iVar9 * iStackX_10 - iVar6;
          iVar12 = iVar9 * (iStackX_10 + 1) + iVar6;
          fVar18 = fVar4;
          if (iVar10 < iVar12) {
            iVar13 = (iVar15 + 1) * iVar9 + iVar6;
            do {
              iVar8 = iVar9 * iVar15 - iVar6;
              if (iVar8 < iVar13) {
                if (3 < iVar13 - iVar8) {
                  iVar14 = iVar8 + 2;
                  do {
                    if ((-1 < iVar8) && (-1 < iVar10)) {
                      if ((iVar8 < *param_3) && (iVar10 < param_3[1])) {
                        fVar16 = *(float *)(lVar1 + (longlong)(*param_3 * iVar10 + iVar8) * 4);
                        if (fVar18 <= fVar16) {
                          fVar18 = fVar16;
                        }
                      }
                    }
                    if ((-1 < iVar14 + -1) && (-1 < iVar10)) {
                      if ((iVar14 + -1 < *param_3) && (iVar10 < param_3[1])) {
                        fVar16 = *(float *)(lVar1 + 4 + (longlong)(*param_3 * iVar10 + iVar8) * 4);
                        if (fVar18 <= fVar16) {
                          fVar18 = fVar16;
                        }
                      }
                    }
                    if ((-1 < iVar14) && (-1 < iVar10)) {
                      if ((iVar14 < *param_3) && (iVar10 < param_3[1])) {
                        fVar16 = *(float *)(lVar1 + 8 + (longlong)(*param_3 * iVar10 + iVar8) * 4);
                        if (fVar18 <= fVar16) {
                          fVar18 = fVar16;
                        }
                      }
                    }
                    if ((-1 < iVar14 + 1) && (-1 < iVar10)) {
                      if ((iVar14 + 1 < *param_3) && (iVar10 < param_3[1])) {
                        fVar16 = *(float *)(lVar1 + 0xc + (longlong)(*param_3 * iVar10 + iVar8) * 4)
                        ;
                        if (fVar18 <= fVar16) {
                          fVar18 = fVar16;
                        }
                      }
                    }
                    iVar8 = iVar8 + 4;
                    iVar14 = iVar14 + 4;
                  } while (iVar8 < iVar13 + -3);
                  if (iVar13 <= iVar8) goto LAB_14185770b;
                }
                do {
                  if ((-1 < iVar8) && (-1 < iVar10)) {
                    if ((iVar8 < *param_3) && (iVar10 < param_3[1])) {
                      fVar16 = *(float *)(lVar1 + (longlong)(*param_3 * iVar10 + iVar8) * 4);
                      if (fVar18 <= fVar16) {
                        fVar18 = fVar16;
                      }
                    }
                  }
                  iVar8 = iVar8 + 1;
                } while (iVar8 < iVar13);
              }
LAB_14185770b:
              iVar10 = iVar10 + 1;
            } while (iVar10 < iVar12);
          }
          iVar9 = *(int *)(param_1 + 0x154);
          iVar10 = 0;
          if (0 < iVar9) {
            do {
              fVar16 = (float)(*(int *)(param_1 + 0x15c) * iVar10);
              uVar17 = 0;
              if (0.0 <= fVar18) {
                if (fVar18 < fVar16) {
                  if (fVar16 - (float)*(int *)(param_1 + 0x15c) <= fVar18) {
                    uVar17 = uVar5;
                  }
                }
                else {
                  uVar17 = uVar3;
                }
              }
              uVar7 = (iVar10 + iVar9 * iStackX_10) * *(int *)(param_1 + 0x150) + iVar15;
              if (*(uint *)(param_1 + 0x180) <= uVar7) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,*(uint *)(param_1 + 0x180),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              iVar10 = iVar10 + 1;
              *(undefined4 *)(*(longlong *)(param_1 + 0x188) + (ulonglong)uVar7 * 4) = uVar17;
              iVar9 = *(int *)(param_1 + 0x154);
            } while (iVar10 < iVar9);
          }
          iVar15 = iVar15 + 1;
        } while (iVar15 < *(int *)(param_1 + 0x150));
      }
      iStackX_10 = iStackX_10 + 1;
    } while (iStackX_10 < *(int *)(param_1 + 0x158));
  }
  return;
}


