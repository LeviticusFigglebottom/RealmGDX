
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141870a90(longlong param_1,float *param_2,undefined8 param_3,undefined8 param_4,
                  float param_5,longlong param_6,float param_7,undefined8 param_8,char param_9)

{
  longlong lVar1;
  code *pcVar2;
  undefined1 auVar3 [16];
  int iVar4;
  float fVar5;
  float fVar6;
  longlong lVar7;
  int iVar8;
  int iVar9;
  int iVar10;
  undefined8 uVar11;
  uint uVar12;
  int iVar13;
  uint uVar14;
  longlong lVar15;
  ulonglong uVar16;
  int iVar17;
  int iVar18;
  int iVar19;
  ulonglong uVar20;
  ulonglong unaff_R15;
  undefined1 auVar21 [16];
  undefined1 auVar22 [16];
  undefined1 auVar23 [16];
  float fVar24;
  float fVar25;
  undefined4 in_XMM2_Dc;
  undefined4 in_XMM2_Dd;
  float fVar26;
  undefined4 uVar28;
  undefined4 in_XMM3_Dc;
  undefined4 in_XMM3_Dd;
  undefined1 auVar27 [16];
  float fVar29;
  float fVar30;
  float fVar31;
  float fVar32;
  
  lVar7 = param_6;
  fVar6 = _DAT_145d9473c;
  fVar5 = _DAT_145937014;
  uVar28 = (undefined4)((ulonglong)param_4 >> 0x20);
  fVar26 = (float)param_4;
  fVar24 = (float)param_3;
  if (((*(longlong *)(param_6 + 8) == 0) || (*(longlong *)(*(longlong *)(param_6 + 8) + -8) == 0))
     || (fVar24 <= 0.0)) {
    FUN_144d5cf20(&UNK_14619f720,&UNK_14619f470,0xbb,&UNK_14619f6e0,&UNK_14592c57b,0,
                  unaff_R15 & 0xffffffff00000000);
    return;
  }
  auVar23._8_4_ = in_XMM2_Dc;
  auVar23._0_8_ = param_3;
  auVar23._12_4_ = in_XMM2_Dd;
  auVar21._4_12_ = auVar23._4_12_;
  auVar21._0_4_ = fVar24 + param_2[1];
  fVar25 = fVar26;
  if (fVar26 <= param_5) {
    fVar25 = param_5;
  }
  auVar27 = roundss(ZEXT816(0),param_2[1],1);
  auVar23 = roundss(ZEXT816(0),auVar21,2);
  fVar25 = fVar25 + _DAT_145937014;
  param_6._0_4_ = (int)auVar27._0_4_;
  iVar19 = (int)auVar23._0_4_;
  if (*(int *)(param_1 + 0x154) + -1 < (int)auVar23._0_4_ + -1) {
    iVar19 = *(int *)(param_1 + 0x154);
  }
  auVar23 = roundss(ZEXT816(0),ZEXT416((uint)(*param_2 - fVar25)),1);
  auVar27._4_4_ = uVar28;
  auVar27._0_4_ = fVar25;
  auVar27._8_4_ = in_XMM3_Dc;
  auVar27._12_4_ = in_XMM3_Dd;
  auVar22._4_12_ = auVar27._4_12_;
  auVar22._0_4_ = fVar25 + *param_2;
  iVar13 = (int)auVar23._0_4_;
  auVar23 = roundss(ZEXT816(0),auVar22,2);
  if (iVar13 < 0) {
    iVar13 = 0;
  }
  iVar8 = *(int *)(param_1 + 0x150) + -1;
  iVar4 = (int)auVar23._0_4_;
  if (iVar8 < (int)auVar23._0_4_) {
    iVar4 = iVar8;
  }
  auVar23 = roundss(ZEXT816(0),ZEXT416((uint)(param_2[2] - fVar25)),1);
  iVar8 = (int)auVar23._0_4_;
  auVar3._4_4_ = uVar28;
  auVar3._0_4_ = fVar25 + param_2[2];
  auVar3._8_4_ = in_XMM3_Dc;
  auVar3._12_4_ = in_XMM3_Dd;
  auVar23 = roundss(ZEXT816(0),auVar3,2);
  if (iVar8 < 0) {
    iVar8 = 0;
  }
  iVar9 = *(int *)(param_1 + 0x158) + -1;
  iVar18 = (int)auVar23._0_4_;
  if (iVar9 < (int)auVar23._0_4_) {
    iVar18 = iVar9;
  }
  if ((int)param_6 < 0) {
    param_6._0_4_ = 0;
  }
  if ((int)param_6 <= iVar19 + -1) {
    do {
      fVar32 = (((float)(int)param_6 + fVar6) - param_2[1]) / fVar24;
      fVar25 = (param_5 - fVar26) * fVar32 + fVar26;
      if (iVar8 <= iVar18) {
        iVar9 = iVar8;
        do {
          if (iVar13 <= iVar4) {
            fVar31 = (float)(int)param_6 * _DAT_145e72bb8;
            iVar17 = iVar13;
            do {
              fVar29 = ((float)iVar9 + fVar6) - param_2[2];
              fVar30 = ((float)iVar17 + fVar6) - *param_2;
              fVar29 = (float)FUN_1458b9110(fVar29 * fVar29 + fVar30 * fVar30);
              fVar30 = (float)func_0x0001458bbb30();
              fVar30 = (float)FUN_141877340((float)((double)fVar30 + _DAT_145937018) *
                                            _DAT_145ee6880 + fVar31);
              if (fVar29 <= (fVar5 - fVar30 * param_7) * fVar25) {
                fVar30 = fVar25;
                if (fVar25 <= fVar5) {
                  fVar30 = fVar5;
                }
                uVar14 = iVar17 * 0x165667b1 + (int)param_6 * 0x27d4eb2f + iVar9 * 0x7fffffff;
                uVar12 = (uVar14 >> 0xd ^ uVar14) * 0x4bf19f61;
                uVar14 = ((int)param_6 * *(int *)(param_1 + 0x158) + iVar9) *
                         *(int *)(param_1 + 0x150) + iVar17;
                uVar20 = (ulonglong)uVar14;
                if (*(uint *)(param_1 + 0x160) <= uVar14) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0x160)
                                ,&UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                if ((param_9 == '\0') ||
                   (*(char *)(uVar20 + *(longlong *)(param_1 + 0x168)) == '\0')) {
                  lVar1 = *(longlong *)(lVar7 + 8);
                  iVar10 = 0;
                  if (lVar1 != 0) {
                    iVar10 = (int)*(undefined8 *)(lVar1 + -8);
                  }
                  uVar14 = (uint)((float)iVar10 *
                                 ((fVar29 / fVar30) * _DAT_145fa2414 + _DAT_14593ca68 +
                                  fVar32 * _DAT_145dd1948 +
                                 (float)((double)(uVar12 >> 0x10 ^ uVar12) / _DAT_1461a1a00) *
                                 _DAT_145dd1948));
                  if ((int)uVar14 < 0) {
                    uVar14 = 0;
                  }
                  else {
                    if ((int)(iVar10 - 1U) < (int)uVar14) {
                      uVar14 = iVar10 - 1U;
                    }
                    if ((int)uVar14 < 0) {
                      uVar16 = (ulonglong)(int)uVar14;
                      goto LAB_141870eed;
                    }
                  }
                  lVar15 = 0;
                  if (lVar1 != 0) {
                    lVar15 = *(longlong *)(lVar1 + -8);
                  }
                  uVar16 = (ulonglong)uVar14;
                  if (lVar15 <= (longlong)uVar16) {
LAB_141870eed:
                    uVar11 = 0;
                    if (lVar1 != 0) {
                      uVar11 = *(undefined8 *)(lVar1 + -8);
                    }
                    FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar16,uVar11,&UNK_14592f1f8,
                                  &UNK_14592f1f0,&UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  iVar10 = *(int *)(*(longlong *)(lVar7 + 8) + uVar16 * 4);
                  if (iVar10 < 0) {
                    iVar10 = 0;
                  }
                  else if (0xff < iVar10) {
                    iVar10 = 0xff;
                  }
                  *(char *)(uVar20 + *(longlong *)(param_1 + 0x168)) = (char)iVar10;
                }
              }
              iVar17 = iVar17 + 1;
            } while (iVar17 <= iVar4);
          }
          iVar9 = iVar9 + 1;
        } while (iVar9 <= iVar18);
      }
      param_6._0_4_ = (int)param_6 + 1;
    } while ((int)param_6 <= iVar19 + -1);
  }
  return;
}


