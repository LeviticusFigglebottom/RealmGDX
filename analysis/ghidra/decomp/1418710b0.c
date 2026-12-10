
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418710b0(longlong param_1,float *param_2,float *param_3,float param_4,float param_5,
                  longlong param_6,int param_7,char param_8)

{
  longlong lVar1;
  code *pcVar2;
  float fVar3;
  double dVar4;
  uint uVar5;
  int *piVar6;
  undefined8 uVar7;
  uint uVar8;
  int iVar9;
  uint uVar10;
  longlong lVar11;
  ulonglong uVar12;
  int iVar13;
  int iVar14;
  int iVar15;
  int iVar16;
  int iVar17;
  int iVar18;
  int iVar19;
  int iVar20;
  ulonglong uVar21;
  float fVar22;
  float fVar23;
  float fVar24;
  undefined1 auVar25 [16];
  float fVar26;
  float fVar27;
  undefined1 auVar28 [16];
  float fVar29;
  float fVar30;
  float fVar31;
  float fVar32;
  float fVar33;
  undefined4 uStack_fc;
  undefined4 uStack_f8;
  undefined4 uStack_f4;
  undefined4 uStack_f0;
  undefined4 uStack_ec;
  undefined4 uStack_e8;
  undefined1 auStack_e4 [12];
  undefined1 auStack_d8 [136];
  undefined8 uStack_50;
  
  if ((*(longlong *)(param_6 + 8) == 0) || (*(longlong *)(*(longlong *)(param_6 + 8) + -8) == 0)) {
    uStack_50 = 0x144d5d2f6;
    FUN_144d5cf20(&UNK_14619f6c8,&UNK_14619f470,0xa2,&UNK_14619f6a0);
    return;
  }
  fVar31 = param_2[1];
  if (param_3[1] <= param_2[1]) {
    fVar31 = param_3[1];
  }
  fVar32 = param_2[2];
  if (param_3[2] <= param_2[2]) {
    fVar32 = param_3[2];
  }
  fVar33 = *param_2;
  if (*param_3 <= *param_2) {
    fVar33 = *param_3;
  }
  fVar30 = param_4;
  if (param_4 <= param_5) {
    fVar30 = param_5;
  }
  fVar30 = fVar30 + _DAT_145937014;
  auVar25 = roundss(ZEXT816(0),ZEXT416((uint)(fVar31 - fVar30)),1);
  uStack_f8 = auVar25._0_4_;
  auVar25 = roundss(ZEXT816(0),ZEXT416((uint)(fVar33 - fVar30)),1);
  auVar28 = roundss(ZEXT816(0),ZEXT416((uint)(fVar32 - fVar30)),1);
  uStack_fc = auVar25._0_4_;
  uStack_f4 = auVar28._0_4_;
  piVar6 = (int *)func_0x0001450ee7d0(&uStack_fc,auStack_e4);
  fVar31 = param_2[1];
  if (param_2[1] <= param_3[1]) {
    fVar31 = param_3[1];
  }
  fVar32 = param_2[2];
  if (param_2[2] <= param_3[2]) {
    fVar32 = param_3[2];
  }
  fVar33 = *param_2;
  if (*param_2 <= *param_3) {
    fVar33 = *param_3;
  }
  iVar20 = 0;
  if (0 < *piVar6) {
    iVar20 = *piVar6;
  }
  auVar25 = roundss(ZEXT816(0),ZEXT416((uint)(fVar31 + fVar30)),2);
  iVar13 = 0;
  if (0 < piVar6[1]) {
    iVar13 = piVar6[1];
  }
  uStack_ec = auVar25._0_4_;
  iVar18 = 0;
  if (0 < piVar6[2]) {
    iVar18 = piVar6[2];
  }
  auVar28 = roundss(ZEXT816(0),ZEXT416((uint)(fVar32 + fVar30)),2);
  auVar25 = roundss(ZEXT816(0),ZEXT416((uint)(fVar33 + fVar30)),2);
  uStack_f0 = auVar25._0_4_;
  uStack_e8 = auVar28._0_4_;
  piVar6 = (int *)func_0x0001450ee7d0(&uStack_f0,auStack_d8);
  iVar16 = *(int *)(param_1 + 0x150) + -1;
  iVar17 = *(int *)(param_1 + 0x154) + -1;
  iVar14 = *(int *)(param_1 + 0x158) + -1;
  if (*piVar6 < iVar16) {
    iVar16 = *piVar6;
  }
  if (piVar6[1] < iVar17) {
    iVar17 = piVar6[1];
  }
  fVar32 = param_3[1] - param_2[1];
  fVar33 = *param_3 - *param_2;
  fVar31 = param_3[2] - param_2[2];
  if (piVar6[2] < iVar14) {
    iVar14 = piVar6[2];
  }
  fVar30 = fVar32 * fVar32 + fVar33 * fVar33 + fVar31 * fVar31;
  if (fVar30 <= _DAT_145d9e2e8) {
    fVar30 = _DAT_145d9e2e8;
  }
  fVar22 = (float)FUN_1458b9110();
  dVar4 = _DAT_1461a1a00;
  fVar3 = _DAT_145d9473c;
  do {
    if (iVar17 < iVar13) {
      return;
    }
    if (iVar18 <= iVar14) {
      iVar19 = iVar18;
      do {
        if (iVar20 <= iVar16) {
          iVar15 = iVar20;
          do {
            fVar26 = (fVar32 * (((float)iVar13 + fVar3) - param_2[1]) +
                      (((float)iVar15 + fVar3) - *param_2) * fVar33 +
                     fVar31 * (((float)iVar19 + fVar3) - param_2[2])) / fVar30;
            if (0.0 <= fVar26) {
              fVar29 = _DAT_145937014;
              if (fVar26 <= _DAT_145937014) {
                fVar29 = fVar26;
              }
            }
            else {
              fVar29 = 0.0;
            }
            fVar23 = (fVar33 * fVar29 + *param_2) - ((float)iVar15 + fVar3);
            fVar26 = (fVar32 * fVar29 + param_2[1]) - ((float)iVar13 + fVar3);
            fVar27 = (param_5 - param_4) * fVar29 + param_4;
            fVar24 = (fVar31 * fVar29 + param_2[2]) - ((float)iVar19 + fVar3);
            if (fVar23 * fVar23 + fVar26 * fVar26 + fVar24 * fVar24 <= fVar27 * fVar27) {
              uVar5 = (param_7 + iVar15) * 0x165667b1 +
                      (int)((fVar29 * fVar22) / _DAT_145f0f3cc) * -0x27d4eb2f + iVar19 * 0x7fffffff;
              uVar5 = (uVar5 >> 0xd ^ uVar5) * 0x4bf19f61;
              uVar10 = iVar15 * 0x165667b1 + iVar13 * 0x27d4eb2f + iVar19 * 0x7fffffff;
              uVar8 = (uVar10 >> 0xd ^ uVar10) * 0x4bf19f61;
              uVar10 = (iVar13 * *(int *)(param_1 + 0x158) + iVar19) * *(int *)(param_1 + 0x150) +
                       iVar15;
              uVar21 = (ulonglong)uVar10;
              if (*(uint *)(param_1 + 0x160) <= uVar10) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar21,*(uint *)(param_1 + 0x160),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              if ((param_8 == '\0') || (*(char *)(uVar21 + *(longlong *)(param_1 + 0x168)) == '\0'))
              {
                lVar1 = *(longlong *)(param_6 + 8);
                if (lVar1 == 0) {
                  iVar9 = 0;
                }
                else {
                  iVar9 = (int)*(undefined8 *)(lVar1 + -8);
                }
                uVar5 = (uint)((float)iVar9 *
                              ((float)((double)(uVar8 >> 0x10 ^ uVar8) / dVar4) * _DAT_14619e41c +
                              (float)((double)(uVar5 ^ uVar5 >> 0x10) / dVar4) * _DAT_145ed20dc));
                if ((int)uVar5 < 0) {
                  uVar5 = 0;
                }
                else {
                  if ((int)(iVar9 - 1U) < (int)uVar5) {
                    uVar5 = iVar9 - 1U;
                  }
                  if ((int)uVar5 < 0) {
                    uVar12 = (ulonglong)(int)uVar5;
                    goto LAB_1418715e5;
                  }
                }
                if (lVar1 == 0) {
                  lVar11 = 0;
                }
                else {
                  lVar11 = *(longlong *)(lVar1 + -8);
                }
                uVar12 = (ulonglong)uVar5;
                if (lVar11 <= (longlong)uVar12) {
LAB_1418715e5:
                  if (lVar1 == 0) {
                    uVar7 = 0;
                  }
                  else {
                    uVar7 = *(undefined8 *)(lVar1 + -8);
                  }
                  FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar12,uVar7,&UNK_14592f1f8,
                                &UNK_14592f1f0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                iVar9 = *(int *)(*(longlong *)(param_6 + 8) + uVar12 * 4);
                if (iVar9 < 0) {
                  iVar9 = 0;
                }
                else if (0xff < iVar9) {
                  iVar9 = 0xff;
                }
                *(char *)(uVar21 + *(longlong *)(param_1 + 0x168)) = (char)iVar9;
              }
            }
            iVar15 = iVar15 + 1;
          } while (iVar15 <= iVar16);
        }
        iVar19 = iVar19 + 1;
      } while (iVar19 <= iVar14);
    }
    iVar13 = iVar13 + 1;
  } while( true );
}


