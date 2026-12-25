
void FUN_141839a77(void)

{
  uint uVar1;
  ulonglong uVar2;
  code *pcVar3;
  int iVar4;
  int iVar5;
  undefined8 *puVar6;
  int iVar7;
  int iVar8;
  ulonglong uVar9;
  longlong lVar10;
  undefined8 *puVar11;
  int *piVar12;
  undefined8 uVar13;
  longlong *plVar14;
  longlong lVar15;
  undefined8 unaff_RBX;
  int *unaff_RBP;
  undefined8 unaff_RSI;
  longlong lVar16;
  longlong lVar17;
  undefined8 unaff_RDI;
  undefined8 uVar18;
  longlong in_R11;
  undefined8 unaff_R12;
  undefined8 unaff_R13;
  undefined8 unaff_R14;
  uint *unaff_R15;
  undefined1 uStack0000000000000000;
  ulonglong in_stack_00000020;
  undefined8 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  undefined8 uStack0000000000000050;
  undefined1 uStack0000000000000058;
  undefined8 uStack0000000000000060;
  undefined1 uStack0000000000000068;
  undefined8 uStack0000000000000070;
  undefined1 uStack0000000000000078;
  
  *(undefined8 *)(in_R11 + 0x18) = unaff_RBX;
  *(undefined8 *)(in_R11 + -0x18) = unaff_RSI;
  *(undefined8 *)(in_R11 + -0x20) = unaff_RDI;
  *(undefined8 *)(in_R11 + -0x28) = unaff_R12;
  *(undefined8 *)(in_R11 + -0x30) = unaff_R13;
  *(undefined8 *)(in_R11 + -0x38) = unaff_R14;
  FUN_144e664a0(unaff_RBP + -0x1e);
  FUN_144e6d6a0(unaff_RBP + -0x1e,0xd);
  uVar1 = *unaff_R15;
  unaff_RBP[-0x20] = 0;
  unaff_RBP[-0x1f] = 0;
  uStack0000000000000070 = (undefined8 *)0x0;
  uStack0000000000000060 = (undefined8 *)0x0;
  uStack0000000000000050 = (undefined8 *)0x0;
  unaff_RBP[-0x16] = 0;
  unaff_RBP[-0x15] = 0;
  unaff_RBP[-0x1a] = 0;
  unaff_RBP[-0x19] = 0;
  FUN_14018ba20(unaff_RBP + -0x20,uVar1);
  FUN_14018ba20(&uStack0000000000000070,unaff_R15[4]);
  FUN_14018b640(&uStack0000000000000060,unaff_R15[8]);
  FUN_14018b8e0(&uStack0000000000000050,unaff_R15[0xc]);
  FUN_14018b8e0(unaff_RBP + -0x16,unaff_R15[0x10]);
  FUN_1400cb3d0(unaff_RBP + -0x1a,unaff_R15[0x14]);
  iVar8 = 6;
  if ((*(longlong *)(unaff_RBP + -0x20) != 0) &&
     (*(longlong *)(*(longlong *)(unaff_RBP + -0x20) + -0x18) != 1)) {
    lVar15 = *(longlong *)(unaff_RBP + -0x20);
    if (lVar15 == 0) {
      iVar7 = FUN_1400db8b0(unaff_RBP + -0x20,0);
    }
    else {
      uVar2 = *(ulonglong *)(lVar15 + -0x10);
      lVar10 = *(longlong *)(lVar15 + -8);
      if (*(longlong *)(lVar15 + -0x18) == 1) {
        if (*(longlong *)(unaff_RBP + -0x20) == 0) {
          uVar9 = 0;
        }
        else {
          uVar9 = *(ulonglong *)(*(longlong *)(unaff_RBP + -0x20) + -0x10);
        }
        if ((uVar9 < uVar2) && (iVar7 = FUN_1401177d0(unaff_RBP + -0x20,uVar2), iVar7 != 0))
        goto LAB_141839cd0;
        if (*(longlong *)(unaff_RBP + -0x20) == 0) {
          lVar15 = 0;
        }
        else {
          lVar15 = *(longlong *)(*(longlong *)(unaff_RBP + -0x20) + -8);
        }
        if (lVar10 != lVar15) {
          if (*(longlong *)(unaff_RBP + -0x20) == 0) {
            lVar15 = 0;
          }
          else {
            lVar15 = *(longlong *)(*(longlong *)(unaff_RBP + -0x20) + -8);
          }
          lVar17 = *(longlong *)(unaff_RBP + -0x20) + lVar10 * 0xc;
          FUN_1458e0bf0(lVar17,lVar17,(lVar15 - lVar10) * 0xc);
        }
      }
      else {
        puVar11 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
        if (puVar11 == (undefined8 *)0x0) {
          in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
          iVar7 = 6;
          goto LAB_141839ccc;
        }
        puVar6 = puVar11 + 3;
        *puVar11 = 1;
        puVar11[2] = 0;
        puVar11[1] = uVar2;
        lVar16 = lVar10 * 0xc;
        FUN_1458e0bf0(puVar6,*(undefined8 *)(unaff_RBP + -0x20),lVar16);
        lVar15 = *(longlong *)(unaff_RBP + -0x20);
        lVar17 = 0;
        if (lVar15 != 0) {
          lVar17 = *(longlong *)(lVar15 + -8);
        }
        FUN_1458e0bf0(lVar16 + (longlong)puVar6,lVar16 + lVar15,(lVar17 - lVar10) * 0xc);
        if (*(longlong *)(unaff_RBP + -0x20) == 0) {
          uVar18 = 0;
        }
        else {
          uVar18 = *(undefined8 *)(*(longlong *)(unaff_RBP + -0x20) + -8);
        }
        puVar11[2] = uVar18;
        lVar15 = *(longlong *)(unaff_RBP + -0x20);
        *(undefined8 **)(unaff_RBP + -0x20) = puVar6;
        if (lVar15 != 0) {
          plVar14 = (longlong *)(lVar15 + -0x18);
          LOCK();
          lVar15 = *plVar14;
          *plVar14 = *plVar14 + -1;
          UNLOCK();
          if (lVar15 == 1) {
            FUN_144d5e390(plVar14,0);
          }
        }
      }
      iVar7 = 0;
    }
LAB_141839ccc:
    if (iVar7 != 0) {
LAB_141839cd0:
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                    in_stack_00000020 & 0xffffffffffffff00);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(*(undefined8 *)(unaff_RBP + -0x20),*(undefined8 *)(unaff_R15 + 2),
                (ulonglong)*unaff_R15 * 0xc);
  if ((uStack0000000000000070 != (undefined8 *)0x0) && (uStack0000000000000070[-3] != 1)) {
    if (uStack0000000000000070 == (undefined8 *)0x0) {
      iVar7 = FUN_1400db8b0(&uStack0000000000000070,0);
    }
    else {
      uVar2 = uStack0000000000000070[-2];
      lVar15 = uStack0000000000000070[-1];
      if (uStack0000000000000070[-3] == 1) {
        if (uStack0000000000000070 == (undefined8 *)0x0) {
          uVar9 = 0;
        }
        else {
          uVar9 = uStack0000000000000070[-2];
        }
        if ((uVar9 < uVar2) && (iVar7 = FUN_1401177d0(&uStack0000000000000070,uVar2), iVar7 != 0))
        goto LAB_141839edb;
        if (uStack0000000000000070 == (undefined8 *)0x0) {
          lVar10 = 0;
        }
        else {
          lVar10 = uStack0000000000000070[-1];
        }
        puVar6 = uStack0000000000000070;
        if (lVar15 != lVar10) {
          if (uStack0000000000000070 == (undefined8 *)0x0) {
            lVar10 = 0;
          }
          else {
            lVar10 = uStack0000000000000070[-1];
          }
          lVar17 = (longlong)uStack0000000000000070 + lVar15 * 0xc;
          FUN_1458e0bf0(lVar17,lVar17,(lVar10 - lVar15) * 0xc);
          puVar6 = uStack0000000000000070;
        }
      }
      else {
        puVar11 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
        if (puVar11 == (undefined8 *)0x0) {
          in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
          iVar7 = 6;
          goto LAB_141839ed7;
        }
        puVar6 = puVar11 + 3;
        *puVar11 = 1;
        puVar11[2] = 0;
        puVar11[1] = uVar2;
        lVar17 = lVar15 * 0xc;
        FUN_1458e0bf0(puVar6,uStack0000000000000070,lVar17);
        lVar10 = 0;
        if (uStack0000000000000070 != (undefined8 *)0x0) {
          lVar10 = uStack0000000000000070[-1];
        }
        FUN_1458e0bf0((longlong)puVar6 + lVar17,(longlong)uStack0000000000000070 + lVar17,
                      (lVar10 - lVar15) * 0xc);
        if (uStack0000000000000070 == (undefined8 *)0x0) {
          uVar18 = 0;
        }
        else {
          uVar18 = uStack0000000000000070[-1];
        }
        puVar11[2] = uVar18;
        if (uStack0000000000000070 != (undefined8 *)0x0) {
          plVar14 = uStack0000000000000070 + -3;
          LOCK();
          lVar15 = *plVar14;
          *plVar14 = *plVar14 + -1;
          UNLOCK();
          if (lVar15 == 1) {
            uStack0000000000000070 = puVar6;
            FUN_144d5e390(plVar14,0);
            puVar6 = uStack0000000000000070;
          }
        }
      }
      uStack0000000000000070 = puVar6;
      iVar7 = 0;
    }
LAB_141839ed7:
    if (iVar7 != 0) {
LAB_141839edb:
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                    in_stack_00000020 & 0xffffffffffffff00);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(uStack0000000000000070,*(undefined8 *)(unaff_R15 + 6),(ulonglong)unaff_R15[4] * 0xc)
  ;
  if ((uStack0000000000000060 != (undefined8 *)0x0) && (uStack0000000000000060[-3] != 1)) {
    if (uStack0000000000000060 == (undefined8 *)0x0) {
      iVar7 = FUN_1400db550(&uStack0000000000000060,0);
    }
    else {
      uVar2 = uStack0000000000000060[-2];
      lVar15 = uStack0000000000000060[-1];
      if (uStack0000000000000060[-3] == 1) {
        if (uStack0000000000000060 == (undefined8 *)0x0) {
          uVar9 = 0;
        }
        else {
          uVar9 = uStack0000000000000060[-2];
        }
        if ((uVar9 < uVar2) && (iVar7 = FUN_1401176c0(&uStack0000000000000060,uVar2), iVar7 != 0))
        goto LAB_14183a0dd;
        if (uStack0000000000000060 == (undefined8 *)0x0) {
          lVar10 = 0;
        }
        else {
          lVar10 = uStack0000000000000060[-1];
        }
        puVar6 = uStack0000000000000060;
        if (lVar15 != lVar10) {
          if (uStack0000000000000060 == (undefined8 *)0x0) {
            lVar10 = 0;
          }
          else {
            lVar10 = uStack0000000000000060[-1];
          }
          FUN_1458e0bf0(uStack0000000000000060 + lVar15 * 2,uStack0000000000000060 + lVar15 * 2,
                        (lVar10 - lVar15) * 0x10);
          puVar6 = uStack0000000000000060;
        }
      }
      else {
        puVar11 = (undefined8 *)FUN_144d5e2b0(uVar2 * 0x10 + 0x18,0);
        if (puVar11 == (undefined8 *)0x0) {
          in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
          FUN_144d5d2d0(&UNK_145d941d8,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
          iVar7 = 6;
          goto LAB_14183a0d9;
        }
        puVar6 = puVar11 + 3;
        *puVar11 = 1;
        puVar11[2] = 0;
        puVar11[1] = uVar2;
        FUN_1458e0bf0(puVar6,uStack0000000000000060,lVar15 * 0x10);
        lVar10 = 0;
        if (uStack0000000000000060 != (undefined8 *)0x0) {
          lVar10 = uStack0000000000000060[-1];
        }
        FUN_1458e0bf0(puVar6 + lVar15 * 2,uStack0000000000000060 + lVar15 * 2,
                      (lVar10 - lVar15) * 0x10);
        if (uStack0000000000000060 == (undefined8 *)0x0) {
          uVar18 = 0;
        }
        else {
          uVar18 = uStack0000000000000060[-1];
        }
        puVar11[2] = uVar18;
        if (uStack0000000000000060 != (undefined8 *)0x0) {
          plVar14 = uStack0000000000000060 + -3;
          LOCK();
          lVar15 = *plVar14;
          *plVar14 = *plVar14 + -1;
          UNLOCK();
          if (lVar15 == 1) {
            uStack0000000000000060 = puVar6;
            FUN_144d5e390(plVar14,0);
            puVar6 = uStack0000000000000060;
          }
        }
      }
      uStack0000000000000060 = puVar6;
      iVar7 = 0;
    }
LAB_14183a0d9:
    if (iVar7 != 0) {
LAB_14183a0dd:
      FUN_144d5d2d0(&UNK_145da2230,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                    in_stack_00000020 & 0xffffffffffffff00);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(uStack0000000000000060,*(undefined8 *)(unaff_R15 + 10),(ulonglong)unaff_R15[8] << 4)
  ;
  if ((uStack0000000000000050 == (undefined8 *)0x0) || (uStack0000000000000050[-3] == 1))
  goto LAB_14183a309;
  if (uStack0000000000000050 == (undefined8 *)0x0) {
    iVar8 = FUN_14018e150(&uStack0000000000000050,0);
  }
  else {
    uVar2 = uStack0000000000000050[-2];
    lVar15 = uStack0000000000000050[-1];
    if (uStack0000000000000050[-3] == 1) {
      if (uStack0000000000000050 == (undefined8 *)0x0) {
        uVar9 = 0;
      }
      else {
        uVar9 = uStack0000000000000050[-2];
      }
      if ((uVar2 <= uVar9) || (iVar8 = FUN_1401aa330(&uStack0000000000000050,uVar2), iVar8 == 0)) {
        if (uStack0000000000000050 == (undefined8 *)0x0) {
          lVar10 = 0;
        }
        else {
          lVar10 = uStack0000000000000050[-1];
        }
        puVar6 = uStack0000000000000050;
        if (lVar15 != lVar10) {
          if (uStack0000000000000050 == (undefined8 *)0x0) {
            lVar10 = 0;
          }
          else {
            lVar10 = uStack0000000000000050[-1];
          }
          FUN_1458e0bf0(uStack0000000000000050 + lVar15,uStack0000000000000050 + lVar15,
                        (lVar10 - lVar15) * 8);
          puVar6 = uStack0000000000000050;
        }
LAB_14183a2d3:
        uStack0000000000000050 = puVar6;
        iVar8 = 0;
      }
    }
    else {
      puVar11 = (undefined8 *)FUN_144d5e2b0(uVar2 * 8 + 0x18,0);
      if (puVar11 != (undefined8 *)0x0) {
        puVar6 = puVar11 + 3;
        *puVar11 = 1;
        puVar11[2] = 0;
        puVar11[1] = uVar2;
        FUN_1458e0bf0(puVar6,uStack0000000000000050,lVar15 * 8);
        lVar10 = 0;
        if (uStack0000000000000050 != (undefined8 *)0x0) {
          lVar10 = uStack0000000000000050[-1];
        }
        FUN_1458e0bf0(puVar6 + lVar15,uStack0000000000000050 + lVar15,(lVar10 - lVar15) * 8);
        if (uStack0000000000000050 == (undefined8 *)0x0) {
          uVar18 = 0;
        }
        else {
          uVar18 = uStack0000000000000050[-1];
        }
        puVar11[2] = uVar18;
        if (uStack0000000000000050 != (undefined8 *)0x0) {
          plVar14 = uStack0000000000000050 + -3;
          LOCK();
          lVar15 = *plVar14;
          *plVar14 = *plVar14 + -1;
          UNLOCK();
          if (lVar15 == 1) {
            uStack0000000000000050 = puVar6;
            FUN_144d5e390(plVar14,0);
            puVar6 = uStack0000000000000050;
          }
        }
        goto LAB_14183a2d3;
      }
      in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
      FUN_144d5d2d0(&UNK_145da2480,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
    }
  }
  if (iVar8 != 0) {
    FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                  in_stack_00000020 & 0xffffffffffffff00);
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
LAB_14183a309:
  FUN_1458e0bf0(uStack0000000000000050,*(undefined8 *)(unaff_R15 + 0xe),
                (ulonglong)unaff_R15[0xc] << 3);
  uVar18 = 0;
  if (*(longlong *)(unaff_RBP + -0x16) != 0) {
    if (*(longlong *)(*(longlong *)(unaff_RBP + -0x16) + -0x18) != 1) {
      lVar15 = *(longlong *)(unaff_RBP + -0x16);
      uVar18 = 0;
      if (lVar15 == 0) {
        uVar13 = 0;
      }
      else {
        uVar18 = *(undefined8 *)(lVar15 + -0x10);
        uVar13 = *(undefined8 *)(lVar15 + -8);
      }
      iVar8 = FUN_1401983a0(unaff_RBP + -0x16,uVar13,0,uVar18);
      if (iVar8 != 0) {
        FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                      in_stack_00000020 & 0xffffffffffffff00);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    uVar18 = *(undefined8 *)(unaff_RBP + -0x16);
  }
  FUN_1458e0bf0(uVar18,*(undefined8 *)(unaff_R15 + 0x12),(ulonglong)unaff_R15[0x10] << 3);
  uVar18 = 0;
  if (*(longlong *)(unaff_RBP + -0x1a) != 0) {
    if (*(longlong *)(*(longlong *)(unaff_RBP + -0x1a) + -0x18) != 1) {
      lVar15 = *(longlong *)(unaff_RBP + -0x1a);
      uVar18 = 0;
      if (lVar15 == 0) {
        uVar13 = 0;
      }
      else {
        uVar18 = *(undefined8 *)(lVar15 + -0x10);
        uVar13 = *(undefined8 *)(lVar15 + -8);
      }
      iVar8 = FUN_140051f60(unaff_RBP + -0x1a,uVar13,0,uVar18);
      if (iVar8 != 0) {
        FUN_144d5d2d0(&UNK_145d93cd8,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                      in_stack_00000020 & 0xffffffffffffff00);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    uVar18 = *(undefined8 *)(unaff_RBP + -0x1a);
  }
  FUN_1458e0bf0(uVar18,*(undefined8 *)(unaff_R15 + 0x16),(ulonglong)unaff_R15[0x14] << 2);
  FUN_144db3bd0(unaff_RBP + -0xe,&uStack0000000000000078);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1e,0);
  if (piVar12 == unaff_RBP + -0xe) {
    iVar8 = unaff_RBP[-0xe];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[-0xe];
    iVar8 = 0;
    iVar7 = unaff_RBP[-0xb];
    iVar4 = unaff_RBP[-10];
    iVar5 = unaff_RBP[-9];
    piVar12[2] = unaff_RBP[-0xc];
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[-0xe] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + -0xe);
  }
  FUN_144db3bd0(unaff_RBP + -8,&uStack0000000000000068);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1e,1);
  if (piVar12 == unaff_RBP + -8) {
    iVar8 = unaff_RBP[-8];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[-8];
    iVar8 = 0;
    iVar7 = unaff_RBP[-5];
    iVar4 = unaff_RBP[-4];
    iVar5 = unaff_RBP[-3];
    piVar12[2] = unaff_RBP[-6];
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[-8] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + -8);
  }
  FUN_144db34c0(unaff_RBP + -2,&uStack0000000000000058);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1e,3);
  if (piVar12 == unaff_RBP + -2) {
    iVar8 = unaff_RBP[-2];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[-2];
    iVar8 = 0;
    iVar7 = unaff_RBP[1];
    iVar4 = unaff_RBP[2];
    iVar5 = unaff_RBP[3];
    piVar12[2] = *unaff_RBP;
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[-2] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + -2);
  }
  FUN_144db3b10(unaff_RBP + 4,&uStack0000000000000048);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1e,4);
  if (piVar12 == unaff_RBP + 4) {
    iVar8 = unaff_RBP[4];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[4];
    iVar8 = 0;
    iVar7 = unaff_RBP[7];
    iVar4 = unaff_RBP[8];
    iVar5 = unaff_RBP[9];
    piVar12[2] = unaff_RBP[6];
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[4] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + 4);
  }
  FUN_144db3b10(unaff_RBP + 10,unaff_RBP + -0x18);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1e,5);
  if (piVar12 == unaff_RBP + 10) {
    iVar8 = unaff_RBP[10];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[10];
    iVar8 = 0;
    iVar7 = unaff_RBP[0xd];
    iVar4 = unaff_RBP[0xe];
    iVar5 = unaff_RBP[0xf];
    piVar12[2] = unaff_RBP[0xc];
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[10] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + 10);
  }
  FUN_144db3280(unaff_RBP + 0x10,unaff_RBP + -0x1c);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1e,0xc);
  if (piVar12 == unaff_RBP + 0x10) {
    iVar8 = unaff_RBP[0x10];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[0x10];
    iVar8 = 0;
    iVar7 = unaff_RBP[0x13];
    iVar4 = unaff_RBP[0x14];
    iVar5 = unaff_RBP[0x15];
    piVar12[2] = unaff_RBP[0x12];
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[0x10] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + 0x10);
  }
  puVar11 = uStack0000000000000040;
  uVar18 = *uStack0000000000000040;
  uVar13 = FUN_144d88c40(unaff_RBP + -0x10);
  FUN_144e664a0(&uStack0000000000000040);
  unaff_RBP[0x16] = 0;
  unaff_RBP[0x18] = 0;
  unaff_RBP[0x19] = 0;
  unaff_RBP[0x1a] = 0;
  unaff_RBP[0x1b] = 0;
  FUN_144e6e7b0(&uStack0000000000000040,0x1c,0x1495d1d28,unaff_RBP + 0x16);
  if ((&UNK_14592c548)[unaff_RBP[0x16]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x16);
  }
  FUN_142ff47b0(uVar18,3,unaff_RBP + -0x1e,&uStack0000000000000040,uVar13);
  func_0x000144e66510(&uStack0000000000000040);
  func_0x000144d88d50(unaff_RBP + -0x10);
  lVar15 = *(longlong *)(unaff_RBP + -0x14);
  uVar18 = *puVar11;
  uStack0000000000000040 = (undefined8 *)0x0;
  if (lVar15 == 0) {
    unaff_RBP[-0x12] = 0;
    unaff_RBP[-0x11] = 0;
  }
  else {
    uVar13 = FUN_1458e1830(lVar15);
    *(undefined8 *)(unaff_RBP + -0x12) = uVar13;
  }
  *(longlong *)(unaff_RBP + -0x14) = lVar15;
  FUN_144d66330(&uStack0000000000000040,unaff_RBP + -0x14);
  iVar8 = (**(code **)(*(longlong *)*puVar11 + 0x1c8))();
  FUN_143011000(uVar18,iVar8 + -1,&uStack0000000000000040);
  if (uStack0000000000000040 != (undefined8 *)0x0) {
    LOCK();
    plVar14 = (longlong *)((longlong)uStack0000000000000040 + -0x18);
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      lVar15 = (longlong)uStack0000000000000040 + -0x18;
      uStack0000000000000040 = (undefined8 *)0x0;
      FUN_144d5e390(lVar15,0);
      if (uStack0000000000000040 != (undefined8 *)0x0) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  if (*(longlong *)(unaff_RBP + -0x1a) != 0) {
    LOCK();
    plVar14 = (longlong *)(*(longlong *)(unaff_RBP + -0x1a) + -0x18);
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      lVar15 = *(longlong *)(unaff_RBP + -0x1a);
      unaff_RBP[-0x1a] = 0;
      unaff_RBP[-0x19] = 0;
      FUN_144d5e390(lVar15 + -0x18,0);
      if (*(longlong *)(unaff_RBP + -0x1a) != 0) {
        FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      unaff_RBP[-0x1a] = 0;
      unaff_RBP[-0x19] = 0;
    }
  }
  if (*(longlong *)(unaff_RBP + -0x16) != 0) {
    LOCK();
    plVar14 = (longlong *)(*(longlong *)(unaff_RBP + -0x16) + -0x18);
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      lVar15 = *(longlong *)(unaff_RBP + -0x16);
      unaff_RBP[-0x16] = 0;
      unaff_RBP[-0x15] = 0;
      FUN_144d5e390(lVar15 + -0x18,0);
      if (*(longlong *)(unaff_RBP + -0x16) != 0) {
        FUN_144d5cf20(&UNK_145935a28,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      unaff_RBP[-0x16] = 0;
      unaff_RBP[-0x15] = 0;
    }
  }
  if (uStack0000000000000050 != (undefined8 *)0x0) {
    LOCK();
    plVar14 = uStack0000000000000050 + -3;
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      puVar11 = uStack0000000000000050 + -3;
      uStack0000000000000050 = (undefined8 *)0x0;
      FUN_144d5e390(puVar11,0);
      if (uStack0000000000000050 != (undefined8 *)0x0) {
        FUN_144d5cf20(&UNK_145935a28,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      uStack0000000000000050 = (undefined8 *)0x0;
    }
  }
  if (uStack0000000000000060 != (undefined8 *)0x0) {
    LOCK();
    plVar14 = uStack0000000000000060 + -3;
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      puVar11 = uStack0000000000000060 + -3;
      uStack0000000000000060 = (undefined8 *)0x0;
      FUN_144d5e390(puVar11,0);
      if (uStack0000000000000060 != (undefined8 *)0x0) {
        FUN_144d5cf20(&UNK_145d92668,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      uStack0000000000000060 = (undefined8 *)0x0;
    }
  }
  if (uStack0000000000000070 != (undefined8 *)0x0) {
    LOCK();
    plVar14 = uStack0000000000000070 + -3;
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      puVar11 = uStack0000000000000070 + -3;
      uStack0000000000000070 = (undefined8 *)0x0;
      FUN_144d5e390(puVar11,0);
      if (uStack0000000000000070 != (undefined8 *)0x0) {
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      uStack0000000000000070 = (undefined8 *)0x0;
    }
  }
  if (*(longlong *)(unaff_RBP + -0x20) != 0) {
    LOCK();
    plVar14 = (longlong *)(*(longlong *)(unaff_RBP + -0x20) + -0x18);
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      lVar15 = *(longlong *)(unaff_RBP + -0x20);
      unaff_RBP[-0x20] = 0;
      unaff_RBP[-0x1f] = 0;
      FUN_144d5e390(lVar15 + -0x18,0);
      if (*(longlong *)(unaff_RBP + -0x20) != 0) {
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      unaff_RBP[-0x20] = 0;
      unaff_RBP[-0x1f] = 0;
    }
  }
  func_0x000144e66510(unaff_RBP + -0x1e);
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x1c) ^ (ulonglong)&uStack0000000000000000);
  return;
}


