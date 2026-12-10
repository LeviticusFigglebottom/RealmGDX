
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141846a00(undefined8 param_1,undefined8 param_2,undefined8 param_3,undefined8 param_4)

{
  byte *pbVar1;
  char cVar2;
  code *pcVar3;
  undefined1 auVar4 [16];
  undefined1 auVar5 [16];
  float fVar6;
  int *piVar7;
  longlong unaff_RBX;
  int iVar8;
  int iVar9;
  uint uVar10;
  ulonglong uVar11;
  int iVar12;
  float *unaff_R12;
  int iVar13;
  int iVar14;
  ulonglong unaff_R14;
  undefined4 in_XMM0_Dc;
  undefined4 in_XMM0_Dd;
  float fVar15;
  undefined1 in_XMM1 [16];
  undefined1 auVar16 [16];
  undefined1 auVar17 [16];
  undefined1 auVar18 [16];
  float fVar19;
  undefined1 auVar20 [16];
  float fVar21;
  undefined4 in_XMM3_Dc;
  undefined4 in_XMM3_Dd;
  float unaff_XMM9_Da;
  undefined4 unaff_XMM9_Db;
  undefined4 unaff_XMM9_Dc;
  undefined4 unaff_XMM9_Dd;
  ulonglong in_stack_00000020;
  int iStack0000000000000054;
  int iStack000000000000005c;
  undefined1 uStack0000000000000060;
  undefined4 uStack0000000000000064;
  undefined4 uStack0000000000000068;
  undefined1 uStack000000000000006c;
  undefined4 in_stack_00000070;
  undefined4 uStack0000000000000074;
  undefined1 uStack0000000000000084;
  undefined4 in_stack_000000a0;
  undefined4 in_stack_000000a8;
  undefined8 in_stack_000000b0;
  undefined8 in_stack_000000b8;
  undefined8 in_stack_000000c0;
  undefined8 in_stack_000000c8;
  int iStack0000000000000110;
  char in_stack_00000130;
  char in_stack_00000138;
  
  auVar20 = roundss(ZEXT816(0),in_XMM1,1);
  uStack0000000000000064 = auVar20._0_4_;
  auVar16._4_4_ = (int)((ulonglong)param_4 >> 0x20);
  auVar16._0_4_ = (float)param_4 - unaff_XMM9_Da;
  auVar16._8_4_ = in_XMM3_Dc;
  auVar16._12_4_ = in_XMM3_Dd;
  auVar16 = roundss(ZEXT816(0),auVar16,1);
  auVar20._8_4_ = in_XMM0_Dc;
  auVar20._0_8_ = param_1;
  auVar20._12_4_ = in_XMM0_Dd;
  auVar20 = roundss(ZEXT816(0),auVar20,1);
  _uStack0000000000000060 = auVar16._0_4_;
  uStack0000000000000068 = auVar20._0_4_;
  piVar7 = (int *)func_0x0001450ee7d0(&uStack0000000000000060);
  auVar17._4_4_ = unaff_XMM9_Db;
  auVar17._0_4_ = unaff_XMM9_Da;
  auVar17._8_4_ = unaff_XMM9_Dc;
  auVar17._12_4_ = unaff_XMM9_Dd;
  auVar18._4_12_ = auVar17._4_12_;
  auVar18._0_4_ = unaff_XMM9_Da + unaff_R12[1];
  iVar9 = 0;
  if (0 < *piVar7) {
    iVar9 = *piVar7;
  }
  auVar20 = roundss(ZEXT816(0),auVar18,2);
  iStack0000000000000110 = 0;
  if (0 < piVar7[1]) {
    iStack0000000000000110 = piVar7[1];
  }
  in_stack_00000070 = auVar20._0_4_;
  iVar13 = 0;
  if (0 < piVar7[2]) {
    iVar13 = piVar7[2];
  }
  auVar4._4_4_ = unaff_XMM9_Db;
  auVar4._0_4_ = unaff_XMM9_Da + unaff_R12[2];
  auVar4._8_4_ = unaff_XMM9_Dc;
  auVar4._12_4_ = unaff_XMM9_Dd;
  auVar16 = roundss(ZEXT816(0),auVar4,2);
  auVar5._4_4_ = unaff_XMM9_Db;
  auVar5._0_4_ = unaff_XMM9_Da + *unaff_R12;
  auVar5._8_4_ = unaff_XMM9_Dc;
  auVar5._12_4_ = unaff_XMM9_Dd;
  auVar20 = roundss(ZEXT816(0),auVar5,2);
  _uStack000000000000006c = auVar20._0_4_;
  uStack0000000000000074 = auVar16._0_4_;
  iStack0000000000000054 = iVar9;
  piVar7 = (int *)func_0x0001450ee7d0(&uStack000000000000006c,&uStack0000000000000084);
  fVar6 = _DAT_145d9473c;
  iStack000000000000005c = *(int *)(unaff_RBX + 0x154) + -1;
  iVar12 = *(int *)(unaff_RBX + 0x158) + -1;
  iVar8 = *(int *)(unaff_RBX + 0x150) + -1;
  if (*piVar7 < iVar8) {
    iVar8 = *piVar7;
  }
  if (piVar7[1] < iStack000000000000005c) {
    iStack000000000000005c = piVar7[1];
  }
  if (piVar7[2] < iVar12) {
    iVar12 = piVar7[2];
  }
  iVar14 = iStack000000000000005c;
  if (iStack0000000000000110 <= iStack000000000000005c) {
    do {
      if (iVar13 <= iVar12) {
        iVar14 = iVar13;
        do {
          if (iVar9 <= iVar8) {
            do {
              fVar15 = unaff_R12[1] - ((float)iStack0000000000000110 + fVar6);
              fVar21 = unaff_R12[2] - ((float)iVar14 + fVar6);
              fVar19 = *unaff_R12 - ((float)iVar9 + fVar6);
              if (fVar19 * fVar19 + fVar15 * fVar15 + fVar21 * fVar21 <=
                  unaff_XMM9_Da * unaff_XMM9_Da) {
                uVar10 = (iStack0000000000000110 * *(int *)(unaff_RBX + 0x158) + iVar14) *
                         *(int *)(unaff_RBX + 0x150) + iVar9;
                uVar11 = (ulonglong)uVar10;
                if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar10) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar10,
                                *(uint *)(unaff_RBX + 0xd1b8));
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  (*pcVar3)();
                  return;
                }
                if ((((int)unaff_R14 != 0) && (in_stack_00000130 == '\0')) &&
                   ((cVar2 = *(char *)((ulonglong)
                                       *(byte *)(uVar11 + *(longlong *)(unaff_RBX + 0xd1c0)) * 0xd0
                                       + 0x180 + unaff_RBX), cVar2 == '\0' || (cVar2 == '\x01')))) {
                  if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar10) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar10,
                                  *(uint *)(unaff_RBX + 0xd1b8));
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    (*pcVar3)();
                    return;
                  }
                  if (*(char *)(uVar11 + *(longlong *)(unaff_RBX + 0xd1c0)) != '\0')
                  goto LAB_141846db4;
                }
                in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
                FUN_1418317e0((float)iVar9 + fVar6,uVar10,unaff_R14 & 0xffffffff,2,in_stack_00000020
                             );
                if ((in_stack_00000138 != '\0') &&
                   (*(char *)(unaff_R14 * 0xd0 + 0x180 + unaff_RBX) == '\0')) {
                  if (*(uint *)(unaff_RBX + 0xd228) <= uVar10) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar10,
                                  *(uint *)(unaff_RBX + 0xd228));
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    (*pcVar3)();
                    return;
                  }
                  pbVar1 = (byte *)(*(longlong *)(unaff_RBX + 0xd230) + uVar11);
                  *pbVar1 = *pbVar1 | 2;
                }
              }
LAB_141846db4:
              iVar9 = iVar9 + 1;
            } while (iVar9 <= iVar8);
            iVar9 = iStack0000000000000054;
          }
          iVar14 = iVar14 + 1;
        } while (iVar14 <= iVar12);
        iVar14 = iStack000000000000005c;
      }
      iStack0000000000000110 = iStack0000000000000110 + 1;
    } while (iStack0000000000000110 <= iVar14);
  }
  return;
}


