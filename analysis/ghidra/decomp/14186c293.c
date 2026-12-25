
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_14186c293(void)

{
  undefined8 *puVar1;
  float fVar2;
  int *piVar3;
  ulonglong uVar4;
  longlong lVar5;
  code *pcVar6;
  undefined4 uVar7;
  int iVar8;
  int iVar9;
  longlong in_RAX;
  ulonglong uVar10;
  longlong lVar11;
  undefined8 *puVar12;
  undefined8 uVar13;
  longlong lVar14;
  longlong *plVar15;
  int iVar16;
  longlong unaff_RBP;
  int iVar17;
  int *unaff_RDI;
  int in_R9D;
  int in_R10D;
  undefined8 unaff_R13;
  int iVar18;
  undefined8 unaff_R14;
  int *unaff_R15;
  float fVar19;
  undefined4 uVar20;
  ulonglong in_stack_00000020;
  
  *(undefined8 *)(in_RAX + -0x38) = unaff_R13;
  *(undefined8 *)(in_RAX + -0x40) = unaff_R14;
  lVar11 = *(longlong *)(*(longlong *)(unaff_RBP + 0x77) + 8);
  *(longlong *)(unaff_RBP + -0x39) = lVar11;
  if (lVar11 == 0) {
    *(undefined8 *)(unaff_RBP + 0x6f) = 0;
  }
  else {
    *(undefined8 *)(unaff_RBP + 0x6f) = *(undefined8 *)(lVar11 + -8);
  }
  piVar3 = *(int **)(unaff_RBP + 0x7f);
  *(undefined8 *)(unaff_RBP + -0x29) = 0;
  *(longlong *)(unaff_RBP + -0x41) = (longlong)(piVar3[1] * *piVar3);
  FUN_140020610(unaff_RBP + -0x29,(longlong)(in_R10D * in_R9D * 2) << 2);
  if ((*(longlong *)(unaff_RBP + -0x29) == 0) ||
     (*(longlong *)(*(longlong *)(unaff_RBP + -0x29) + -0x18) == 1)) goto LAB_14186c4bc;
  lVar11 = *(longlong *)(unaff_RBP + -0x29);
  if (lVar11 == 0) {
    iVar8 = FUN_140024000(unaff_RBP + -0x29,0);
  }
  else {
    uVar4 = *(ulonglong *)(lVar11 + -0x10);
    lVar5 = *(longlong *)(lVar11 + -8);
    if (*(longlong *)(lVar11 + -0x18) == 1) {
      if (*(longlong *)(unaff_RBP + -0x29) == 0) {
        uVar10 = 0;
      }
      else {
        uVar10 = *(ulonglong *)(*(longlong *)(unaff_RBP + -0x29) + -0x10);
      }
      if ((uVar10 < uVar4) && (iVar8 = FUN_14002bad0(unaff_RBP + -0x29,uVar4), iVar8 != 0))
      goto LAB_14186c488;
      if (*(longlong *)(unaff_RBP + -0x29) == 0) {
        lVar11 = 0;
      }
      else {
        lVar11 = *(longlong *)(*(longlong *)(unaff_RBP + -0x29) + -8);
      }
      if (lVar5 != lVar11) {
        if (*(longlong *)(unaff_RBP + -0x29) == 0) {
          lVar11 = 0;
        }
        else {
          lVar11 = *(longlong *)(*(longlong *)(unaff_RBP + -0x29) + -8);
        }
        lVar14 = *(longlong *)(unaff_RBP + -0x29) + lVar5;
        FUN_1458e0bf0(lVar14,lVar14,lVar11 - lVar5);
      }
    }
    else {
      puVar12 = (undefined8 *)FUN_144d5e2b0(uVar4 + 0x18,0);
      if (puVar12 == (undefined8 *)0x0) {
        in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
        FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
        iVar8 = 6;
        goto LAB_14186c484;
      }
      puVar1 = puVar12 + 3;
      *puVar12 = 1;
      puVar12[2] = 0;
      puVar12[1] = uVar4;
      FUN_1458e0bf0(puVar1,*(undefined8 *)(unaff_RBP + -0x29),lVar5);
      lVar11 = *(longlong *)(unaff_RBP + -0x29);
      lVar14 = 0;
      if (lVar11 != 0) {
        lVar14 = *(longlong *)(lVar11 + -8);
      }
      FUN_1458e0bf0((longlong)puVar1 + lVar5,lVar11 + lVar5,lVar14 - lVar5);
      if (*(longlong *)(unaff_RBP + -0x29) == 0) {
        uVar13 = 0;
      }
      else {
        uVar13 = *(undefined8 *)(*(longlong *)(unaff_RBP + -0x29) + -8);
      }
      puVar12[2] = uVar13;
      lVar11 = *(longlong *)(unaff_RBP + -0x29);
      *(undefined8 **)(unaff_RBP + -0x29) = puVar1;
      if (lVar11 != 0) {
        plVar15 = (longlong *)(lVar11 + -0x18);
        LOCK();
        lVar11 = *plVar15;
        *plVar15 = *plVar15 + -1;
        UNLOCK();
        if (lVar11 == 1) {
          FUN_144d5e390(plVar15,0);
        }
      }
    }
    iVar8 = 0;
  }
LAB_14186c484:
  if (iVar8 != 0) {
LAB_14186c488:
    FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                  in_stack_00000020 & 0xffffffffffffff00);
    FUN_144d5cf00();
    pcVar6 = (code *)swi(3);
    uVar13 = (*pcVar6)();
    return uVar13;
  }
  unaff_RDI = *(int **)(unaff_RBP + 0x67);
LAB_14186c4bc:
  uVar20 = (undefined4)(in_stack_00000020 >> 0x20);
  iVar18 = 0;
  iVar8 = unaff_R15[1];
  *(undefined8 *)(unaff_RBP + -0x49) = *(undefined8 *)(unaff_RBP + -0x29);
  uVar7 = _DAT_145937014;
  if (0 < iVar8) {
    do {
      iVar8 = 0;
      if (0 < *unaff_R15) {
        lVar11 = *(longlong *)(unaff_RBP + -0x49);
        do {
          iVar16 = *unaff_RDI + iVar8;
          iVar17 = unaff_RDI[1] + iVar18;
          iVar9 = FUN_141871ae0(*(undefined8 *)(unaff_RBP + 0x57),iVar16,iVar17);
          uVar20 = 0;
          fVar19 = (float)(iVar9 + 1);
          if (*(longlong *)(unaff_RBP + -0x41) <= *(longlong *)(unaff_RBP + 0x6f)) {
            if (-1 < iVar16) {
              if (-1 < iVar17) {
                if (iVar16 < *piVar3) {
                  if (iVar17 < piVar3[1]) {
                    fVar2 = *(float *)(*(longlong *)(unaff_RBP + -0x39) +
                                      (longlong)(*piVar3 * iVar17 + iVar16) * 4);
                    if (0.0 <= fVar2) {
                      if (fVar19 < fVar2) {
                        uVar20 = uVar7;
                        fVar19 = fVar2;
                      }
                    }
                  }
                }
              }
            }
          }
          unaff_RDI = *(int **)(unaff_RBP + 0x67);
          *(float *)(lVar11 + (longlong)((iVar18 * *unaff_R15 + iVar8) * 2) * 4) = fVar19;
          iVar9 = iVar18 * *unaff_R15 + iVar8;
          iVar8 = iVar8 + 1;
          *(undefined4 *)(lVar11 + 4 + (longlong)(iVar9 * 2) * 4) = uVar20;
        } while (iVar8 < *unaff_R15);
      }
      uVar20 = (undefined4)(in_stack_00000020 >> 0x20);
      iVar8 = unaff_R15[1];
      iVar18 = iVar18 + 1;
      unaff_RDI = *(int **)(unaff_RBP + 0x67);
    } while (iVar18 < iVar8);
  }
  uVar13 = *(undefined8 *)(unaff_RBP + 0x5f);
  FUN_144f59990(uVar13,*unaff_R15,iVar8,0,CONCAT44(uVar20,9));
  if (*(longlong *)(unaff_RBP + -0x29) != 0) {
    LOCK();
    plVar15 = (longlong *)(*(longlong *)(unaff_RBP + -0x29) + -0x18);
    lVar11 = *plVar15;
    *plVar15 = *plVar15 + -1;
    UNLOCK();
    if (lVar11 == 1) {
      lVar11 = *(longlong *)(unaff_RBP + -0x29);
      *(undefined8 *)(unaff_RBP + -0x29) = 0;
      FUN_144d5e390(lVar11 + -0x18,0);
      if (*(longlong *)(unaff_RBP + -0x29) != 0) {
        FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  return uVar13;
}


