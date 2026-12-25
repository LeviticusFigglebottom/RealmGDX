
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141833cb0(longlong param_1,int *param_2,uint param_3)

{
  undefined4 *puVar1;
  float *pfVar2;
  char cVar3;
  int iVar4;
  code *pcVar5;
  float fVar6;
  float fVar7;
  float fVar8;
  float fVar9;
  float fVar10;
  float fVar11;
  int iVar12;
  uint uVar13;
  byte bVar14;
  char cVar15;
  uint uVar16;
  byte bVar17;
  ulonglong uVar18;
  int iVar19;
  int iVar20;
  longlong lVar21;
  int iVar22;
  int iVar23;
  int iVar24;
  float fVar25;
  float fVar26;
  float fVar27;
  float fVar28;
  float fVar29;
  byte abStackX_8 [8];
  byte bStackX_10;
  byte bStackX_18;
  int iStackX_20;
  int iStack_138;
  undefined8 uStack_120;
  undefined8 uStack_118;
  undefined8 uStack_110;
  undefined8 uStack_108;
  uint uStack_100;
  int iStack_fc;
  int iStack_f8;
  int iStack_f4;
  
  fVar11 = _DAT_14619e41c;
  fVar10 = _DAT_145fc0598;
  fVar9 = _DAT_145fa2414;
  fVar8 = _DAT_145e72bbc;
  fVar7 = _DAT_14593ca68;
  fVar6 = _DAT_145937014;
  iVar4 = *param_2;
  uStack_100 = param_3 | 1;
  iStackX_20 = param_2[1] * 0x10;
  uStack_120._0_4_ = 0.0;
  uStack_120._4_4_ = 0.0;
  uStack_118._0_4_ = 0.0;
  uStack_118._4_4_ = 0.0;
  iStack_138 = param_2[2] * 0x10;
  iVar23 = iVar4 * 0x10 + 0x10;
  uStack_110._0_4_ = 0.0;
  uStack_110._4_4_ = 0.0;
  uStack_108._0_4_ = 0.0;
  uStack_108._4_4_ = 0.0;
  iVar19 = *(int *)(param_1 + 0x150);
  if (iVar23 < *(int *)(param_1 + 0x150)) {
    iVar19 = iVar23;
  }
  iVar23 = *(int *)(param_1 + 0x154);
  if (iStackX_20 + 0x10 < *(int *)(param_1 + 0x154)) {
    iVar23 = iStackX_20 + 0x10;
  }
  iVar24 = *(int *)(param_1 + 0x158);
  if (iStack_138 + 0x10 < *(int *)(param_1 + 0x158)) {
    iVar24 = iStack_138 + 0x10;
  }
  bVar14 = *(byte *)(param_1 + 0xd360) & 1;
  bVar17 = 0;
  bStackX_18 = 0;
  uStack_120 = 0;
  uStack_118 = 0;
  uStack_110 = 0;
  uStack_108 = 0;
  uVar16 = (param_2[1] * *(int *)(param_1 + 0x164) + param_2[2]) * *(int *)(param_1 + 0x15c) + iVar4
  ;
  bStackX_10 = bVar14;
  iStack_f8 = iVar24;
  iStack_f4 = iStack_138;
  if (iStackX_20 < iVar23) {
    fVar29 = _DAT_146008c34;
    do {
      iVar20 = iStackX_20;
      if (iStack_138 < iVar24) {
        iVar12 = iVar19 + iVar4 * -0x10;
        iStack_fc = iVar12;
        do {
          iVar22 = 0;
          if (0 < iVar12) {
            do {
              if (bVar14 == 0) {
                iVar24 = iVar4 * 0x10 + iVar22;
              }
              else {
                iVar24 = (iVar19 - iVar22) + -1;
              }
              abStackX_8[0] = 0;
              FUN_141834560(param_1,iVar24,iVar20,iStack_138,&uStack_100,abStackX_8);
              if ((abStackX_8[0] != 0) && (bVar17 == 0)) {
                uVar13 = (iVar20 * *(int *)(param_1 + 0x158) + iStack_138) *
                         *(int *)(param_1 + 0x150) + iVar24;
                if (*(uint *)(param_1 + 0xd1b8) <= uVar13) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13,
                                *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,&UNK_14592f2a0,
                                &UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if (*(uint *)(param_1 + 0xd300) <= uVar16) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,
                                *(uint *)(param_1 + 0xd300),&UNK_14592f1f8,&UNK_14592f2a0,
                                &UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                *(char *)((ulonglong)uVar16 + *(longlong *)(param_1 + 0xd308)) =
                     *(char *)(*(longlong *)(param_1 + 0xd1c0) + (ulonglong)uVar13) + '\x01';
                bVar17 = bStackX_18;
              }
              bVar17 = bVar17 | abStackX_8[0];
              uVar13 = (iVar20 * *(int *)(param_1 + 0x158) + iStack_138) * *(int *)(param_1 + 0x150)
                       + iVar24;
              uVar18 = (ulonglong)uVar13;
              bStackX_18 = bVar17;
              if (*(uint *)(param_1 + 0xd1b8) <= uVar13) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar13,*(uint *)(param_1 + 0xd1b8),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              lVar21 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar18) * 0xd0;
              fVar25 = *(float *)(lVar21 + 0x240 + param_1);
              if (fVar25 <= 0.0) {
                if (*(uint *)(param_1 + 0xd228) <= uVar13) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar18,
                                *(uint *)(param_1 + 0xd228),&UNK_14592f1f8,&UNK_14592f2a0,
                                &UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if ((*(byte *)(uVar18 + *(longlong *)(param_1 + 0xd230)) & 5) != 0)
                goto LAB_1418340fb;
              }
              else if (0.0 < fVar25) {
                fVar29 = fVar25;
LAB_1418340fb:
                if (*(uint *)(param_1 + 0xd228) <= uVar13) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13,
                                *(uint *)(param_1 + 0xd228),&UNK_14592f1f8,&UNK_14592f2a0,
                                &UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if ((*(byte *)(uVar18 + *(longlong *)(param_1 + 0xd230)) & 1) == 0) {
                  fVar25 = 0.0;
                }
                else {
                  fVar25 = fVar10;
                }
                if (*(uint *)(param_1 + 0xd1d8) <= uVar13) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar13,
                                *(uint *)(param_1 + 0xd1d8),&UNK_14592f1f8,&UNK_14592f2a0,
                                &UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                fVar26 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar18 * 4);
                if (fVar26 <= fVar25) {
                  fVar26 = fVar25;
                }
                fVar25 = (fVar26 - _DAT_145dcb69c) / fVar10;
                if (0.0 <= fVar25) {
                  fVar26 = fVar6;
                  if (fVar25 <= fVar6) {
                    fVar26 = fVar25;
                  }
                }
                else {
                  fVar26 = 0.0;
                }
                if ((*(float *)(lVar21 + 0x240 + param_1) <= 0.0) ||
                   (*(char *)(lVar21 + 0x180 + param_1) == '\x03')) {
                  fVar25 = fVar26 * fVar9 + fVar11;
                  fVar26 = fVar26 * fVar8 * fVar26 + fVar7;
                  fVar27 = fVar6;
                  fVar28 = fVar6;
                }
                else {
                  pfVar2 = (float *)(lVar21 + 0x230 + param_1);
                  fVar25 = pfVar2[1];
                  fVar26 = pfVar2[2];
                  fVar27 = *pfVar2;
                  fVar28 = pfVar2[3];
                }
                uStack_120 = CONCAT44(uStack_120._4_4_ +
                                      ((float)iStackX_20 + _DAT_145d9473c) * fVar29,
                                      (float)uStack_120 + ((float)iVar24 + _DAT_145d9473c) * fVar29)
                ;
                uStack_118 = CONCAT44(uStack_118._4_4_ + fVar27 * fVar29,
                                      (float)uStack_118 +
                                      ((float)iStack_138 + _DAT_145d9473c) * fVar29);
                uStack_110 = CONCAT44(uStack_110._4_4_ + fVar26 * fVar29,
                                      (float)uStack_110 + fVar25 * fVar29);
                uStack_108 = CONCAT44(uStack_108._4_4_ + fVar29,(float)uStack_108 + fVar28 * fVar29)
                ;
                fVar29 = _DAT_146008c34;
              }
              iVar22 = iVar22 + 1;
              iVar20 = iStackX_20;
              bVar14 = bStackX_10;
            } while (iVar22 < iStack_fc);
            iVar24 = iStack_f8;
            iVar12 = iStack_fc;
          }
          iStack_138 = iStack_138 + 1;
        } while (iStack_138 < iVar24);
        iStack_138 = iStack_f4;
      }
      iStackX_20 = iVar20 + 1;
    } while (iStackX_20 < iVar23);
  }
  if (*(uint *)(param_1 + 0xd2e8) <= uVar16) {
    FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(param_1 + 0xd2e8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar21 = *(longlong *)(param_1 + 54000);
  uVar18 = (ulonglong)uVar16;
  puVar1 = (undefined4 *)(lVar21 + (ulonglong)uVar16 * 0x20);
  *puVar1 = (float)uStack_120;
  puVar1[1] = uStack_120._4_4_;
  puVar1[2] = (float)uStack_118;
  puVar1[3] = uStack_118._4_4_;
  puVar1 = (undefined4 *)(lVar21 + 0x10 + (ulonglong)uVar16 * 0x20);
  *puVar1 = (float)uStack_110;
  puVar1[1] = uStack_110._4_4_;
  puVar1[2] = (float)uStack_108;
  puVar1[3] = uStack_108._4_4_;
  if (bStackX_18 != 0) {
    *(undefined1 *)(uVar18 + *(longlong *)(param_1 + 0xd2f8)) = 0x28;
    return;
  }
  if (*(uint *)(param_1 + 0xd300) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(param_1 + 0xd300),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  *(undefined1 *)(uVar18 + *(longlong *)(param_1 + 0xd308)) = 0;
  cVar3 = *(char *)(uVar18 + *(longlong *)(param_1 + 0xd2f8));
  cVar15 = cVar3 + -1;
  if (cVar3 == '\0') {
    cVar15 = '\0';
  }
  *(char *)(uVar18 + *(longlong *)(param_1 + 0xd2f8)) = cVar15;
  return;
}


