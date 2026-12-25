
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418545af(void)

{
  longlong lVar1;
  ulonglong uVar2;
  code *pcVar3;
  undefined8 uVar4;
  undefined8 uVar5;
  undefined8 *puVar6;
  float fVar7;
  int iVar8;
  uint uVar9;
  int iVar10;
  int in_EAX;
  ulonglong uVar11;
  longlong lVar12;
  undefined8 *puVar13;
  undefined8 uVar14;
  undefined8 uVar15;
  int iVar16;
  longlong unaff_RBX;
  uint uVar17;
  undefined8 unaff_RBP;
  undefined8 unaff_RSI;
  undefined8 unaff_RDI;
  int in_R9D;
  int in_R10D;
  longlong in_R11;
  int iVar18;
  int unaff_R12D;
  int unaff_R13D;
  longlong *plVar19;
  undefined8 unaff_R14;
  int unaff_R15D;
  float fVar20;
  undefined1 auVar21 [16];
  undefined1 auVar22 [16];
  float in_XMM5_Da;
  undefined4 unaff_XMM6_Da;
  float fVar23;
  undefined4 unaff_XMM6_Db;
  undefined4 unaff_XMM6_Dc;
  undefined4 unaff_XMM6_Dd;
  undefined4 unaff_XMM7_Da;
  undefined4 unaff_XMM7_Db;
  undefined4 unaff_XMM7_Dc;
  undefined4 unaff_XMM7_Dd;
  undefined4 unaff_XMM8_Da;
  float fVar24;
  undefined4 unaff_XMM8_Db;
  undefined4 unaff_XMM8_Dc;
  undefined4 unaff_XMM8_Dd;
  undefined4 unaff_XMM9_Da;
  float fVar25;
  undefined4 unaff_XMM9_Db;
  undefined4 unaff_XMM9_Dc;
  undefined4 unaff_XMM9_Dd;
  undefined4 unaff_XMM10_Da;
  undefined4 unaff_XMM10_Db;
  undefined4 unaff_XMM10_Dc;
  undefined4 unaff_XMM10_Dd;
  float unaff_XMM11_Da;
  float unaff_XMM12_Da;
  float unaff_XMM13_Da;
  undefined4 unaff_XMM13_Db;
  undefined4 unaff_XMM13_Dc;
  undefined4 unaff_XMM13_Dd;
  float unaff_XMM14_Da;
  float unaff_XMM15_Da;
  int iStack0000000000000050;
  int iStack0000000000000054;
  undefined8 in_stack_000000e0;
  undefined8 uStack00000000000000e8;
  undefined8 in_stack_000000f0;
  undefined8 *in_stack_000000f8;
  undefined8 in_stack_00000100;
  undefined8 *in_stack_00000108;
  undefined8 in_stack_00000110;
  undefined8 in_stack_00000118;
  undefined8 in_stack_00000120;
  undefined8 in_stack_00000128;
  undefined8 *in_stack_00000130;
  int iStack0000000000000140;
  int iStack0000000000000148;
  float fStack0000000000000150;
  undefined8 *in_stack_00000158;
  
  *(undefined8 *)(in_R11 + 0x20) = unaff_RBP;
  *(undefined8 *)(in_R11 + -0x28) = unaff_RSI;
  *(undefined8 *)(in_R11 + -0x30) = unaff_RDI;
  *(undefined8 *)(in_R11 + -0x38) = unaff_R14;
  *(undefined4 *)(in_R11 + -0x48) = unaff_XMM6_Da;
  *(undefined4 *)(in_R11 + -0x44) = unaff_XMM6_Db;
  *(undefined4 *)(in_R11 + -0x40) = unaff_XMM6_Dc;
  *(undefined4 *)(in_R11 + -0x3c) = unaff_XMM6_Dd;
  *(undefined4 *)(in_R11 + -0x58) = unaff_XMM7_Da;
  *(undefined4 *)(in_R11 + -0x54) = unaff_XMM7_Db;
  *(undefined4 *)(in_R11 + -0x50) = unaff_XMM7_Dc;
  *(undefined4 *)(in_R11 + -0x4c) = unaff_XMM7_Dd;
  fVar7 = _DAT_145937014;
  *(undefined4 *)(in_R11 + -0x68) = unaff_XMM8_Da;
  *(undefined4 *)(in_R11 + -100) = unaff_XMM8_Db;
  *(undefined4 *)(in_R11 + -0x60) = unaff_XMM8_Dc;
  *(undefined4 *)(in_R11 + -0x5c) = unaff_XMM8_Dd;
  *(undefined4 *)(in_R11 + -0x78) = unaff_XMM9_Da;
  *(undefined4 *)(in_R11 + -0x74) = unaff_XMM9_Db;
  *(undefined4 *)(in_R11 + -0x70) = unaff_XMM9_Dc;
  *(undefined4 *)(in_R11 + -0x6c) = unaff_XMM9_Dd;
  *(undefined4 *)(in_R11 + -0x88) = unaff_XMM10_Da;
  *(undefined4 *)(in_R11 + -0x84) = unaff_XMM10_Db;
  *(undefined4 *)(in_R11 + -0x80) = unaff_XMM10_Dc;
  *(undefined4 *)(in_R11 + -0x7c) = unaff_XMM10_Dd;
  do {
    if (in_R10D <= in_R9D) {
      do {
        if (unaff_R13D <= unaff_R12D) {
          fVar24 = in_XMM5_Da - ((float)in_R10D + unaff_XMM11_Da);
          fVar25 = unaff_XMM15_Da - ((float)unaff_R15D + unaff_XMM11_Da);
          do {
            auVar21._4_4_ = unaff_XMM13_Db;
            auVar21._0_4_ = unaff_XMM13_Da;
            auVar21._8_4_ = unaff_XMM13_Dc;
            auVar21._12_4_ = unaff_XMM13_Dd;
            auVar22._4_12_ = auVar21._4_12_;
            fVar20 = unaff_XMM13_Da - ((float)unaff_R13D + unaff_XMM11_Da);
            auVar22._0_4_ = fVar20 * fVar20 + fVar24 * fVar24 + fVar25 * fVar25;
            fVar20 = (float)FUN_1458b9110(auVar22._0_8_);
            if (fVar20 / unaff_XMM12_Da < fVar7) {
              uVar9 = *(uint *)(unaff_RBX + 0x160);
              uVar17 = (unaff_R15D * *(int *)(unaff_RBX + 0x154) + in_R10D) *
                       *(int *)(unaff_RBX + 0x150) + unaff_R13D;
              if (uVar9 <= uVar17) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar17,uVar9);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              fVar20 = (fVar7 - fVar20 / unaff_XMM12_Da) * unaff_XMM14_Da +
                       *(float *)(*(longlong *)(unaff_RBX + 0x168) + (ulonglong)uVar17 * 4);
              if (0.0 <= fVar20) {
                fVar23 = fVar7;
                if (fVar20 <= fVar7) {
                  fVar23 = fVar20;
                }
              }
              else {
                fVar23 = 0.0;
              }
              if (uVar9 <= uVar17) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar17,uVar9);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              *(float *)(*(longlong *)(unaff_RBX + 0x168) + (ulonglong)uVar17 * 4) = fVar23;
            }
            unaff_R13D = unaff_R13D + 1;
          } while (unaff_R13D <= unaff_R12D);
          in_XMM5_Da = fStack0000000000000150;
          unaff_R13D = iStack0000000000000140;
          in_R9D = iStack0000000000000148;
        }
        in_R10D = in_R10D + 1;
      } while (in_R10D <= in_R9D);
      in_R10D = iStack0000000000000050;
      in_EAX = iStack0000000000000054;
    }
    fVar25 = _DAT_145d9473c;
    fVar24 = _DAT_14593704c;
    unaff_R15D = unaff_R15D + 1;
  } while (unaff_R15D <= in_EAX);
  uVar5 = in_stack_000000f0;
  puVar6 = in_stack_000000f8;
  puVar13 = in_stack_00000108;
  uVar14 = in_stack_00000110;
  uVar15 = in_stack_00000120;
  in_stack_00000120 = in_stack_00000128;
  uVar4 = in_stack_00000130;
  if (*(longlong *)(unaff_RBX + 400) != 0) {
    iVar18 = 0;
    in_stack_00000128 = in_stack_00000100;
    in_stack_00000130 = in_stack_00000158;
    if (0 < *(int *)(unaff_RBX + 0x158)) {
      _iStack0000000000000140 = 0;
      in_stack_000000f0 = in_stack_000000e0;
      in_stack_000000f8 = uStack00000000000000e8;
      in_stack_00000100 = uVar5;
      in_stack_00000108 = puVar6;
      in_stack_00000110 = in_stack_00000118;
      in_stack_00000118 = uVar15;
      _iStack0000000000000148 = uVar4;
      _fStack0000000000000150 = uVar14;
      in_stack_00000158 = puVar13;
      do {
        uStack00000000000000e8 = (undefined8 *)0x0;
        FUN_140020610(&uStack00000000000000e8,
                      (longlong)(*(int *)(unaff_RBX + 0x150) * *(int *)(unaff_RBX + 0x154)));
        if ((uStack00000000000000e8 != (undefined8 *)0x0) && (uStack00000000000000e8[-3] != 1)) {
          if (uStack00000000000000e8 == (undefined8 *)0x0) {
            iVar8 = FUN_140024000(&uStack00000000000000e8,0);
          }
          else {
            uVar2 = uStack00000000000000e8[-2];
            lVar1 = uStack00000000000000e8[-1];
            if (uStack00000000000000e8[-3] == 1) {
              if (uStack00000000000000e8 == (undefined8 *)0x0) {
                uVar11 = 0;
              }
              else {
                uVar11 = uStack00000000000000e8[-2];
              }
              if ((uVar11 < uVar2) &&
                 (iVar8 = FUN_14002bad0(&uStack00000000000000e8,uVar2), iVar8 != 0))
              goto LAB_1418540dc;
              if (uStack00000000000000e8 == (undefined8 *)0x0) {
                lVar12 = 0;
              }
              else {
                lVar12 = uStack00000000000000e8[-1];
              }
              puVar6 = uStack00000000000000e8;
              if (lVar1 != lVar12) {
                if (uStack00000000000000e8 == (undefined8 *)0x0) {
                  lVar12 = 0;
                }
                else {
                  lVar12 = uStack00000000000000e8[-1];
                }
                FUN_1458e0bf0((longlong)uStack00000000000000e8 + lVar1,
                              (longlong)uStack00000000000000e8 + lVar1,lVar12 - lVar1);
                puVar6 = uStack00000000000000e8;
              }
            }
            else {
              puVar13 = (undefined8 *)FUN_144d5e2b0(uVar2 + 0x18,0);
              if (puVar13 == (undefined8 *)0x0) {
                FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
                iVar8 = 6;
                goto LAB_1418540d8;
              }
              puVar6 = puVar13 + 3;
              *puVar13 = 1;
              puVar13[2] = 0;
              puVar13[1] = uVar2;
              FUN_1458e0bf0(puVar6,uStack00000000000000e8,lVar1);
              if (uStack00000000000000e8 == (undefined8 *)0x0) {
                lVar12 = 0;
              }
              else {
                lVar12 = uStack00000000000000e8[-1];
              }
              FUN_1458e0bf0((longlong)puVar6 + lVar1,(longlong)uStack00000000000000e8 + lVar1,
                            lVar12 - lVar1);
              uVar14 = 0;
              if (uStack00000000000000e8 != (undefined8 *)0x0) {
                uVar14 = uStack00000000000000e8[-1];
              }
              puVar13[2] = uVar14;
              if (uStack00000000000000e8 != (undefined8 *)0x0) {
                plVar19 = uStack00000000000000e8 + -3;
                LOCK();
                lVar1 = *plVar19;
                *plVar19 = *plVar19 + -1;
                UNLOCK();
                if (lVar1 == 1) {
                  uStack00000000000000e8 = puVar6;
                  FUN_144d5e390(plVar19,0);
                  puVar6 = uStack00000000000000e8;
                }
              }
            }
            uStack00000000000000e8 = puVar6;
            iVar8 = 0;
          }
LAB_1418540d8:
          if (iVar8 != 0) {
LAB_1418540dc:
            FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
        }
        lVar1 = _iStack0000000000000140;
        iVar8 = 0;
        if (0 < *(int *)(unaff_RBX + 0x154)) {
          do {
            iVar10 = *(int *)(unaff_RBX + 0x150);
            iVar16 = 0;
            if (0 < iVar10) {
              do {
                uVar9 = (iVar18 * *(int *)(unaff_RBX + 0x154) + iVar8) * iVar10 + iVar16;
                if (*(uint *)(unaff_RBX + 0x160) <= uVar9) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar9);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  (*pcVar3)();
                  return;
                }
                iVar10 = iVar8 * *(int *)(unaff_RBX + 0x150) + iVar16;
                iVar16 = iVar16 + 1;
                *(char *)((longlong)iVar10 + (longlong)uStack00000000000000e8) =
                     (char)(int)(*(float *)(*(longlong *)(unaff_RBX + 0x168) + (ulonglong)uVar9 * 4)
                                 * fVar24 + fVar25);
                iVar10 = *(int *)(unaff_RBX + 0x150);
              } while (iVar16 < iVar10);
            }
            iVar8 = iVar8 + 1;
          } while (iVar8 < *(int *)(unaff_RBX + 0x154));
        }
        plVar19 = (longlong *)(unaff_RBX + 0x1b0);
        if (iVar18 < 0) {
LAB_141854248:
          FUN_144d5d680(&UNK_145da15f8,&UNK_14592f228,0x2f,_iStack0000000000000140);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        if (*plVar19 == 0) {
          lVar12 = 0;
        }
        else {
          lVar12 = *(longlong *)(*plVar19 + -8);
        }
        if (lVar12 <= _iStack0000000000000140) goto LAB_141854248;
        if ((*plVar19 != 0) && (*(longlong *)(*plVar19 + -0x18) != 1)) {
          lVar12 = *plVar19;
          if (lVar12 == 0) {
            uVar14 = 0;
            uVar15 = 0;
          }
          else {
            uVar14 = *(undefined8 *)(lVar12 + -0x10);
            uVar15 = *(undefined8 *)(lVar12 + -8);
          }
          iVar8 = FUN_140199cd0(plVar19,uVar15,0,uVar14);
          if (iVar8 != 0) {
            FUN_144d5d2d0(&UNK_145da1e78,&UNK_14592f0b8,0xb1,&UNK_14592f440);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
        }
        func_0x000144f71030(*(undefined8 *)(*plVar19 + lVar1 * 8),*(undefined4 *)(unaff_RBX + 0x150)
                           );
        if (uStack00000000000000e8 != (undefined8 *)0x0) {
          LOCK();
          plVar19 = uStack00000000000000e8 + -3;
          lVar12 = *plVar19;
          *plVar19 = *plVar19 + -1;
          UNLOCK();
          if (lVar12 == 1) {
            puVar13 = uStack00000000000000e8 + -3;
            uStack00000000000000e8 = (undefined8 *)0x0;
            FUN_144d5e390(puVar13,0);
            if (uStack00000000000000e8 != (undefined8 *)0x0) {
              FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8);
            }
          }
          else {
            uStack00000000000000e8 = (undefined8 *)0x0;
          }
        }
        _iStack0000000000000140 = lVar1 + 1;
        iVar18 = iVar18 + 1;
      } while (iVar18 < *(int *)(unaff_RBX + 0x158));
    }
    FUN_142b47930(*(undefined8 *)(unaff_RBX + 400),unaff_RBX + 0x1a8);
  }
  return;
}


