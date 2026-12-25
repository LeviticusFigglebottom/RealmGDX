
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141857d60(longlong param_1,float param_2,float param_3,float param_4,float param_5)

{
  longlong lVar1;
  code *pcVar2;
  float fVar3;
  float fVar4;
  float fVar5;
  undefined8 *puVar6;
  uint uVar7;
  int iVar8;
  uint uVar9;
  ulonglong uVar10;
  longlong lVar11;
  undefined8 *puVar12;
  undefined8 uVar13;
  undefined8 uVar14;
  int iVar15;
  uint uVar16;
  ulonglong uVar17;
  longlong *plVar18;
  int iVar19;
  int iVar20;
  float fVar21;
  float fVar22;
  float fVar23;
  float fVar24;
  float fVar25;
  float fVar26;
  undefined4 unaff_XMM8_Dc;
  undefined4 unaff_XMM8_Dd;
  undefined4 unaff_XMM9_Da;
  uint unaff_XMM10_Db;
  undefined4 unaff_XMM11_Da;
  undefined4 unaff_XMM11_Db;
  uint unaff_XMM11_Dd;
  float fVar27;
  float fVar28;
  longlong lVar29;
  undefined *in_stack_ffffffffffffff78;
  undefined1 *in_stack_ffffffffffffff80;
  ulonglong uVar30;
  uint3 uVar31;
  undefined1 auStack_58 [8];
  undefined8 uStack_50;
  
  fVar5 = _DAT_145fc4f1c;
  fVar4 = _DAT_145d9473c;
  fVar3 = _DAT_145937014;
  uStack_50 = (undefined8 *)CONCAT44(unaff_XMM8_Dd,unaff_XMM8_Dc);
  uVar30 = (ulonglong)unaff_XMM10_Db << 0x20;
  if (0.0 <= param_3) {
    fVar28 = _DAT_145937014;
    if (param_3 <= _DAT_145937014) {
      fVar28 = param_3;
    }
  }
  else {
    fVar28 = 0.0;
  }
  if (0.0 <= param_4) {
    fVar26 = _DAT_145937014;
    if (param_4 <= _DAT_145937014) {
      fVar26 = param_4;
    }
  }
  else {
    fVar26 = 0.0;
  }
  if (0.0 <= param_5) {
    fVar23 = _DAT_14593ca6c;
    if (param_5 <= _DAT_14593ca6c) {
      fVar23 = param_5;
    }
  }
  else {
    fVar23 = 0.0;
  }
  iVar20 = 0;
  if (0 < *(int *)(param_1 + 0x158)) {
    in_stack_ffffffffffffff78 = (undefined *)CONCAT44(unaff_XMM11_Db,unaff_XMM11_Da);
    in_stack_ffffffffffffff80 = (undefined1 *)((ulonglong)unaff_XMM11_Dd << 0x20);
    do {
      iVar19 = 0;
      if (0 < *(int *)(param_1 + 0x150)) {
        do {
          iVar8 = *(int *)(param_1 + 0x154);
          iVar15 = 0;
          if (0 < iVar8) {
            fVar27 = fVar23 * _DAT_145d9e328;
            do {
              uVar7 = *(uint *)(param_1 + 0x160);
              uVar16 = (iVar8 * iVar20 + iVar15) * *(int *)(param_1 + 0x150) + iVar19;
              uVar17 = (ulonglong)uVar16;
              if (uVar7 <= uVar16) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,uVar7,&UNK_14592f1f8,
                              &UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              if (*(uint *)(param_1 + 0x170) <= uVar16) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(param_1 + 0x170),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              fVar25 = *(float *)(*(longlong *)(param_1 + 0x178) + uVar17 * 4);
              fVar21 = fVar25 * _DAT_14619f150;
              fVar24 = fVar3;
              if (fVar21 <= fVar3) {
                fVar24 = fVar21;
              }
              fVar25 = (*(float *)(*(longlong *)(param_1 + 0x168) + uVar17 * 4) +
                       fVar24 * fVar28 * *(float *)(param_1 + 0x198) * param_2) -
                       (fVar26 * *(float *)(param_1 + 0x1a0) * fVar25 + *(float *)(param_1 + 0x19c))
                       * (fVar27 + fVar3) * (fVar3 - fVar28) * param_2;
              if (0 < iVar15) {
                uVar9 = (iVar20 * *(int *)(param_1 + 0x154) + -1 + iVar15) *
                        *(int *)(param_1 + 0x150) + iVar19;
                if (uVar7 <= uVar9) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar9,uVar7,&UNK_14592f1f8,
                                &UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                fVar24 = *(float *)(*(longlong *)(param_1 + 0x168) + (ulonglong)uVar9 * 4) * fVar4;
                if (fVar25 < fVar24) {
                  fVar21 = fVar3;
                  if (param_2 * fVar5 <= fVar3) {
                    fVar21 = param_2 * fVar5;
                  }
                  fVar25 = fVar25 + (fVar24 - fVar25) * fVar21;
                }
              }
              if (*(uint *)(param_1 + 0x180) <= uVar16) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(param_1 + 0x180),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              fVar24 = *(float *)(*(longlong *)(param_1 + 0x188) + uVar17 * 4);
              if (fVar25 < fVar24) {
                fVar22 = param_2 * fVar4;
                fVar21 = fVar3;
                if (fVar22 <= fVar3) {
                  fVar21 = fVar22;
                }
                fVar25 = fVar25 + (fVar24 - fVar25) * fVar21;
              }
              if (0.0 <= fVar25) {
                fVar24 = fVar3;
                if (fVar25 <= fVar3) {
                  fVar24 = fVar25;
                }
              }
              else {
                fVar24 = 0.0;
              }
              if (uVar7 <= uVar16) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,uVar7,&UNK_14592f1f8,
                              &UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              iVar15 = iVar15 + 1;
              *(float *)(*(longlong *)(param_1 + 0x168) + uVar17 * 4) = fVar24;
              iVar8 = *(int *)(param_1 + 0x154);
            } while (iVar15 < iVar8);
          }
          iVar19 = iVar19 + 1;
        } while (iVar19 < *(int *)(param_1 + 0x150));
      }
      iVar20 = iVar20 + 1;
    } while (iVar20 < *(int *)(param_1 + 0x158));
  }
  fVar4 = _DAT_145d9473c;
  fVar3 = _DAT_14593704c;
  if (*(longlong *)(param_1 + 400) != 0) {
    iVar20 = 0;
    if (0 < *(int *)(param_1 + 0x158)) {
      lVar29 = 0;
      do {
        uStack_50 = (undefined8 *)0x0;
        FUN_140020610(&uStack_50,(longlong)(*(int *)(param_1 + 0x150) * *(int *)(param_1 + 0x154)));
        if ((uStack_50 != (undefined8 *)0x0) && (uStack_50[-3] != 1)) {
          if (uStack_50 == (undefined8 *)0x0) {
            iVar19 = FUN_140024000(&uStack_50,0);
          }
          else {
            uVar17 = uStack_50[-2];
            lVar1 = uStack_50[-1];
            if (uStack_50[-3] == 1) {
              if (uStack_50 == (undefined8 *)0x0) {
                uVar10 = 0;
              }
              else {
                uVar10 = uStack_50[-2];
              }
              if ((uVar10 < uVar17) && (iVar19 = FUN_14002bad0(&uStack_50,uVar17), iVar19 != 0))
              goto LAB_1418540dc;
              if (uStack_50 == (undefined8 *)0x0) {
                lVar11 = 0;
              }
              else {
                lVar11 = uStack_50[-1];
              }
              puVar6 = uStack_50;
              if (lVar1 != lVar11) {
                if (uStack_50 == (undefined8 *)0x0) {
                  lVar11 = 0;
                }
                else {
                  lVar11 = uStack_50[-1];
                }
                FUN_1458e0bf0((longlong)uStack_50 + lVar1,(longlong)uStack_50 + lVar1,lVar11 - lVar1
                             );
                puVar6 = uStack_50;
              }
            }
            else {
              puVar12 = (undefined8 *)FUN_144d5e2b0(uVar17 + 0x18,0);
              if (puVar12 == (undefined8 *)0x0) {
                in_stack_ffffffffffffff80 =
                     (undefined1 *)((ulonglong)in_stack_ffffffffffffff80 & 0xffffffff00000000);
                in_stack_ffffffffffffff78 =
                     (undefined *)((ulonglong)in_stack_ffffffffffffff78 & 0xffffffffffffff00);
                FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,
                              in_stack_ffffffffffffff78,in_stack_ffffffffffffff80);
                iVar19 = 6;
                goto LAB_1418540d8;
              }
              puVar6 = puVar12 + 3;
              *puVar12 = 1;
              puVar12[2] = 0;
              puVar12[1] = uVar17;
              FUN_1458e0bf0(puVar6,uStack_50,lVar1);
              if (uStack_50 == (undefined8 *)0x0) {
                lVar11 = 0;
              }
              else {
                lVar11 = uStack_50[-1];
              }
              FUN_1458e0bf0((longlong)puVar6 + lVar1,(longlong)uStack_50 + lVar1,lVar11 - lVar1);
              uVar13 = 0;
              if (uStack_50 != (undefined8 *)0x0) {
                uVar13 = uStack_50[-1];
              }
              puVar12[2] = uVar13;
              if (uStack_50 != (undefined8 *)0x0) {
                plVar18 = uStack_50 + -3;
                LOCK();
                lVar1 = *plVar18;
                *plVar18 = *plVar18 + -1;
                UNLOCK();
                if (lVar1 == 1) {
                  uStack_50 = puVar6;
                  FUN_144d5e390(plVar18,0);
                  puVar6 = uStack_50;
                }
              }
            }
            uStack_50 = puVar6;
            iVar19 = 0;
          }
LAB_1418540d8:
          if (iVar19 != 0) {
LAB_1418540dc:
            FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                          (ulonglong)in_stack_ffffffffffffff78 & 0xffffffffffffff00,
                          (ulonglong)in_stack_ffffffffffffff80 & 0xffffffff00000000);
            FUN_144d5cf00();
            pcVar2 = (code *)swi(3);
            (*pcVar2)();
            return;
          }
        }
        iVar19 = 0;
        uVar31 = (uint3)((uint)unaff_XMM9_Da >> 8);
        if (0 < *(int *)(param_1 + 0x154)) {
          do {
            iVar8 = *(int *)(param_1 + 0x150);
            iVar15 = 0;
            if (0 < iVar8) {
              do {
                uVar7 = (iVar20 * *(int *)(param_1 + 0x154) + iVar19) * iVar8 + iVar15;
                if (*(uint *)(param_1 + 0x160) <= uVar7) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,*(uint *)(param_1 + 0x160),
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,(uint)uVar31 << 8,1);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                iVar8 = iVar19 * *(int *)(param_1 + 0x150) + iVar15;
                iVar15 = iVar15 + 1;
                *(char *)((longlong)iVar8 + (longlong)uStack_50) =
                     (char)(int)(*(float *)(*(longlong *)(param_1 + 0x168) + (ulonglong)uVar7 * 4) *
                                 fVar3 + fVar4);
                iVar8 = *(int *)(param_1 + 0x150);
              } while (iVar15 < iVar8);
            }
            iVar19 = iVar19 + 1;
          } while (iVar19 < *(int *)(param_1 + 0x154));
        }
        plVar18 = (longlong *)(param_1 + 0x1b0);
        lVar1 = *plVar18;
        if (iVar20 < 0) {
LAB_141854235:
          uVar13 = 0;
          if (lVar1 != 0) {
            uVar13 = *(undefined8 *)(lVar1 + -8);
          }
          FUN_144d5d680(&UNK_145da15f8,&UNK_14592f228,0x2f,lVar29,uVar13,&UNK_14592f1f8,
                        &UNK_14592f200,&UNK_14592c57b,(uint)uVar31 << 8,1);
          FUN_144d5cf00();
          pcVar2 = (code *)swi(3);
          (*pcVar2)();
          return;
        }
        if (lVar1 == 0) {
          lVar11 = 0;
        }
        else {
          lVar11 = *(longlong *)(lVar1 + -8);
        }
        if (lVar11 <= lVar29) goto LAB_141854235;
        if ((*plVar18 != 0) && (*(longlong *)(*plVar18 + -0x18) != 1)) {
          lVar1 = *plVar18;
          if (lVar1 == 0) {
            uVar13 = 0;
            uVar14 = 0;
          }
          else {
            uVar13 = *(undefined8 *)(lVar1 + -0x10);
            uVar14 = *(undefined8 *)(lVar1 + -8);
          }
          iVar19 = FUN_140199cd0(plVar18,uVar14,0,uVar13);
          if (iVar19 != 0) {
            FUN_144d5d2d0(&UNK_145da1e78,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                          (ulonglong)in_stack_ffffffffffffff78 & 0xffffffffffffff00,
                          (ulonglong)in_stack_ffffffffffffff80 & 0xffffffff00000000);
            FUN_144d5cf00();
            pcVar2 = (code *)swi(3);
            (*pcVar2)();
            return;
          }
        }
        in_stack_ffffffffffffff80 = auStack_58;
        in_stack_ffffffffffffff78 =
             (undefined *)CONCAT44((int)((ulonglong)in_stack_ffffffffffffff78 >> 0x20),2);
        func_0x000144f71030(*(undefined8 *)(*plVar18 + lVar29 * 8),*(undefined4 *)(param_1 + 0x150),
                            *(undefined4 *)(param_1 + 0x154),0,in_stack_ffffffffffffff78,
                            in_stack_ffffffffffffff80);
        if (uStack_50 != (undefined8 *)0x0) {
          LOCK();
          plVar18 = uStack_50 + -3;
          lVar1 = *plVar18;
          *plVar18 = *plVar18 + -1;
          UNLOCK();
          if (lVar1 == 1) {
            puVar12 = uStack_50 + -3;
            uStack_50 = (undefined8 *)0x0;
            FUN_144d5e390(puVar12,0);
            if (uStack_50 != (undefined8 *)0x0) {
              uVar30 = uVar30 & 0xffffffff00000000;
              in_stack_ffffffffffffff80 =
                   (undefined1 *)((ulonglong)in_stack_ffffffffffffff80 & 0xffffffffffffff00);
              in_stack_ffffffffffffff78 = &UNK_14592f530;
              FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                            in_stack_ffffffffffffff80,uVar30);
            }
          }
          else {
            uStack_50 = (undefined8 *)0x0;
          }
        }
        lVar29 = lVar29 + 1;
        iVar20 = iVar20 + 1;
      } while (iVar20 < *(int *)(param_1 + 0x158));
    }
    FUN_142b47930(*(undefined8 *)(param_1 + 400),param_1 + 0x1a8);
  }
  return;
}


