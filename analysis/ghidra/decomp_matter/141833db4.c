
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141833db4(char param_1,undefined8 param_2,undefined8 param_3,int param_4)

{
  undefined8 *puVar1;
  float *pfVar2;
  byte bVar3;
  char cVar4;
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
  char cVar15;
  longlong unaff_RBX;
  longlong unaff_RBP;
  byte unaff_DIL;
  uint uVar16;
  ulonglong uVar17;
  int in_R10D;
  int in_R11D;
  int unaff_R12D;
  longlong lVar18;
  int unaff_R13D;
  int unaff_R14D;
  int unaff_R15D;
  float fVar19;
  float fVar20;
  float fVar21;
  float fVar22;
  float fVar23;
  undefined *puStack0000000000000028;
  int iStack0000000000000050;
  uint uStack0000000000000054;
  int iStack0000000000000058;
  int iStack000000000000005c;
  int in_stack_00000060;
  float fStack0000000000000068;
  float fStack000000000000006c;
  float fStack0000000000000070;
  float fStack0000000000000074;
  float fStack0000000000000078;
  float fStack000000000000007c;
  undefined8 in_stack_00000080;
  
  fVar12 = _DAT_14619e41c;
  fVar10 = _DAT_145fc0598;
  fVar9 = _DAT_145fa2414;
  fVar8 = _DAT_145e72bbc;
  fVar7 = _DAT_14593ca68;
  fVar6 = _DAT_145937014;
  fVar23 = _DAT_146008c34;
  do {
    if (unaff_R13D < unaff_R15D) {
      iVar13 = in_R11D - in_R10D;
      *(int *)(unaff_RBP + -0x74) = iVar13;
      iStack0000000000000050 = unaff_R13D;
      do {
        if (0 < iVar13) {
          do {
            if (param_1 == '\0') {
              iVar13 = in_R10D + param_4;
            }
            else {
              iVar13 = (in_R11D - param_4) + -1;
            }
            puStack0000000000000028 = (undefined *)(unaff_RBP + 0x90);
            *(undefined1 *)(unaff_RBP + 0x90) = 0;
            FUN_141834560();
            bVar3 = *(byte *)(unaff_RBP + 0x90);
            if ((bVar3 != 0) && (unaff_DIL == 0)) {
              uVar14 = (unaff_R12D * *(int *)(unaff_RBX + 0x158) + iStack0000000000000050) *
                       *(int *)(unaff_RBX + 0x150) + iVar13;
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
              unaff_DIL = *(byte *)(unaff_RBP + 0xa0);
            }
            uVar14 = *(uint *)(unaff_RBX + 0xd1b8);
            *(byte *)(unaff_RBP + 0xa0) = unaff_DIL | bVar3;
            fVar11 = _DAT_146008c34;
            uVar16 = (unaff_R12D * *(int *)(unaff_RBX + 0x158) + iStack0000000000000050) *
                     *(int *)(unaff_RBX + 0x150) + iVar13;
            uVar17 = (ulonglong)uVar16;
            if (uVar14 <= uVar16) {
              puStack0000000000000028 = &UNK_14592f1f8;
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,uVar14);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              (*pcVar5)();
              return;
            }
            lVar18 = (ulonglong)*(byte *)(*(longlong *)(unaff_RBX + 0xd1c0) + uVar17) * 0xd0;
            fVar19 = *(float *)(lVar18 + 0x240 + unaff_RBX);
            if (fVar19 <= 0.0) {
              if (*(uint *)(unaff_RBX + 0xd228) <= uVar16) {
                puStack0000000000000028 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar17,
                              *(uint *)(unaff_RBX + 0xd228));
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              if ((*(byte *)(uVar17 + *(longlong *)(unaff_RBX + 0xd230)) & 5) != 0)
              goto LAB_1418340fb;
LAB_141834344:
              unaff_R12D = *(int *)(unaff_RBP + 0xa8);
            }
            else {
              if (fVar19 <= 0.0) goto LAB_141834344;
              fVar23 = fVar19;
LAB_1418340fb:
              if (*(uint *)(unaff_RBX + 0xd228) <= uVar16) {
                puStack0000000000000028 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,
                              *(uint *)(unaff_RBX + 0xd228));
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              if ((*(byte *)(uVar17 + *(longlong *)(unaff_RBX + 0xd230)) & 1) == 0) {
                fVar19 = 0.0;
              }
              else {
                fVar19 = fVar10;
              }
              if (*(uint *)(unaff_RBX + 0xd1d8) <= uVar16) {
                puStack0000000000000028 = &UNK_14592f1f8;
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,
                              *(uint *)(unaff_RBX + 0xd1d8));
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              fVar20 = *(float *)(*(longlong *)(unaff_RBX + 0xd1e0) + uVar17 * 4);
              if (fVar20 <= fVar19) {
                fVar20 = fVar19;
              }
              fVar19 = (fVar20 - _DAT_145dcb69c) / fVar10;
              if (0.0 <= fVar19) {
                fVar20 = fVar6;
                if (fVar19 <= fVar6) {
                  fVar20 = fVar19;
                }
              }
              else {
                fVar20 = 0.0;
              }
              if ((*(float *)(lVar18 + 0x240 + unaff_RBX) <= 0.0) ||
                 (*(char *)(lVar18 + 0x180 + unaff_RBX) == '\x03')) {
                fVar19 = fVar20 * fVar9 + fVar12;
                fVar20 = fVar20 * fVar8 * fVar20 + fVar7;
                fVar21 = fVar6;
                fVar22 = fVar6;
              }
              else {
                pfVar2 = (float *)(lVar18 + 0x230 + unaff_RBX);
                fVar19 = pfVar2[1];
                fVar20 = pfVar2[2];
                fVar21 = *pfVar2;
                fVar22 = pfVar2[3];
              }
              unaff_R12D = *(int *)(unaff_RBP + 0xa8);
              fStack0000000000000068 =
                   fStack0000000000000068 + ((float)iVar13 + _DAT_145d9473c) * fVar23;
              fStack000000000000006c =
                   fStack000000000000006c + ((float)unaff_R12D + _DAT_145d9473c) * fVar23;
              fStack0000000000000070 =
                   fStack0000000000000070 +
                   ((float)iStack0000000000000050 + _DAT_145d9473c) * fVar23;
              fStack0000000000000074 = fStack0000000000000074 + fVar21 * fVar23;
              fStack0000000000000078 = fStack0000000000000078 + fVar19 * fVar23;
              fStack000000000000007c = fStack000000000000007c + fVar20 * fVar23;
              *(float *)(unaff_RBP + -0x80) = *(float *)(unaff_RBP + -0x80) + fVar22 * fVar23;
              *(float *)(unaff_RBP + -0x7c) = *(float *)(unaff_RBP + -0x7c) + fVar23;
              fVar23 = fVar11;
            }
            iVar13 = *(int *)(unaff_RBP + -0x74);
            param_4 = param_4 + 1;
            unaff_DIL = *(byte *)(unaff_RBP + 0xa0);
            param_1 = *(char *)(unaff_RBP + 0x98);
            in_R11D = iStack000000000000005c;
            in_R10D = iStack0000000000000058;
          } while (param_4 < iVar13);
          unaff_R15D = *(int *)(unaff_RBP + -0x70);
          param_4 = 0;
        }
        iStack0000000000000050 = iStack0000000000000050 + 1;
      } while (iStack0000000000000050 < unaff_R15D);
      unaff_R13D = *(int *)(unaff_RBP + -0x6c);
      unaff_R14D = in_stack_00000060;
    }
    unaff_R12D = unaff_R12D + 1;
    *(int *)(unaff_RBP + 0xa8) = unaff_R12D;
    if (unaff_R14D <= unaff_R12D) {
      if (*(uint *)(unaff_RBX + 0xd2e8) <= uStack0000000000000054) {
        puStack0000000000000028 = &UNK_14592f1f8;
        FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xf2,uStack0000000000000054,
                      *(uint *)(unaff_RBX + 0xd2e8));
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      lVar18 = *(longlong *)(unaff_RBX + 54000);
      cVar4 = *(char *)(unaff_RBP + 0xa0);
      uVar17 = (ulonglong)uStack0000000000000054;
      puVar1 = (undefined8 *)(lVar18 + (ulonglong)uStack0000000000000054 * 0x20);
      *puVar1 = CONCAT44(fStack000000000000006c,fStack0000000000000068);
      puVar1[1] = CONCAT44(fStack0000000000000074,fStack0000000000000070);
      puVar1 = (undefined8 *)(lVar18 + 0x10 + (ulonglong)uStack0000000000000054 * 0x20);
      *puVar1 = CONCAT44(fStack000000000000007c,fStack0000000000000078);
      puVar1[1] = in_stack_00000080;
      if (cVar4 != '\0') {
        *(undefined1 *)(uVar17 + *(longlong *)(unaff_RBX + 0xd2f8)) = 0x28;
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
      *(undefined1 *)(uVar17 + *(longlong *)(unaff_RBX + 0xd308)) = 0;
      cVar4 = *(char *)(uVar17 + *(longlong *)(unaff_RBX + 0xd2f8));
      cVar15 = cVar4 + -1;
      if (cVar4 == '\0') {
        cVar15 = '\0';
      }
      *(char *)(uVar17 + *(longlong *)(unaff_RBX + 0xd2f8)) = cVar15;
      return;
    }
  } while( true );
}


