
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418395f0(longlong param_1,float *param_2,undefined8 param_3,float param_4)

{
  code *pcVar1;
  undefined1 auVar2 [16];
  float fVar3;
  float fVar4;
  float fVar5;
  int *piVar6;
  int iVar7;
  int iVar8;
  uint uVar9;
  int iVar10;
  int iVar11;
  int iVar12;
  int iVar13;
  int iVar14;
  int iVar15;
  float fVar16;
  float fVar17;
  float fVar18;
  undefined1 in_XMM2 [16];
  undefined1 auVar19 [16];
  float fVar20;
  undefined1 auVar21 [16];
  undefined4 uStack_104;
  undefined4 uStack_100;
  undefined4 uStack_fc;
  undefined4 uStack_f8;
  undefined4 uStack_f4;
  undefined4 uStack_f0;
  undefined1 auStack_ec [12];
  undefined1 auStack_e0 [168];
  
  fVar17 = in_XMM2._0_4_;
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  auVar19 = roundss(ZEXT816(0),ZEXT416((uint)(param_2[1] - fVar17)),1);
  uStack_100 = auVar19._0_4_;
  auVar19 = roundss(ZEXT816(0),ZEXT416((uint)(*param_2 - fVar17)),1);
  auVar21 = roundss(ZEXT816(0),ZEXT416((uint)(param_2[2] - fVar17)),1);
  uStack_104 = auVar19._0_4_;
  uStack_fc = auVar21._0_4_;
  piVar6 = (int *)func_0x0001450ee7d0(&uStack_104,auStack_ec);
  auVar19._4_12_ = in_XMM2._4_12_;
  auVar19._0_4_ = fVar17 + param_2[1];
  iVar10 = 0;
  if (0 < *piVar6) {
    iVar10 = *piVar6;
  }
  auVar19 = roundss(ZEXT816(0),auVar19,2);
  iVar15 = 0;
  if (0 < piVar6[1]) {
    iVar15 = piVar6[1];
  }
  uStack_f4 = auVar19._0_4_;
  iVar7 = 0;
  if (0 < piVar6[2]) {
    iVar7 = piVar6[2];
  }
  auVar21._4_4_ = in_XMM2._4_4_;
  auVar21._0_4_ = fVar17 + param_2[2];
  auVar21._8_4_ = in_XMM2._8_4_;
  auVar21._12_4_ = in_XMM2._12_4_;
  auVar21 = roundss(ZEXT816(0),auVar21,2);
  auVar2._4_4_ = in_XMM2._4_4_;
  auVar2._0_4_ = fVar17 + *param_2;
  auVar2._8_4_ = in_XMM2._8_4_;
  auVar2._12_4_ = in_XMM2._12_4_;
  auVar19 = roundss(ZEXT816(0),auVar2,2);
  uStack_f8 = auVar19._0_4_;
  uStack_f0 = auVar21._0_4_;
  piVar6 = (int *)func_0x0001450ee7d0(&uStack_f8,auStack_e0);
  fVar5 = _DAT_14619e43c;
  fVar4 = _DAT_145d9473c;
  fVar3 = _DAT_145937014;
  iVar12 = *(int *)(param_1 + 0x154) + -1;
  iVar11 = *(int *)(param_1 + 0x158) + -1;
  iVar13 = *(int *)(param_1 + 0x150) + -1;
  if (*piVar6 < iVar13) {
    iVar13 = *piVar6;
  }
  if (piVar6[1] < iVar12) {
    iVar12 = piVar6[1];
  }
  if (piVar6[2] < iVar11) {
    iVar11 = piVar6[2];
  }
  do {
    if (iVar12 < iVar15) {
      return;
    }
    for (iVar14 = iVar7; iVar14 <= iVar11; iVar14 = iVar14 + 1) {
      if (iVar10 <= iVar13) {
        iVar8 = iVar10;
        do {
          fVar18 = param_2[1] - ((float)iVar15 + fVar4);
          fVar20 = param_2[2] - ((float)iVar14 + fVar4);
          fVar16 = *param_2 - ((float)iVar8 + fVar4);
          fVar16 = (float)FUN_1458b9110(fVar16 * fVar16 + fVar18 * fVar18 + fVar20 * fVar20);
          if (fVar16 <= fVar17) {
            uVar9 = (iVar15 * *(int *)(param_1 + 0x158) + iVar14) * *(int *)(param_1 + 0x150) +
                    iVar8;
            if (*(uint *)(param_1 + 0xd1d8) <= uVar9) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar9,*(uint *)(param_1 + 0xd1d8),
                            &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar1 = (code *)swi(3);
              (*pcVar1)();
              return;
            }
            fVar16 = (fVar3 - fVar16 / fVar17) * param_4 +
                     *(float *)(*(longlong *)(param_1 + 0xd1e0) + (ulonglong)uVar9 * 4);
            if (fVar16 <= fVar5) {
              fVar16 = fVar5;
            }
            if (*(uint *)(param_1 + 0xd1d8) <= uVar9) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar9,*(uint *)(param_1 + 0xd1d8),
                            &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar1 = (code *)swi(3);
              (*pcVar1)();
              return;
            }
            *(float *)(*(longlong *)(param_1 + 0xd1e0) + (ulonglong)uVar9 * 4) = fVar16;
            FUN_141839410(param_1,iVar8,iVar15,iVar14,0x28);
          }
          iVar8 = iVar8 + 1;
        } while (iVar8 <= iVar13);
      }
    }
    iVar15 = iVar15 + 1;
  } while( true );
}


