
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141853eb0(longlong param_1)

{
  ulonglong uVar1;
  longlong lVar2;
  code *pcVar3;
  float fVar4;
  float fVar5;
  undefined8 *puVar6;
  int iVar7;
  uint uVar8;
  int iVar9;
  ulonglong uVar10;
  longlong lVar11;
  undefined8 *puVar12;
  undefined8 uVar13;
  undefined8 uVar14;
  int iVar15;
  int iVar16;
  longlong *plVar17;
  longlong lStackX_8;
  undefined *in_stack_ffffffffffffff78;
  undefined1 *in_stack_ffffffffffffff80;
  ulonglong in_stack_ffffffffffffff88;
  undefined1 auStack_58 [8];
  undefined8 *apuStack_50 [5];
  
  fVar5 = _DAT_145d9473c;
  fVar4 = _DAT_14593704c;
  if (*(longlong *)(param_1 + 400) != 0) {
    iVar16 = 0;
    if (0 < *(int *)(param_1 + 0x158)) {
      lStackX_8 = 0;
      do {
        apuStack_50[0] = (undefined8 *)0x0;
        FUN_140020610(apuStack_50,(longlong)(*(int *)(param_1 + 0x150) * *(int *)(param_1 + 0x154)))
        ;
        if ((apuStack_50[0] != (undefined8 *)0x0) && (apuStack_50[0][-3] != 1)) {
          if (apuStack_50[0] == (undefined8 *)0x0) {
            iVar7 = FUN_140024000(apuStack_50,0);
          }
          else {
            uVar1 = apuStack_50[0][-2];
            lVar2 = apuStack_50[0][-1];
            if (apuStack_50[0][-3] == 1) {
              if (apuStack_50[0] == (undefined8 *)0x0) {
                uVar10 = 0;
              }
              else {
                uVar10 = apuStack_50[0][-2];
              }
              if ((uVar10 < uVar1) && (iVar7 = FUN_14002bad0(apuStack_50,uVar1), iVar7 != 0))
              goto LAB_1418540dc;
              if (apuStack_50[0] == (undefined8 *)0x0) {
                lVar11 = 0;
              }
              else {
                lVar11 = apuStack_50[0][-1];
              }
              puVar6 = apuStack_50[0];
              if (lVar2 != lVar11) {
                if (apuStack_50[0] == (undefined8 *)0x0) {
                  lVar11 = 0;
                }
                else {
                  lVar11 = apuStack_50[0][-1];
                }
                FUN_1458e0bf0((longlong)apuStack_50[0] + lVar2,(longlong)apuStack_50[0] + lVar2,
                              lVar11 - lVar2);
                puVar6 = apuStack_50[0];
              }
            }
            else {
              puVar12 = (undefined8 *)FUN_144d5e2b0(uVar1 + 0x18,0);
              if (puVar12 == (undefined8 *)0x0) {
                in_stack_ffffffffffffff80 =
                     (undefined1 *)((ulonglong)in_stack_ffffffffffffff80 & 0xffffffff00000000);
                in_stack_ffffffffffffff78 =
                     (undefined *)((ulonglong)in_stack_ffffffffffffff78 & 0xffffffffffffff00);
                FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,
                              in_stack_ffffffffffffff78,in_stack_ffffffffffffff80);
                iVar7 = 6;
                goto LAB_1418540d8;
              }
              puVar6 = puVar12 + 3;
              *puVar12 = 1;
              puVar12[2] = 0;
              puVar12[1] = uVar1;
              FUN_1458e0bf0(puVar6,apuStack_50[0],lVar2);
              if (apuStack_50[0] == (undefined8 *)0x0) {
                lVar11 = 0;
              }
              else {
                lVar11 = apuStack_50[0][-1];
              }
              FUN_1458e0bf0((longlong)puVar6 + lVar2,(longlong)apuStack_50[0] + lVar2,lVar11 - lVar2
                           );
              uVar13 = 0;
              if (apuStack_50[0] != (undefined8 *)0x0) {
                uVar13 = apuStack_50[0][-1];
              }
              puVar12[2] = uVar13;
              if (apuStack_50[0] != (undefined8 *)0x0) {
                plVar17 = apuStack_50[0] + -3;
                LOCK();
                lVar2 = *plVar17;
                *plVar17 = *plVar17 + -1;
                UNLOCK();
                if (lVar2 == 1) {
                  apuStack_50[0] = puVar6;
                  FUN_144d5e390(plVar17,0);
                  puVar6 = apuStack_50[0];
                }
              }
            }
            apuStack_50[0] = puVar6;
            iVar7 = 0;
          }
LAB_1418540d8:
          if (iVar7 != 0) {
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
        iVar7 = 0;
        if (0 < *(int *)(param_1 + 0x154)) {
          do {
            iVar9 = *(int *)(param_1 + 0x150);
            iVar15 = 0;
            if (0 < iVar9) {
              do {
                uVar8 = (iVar16 * *(int *)(param_1 + 0x154) + iVar7) * iVar9 + iVar15;
                if (*(uint *)(param_1 + 0x160) <= uVar8) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar8,*(uint *)(param_1 + 0x160),
                                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  (*pcVar3)();
                  return;
                }
                iVar9 = iVar7 * *(int *)(param_1 + 0x150) + iVar15;
                iVar15 = iVar15 + 1;
                *(char *)((longlong)iVar9 + (longlong)apuStack_50[0]) =
                     (char)(int)(*(float *)(*(longlong *)(param_1 + 0x168) + (ulonglong)uVar8 * 4) *
                                 fVar4 + fVar5);
                iVar9 = *(int *)(param_1 + 0x150);
              } while (iVar15 < iVar9);
            }
            iVar7 = iVar7 + 1;
          } while (iVar7 < *(int *)(param_1 + 0x154));
        }
        plVar17 = (longlong *)(param_1 + 0x1b0);
        lVar2 = *plVar17;
        if (iVar16 < 0) {
LAB_141854235:
          uVar13 = 0;
          if (lVar2 != 0) {
            uVar13 = *(undefined8 *)(lVar2 + -8);
          }
          FUN_144d5d680(&UNK_145da15f8,&UNK_14592f228,0x2f,lStackX_8,uVar13,&UNK_14592f1f8,
                        &UNK_14592f200,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        if (lVar2 == 0) {
          lVar11 = 0;
        }
        else {
          lVar11 = *(longlong *)(lVar2 + -8);
        }
        if (lVar11 <= lStackX_8) goto LAB_141854235;
        if ((*plVar17 != 0) && (*(longlong *)(*plVar17 + -0x18) != 1)) {
          lVar2 = *plVar17;
          if (lVar2 == 0) {
            uVar13 = 0;
            uVar14 = 0;
          }
          else {
            uVar13 = *(undefined8 *)(lVar2 + -0x10);
            uVar14 = *(undefined8 *)(lVar2 + -8);
          }
          iVar7 = FUN_140199cd0(plVar17,uVar14,0,uVar13);
          if (iVar7 != 0) {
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
        func_0x000144f71030(*(undefined8 *)(*plVar17 + lStackX_8 * 8),
                            *(undefined4 *)(param_1 + 0x150),*(undefined4 *)(param_1 + 0x154),0,
                            in_stack_ffffffffffffff78,in_stack_ffffffffffffff80);
        if (apuStack_50[0] != (undefined8 *)0x0) {
          LOCK();
          plVar17 = apuStack_50[0] + -3;
          lVar2 = *plVar17;
          *plVar17 = *plVar17 + -1;
          UNLOCK();
          if (lVar2 == 1) {
            puVar12 = apuStack_50[0] + -3;
            apuStack_50[0] = (undefined8 *)0x0;
            FUN_144d5e390(puVar12,0);
            if (apuStack_50[0] != (undefined8 *)0x0) {
              in_stack_ffffffffffffff88 = in_stack_ffffffffffffff88 & 0xffffffff00000000;
              in_stack_ffffffffffffff80 =
                   (undefined1 *)((ulonglong)in_stack_ffffffffffffff80 & 0xffffffffffffff00);
              in_stack_ffffffffffffff78 = &UNK_14592f530;
              FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                            in_stack_ffffffffffffff80,in_stack_ffffffffffffff88);
            }
          }
          else {
            apuStack_50[0] = (undefined8 *)0x0;
          }
        }
        lStackX_8 = lStackX_8 + 1;
        iVar16 = iVar16 + 1;
      } while (iVar16 < *(int *)(param_1 + 0x158));
    }
    FUN_142b47930(*(undefined8 *)(param_1 + 400),param_1 + 0x1a8);
  }
  return;
}


