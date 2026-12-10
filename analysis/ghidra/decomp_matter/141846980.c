
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141846980(longlong param_1,float *param_2,undefined8 param_3,int param_4,char param_5,
                  char param_6)

{
  byte *pbVar1;
  char cVar2;
  code *pcVar3;
  undefined1 auVar4 [16];
  float fVar5;
  int *piVar6;
  int iVar7;
  int iVar8;
  int iVar9;
  uint uVar10;
  ulonglong uVar11;
  int iVar12;
  int iVar13;
  int iVar14;
  int iVar15;
  int iVar16;
  float fVar17;
  float fVar18;
  float fVar19;
  undefined1 in_XMM2 [16];
  undefined1 auVar20 [16];
  float fVar21;
  undefined1 auVar22 [16];
  ulonglong in_stack_ffffffffffffff18;
  undefined4 uStack_a8;
  undefined4 uStack_a4;
  undefined4 uStack_a0;
  undefined4 uStack_9c;
  undefined4 uStack_98;
  undefined4 uStack_94;
  undefined1 auStack_90 [12];
  undefined1 auStack_84 [76];
  
  fVar18 = in_XMM2._0_4_;
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  if ((param_4 < 0) || (*(int *)(param_1 + 0xd178) <= param_4)) {
    FUN_144d5d680(&UNK_14619b390,&UNK_14619ae60,0x4c7,(longlong)param_4,
                  (longlong)*(int *)(param_1 + 0xd178),&UNK_14619b380,&UNK_14619b1c0,&UNK_14592c57b,
                  0,0);
  }
  else {
    auVar20 = roundss(ZEXT816(0),ZEXT416((uint)(param_2[1] - fVar18)),1);
    uStack_a4 = auVar20._0_4_;
    auVar20 = roundss(ZEXT816(0),ZEXT416((uint)(*param_2 - fVar18)),1);
    auVar22 = roundss(ZEXT816(0),ZEXT416((uint)(param_2[2] - fVar18)),1);
    uStack_a8 = auVar20._0_4_;
    uStack_a0 = auVar22._0_4_;
    piVar6 = (int *)func_0x0001450ee7d0(&uStack_a8,auStack_90);
    auVar20._4_12_ = in_XMM2._4_12_;
    auVar20._0_4_ = fVar18 + param_2[1];
    iVar9 = 0;
    if (0 < *piVar6) {
      iVar9 = *piVar6;
    }
    auVar20 = roundss(ZEXT816(0),auVar20,2);
    iVar12 = 0;
    if (0 < piVar6[1]) {
      iVar12 = piVar6[1];
    }
    uStack_98 = auVar20._0_4_;
    iVar15 = 0;
    if (0 < piVar6[2]) {
      iVar15 = piVar6[2];
    }
    auVar22._4_4_ = in_XMM2._4_4_;
    auVar22._0_4_ = fVar18 + param_2[2];
    auVar22._8_4_ = in_XMM2._8_4_;
    auVar22._12_4_ = in_XMM2._12_4_;
    auVar22 = roundss(ZEXT816(0),auVar22,2);
    auVar4._4_4_ = in_XMM2._4_4_;
    auVar4._0_4_ = fVar18 + *param_2;
    auVar4._8_4_ = in_XMM2._8_4_;
    auVar4._12_4_ = in_XMM2._12_4_;
    auVar20 = roundss(ZEXT816(0),auVar4,2);
    uStack_9c = auVar20._0_4_;
    uStack_94 = auVar22._0_4_;
    piVar6 = (int *)func_0x0001450ee7d0(&uStack_9c,auStack_84);
    fVar5 = _DAT_145d9473c;
    iVar14 = *(int *)(param_1 + 0x154) + -1;
    iVar13 = *(int *)(param_1 + 0x158) + -1;
    iVar7 = *(int *)(param_1 + 0x150) + -1;
    if (*piVar6 < iVar7) {
      iVar7 = *piVar6;
    }
    if (piVar6[1] < iVar14) {
      iVar14 = piVar6[1];
    }
    if (piVar6[2] < iVar13) {
      iVar13 = piVar6[2];
    }
    for (; iVar12 <= iVar14; iVar12 = iVar12 + 1) {
      if (iVar15 <= iVar13) {
        iVar16 = iVar15;
        do {
          if (iVar9 <= iVar7) {
            iVar8 = iVar9;
            do {
              fVar17 = param_2[1] - ((float)iVar12 + fVar5);
              fVar21 = param_2[2] - ((float)iVar16 + fVar5);
              fVar19 = *param_2 - ((float)iVar8 + fVar5);
              if (fVar19 * fVar19 + fVar17 * fVar17 + fVar21 * fVar21 <= fVar18 * fVar18) {
                uVar10 = (iVar12 * *(int *)(param_1 + 0x158) + iVar16) * *(int *)(param_1 + 0x150) +
                         iVar8;
                uVar11 = (ulonglong)uVar10;
                if (*(uint *)(param_1 + 0xd1b8) <= uVar10) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10,
                                *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,&UNK_14592f2a0,
                                &UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  (*pcVar3)();
                  return;
                }
                if (((param_4 != 0) && (param_5 == '\0')) &&
                   ((cVar2 = *(char *)((ulonglong)
                                       *(byte *)(uVar11 + *(longlong *)(param_1 + 0xd1c0)) * 0xd0 +
                                       0x180 + param_1), cVar2 == '\0' || (cVar2 == '\x01')))) {
                  if (*(uint *)(param_1 + 0xd1b8) <= uVar10) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar10,
                                  *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,&UNK_14592f2a0,
                                  &UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    (*pcVar3)();
                    return;
                  }
                  if (*(char *)(uVar11 + *(longlong *)(param_1 + 0xd1c0)) != '\0')
                  goto LAB_141846db4;
                }
                in_stack_ffffffffffffff18 = in_stack_ffffffffffffff18 & 0xffffffffffffff00;
                FUN_1418317e0(param_1,uVar10,param_4,2,in_stack_ffffffffffffff18);
                if ((param_6 != '\0') &&
                   (*(char *)((longlong)param_4 * 0xd0 + 0x180 + param_1) == '\0')) {
                  if (*(uint *)(param_1 + 0xd228) <= uVar10) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar10,
                                  *(uint *)(param_1 + 0xd228),&UNK_14592f1f8,&UNK_14592f2a0,
                                  &UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    (*pcVar3)();
                    return;
                  }
                  pbVar1 = (byte *)(*(longlong *)(param_1 + 0xd230) + uVar11);
                  *pbVar1 = *pbVar1 | 2;
                }
              }
LAB_141846db4:
              iVar8 = iVar8 + 1;
            } while (iVar8 <= iVar7);
          }
          iVar16 = iVar16 + 1;
        } while (iVar16 <= iVar13);
      }
    }
  }
  return;
}


