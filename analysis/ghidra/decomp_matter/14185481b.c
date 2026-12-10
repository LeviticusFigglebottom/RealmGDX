
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14185481b(void)

{
  ulonglong uVar1;
  code *pcVar2;
  float fVar3;
  float fVar4;
  undefined8 *puVar5;
  int iVar6;
  uint uVar7;
  int iVar8;
  ulonglong uVar9;
  longlong lVar10;
  undefined8 *puVar11;
  undefined8 uVar12;
  longlong lVar13;
  undefined8 uVar14;
  int iVar15;
  longlong unaff_RBX;
  int iVar16;
  longlong *plVar17;
  undefined4 unaff_XMM6_Da;
  undefined4 unaff_XMM6_Dc;
  undefined4 unaff_XMM7_Da;
  undefined4 unaff_XMM7_Dc;
  undefined8 uStack0000000000000088;
  undefined8 uStack00000000000000e8;
  undefined4 in_stack_000000f0;
  undefined4 in_stack_000000f8;
  undefined4 in_stack_00000100;
  undefined4 in_stack_00000108;
  undefined8 in_stack_00000110;
  undefined8 in_stack_00000118;
  undefined8 in_stack_00000120;
  undefined8 in_stack_00000128;
  longlong lStack0000000000000140;
  
  fVar4 = _DAT_145d9473c;
  fVar3 = _DAT_14593704c;
  uVar12 = in_stack_00000120;
  in_stack_00000120 = in_stack_00000128;
  if (*(longlong *)(unaff_RBX + 400) != 0) {
    iVar16 = 0;
    if (0 < *(int *)(unaff_RBX + 0x158)) {
      lStack0000000000000140 = 0;
      in_stack_000000f0 = unaff_XMM7_Da;
      in_stack_000000f8 = unaff_XMM7_Dc;
      in_stack_00000100 = unaff_XMM6_Da;
      in_stack_00000108 = unaff_XMM6_Dc;
      in_stack_00000110 = in_stack_00000118;
      in_stack_00000118 = uVar12;
      do {
        uStack00000000000000e8 = (undefined8 *)0x0;
        uStack0000000000000088 = 0x141853f43;
        FUN_140020610(&uStack00000000000000e8,
                      (longlong)(*(int *)(unaff_RBX + 0x150) * *(int *)(unaff_RBX + 0x154)));
        if ((uStack00000000000000e8 != (undefined8 *)0x0) && (uStack00000000000000e8[-3] != 1)) {
          if (uStack00000000000000e8 == (undefined8 *)0x0) {
            uStack0000000000000088 = 0x141853f8e;
            iVar6 = FUN_140024000(&uStack00000000000000e8,0);
          }
          else {
            uVar1 = uStack00000000000000e8[-2];
            lVar13 = uStack00000000000000e8[-1];
            if (uStack00000000000000e8[-3] == 1) {
              if (uStack00000000000000e8 == (undefined8 *)0x0) {
                uVar9 = 0;
              }
              else {
                uVar9 = uStack00000000000000e8[-2];
              }
              if (uVar9 < uVar1) {
                uStack0000000000000088 = 0x141853fc2;
                iVar6 = FUN_14002bad0(&uStack00000000000000e8,uVar1);
                if (iVar6 != 0) goto LAB_1418540dc;
              }
              if (uStack00000000000000e8 == (undefined8 *)0x0) {
                lVar10 = 0;
              }
              else {
                lVar10 = uStack00000000000000e8[-1];
              }
              puVar5 = uStack00000000000000e8;
              if (lVar13 != lVar10) {
                if (uStack00000000000000e8 == (undefined8 *)0x0) {
                  lVar10 = 0;
                }
                else {
                  lVar10 = uStack00000000000000e8[-1];
                }
                uStack0000000000000088 = 0x14185400c;
                FUN_1458e0bf0((longlong)uStack00000000000000e8 + lVar13,
                              (longlong)uStack00000000000000e8 + lVar13,lVar10 - lVar13);
                puVar5 = uStack00000000000000e8;
              }
            }
            else {
              uStack0000000000000088 = 0x14185401c;
              puVar11 = (undefined8 *)FUN_144d5e2b0(uVar1 + 0x18,0);
              if (puVar11 == (undefined8 *)0x0) {
                uStack0000000000000088 = 0x141854049;
                FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
                iVar6 = 6;
                goto LAB_1418540d8;
              }
              puVar5 = puVar11 + 3;
              *puVar11 = 1;
              puVar11[2] = 0;
              puVar11[1] = uVar1;
              uStack0000000000000088 = 0x141854079;
              FUN_1458e0bf0(puVar5,uStack00000000000000e8,lVar13);
              if (uStack00000000000000e8 == (undefined8 *)0x0) {
                lVar10 = 0;
              }
              else {
                lVar10 = uStack00000000000000e8[-1];
              }
              uStack0000000000000088 = 0x14185409b;
              FUN_1458e0bf0((longlong)puVar5 + lVar13,(longlong)uStack00000000000000e8 + lVar13,
                            lVar10 - lVar13);
              uVar12 = 0;
              if (uStack00000000000000e8 != (undefined8 *)0x0) {
                uVar12 = uStack00000000000000e8[-1];
              }
              puVar11[2] = uVar12;
              if (uStack00000000000000e8 != (undefined8 *)0x0) {
                plVar17 = uStack00000000000000e8 + -3;
                LOCK();
                lVar13 = *plVar17;
                *plVar17 = *plVar17 + -1;
                UNLOCK();
                if (lVar13 == 1) {
                  uStack0000000000000088 = 0x1418540d6;
                  uStack00000000000000e8 = puVar5;
                  FUN_144d5e390(plVar17,0);
                  puVar5 = uStack00000000000000e8;
                }
              }
            }
            uStack00000000000000e8 = puVar5;
            iVar6 = 0;
          }
LAB_1418540d8:
          if (iVar6 != 0) {
LAB_1418540dc:
            uStack0000000000000088 = 0x141854109;
            FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
            uStack0000000000000088 = 0x14185410e;
            FUN_144d5cf00();
            pcVar2 = (code *)swi(3);
            (*pcVar2)();
            return;
          }
        }
        iVar6 = 0;
        if (0 < *(int *)(unaff_RBX + 0x154)) {
          do {
            iVar8 = *(int *)(unaff_RBX + 0x150);
            iVar15 = 0;
            if (0 < iVar8) {
              do {
                uVar7 = (iVar16 * *(int *)(unaff_RBX + 0x154) + iVar6) * iVar8 + iVar15;
                if (*(uint *)(unaff_RBX + 0x160) <= uVar7) {
                  uStack0000000000000088 = 0x1418541b9;
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7);
                  uStack0000000000000088 = 0x1418541be;
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                iVar8 = iVar6 * *(int *)(unaff_RBX + 0x150) + iVar15;
                iVar15 = iVar15 + 1;
                *(char *)((longlong)iVar8 + (longlong)uStack00000000000000e8) =
                     (char)(int)(*(float *)(*(longlong *)(unaff_RBX + 0x168) + (ulonglong)uVar7 * 4)
                                 * fVar3 + fVar4);
                iVar8 = *(int *)(unaff_RBX + 0x150);
              } while (iVar15 < iVar8);
            }
            iVar6 = iVar6 + 1;
          } while (iVar6 < *(int *)(unaff_RBX + 0x154));
        }
        plVar17 = (longlong *)(unaff_RBX + 0x1b0);
        if (iVar16 < 0) {
LAB_141854248:
          uStack0000000000000088 = 0x141854297;
          FUN_144d5d680(&UNK_145da15f8,&UNK_14592f228,0x2f,lStack0000000000000140);
          uStack0000000000000088 = 0x14185429c;
          FUN_144d5cf00();
          pcVar2 = (code *)swi(3);
          (*pcVar2)();
          return;
        }
        if (*plVar17 == 0) {
          lVar13 = 0;
        }
        else {
          lVar13 = *(longlong *)(*plVar17 + -8);
        }
        if (lVar13 <= lStack0000000000000140) goto LAB_141854248;
        if ((*plVar17 != 0) && (*(longlong *)(*plVar17 + -0x18) != 1)) {
          lVar13 = *plVar17;
          if (lVar13 == 0) {
            uVar12 = 0;
            uVar14 = 0;
          }
          else {
            uVar12 = *(undefined8 *)(lVar13 + -0x10);
            uVar14 = *(undefined8 *)(lVar13 + -8);
          }
          uStack0000000000000088 = 0x1418542d4;
          iVar6 = FUN_140199cd0(plVar17,uVar14,0,uVar12);
          if (iVar6 != 0) {
            uStack0000000000000088 = 0x141854305;
            FUN_144d5d2d0(&UNK_145da1e78,&UNK_14592f0b8,0xb1,&UNK_14592f440);
            uStack0000000000000088 = 0x14185430a;
            FUN_144d5cf00();
            pcVar2 = (code *)swi(3);
            (*pcVar2)();
            return;
          }
        }
        uStack0000000000000088 = 0x14185433a;
        func_0x000144f71030(*(undefined8 *)(*plVar17 + lStack0000000000000140 * 8),
                            *(undefined4 *)(unaff_RBX + 0x150));
        if (uStack00000000000000e8 != (undefined8 *)0x0) {
          LOCK();
          plVar17 = uStack00000000000000e8 + -3;
          lVar13 = *plVar17;
          *plVar17 = *plVar17 + -1;
          UNLOCK();
          if (lVar13 == 1) {
            puVar11 = uStack00000000000000e8 + -3;
            uStack00000000000000e8 = (undefined8 *)0x0;
            uStack0000000000000088 = 0x141854377;
            FUN_144d5e390(puVar11,0);
            if (uStack00000000000000e8 != (undefined8 *)0x0) {
              uStack0000000000000088 = 0x1418543b7;
              FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8);
            }
          }
          else {
            uStack00000000000000e8 = (undefined8 *)0x0;
          }
        }
        lStack0000000000000140 = lStack0000000000000140 + 1;
        iVar16 = iVar16 + 1;
      } while (iVar16 < *(int *)(unaff_RBX + 0x158));
    }
    uStack0000000000000088 = 0x141854413;
    FUN_142b47930(*(undefined8 *)(unaff_RBX + 400),unaff_RBX + 0x1a8);
  }
  return;
}


