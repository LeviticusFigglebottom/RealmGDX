
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418700c0(longlong param_1,float *param_2,float *param_3,longlong param_4,float param_5,
                  int param_6,char param_7)

{
  longlong lVar1;
  code *pcVar2;
  float fVar3;
  float fVar4;
  int *piVar5;
  undefined8 uVar6;
  int iVar7;
  uint uVar8;
  longlong lVar9;
  ulonglong uVar10;
  int iVar11;
  int iVar12;
  int iVar13;
  int iVar14;
  int iVar15;
  int iVar16;
  int iVar17;
  int iVar18;
  ulonglong uVar19;
  float fVar20;
  double dVar21;
  undefined1 auVar22 [16];
  undefined1 auVar23 [16];
  undefined1 auVar24 [16];
  float fVar25;
  float fVar26;
  float fVar27;
  float fVar28;
  undefined4 uStack_110;
  undefined4 uStack_10c;
  undefined4 uStack_108;
  undefined4 uStack_104;
  undefined4 uStack_100;
  undefined4 uStack_fc;
  undefined1 auStack_f8 [12];
  undefined1 auStack_ec [156];
  undefined8 uStack_50;
  
  if ((((*(longlong *)(param_4 + 8) == 0) || (*(longlong *)(*(longlong *)(param_4 + 8) + -8) == 0))
      || (*param_3 <= 0.0)) || ((param_3[1] <= 0.0 || (param_3[2] <= 0.0)))) {
    uStack_50 = 0x144d5d2f6;
    FUN_144d5cf20(&UNK_14619f688,&UNK_14619f470,0x8c,&UNK_14619f620);
    return;
  }
  auVar23 = roundss(ZEXT816(0),ZEXT416((uint)(param_2[1] - param_3[1])),1);
  auVar24 = roundss(ZEXT816(0),ZEXT416((uint)(param_2[2] - param_3[2])),1);
  auVar22 = roundss(ZEXT816(0),ZEXT416((uint)(*param_2 - *param_3)),1);
  uStack_110 = auVar22._0_4_;
  uStack_10c = auVar23._0_4_;
  uStack_108 = auVar24._0_4_;
  piVar5 = (int *)func_0x0001450ee7d0(&uStack_110,auStack_f8);
  iVar18 = 0;
  if (0 < *piVar5) {
    iVar18 = *piVar5;
  }
  auVar22 = roundss(ZEXT816(0),ZEXT416((uint)(param_3[1] + param_2[1])),2);
  uStack_100 = auVar22._0_4_;
  iVar14 = 0;
  if (0 < piVar5[1]) {
    iVar14 = piVar5[1];
  }
  auVar22 = roundss(ZEXT816(0),ZEXT416((uint)(param_3[2] + param_2[2])),2);
  iVar11 = 0;
  if (0 < piVar5[2]) {
    iVar11 = piVar5[2];
  }
  uStack_fc = auVar22._0_4_;
  auVar22 = roundss(ZEXT816(0),ZEXT416((uint)(*param_2 + *param_3)),2);
  uStack_104 = auVar22._0_4_;
  piVar5 = (int *)func_0x0001450ee7d0(&uStack_104,auStack_ec);
  fVar4 = _DAT_145d9e398;
  fVar3 = _DAT_145d9473c;
  iVar16 = *(int *)(param_1 + 0x154) + -1;
  iVar15 = *(int *)(param_1 + 0x158) + -1;
  iVar17 = *(int *)(param_1 + 0x150) + -1;
  if (*piVar5 < iVar17) {
    iVar17 = *piVar5;
  }
  if (piVar5[1] < iVar16) {
    iVar16 = piVar5[1];
  }
  if (piVar5[2] < iVar15) {
    iVar15 = piVar5[2];
  }
  do {
    if (iVar16 < iVar14) {
      return;
    }
    fVar28 = (((float)iVar14 + fVar3) - param_2[1]) / param_3[1];
    if (iVar11 <= iVar15) {
      iVar12 = iVar11;
      do {
        fVar26 = (((float)iVar12 + fVar3) - param_2[2]) / param_3[2];
        if (iVar18 <= iVar17) {
          fVar27 = (float)iVar14 / _DAT_145db6278;
          iVar13 = iVar18;
          do {
            fVar25 = (((float)iVar13 + fVar3) - *param_2) / *param_3;
            fVar20 = (float)FUN_141877340((float)iVar13 / fVar4 + fVar27);
            if (fVar25 * fVar25 + fVar28 * fVar28 + fVar26 * fVar26 <
                _DAT_145937014 - fVar20 * param_5) {
              uVar8 = iVar13 * 0x165667b1 + iVar14 * 0x27d4eb2f + iVar12 * 0x7fffffff;
              uVar8 = (uVar8 >> 0xd ^ uVar8) * 0x4bf19f61;
              dVar21 = (double)(uVar8 >> 0x10 ^ uVar8) / _DAT_1461a1a00;
              fVar20 = (float)FUN_141877340((float)iVar13 / _DAT_145e620c0 +
                                            (float)iVar14 * _DAT_1461a19ec,
                                            (float)iVar12 / _DAT_145e620c0,param_6 + 3);
              uVar8 = (iVar14 * *(int *)(param_1 + 0x158) + iVar12) * *(int *)(param_1 + 0x150) +
                      iVar13;
              uVar19 = (ulonglong)uVar8;
              if (*(uint *)(param_1 + 0x160) <= uVar8) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(param_1 + 0x160),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              if ((param_7 == '\0') || (*(char *)(uVar19 + *(longlong *)(param_1 + 0x168)) == '\0'))
              {
                lVar1 = *(longlong *)(param_4 + 8);
                if (lVar1 == 0) {
                  iVar7 = 0;
                }
                else {
                  iVar7 = (int)*(undefined8 *)(lVar1 + -8);
                }
                uVar8 = (uint)((float)iVar7 *
                              (fVar20 * fVar3 + _DAT_145e776a8 + (float)dVar21 * _DAT_1461a19f4 +
                              fVar28 * _DAT_145e72bbc));
                if ((int)uVar8 < 0) {
                  uVar8 = 0;
                }
                else {
                  if ((int)(iVar7 - 1U) < (int)uVar8) {
                    uVar8 = iVar7 - 1U;
                  }
                  if ((int)uVar8 < 0) {
                    uVar10 = (ulonglong)(int)uVar8;
                    goto LAB_141870566;
                  }
                }
                if (lVar1 == 0) {
                  lVar9 = 0;
                }
                else {
                  lVar9 = *(longlong *)(lVar1 + -8);
                }
                uVar10 = (ulonglong)uVar8;
                if (lVar9 <= (longlong)uVar10) {
LAB_141870566:
                  if (lVar1 == 0) {
                    uVar6 = 0;
                  }
                  else {
                    uVar6 = *(undefined8 *)(lVar1 + -8);
                  }
                  FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar10,uVar6,&UNK_14592f1f8,
                                &UNK_14592f1f0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                iVar7 = *(int *)(*(longlong *)(param_4 + 8) + uVar10 * 4);
                if (iVar7 < 0) {
                  iVar7 = 0;
                }
                else if (0xff < iVar7) {
                  iVar7 = 0xff;
                }
                *(char *)(uVar19 + *(longlong *)(param_1 + 0x168)) = (char)iVar7;
              }
            }
            iVar13 = iVar13 + 1;
          } while (iVar13 <= iVar17);
        }
        iVar12 = iVar12 + 1;
      } while (iVar12 <= iVar15);
    }
    iVar14 = iVar14 + 1;
  } while( true );
}


