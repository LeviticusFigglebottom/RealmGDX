
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141833cd2(undefined8 param_1,longlong param_2,undefined4 param_3,int param_4)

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
  float fVar12;
  int iVar13;
  uint uVar14;
  longlong in_RAX;
  byte bVar15;
  char cVar16;
  longlong unaff_RBX;
  longlong unaff_RBP;
  int unaff_ESI;
  byte bVar17;
  uint uVar18;
  ulonglong uVar19;
  int iVar20;
  int iVar21;
  int iVar22;
  undefined8 unaff_R12;
  longlong lVar23;
  int iVar24;
  undefined8 unaff_R13;
  int iVar25;
  undefined8 unaff_R15;
  float fVar26;
  float fVar27;
  float fVar28;
  float fVar29;
  undefined4 unaff_XMM6_Da;
  undefined4 unaff_XMM6_Db;
  undefined4 unaff_XMM6_Dc;
  undefined4 unaff_XMM6_Dd;
  undefined4 unaff_XMM7_Da;
  float fVar30;
  undefined4 unaff_XMM7_Db;
  undefined4 unaff_XMM7_Dc;
  undefined4 unaff_XMM7_Dd;
  undefined *puStack0000000000000028;
  int iStack0000000000000050;
  uint uStack0000000000000054;
  int iStack0000000000000058;
  int iStack000000000000005c;
  int iStack0000000000000060;
  float fStack0000000000000068;
  float fStack000000000000006c;
  float fStack0000000000000070;
  float fStack0000000000000074;
  float fStack0000000000000078;
  float fStack000000000000007c;
  undefined4 uStack0000000000000080;
  undefined4 uStack0000000000000084;
  
  *(undefined8 *)(in_RAX + -0x30) = unaff_R12;
  iVar20 = param_4 * 0x10;
  iVar21 = *(int *)(unaff_RBX + 0x150);
  iVar13 = *(int *)(unaff_RBX + 0x154);
  *(undefined8 *)(in_RAX + -0x38) = unaff_R13;
  iVar22 = unaff_ESI * 0x10;
  *(undefined8 *)(in_RAX + -0x40) = unaff_R15;
  iVar25 = *(int *)(unaff_RBX + 0x158);
  *(undefined4 *)(in_RAX + -0x58) = unaff_XMM6_Da;
  *(undefined4 *)(in_RAX + -0x54) = unaff_XMM6_Db;
  *(undefined4 *)(in_RAX + -0x50) = unaff_XMM6_Dc;
  *(undefined4 *)(in_RAX + -0x4c) = unaff_XMM6_Dd;
  fStack0000000000000068 = 0.0;
  fStack000000000000006c = 0.0;
  fStack0000000000000070 = 0.0;
  fStack0000000000000074 = 0.0;
  *(undefined4 *)(unaff_RBP + -0x78) = param_3;
  iVar24 = *(int *)(param_2 + 8);
  iStack0000000000000050 = iVar24 * 0x10;
  *(undefined4 *)(in_RAX + -0x68) = unaff_XMM7_Da;
  *(undefined4 *)(in_RAX + -100) = unaff_XMM7_Db;
  *(undefined4 *)(in_RAX + -0x60) = unaff_XMM7_Dc;
  *(undefined4 *)(in_RAX + -0x5c) = unaff_XMM7_Dd;
  fStack0000000000000078 = 0.0;
  fStack000000000000007c = 0.0;
  uStack0000000000000080 = 0;
  uStack0000000000000084 = 0;
  *(int *)(unaff_RBP + 0xa8) = iVar22;
  if (iVar20 + 0x10 < iVar21) {
    iVar21 = iVar20 + 0x10;
  }
  *(int *)(unaff_RBP + -0x6c) = iStack0000000000000050;
  if (iVar22 + 0x10 < iVar13) {
    iVar13 = iVar22 + 0x10;
  }
  if (iStack0000000000000050 + 0x10 < iVar25) {
    iVar25 = iStack0000000000000050 + 0x10;
  }
  iVar4 = *(int *)(unaff_RBX + 0x164);
  bVar15 = *(byte *)(unaff_RBX + 0xd360) & 1;
  *(int *)(unaff_RBP + -0x70) = iVar25;
  bVar17 = 0;
  *(byte *)(unaff_RBP + 0x98) = bVar15;
  *(undefined1 *)(unaff_RBP + 0xa0) = 0;
  fVar12 = _DAT_14619e41c;
  fVar10 = _DAT_145fc0598;
  fVar9 = _DAT_145fa2414;
  fVar8 = _DAT_145e72bbc;
  fVar7 = _DAT_14593ca68;
  fVar6 = _DAT_145937014;
  _fStack0000000000000068 = 0;
  _fStack0000000000000070 = 0;
  _fStack0000000000000078 = 0;
  _uStack0000000000000080 = 0;
  uStack0000000000000054 = (unaff_ESI * iVar4 + iVar24) * *(int *)(unaff_RBX + 0x15c) + param_4;
  iStack0000000000000058 = iVar20;
  iStack000000000000005c = iVar21;
  iStack0000000000000060 = iVar13;
  if (iVar22 < iVar13) {
    fVar30 = _DAT_146008c34;
    do {
      if (iStack0000000000000050 < iVar25) {
        iVar13 = iVar21 - iVar20;
        *(int *)(unaff_RBP + -0x74) = iVar13;
        do {
          iVar24 = 0;
          if (0 < iVar13) {
            do {
              if (bVar15 == 0) {
                iVar20 = iVar20 + iVar24;
              }
              else {
                iVar20 = (iVar21 - iVar24) + -1;
              }
              puStack0000000000000028 = (undefined *)(unaff_RBP + 0x90);
              *(undefined1 *)(unaff_RBP + 0x90) = 0;
              FUN_141834560();
              bVar15 = *(byte *)(unaff_RBP + 0x90);
              if ((bVar15 != 0) && (bVar17 == 0)) {
                uVar14 = (iVar22 * *(int *)(unaff_RBX + 0x158) + iStack0000000000000050) *
                         *(int *)(unaff_RBX + 0x150) + iVar20;
                if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar14) {
                  puStack0000000000000028 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar14,
                                *(uint *)(unaff_RBX + 0xd1b8));
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if (*(uint *)(unaff_RBX + 0xd300) <= uStack0000000000000054) {
                  puStack0000000000000028 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uStack0000000000000054,
                                *(uint *)(unaff_RBX + 0xd300));
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                *(char *)((ulonglong)uStack0000000000000054 + *(longlong *)(unaff_RBX + 0xd308)) =
                     *(char *)(*(longlong *)(unaff_RBX + 0xd1c0) + (ulonglong)uVar14) + '\x01';
                bVar17 = *(byte *)(unaff_RBP + 0xa0);
              }
              uVar14 = *(uint *)(unaff_RBX + 0xd1b8);
              *(byte *)(unaff_RBP + 0xa0) = bVar17 | bVar15;
              fVar11 = _DAT_146008c34;
              uVar18 = (iVar22 * *(int *)(unaff_RBX + 0x158) + iStack0000000000000050) *
                       *(int *)(unaff_RBX + 0x150) + iVar20;
              uVar19 = (ulonglong)uVar18;
              if (uVar14 <= uVar18) {
                puStack0000000000000028 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,uVar14);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              lVar23 = (ulonglong)*(byte *)(*(longlong *)(unaff_RBX + 0xd1c0) + uVar19) * 0xd0;
              fVar26 = *(float *)(lVar23 + 0x240 + unaff_RBX);
              if (fVar26 <= 0.0) {
                if (*(uint *)(unaff_RBX + 0xd228) <= uVar18) {
                  puStack0000000000000028 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,
                                *(uint *)(unaff_RBX + 0xd228));
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if ((*(byte *)(uVar19 + *(longlong *)(unaff_RBX + 0xd230)) & 5) == 0)
                goto LAB_141834344;
LAB_1418340fb:
                if (*(uint *)(unaff_RBX + 0xd228) <= uVar18) {
                  puStack0000000000000028 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar18,
                                *(uint *)(unaff_RBX + 0xd228));
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if ((*(byte *)(uVar19 + *(longlong *)(unaff_RBX + 0xd230)) & 1) == 0) {
                  fVar26 = 0.0;
                }
                else {
                  fVar26 = fVar10;
                }
                if (*(uint *)(unaff_RBX + 0xd1d8) <= uVar18) {
                  puStack0000000000000028 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar18,
                                *(uint *)(unaff_RBX + 0xd1d8));
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                fVar27 = *(float *)(*(longlong *)(unaff_RBX + 0xd1e0) + uVar19 * 4);
                if (fVar27 <= fVar26) {
                  fVar27 = fVar26;
                }
                fVar26 = (fVar27 - _DAT_145dcb69c) / fVar10;
                if (0.0 <= fVar26) {
                  fVar27 = fVar6;
                  if (fVar26 <= fVar6) {
                    fVar27 = fVar26;
                  }
                }
                else {
                  fVar27 = 0.0;
                }
                if ((*(float *)(lVar23 + 0x240 + unaff_RBX) <= 0.0) ||
                   (*(char *)(lVar23 + 0x180 + unaff_RBX) == '\x03')) {
                  fVar26 = fVar27 * fVar9 + fVar12;
                  fVar27 = fVar27 * fVar8 * fVar27 + fVar7;
                  fVar28 = fVar6;
                  fVar29 = fVar6;
                }
                else {
                  pfVar2 = (float *)(lVar23 + 0x230 + unaff_RBX);
                  fVar26 = pfVar2[1];
                  fVar27 = pfVar2[2];
                  fVar28 = *pfVar2;
                  fVar29 = pfVar2[3];
                }
                iVar22 = *(int *)(unaff_RBP + 0xa8);
                _fStack0000000000000068 =
                     CONCAT44(fStack000000000000006c + ((float)iVar22 + _DAT_145d9473c) * fVar30,
                              fStack0000000000000068 + ((float)iVar20 + _DAT_145d9473c) * fVar30);
                _fStack0000000000000070 =
                     CONCAT44(fStack0000000000000074 + fVar28 * fVar30,
                              fStack0000000000000070 +
                              ((float)iStack0000000000000050 + _DAT_145d9473c) * fVar30);
                _fStack0000000000000078 =
                     CONCAT44(fStack000000000000007c + fVar27 * fVar30,
                              fStack0000000000000078 + fVar26 * fVar30);
                *(float *)(unaff_RBP + -0x80) = *(float *)(unaff_RBP + -0x80) + fVar29 * fVar30;
                *(float *)(unaff_RBP + -0x7c) = *(float *)(unaff_RBP + -0x7c) + fVar30;
                fVar30 = fVar11;
              }
              else {
                if (0.0 < fVar26) {
                  fVar30 = fVar26;
                  goto LAB_1418340fb;
                }
LAB_141834344:
                iVar22 = *(int *)(unaff_RBP + 0xa8);
              }
              iVar13 = *(int *)(unaff_RBP + -0x74);
              iVar24 = iVar24 + 1;
              bVar17 = *(byte *)(unaff_RBP + 0xa0);
              bVar15 = *(byte *)(unaff_RBP + 0x98);
              iVar20 = iStack0000000000000058;
              iVar21 = iStack000000000000005c;
            } while (iVar24 < iVar13);
            iVar25 = *(int *)(unaff_RBP + -0x70);
          }
          iStack0000000000000050 = iStack0000000000000050 + 1;
        } while (iStack0000000000000050 < iVar25);
        iStack0000000000000050 = *(int *)(unaff_RBP + -0x6c);
        iVar13 = iStack0000000000000060;
      }
      iVar22 = iVar22 + 1;
      *(int *)(unaff_RBP + 0xa8) = iVar22;
    } while (iVar22 < iVar13);
  }
  if (*(uint *)(unaff_RBX + 0xd2e8) <= uStack0000000000000054) {
    puStack0000000000000028 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xf2,uStack0000000000000054,
                  *(uint *)(unaff_RBX + 0xd2e8));
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lVar23 = *(longlong *)(unaff_RBX + 54000);
  cVar3 = *(char *)(unaff_RBP + 0xa0);
  uVar19 = (ulonglong)uStack0000000000000054;
  puVar1 = (undefined4 *)(lVar23 + (ulonglong)uStack0000000000000054 * 0x20);
  *puVar1 = fStack0000000000000068;
  puVar1[1] = fStack000000000000006c;
  puVar1[2] = fStack0000000000000070;
  puVar1[3] = fStack0000000000000074;
  puVar1 = (undefined4 *)(lVar23 + 0x10 + (ulonglong)uStack0000000000000054 * 0x20);
  *puVar1 = fStack0000000000000078;
  puVar1[1] = fStack000000000000007c;
  puVar1[2] = uStack0000000000000080;
  puVar1[3] = uStack0000000000000084;
  if (cVar3 != '\0') {
    *(undefined1 *)(uVar19 + *(longlong *)(unaff_RBX + 0xd2f8)) = 0x28;
    return;
  }
  if (*(uint *)(unaff_RBX + 0xd300) <= uStack0000000000000054) {
    puStack0000000000000028 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uStack0000000000000054,
                  *(uint *)(unaff_RBX + 0xd300));
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  *(undefined1 *)(uVar19 + *(longlong *)(unaff_RBX + 0xd308)) = 0;
  cVar3 = *(char *)(uVar19 + *(longlong *)(unaff_RBX + 0xd2f8));
  cVar16 = cVar3 + -1;
  if (cVar3 == '\0') {
    cVar16 = '\0';
  }
  *(char *)(uVar19 + *(longlong *)(unaff_RBX + 0xd2f8)) = cVar16;
  return;
}


