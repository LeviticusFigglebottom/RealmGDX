
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141854430(longlong param_1,float *param_2,float param_3,float param_4)

{
  ulonglong uVar1;
  longlong lVar2;
  code *pcVar3;
  int iVar4;
  float fVar5;
  float fVar6;
  undefined8 *puVar7;
  int iVar8;
  uint uVar9;
  int iVar10;
  ulonglong uVar11;
  longlong lVar12;
  undefined8 *puVar13;
  undefined8 uVar14;
  undefined8 uVar15;
  uint uVar16;
  int iVar17;
  int iVar18;
  int iVar19;
  int iVar20;
  longlong *plVar21;
  int iVar22;
  float fVar23;
  float fVar24;
  undefined1 auVar25 [16];
  undefined1 auVar26 [16];
  undefined1 auVar27 [16];
  undefined1 auVar28 [16];
  float fVar29;
  float fVar30;
  undefined4 unaff_XMM6_Dc;
  undefined4 unaff_XMM6_Dd;
  undefined4 unaff_XMM7_Dc;
  undefined4 unaff_XMM7_Dd;
  undefined4 unaff_XMM8_Da;
  float fVar31;
  float fVar32;
  uint unaff_XMM9_Db;
  undefined4 unaff_XMM10_Da;
  undefined4 unaff_XMM10_Db;
  uint unaff_XMM10_Dd;
  float fVar33;
  longlong lStackX_8;
  undefined *in_stack_ffffffffffffff78;
  undefined1 *in_stack_ffffffffffffff80;
  ulonglong in_stack_ffffffffffffff88;
  uint3 uVar34;
  undefined4 in_stack_ffffffffffffff98;
  undefined1 auStack_58 [8];
  undefined8 uStack_50;
  undefined4 uStack_40;
  undefined4 uStack_3c;
  
  fVar6 = _DAT_145d9473c;
  fVar5 = _DAT_145937014;
  fVar23 = (float)*(int *)(param_1 + 0x15c);
  fVar29 = param_2[1] / fVar23;
  fVar33 = *param_2 / fVar23;
  fVar23 = param_2[2] / fVar23;
  param_3 = param_3 / (float)*(int *)(param_1 + 0x15c);
  if (param_3 <= _DAT_145d9473c) {
    param_3 = _DAT_145d9473c;
  }
  auVar26 = roundss(ZEXT816(0),ZEXT416((uint)(fVar29 - param_3)),1);
  auVar27 = roundss(ZEXT816(0),ZEXT416((uint)(fVar23 - param_3)),1);
  auVar25 = roundss(ZEXT816(0),ZEXT416((uint)(fVar33 - param_3)),1);
  auVar28 = roundss(ZEXT816(0),ZEXT416((uint)(fVar23 + param_3)),2);
  iVar19 = 0;
  if (0 < (int)auVar25._0_4_) {
    iVar19 = (int)auVar25._0_4_;
  }
  iVar8 = 0;
  if (0 < (int)auVar26._0_4_) {
    iVar8 = (int)auVar26._0_4_;
  }
  auVar25 = roundss(ZEXT816(0),ZEXT416((uint)(fVar29 + param_3)),2);
  iVar22 = 0;
  if (0 < (int)auVar27._0_4_) {
    iVar22 = (int)auVar27._0_4_;
  }
  iVar20 = *(int *)(param_1 + 0x150) + -1;
  iVar18 = *(int *)(param_1 + 0x154) + -1;
  iVar10 = *(int *)(param_1 + 0x158) + -1;
  auVar26 = roundss(ZEXT816(0),ZEXT416((uint)(fVar33 + param_3)),2);
  if ((int)auVar26._0_4_ < iVar20) {
    iVar20 = (int)auVar26._0_4_;
  }
  if ((int)auVar25._0_4_ < iVar18) {
    iVar18 = (int)auVar25._0_4_;
  }
  if ((int)auVar28._0_4_ < iVar10) {
    iVar10 = (int)auVar28._0_4_;
  }
  if (iVar22 <= iVar10) {
    uStack_50 = (undefined8 *)CONCAT44(unaff_XMM7_Dd,unaff_XMM7_Dc);
    in_stack_ffffffffffffff88 = (ulonglong)unaff_XMM9_Db << 0x20;
    in_stack_ffffffffffffff78 = (undefined *)CONCAT44(unaff_XMM10_Db,unaff_XMM10_Da);
    in_stack_ffffffffffffff80 = (undefined1 *)((ulonglong)unaff_XMM10_Dd << 0x20);
    iVar4 = iVar8;
    in_stack_ffffffffffffff98 = unaff_XMM8_Da;
    puVar13 = uStack_50;
    uStack_40 = unaff_XMM6_Dc;
    uStack_3c = unaff_XMM6_Dd;
    do {
      for (; uStack_50 = puVar13, iVar4 <= iVar18; iVar4 = iVar4 + 1) {
        if (iVar19 <= iVar20) {
          fVar31 = fVar29 - ((float)iVar4 + fVar6);
          fVar32 = fVar23 - ((float)iVar22 + fVar6);
          iVar17 = iVar19;
          do {
            fVar24 = fVar33 - ((float)iVar17 + fVar6);
            fVar24 = (float)FUN_1458b9110(fVar24 * fVar24 + fVar31 * fVar31 + fVar32 * fVar32);
            if (fVar24 / param_3 < fVar5) {
              uVar9 = *(uint *)(param_1 + 0x160);
              uVar16 = (iVar22 * *(int *)(param_1 + 0x154) + iVar4) * *(int *)(param_1 + 0x150) +
                       iVar17;
              if (uVar9 <= uVar16) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,uVar9,&UNK_14592f1f8,
                              &UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              fVar24 = (fVar5 - fVar24 / param_3) * param_4 +
                       *(float *)(*(longlong *)(param_1 + 0x168) + (ulonglong)uVar16 * 4);
              if (0.0 <= fVar24) {
                fVar30 = fVar5;
                if (fVar24 <= fVar5) {
                  fVar30 = fVar24;
                }
              }
              else {
                fVar30 = 0.0;
              }
              if (uVar9 <= uVar16) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,uVar9,&UNK_14592f1f8,
                              &UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              *(float *)(*(longlong *)(param_1 + 0x168) + (ulonglong)uVar16 * 4) = fVar30;
            }
            iVar17 = iVar17 + 1;
          } while (iVar17 <= iVar20);
        }
        puVar13 = uStack_50;
      }
      iVar22 = iVar22 + 1;
      iVar4 = iVar8;
    } while (iVar22 <= iVar10);
    uStack_50._0_4_ = SUB84(puVar13,0);
    uStack_50._4_4_ = (undefined4)((ulonglong)puVar13 >> 0x20);
    unaff_XMM7_Dc = (undefined4)uStack_50;
    unaff_XMM7_Dd = uStack_50._4_4_;
  }
  fVar6 = _DAT_145d9473c;
  fVar5 = _DAT_14593704c;
  if (*(longlong *)(param_1 + 400) != 0) {
    iVar19 = 0;
    if (0 < *(int *)(param_1 + 0x158)) {
      lStackX_8 = 0;
      uStack_40 = unaff_XMM7_Dc;
      uStack_3c = unaff_XMM7_Dd;
      do {
        uStack_50 = (undefined8 *)0x0;
        FUN_140020610(&uStack_50,(longlong)(*(int *)(param_1 + 0x150) * *(int *)(param_1 + 0x154)));
        if ((uStack_50 != (undefined8 *)0x0) && (uStack_50[-3] != 1)) {
          if (uStack_50 == (undefined8 *)0x0) {
            iVar8 = FUN_140024000(&uStack_50,0);
          }
          else {
            uVar1 = uStack_50[-2];
            lVar2 = uStack_50[-1];
            if (uStack_50[-3] == 1) {
              if (uStack_50 == (undefined8 *)0x0) {
                uVar11 = 0;
              }
              else {
                uVar11 = uStack_50[-2];
              }
              if ((uVar11 < uVar1) && (iVar8 = FUN_14002bad0(&uStack_50,uVar1), iVar8 != 0))
              goto LAB_1418540dc;
              if (uStack_50 == (undefined8 *)0x0) {
                lVar12 = 0;
              }
              else {
                lVar12 = uStack_50[-1];
              }
              puVar7 = uStack_50;
              if (lVar2 != lVar12) {
                if (uStack_50 == (undefined8 *)0x0) {
                  lVar12 = 0;
                }
                else {
                  lVar12 = uStack_50[-1];
                }
                FUN_1458e0bf0((longlong)uStack_50 + lVar2,(longlong)uStack_50 + lVar2,lVar12 - lVar2
                             );
                puVar7 = uStack_50;
              }
            }
            else {
              puVar13 = (undefined8 *)FUN_144d5e2b0(uVar1 + 0x18,0);
              if (puVar13 == (undefined8 *)0x0) {
                in_stack_ffffffffffffff80 =
                     (undefined1 *)((ulonglong)in_stack_ffffffffffffff80 & 0xffffffff00000000);
                in_stack_ffffffffffffff78 =
                     (undefined *)((ulonglong)in_stack_ffffffffffffff78 & 0xffffffffffffff00);
                FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,
                              in_stack_ffffffffffffff78,in_stack_ffffffffffffff80);
                iVar8 = 6;
                goto LAB_1418540d8;
              }
              puVar7 = puVar13 + 3;
              *puVar13 = 1;
              puVar13[2] = 0;
              puVar13[1] = uVar1;
              FUN_1458e0bf0(puVar7,uStack_50,lVar2);
              if (uStack_50 == (undefined8 *)0x0) {
                lVar12 = 0;
              }
              else {
                lVar12 = uStack_50[-1];
              }
              FUN_1458e0bf0((longlong)puVar7 + lVar2,(longlong)uStack_50 + lVar2,lVar12 - lVar2);
              uVar14 = 0;
              if (uStack_50 != (undefined8 *)0x0) {
                uVar14 = uStack_50[-1];
              }
              puVar13[2] = uVar14;
              if (uStack_50 != (undefined8 *)0x0) {
                plVar21 = uStack_50 + -3;
                LOCK();
                lVar2 = *plVar21;
                *plVar21 = *plVar21 + -1;
                UNLOCK();
                if (lVar2 == 1) {
                  uStack_50 = puVar7;
                  FUN_144d5e390(plVar21,0);
                  puVar7 = uStack_50;
                }
              }
            }
            uStack_50 = puVar7;
            iVar8 = 0;
          }
LAB_1418540d8:
          if (iVar8 != 0) {
LAB_1418540dc:
            FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                          (ulonglong)in_stack_ffffffffffffff78 & 0xffffffffffffff00,
                          (ulonglong)in_stack_ffffffffffffff80 & 0xffffffff00000000);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
        }
        iVar8 = 0;
        uVar34 = (uint3)((uint)in_stack_ffffffffffffff98 >> 8);
        if (0 < *(int *)(param_1 + 0x154)) {
          do {
            iVar22 = *(int *)(param_1 + 0x150);
            iVar18 = 0;
            if (0 < iVar22) {
              do {
                uVar9 = (iVar19 * *(int *)(param_1 + 0x154) + iVar8) * iVar22 + iVar18;
                if (*(uint *)(param_1 + 0x160) <= uVar9) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar9,*(uint *)(param_1 + 0x160),
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,(uint)uVar34 << 8,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  (*pcVar3)();
                  return;
                }
                iVar22 = iVar8 * *(int *)(param_1 + 0x150) + iVar18;
                iVar18 = iVar18 + 1;
                *(char *)((longlong)iVar22 + (longlong)uStack_50) =
                     (char)(int)(*(float *)(*(longlong *)(param_1 + 0x168) + (ulonglong)uVar9 * 4) *
                                 fVar5 + fVar6);
                iVar22 = *(int *)(param_1 + 0x150);
              } while (iVar18 < iVar22);
            }
            iVar8 = iVar8 + 1;
          } while (iVar8 < *(int *)(param_1 + 0x154));
        }
        plVar21 = (longlong *)(param_1 + 0x1b0);
        lVar2 = *plVar21;
        if (iVar19 < 0) {
LAB_141854235:
          uVar14 = 0;
          if (lVar2 != 0) {
            uVar14 = *(undefined8 *)(lVar2 + -8);
          }
          FUN_144d5d680(&UNK_145da15f8,&UNK_14592f228,0x2f,lStackX_8,uVar14,&UNK_14592f1f8,
                        &UNK_14592f200,&UNK_14592c57b,(uint)uVar34 << 8,1);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        if (lVar2 == 0) {
          lVar12 = 0;
        }
        else {
          lVar12 = *(longlong *)(lVar2 + -8);
        }
        if (lVar12 <= lStackX_8) goto LAB_141854235;
        if ((*plVar21 != 0) && (*(longlong *)(*plVar21 + -0x18) != 1)) {
          lVar2 = *plVar21;
          if (lVar2 == 0) {
            uVar14 = 0;
            uVar15 = 0;
          }
          else {
            uVar14 = *(undefined8 *)(lVar2 + -0x10);
            uVar15 = *(undefined8 *)(lVar2 + -8);
          }
          iVar8 = FUN_140199cd0(plVar21,uVar15,0,uVar14);
          if (iVar8 != 0) {
            FUN_144d5d2d0(&UNK_145da1e78,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                          (ulonglong)in_stack_ffffffffffffff78 & 0xffffffffffffff00,
                          (ulonglong)in_stack_ffffffffffffff80 & 0xffffffff00000000);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
        }
        in_stack_ffffffffffffff80 = auStack_58;
        in_stack_ffffffffffffff78 =
             (undefined *)CONCAT44((int)((ulonglong)in_stack_ffffffffffffff78 >> 0x20),2);
        func_0x000144f71030(*(undefined8 *)(*plVar21 + lStackX_8 * 8),
                            *(undefined4 *)(param_1 + 0x150),*(undefined4 *)(param_1 + 0x154),0,
                            in_stack_ffffffffffffff78,in_stack_ffffffffffffff80);
        if (uStack_50 != (undefined8 *)0x0) {
          LOCK();
          plVar21 = uStack_50 + -3;
          lVar2 = *plVar21;
          *plVar21 = *plVar21 + -1;
          UNLOCK();
          if (lVar2 == 1) {
            puVar13 = uStack_50 + -3;
            uStack_50 = (undefined8 *)0x0;
            FUN_144d5e390(puVar13,0);
            if (uStack_50 != (undefined8 *)0x0) {
              in_stack_ffffffffffffff88 = in_stack_ffffffffffffff88 & 0xffffffff00000000;
              in_stack_ffffffffffffff80 =
                   (undefined1 *)((ulonglong)in_stack_ffffffffffffff80 & 0xffffffffffffff00);
              in_stack_ffffffffffffff78 = &UNK_14592f530;
              FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                            in_stack_ffffffffffffff80,in_stack_ffffffffffffff88);
            }
          }
          else {
            uStack_50 = (undefined8 *)0x0;
          }
        }
        lStackX_8 = lStackX_8 + 1;
        iVar19 = iVar19 + 1;
      } while (iVar19 < *(int *)(param_1 + 0x158));
    }
    FUN_142b47930(*(undefined8 *)(param_1 + 400),param_1 + 0x1a8);
  }
  return;
}


