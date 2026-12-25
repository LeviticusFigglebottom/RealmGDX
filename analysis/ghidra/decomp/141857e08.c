
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141857e08(undefined8 param_1,float param_2)

{
  longlong lVar1;
  code *pcVar2;
  float fVar3;
  float fVar4;
  undefined8 *puVar5;
  int iVar6;
  uint uVar7;
  uint uVar8;
  ulonglong uVar9;
  longlong lVar10;
  undefined8 *puVar11;
  undefined8 uVar12;
  undefined8 uVar13;
  int iVar14;
  longlong unaff_RBX;
  int iVar15;
  uint uVar16;
  ulonglong uVar17;
  longlong *plVar18;
  int iVar19;
  int unaff_R15D;
  float fVar20;
  float fVar21;
  float fVar22;
  float fVar23;
  float unaff_XMM7_Da;
  float unaff_XMM8_Da;
  float unaff_XMM9_Da;
  float unaff_XMM10_Da;
  undefined4 unaff_XMM11_Da;
  undefined4 unaff_XMM11_Db;
  undefined4 unaff_XMM11_Dc;
  undefined4 unaff_XMM11_Dd;
  float unaff_XMM14_Da;
  undefined *puStack0000000000000090;
  undefined1 *puStack0000000000000098;
  undefined1 uStack00000000000000c0;
  undefined8 uStack00000000000000c8;
  undefined8 in_stack_000000d0;
  undefined8 in_stack_000000d8;
  longlong lVar24;
  float in_stack_00000130;
  float in_stack_00000140;
  
  fVar4 = _DAT_145fc4f1c;
  fVar3 = _DAT_145d9473c;
  puStack0000000000000090 = (undefined *)CONCAT44(unaff_XMM11_Db,unaff_XMM11_Da);
  puStack0000000000000098 = (undefined1 *)CONCAT44(unaff_XMM11_Dd,unaff_XMM11_Dc);
  do {
    iVar19 = 0;
    if (0 < *(int *)(unaff_RBX + 0x150)) {
      do {
        iVar6 = *(int *)(unaff_RBX + 0x154);
        iVar15 = 0;
        if (0 < iVar6) {
          param_2 = param_2 * _DAT_145d9e328;
          do {
            uVar7 = *(uint *)(unaff_RBX + 0x160);
            uVar16 = (iVar6 * unaff_R15D + iVar15) * *(int *)(unaff_RBX + 0x150) + iVar19;
            uVar17 = (ulonglong)uVar16;
            if (uVar7 <= uVar16) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,uVar7);
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              (*pcVar2)();
              return;
            }
            if (*(uint *)(unaff_RBX + 0x170) <= uVar16) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(unaff_RBX + 0x170));
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              (*pcVar2)();
              return;
            }
            fVar23 = *(float *)(*(longlong *)(unaff_RBX + 0x178) + uVar17 * 4);
            fVar20 = fVar23 * _DAT_14619f150;
            fVar22 = unaff_XMM8_Da;
            if (fVar20 <= unaff_XMM8_Da) {
              fVar22 = fVar20;
            }
            fVar23 = (*(float *)(*(longlong *)(unaff_RBX + 0x168) + uVar17 * 4) +
                     fVar22 * unaff_XMM14_Da * *(float *)(unaff_RBX + 0x198) * unaff_XMM10_Da) -
                     (unaff_XMM7_Da * *(float *)(unaff_RBX + 0x1a0) * fVar23 +
                     *(float *)(unaff_RBX + 0x19c)) * (param_2 + unaff_XMM8_Da) *
                     (unaff_XMM8_Da - unaff_XMM14_Da) * unaff_XMM10_Da;
            if (0 < iVar15) {
              uVar8 = (unaff_R15D * *(int *)(unaff_RBX + 0x154) + -1 + iVar15) *
                      *(int *)(unaff_RBX + 0x150) + iVar19;
              if (uVar7 <= uVar8) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar8,uVar7);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              fVar22 = *(float *)(*(longlong *)(unaff_RBX + 0x168) + (ulonglong)uVar8 * 4) * fVar3;
              if (fVar23 < fVar22) {
                fVar20 = unaff_XMM8_Da;
                if (unaff_XMM10_Da * fVar4 <= unaff_XMM8_Da) {
                  fVar20 = unaff_XMM10_Da * fVar4;
                }
                fVar23 = fVar23 + (fVar22 - fVar23) * fVar20;
              }
            }
            if (*(uint *)(unaff_RBX + 0x180) <= uVar16) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(unaff_RBX + 0x180));
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              (*pcVar2)();
              return;
            }
            fVar22 = *(float *)(*(longlong *)(unaff_RBX + 0x188) + uVar17 * 4);
            if (fVar23 < fVar22) {
              fVar21 = unaff_XMM10_Da * fVar3;
              fVar20 = unaff_XMM8_Da;
              if (fVar21 <= unaff_XMM8_Da) {
                fVar20 = fVar21;
              }
              fVar23 = fVar23 + (fVar22 - fVar23) * fVar20;
            }
            if (unaff_XMM9_Da <= fVar23) {
              fVar22 = unaff_XMM8_Da;
              if (fVar23 <= unaff_XMM8_Da) {
                fVar22 = fVar23;
              }
            }
            else {
              fVar22 = unaff_XMM9_Da;
            }
            if (uVar7 <= uVar16) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,uVar7);
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              (*pcVar2)();
              return;
            }
            iVar15 = iVar15 + 1;
            *(float *)(*(longlong *)(unaff_RBX + 0x168) + uVar17 * 4) = fVar22;
            iVar6 = *(int *)(unaff_RBX + 0x154);
            unaff_XMM7_Da = in_stack_00000130;
          } while (iVar15 < iVar6);
        }
        iVar19 = iVar19 + 1;
        param_2 = in_stack_00000140;
        unaff_XMM7_Da = in_stack_00000130;
      } while (iVar19 < *(int *)(unaff_RBX + 0x150));
    }
    fVar22 = _DAT_145d9473c;
    fVar23 = _DAT_14593704c;
    unaff_R15D = unaff_R15D + 1;
    param_2 = in_stack_00000140;
    unaff_XMM7_Da = in_stack_00000130;
  } while (unaff_R15D < *(int *)(unaff_RBX + 0x158));
  if (*(longlong *)(unaff_RBX + 400) != 0) {
    iVar19 = 0;
    if (0 < *(int *)(unaff_RBX + 0x158)) {
      lVar24 = 0;
      do {
        uStack00000000000000c8 = (undefined8 *)0x0;
        FUN_140020610(&uStack00000000000000c8,
                      (longlong)(*(int *)(unaff_RBX + 0x150) * *(int *)(unaff_RBX + 0x154)));
        if ((uStack00000000000000c8 != (undefined8 *)0x0) && (uStack00000000000000c8[-3] != 1)) {
          if (uStack00000000000000c8 == (undefined8 *)0x0) {
            iVar6 = FUN_140024000(&uStack00000000000000c8,0);
          }
          else {
            uVar17 = uStack00000000000000c8[-2];
            lVar1 = uStack00000000000000c8[-1];
            if (uStack00000000000000c8[-3] == 1) {
              if (uStack00000000000000c8 == (undefined8 *)0x0) {
                uVar9 = 0;
              }
              else {
                uVar9 = uStack00000000000000c8[-2];
              }
              if ((uVar9 < uVar17) &&
                 (iVar6 = FUN_14002bad0(&uStack00000000000000c8,uVar17), iVar6 != 0))
              goto LAB_1418540dc;
              if (uStack00000000000000c8 == (undefined8 *)0x0) {
                lVar10 = 0;
              }
              else {
                lVar10 = uStack00000000000000c8[-1];
              }
              puVar5 = uStack00000000000000c8;
              if (lVar1 != lVar10) {
                if (uStack00000000000000c8 == (undefined8 *)0x0) {
                  lVar10 = 0;
                }
                else {
                  lVar10 = uStack00000000000000c8[-1];
                }
                FUN_1458e0bf0((longlong)uStack00000000000000c8 + lVar1,
                              (longlong)uStack00000000000000c8 + lVar1,lVar10 - lVar1);
                puVar5 = uStack00000000000000c8;
              }
            }
            else {
              puVar11 = (undefined8 *)FUN_144d5e2b0(uVar17 + 0x18,0);
              if (puVar11 == (undefined8 *)0x0) {
                puStack0000000000000098 =
                     (undefined1 *)((ulonglong)puStack0000000000000098 & 0xffffffff00000000);
                puStack0000000000000090 =
                     (undefined *)((ulonglong)puStack0000000000000090 & 0xffffffffffffff00);
                FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
                iVar6 = 6;
                goto LAB_1418540d8;
              }
              puVar5 = puVar11 + 3;
              *puVar11 = 1;
              puVar11[2] = 0;
              puVar11[1] = uVar17;
              FUN_1458e0bf0(puVar5,uStack00000000000000c8,lVar1);
              if (uStack00000000000000c8 == (undefined8 *)0x0) {
                lVar10 = 0;
              }
              else {
                lVar10 = uStack00000000000000c8[-1];
              }
              FUN_1458e0bf0((longlong)puVar5 + lVar1,(longlong)uStack00000000000000c8 + lVar1,
                            lVar10 - lVar1);
              uVar12 = 0;
              if (uStack00000000000000c8 != (undefined8 *)0x0) {
                uVar12 = uStack00000000000000c8[-1];
              }
              puVar11[2] = uVar12;
              if (uStack00000000000000c8 != (undefined8 *)0x0) {
                plVar18 = uStack00000000000000c8 + -3;
                LOCK();
                lVar1 = *plVar18;
                *plVar18 = *plVar18 + -1;
                UNLOCK();
                if (lVar1 == 1) {
                  uStack00000000000000c8 = puVar5;
                  FUN_144d5e390(plVar18,0);
                  puVar5 = uStack00000000000000c8;
                }
              }
            }
            uStack00000000000000c8 = puVar5;
            iVar6 = 0;
          }
LAB_1418540d8:
          if (iVar6 != 0) {
LAB_1418540dc:
            puStack0000000000000098 =
                 (undefined1 *)((ulonglong)puStack0000000000000098 & 0xffffffff00000000);
            puStack0000000000000090 =
                 (undefined *)((ulonglong)puStack0000000000000090 & 0xffffffffffffff00);
            FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
            FUN_144d5cf00();
            pcVar2 = (code *)swi(3);
            (*pcVar2)();
            return;
          }
        }
        iVar6 = 0;
        if (0 < *(int *)(unaff_RBX + 0x154)) {
          do {
            iVar15 = *(int *)(unaff_RBX + 0x150);
            iVar14 = 0;
            if (0 < iVar15) {
              do {
                uVar7 = (iVar19 * *(int *)(unaff_RBX + 0x154) + iVar6) * iVar15 + iVar14;
                if (*(uint *)(unaff_RBX + 0x160) <= uVar7) {
                  puStack0000000000000090 = (undefined *)(ulonglong)*(uint *)(unaff_RBX + 0x160);
                  puStack0000000000000098 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                iVar15 = iVar6 * *(int *)(unaff_RBX + 0x150) + iVar14;
                iVar14 = iVar14 + 1;
                *(char *)((longlong)iVar15 + (longlong)uStack00000000000000c8) =
                     (char)(int)(*(float *)(*(longlong *)(unaff_RBX + 0x168) + (ulonglong)uVar7 * 4)
                                 * fVar23 + fVar22);
                iVar15 = *(int *)(unaff_RBX + 0x150);
              } while (iVar14 < iVar15);
            }
            iVar6 = iVar6 + 1;
          } while (iVar6 < *(int *)(unaff_RBX + 0x154));
        }
        plVar18 = (longlong *)(unaff_RBX + 0x1b0);
        lVar1 = *plVar18;
        if (iVar19 < 0) {
LAB_141854235:
          puStack0000000000000090 = (undefined *)0x0;
          if (lVar1 != 0) {
            puStack0000000000000090 = *(undefined **)(lVar1 + -8);
          }
          puStack0000000000000098 = &UNK_14592f1f8;
          FUN_144d5d680(&UNK_145da15f8,&UNK_14592f228,0x2f,lVar24);
          FUN_144d5cf00();
          pcVar2 = (code *)swi(3);
          (*pcVar2)();
          return;
        }
        if (lVar1 == 0) {
          lVar10 = 0;
        }
        else {
          lVar10 = *(longlong *)(lVar1 + -8);
        }
        if (lVar10 <= lVar24) goto LAB_141854235;
        if ((*plVar18 != 0) && (*(longlong *)(*plVar18 + -0x18) != 1)) {
          lVar1 = *plVar18;
          if (lVar1 == 0) {
            uVar12 = 0;
            uVar13 = 0;
          }
          else {
            uVar12 = *(undefined8 *)(lVar1 + -0x10);
            uVar13 = *(undefined8 *)(lVar1 + -8);
          }
          iVar6 = FUN_140199cd0(plVar18,uVar13,0,uVar12);
          if (iVar6 != 0) {
            puStack0000000000000098 =
                 (undefined1 *)((ulonglong)puStack0000000000000098 & 0xffffffff00000000);
            puStack0000000000000090 =
                 (undefined *)((ulonglong)puStack0000000000000090 & 0xffffffffffffff00);
            FUN_144d5d2d0(&UNK_145da1e78,&UNK_14592f0b8,0xb1,&UNK_14592f440);
            FUN_144d5cf00();
            pcVar2 = (code *)swi(3);
            (*pcVar2)();
            return;
          }
        }
        puStack0000000000000098 = &uStack00000000000000c0;
        puStack0000000000000090 = (undefined *)CONCAT44(puStack0000000000000090._4_4_,2);
        func_0x000144f71030(*(undefined8 *)(*plVar18 + lVar24 * 8),
                            *(undefined4 *)(unaff_RBX + 0x150));
        if (uStack00000000000000c8 != (undefined8 *)0x0) {
          LOCK();
          plVar18 = uStack00000000000000c8 + -3;
          lVar1 = *plVar18;
          *plVar18 = *plVar18 + -1;
          UNLOCK();
          if (lVar1 == 1) {
            puVar11 = uStack00000000000000c8 + -3;
            uStack00000000000000c8 = (undefined8 *)0x0;
            FUN_144d5e390(puVar11,0);
            if (uStack00000000000000c8 != (undefined8 *)0x0) {
              puStack0000000000000098 =
                   (undefined1 *)((ulonglong)puStack0000000000000098 & 0xffffffffffffff00);
              puStack0000000000000090 = &UNK_14592f530;
              FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8);
            }
          }
          else {
            uStack00000000000000c8 = (undefined8 *)0x0;
          }
        }
        lVar24 = lVar24 + 1;
        iVar19 = iVar19 + 1;
      } while (iVar19 < *(int *)(unaff_RBX + 0x158));
    }
    FUN_142b47930(*(undefined8 *)(unaff_RBX + 400),unaff_RBX + 0x1a8);
  }
  return;
}


