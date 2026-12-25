
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141853ed2(longlong param_1)

{
  undefined8 *puVar1;
  ulonglong uVar2;
  code *pcVar3;
  float fVar4;
  float fVar5;
  int iVar6;
  uint uVar7;
  int iVar8;
  longlong in_RAX;
  ulonglong uVar9;
  longlong lVar10;
  undefined8 *puVar11;
  undefined8 uVar12;
  longlong lVar13;
  longlong *plVar14;
  undefined8 uVar15;
  int iVar16;
  undefined8 unaff_RBX;
  longlong lVar17;
  longlong unaff_RBP;
  undefined8 unaff_RSI;
  undefined8 unaff_RDI;
  int iVar18;
  undefined8 unaff_R12;
  undefined8 unaff_R13;
  longlong *plVar19;
  longlong unaff_R14;
  undefined8 unaff_R15;
  undefined4 unaff_XMM6_Da;
  undefined4 unaff_XMM6_Db;
  undefined4 unaff_XMM6_Dc;
  undefined4 unaff_XMM6_Dd;
  undefined4 unaff_XMM7_Da;
  undefined4 unaff_XMM7_Db;
  undefined4 unaff_XMM7_Dc;
  undefined4 unaff_XMM7_Dd;
  undefined *in_stack_00000020;
  
  *(undefined8 *)(in_RAX + -0x18) = unaff_R12;
  iVar18 = 0;
  if (0 < *(int *)(param_1 + 0x158)) {
    *(undefined8 *)(in_RAX + 0x10) = unaff_RBX;
    *(undefined8 *)(in_RAX + 0x18) = unaff_RSI;
    *(undefined8 *)(in_RAX + 0x20) = unaff_RDI;
    *(undefined8 *)(in_RAX + -0x20) = unaff_R13;
    plVar19 = (longlong *)(param_1 + 0x1b0);
    *(undefined8 *)(in_RAX + -0x28) = unaff_R15;
    *(undefined4 *)(in_RAX + -0x38) = unaff_XMM6_Da;
    *(undefined4 *)(in_RAX + -0x34) = unaff_XMM6_Db;
    *(undefined4 *)(in_RAX + -0x30) = unaff_XMM6_Dc;
    *(undefined4 *)(in_RAX + -0x2c) = unaff_XMM6_Dd;
    fVar4 = _DAT_14593704c;
    *(undefined4 *)(in_RAX + -0x48) = unaff_XMM7_Da;
    *(undefined4 *)(in_RAX + -0x44) = unaff_XMM7_Db;
    *(undefined4 *)(in_RAX + -0x40) = unaff_XMM7_Dc;
    *(undefined4 *)(in_RAX + -0x3c) = unaff_XMM7_Dd;
    fVar5 = _DAT_145d9473c;
    *(undefined8 *)(unaff_RBP + 0x67) = 0;
    do {
      iVar6 = *(int *)(unaff_R14 + 0x150);
      iVar8 = *(int *)(unaff_R14 + 0x154);
      *(undefined8 *)(unaff_RBP + 0xf) = 0;
      FUN_140020610(unaff_RBP + 0xf,(longlong)(iVar6 * iVar8));
      if ((*(longlong *)(unaff_RBP + 0xf) != 0) &&
         (*(longlong *)(*(longlong *)(unaff_RBP + 0xf) + -0x18) != 1)) {
        lVar10 = *(longlong *)(unaff_RBP + 0xf);
        if (lVar10 == 0) {
          iVar6 = FUN_140024000(unaff_RBP + 0xf,0);
        }
        else {
          uVar2 = *(ulonglong *)(lVar10 + -0x10);
          lVar17 = *(longlong *)(lVar10 + -8);
          if (*(longlong *)(lVar10 + -0x18) == 1) {
            if (*(longlong *)(unaff_RBP + 0xf) == 0) {
              uVar9 = 0;
            }
            else {
              uVar9 = *(ulonglong *)(*(longlong *)(unaff_RBP + 0xf) + -0x10);
            }
            if ((uVar9 < uVar2) && (iVar6 = FUN_14002bad0(unaff_RBP + 0xf,uVar2), iVar6 != 0))
            goto LAB_1418540dc;
            if (*(longlong *)(unaff_RBP + 0xf) == 0) {
              lVar10 = 0;
            }
            else {
              lVar10 = *(longlong *)(*(longlong *)(unaff_RBP + 0xf) + -8);
            }
            if (lVar17 != lVar10) {
              if (*(longlong *)(unaff_RBP + 0xf) == 0) {
                lVar10 = 0;
              }
              else {
                lVar10 = *(longlong *)(*(longlong *)(unaff_RBP + 0xf) + -8);
              }
              lVar13 = *(longlong *)(unaff_RBP + 0xf) + lVar17;
              FUN_1458e0bf0(lVar13,lVar13,lVar10 - lVar17);
            }
          }
          else {
            puVar11 = (undefined8 *)FUN_144d5e2b0(uVar2 + 0x18,0);
            if (puVar11 == (undefined8 *)0x0) {
              in_stack_00000020 = (undefined *)((ulonglong)in_stack_00000020 & 0xffffffffffffff00);
              FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
              iVar6 = 6;
              goto LAB_1418540d8;
            }
            puVar1 = puVar11 + 3;
            *puVar11 = 1;
            puVar11[2] = 0;
            puVar11[1] = uVar2;
            FUN_1458e0bf0(puVar1,*(undefined8 *)(unaff_RBP + 0xf),lVar17);
            lVar10 = *(longlong *)(unaff_RBP + 0xf);
            if (lVar10 == 0) {
              lVar13 = 0;
            }
            else {
              lVar13 = *(longlong *)(lVar10 + -8);
            }
            FUN_1458e0bf0((longlong)puVar1 + lVar17,lVar10 + lVar17,lVar13 - lVar17);
            uVar12 = 0;
            if (*(longlong *)(unaff_RBP + 0xf) != 0) {
              uVar12 = *(undefined8 *)(*(longlong *)(unaff_RBP + 0xf) + -8);
            }
            puVar11[2] = uVar12;
            lVar10 = *(longlong *)(unaff_RBP + 0xf);
            *(undefined8 **)(unaff_RBP + 0xf) = puVar1;
            if (lVar10 != 0) {
              plVar14 = (longlong *)(lVar10 + -0x18);
              LOCK();
              lVar10 = *plVar14;
              *plVar14 = *plVar14 + -1;
              UNLOCK();
              if (lVar10 == 1) {
                FUN_144d5e390(plVar14,0);
              }
            }
          }
          iVar6 = 0;
        }
LAB_1418540d8:
        if (iVar6 != 0) {
LAB_1418540dc:
          FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                        (ulonglong)in_stack_00000020 & 0xffffffffffffff00);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
      }
      lVar10 = *(longlong *)(unaff_RBP + 0xf);
      iVar6 = 0;
      if (0 < *(int *)(unaff_R14 + 0x154)) {
        do {
          iVar8 = *(int *)(unaff_R14 + 0x150);
          iVar16 = 0;
          if (0 < iVar8) {
            do {
              uVar7 = (iVar18 * *(int *)(unaff_R14 + 0x154) + iVar6) * iVar8 + iVar16;
              if (*(uint *)(unaff_R14 + 0x160) <= uVar7) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar7,*(uint *)(unaff_R14 + 0x160))
                ;
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              iVar8 = iVar6 * *(int *)(unaff_R14 + 0x150) + iVar16;
              iVar16 = iVar16 + 1;
              *(char *)(iVar8 + lVar10) =
                   (char)(int)(*(float *)(*(longlong *)(unaff_R14 + 0x168) + (ulonglong)uVar7 * 4) *
                               fVar4 + fVar5);
              iVar8 = *(int *)(unaff_R14 + 0x150);
            } while (iVar16 < iVar8);
          }
          iVar6 = iVar6 + 1;
        } while (iVar6 < *(int *)(unaff_R14 + 0x154));
        plVar19 = (longlong *)(unaff_R14 + 0x1b0);
      }
      lVar10 = *plVar19;
      if (iVar18 < 0) {
        lVar17 = *(longlong *)(unaff_RBP + 0x67);
LAB_141854235:
        uVar12 = 0;
        if (lVar10 != 0) {
          uVar12 = *(undefined8 *)(lVar10 + -8);
        }
        FUN_144d5d680(&UNK_145da15f8,&UNK_14592f228,0x2f,lVar17,uVar12);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if (lVar10 == 0) {
        lVar13 = 0;
      }
      else {
        lVar13 = *(longlong *)(lVar10 + -8);
      }
      lVar17 = *(longlong *)(unaff_RBP + 0x67);
      if (lVar13 <= lVar17) goto LAB_141854235;
      if ((*plVar19 != 0) && (*(longlong *)(*plVar19 + -0x18) != 1)) {
        lVar10 = *plVar19;
        if (lVar10 == 0) {
          uVar12 = 0;
          uVar15 = 0;
        }
        else {
          uVar12 = *(undefined8 *)(lVar10 + -0x10);
          uVar15 = *(undefined8 *)(lVar10 + -8);
        }
        iVar6 = FUN_140199cd0(plVar19,uVar15,0,uVar12);
        if (iVar6 != 0) {
          FUN_144d5d2d0(&UNK_145da1e78,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                        (ulonglong)in_stack_00000020 & 0xffffffffffffff00);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
      }
      in_stack_00000020 = (undefined *)CONCAT44((int)((ulonglong)in_stack_00000020 >> 0x20),2);
      func_0x000144f71030(*(undefined8 *)(*plVar19 + lVar17 * 8),*(undefined4 *)(unaff_R14 + 0x150),
                          *(undefined4 *)(unaff_R14 + 0x154),0,in_stack_00000020);
      if (*(longlong *)(unaff_RBP + 0xf) != 0) {
        LOCK();
        plVar14 = (longlong *)(*(longlong *)(unaff_RBP + 0xf) + -0x18);
        lVar10 = *plVar14;
        *plVar14 = *plVar14 + -1;
        UNLOCK();
        if (lVar10 == 1) {
          lVar10 = *(longlong *)(unaff_RBP + 0xf);
          *(undefined8 *)(unaff_RBP + 0xf) = 0;
          FUN_144d5e390(lVar10 + -0x18,0);
          if (*(longlong *)(unaff_RBP + 0xf) != 0) {
            in_stack_00000020 = &UNK_14592f530;
            FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
          }
        }
        else {
          *(undefined8 *)(unaff_RBP + 0xf) = 0;
        }
      }
      iVar18 = iVar18 + 1;
      *(longlong *)(unaff_RBP + 0x67) = lVar17 + 1;
    } while (iVar18 < *(int *)(unaff_R14 + 0x158));
  }
  FUN_142b47930(*(undefined8 *)(unaff_R14 + 400),unaff_R14 + 0x1a8);
  return;
}


