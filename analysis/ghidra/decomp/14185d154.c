
/* WARNING: Removing unreachable block (ram,0x00014185dfef) */
/* WARNING: Removing unreachable block (ram,0x00014185d864) */
/* WARNING: Removing unreachable block (ram,0x00014185d814) */
/* WARNING: Removing unreachable block (ram,0x00014185d645) */
/* WARNING: Removing unreachable block (ram,0x00014185d458) */
/* WARNING: Removing unreachable block (ram,0x00014185d40b) */
/* WARNING: Removing unreachable block (ram,0x00014185d43a) */
/* WARNING: Removing unreachable block (ram,0x00014185d616) */
/* WARNING: Removing unreachable block (ram,0x00014185d663) */
/* WARNING: Removing unreachable block (ram,0x00014185d846) */
/* WARNING: Removing unreachable block (ram,0x00014185df86) */
/* WARNING: Removing unreachable block (ram,0x00014185e058) */

void FUN_14185d154(void)

{
  uint uVar1;
  code *pcVar2;
  int iVar3;
  int iVar4;
  int iVar5;
  undefined8 *puVar6;
  undefined8 *puVar7;
  undefined8 *puVar8;
  longlong lVar9;
  undefined8 *puVar10;
  undefined8 *puVar11;
  undefined8 uVar12;
  int *piVar13;
  undefined8 uVar14;
  longlong *plVar15;
  char cVar16;
  int iVar17;
  undefined8 *unaff_RBX;
  int *unaff_RBP;
  longlong lVar18;
  longlong in_R11;
  uint *unaff_R12;
  undefined8 unaff_R15;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  undefined1 uStack0000000000000058;
  undefined8 *puVar19;
  undefined1 uStack0000000000000068;
  undefined1 uStack0000000000000078;
  
  *(undefined8 *)(in_R11 + -0x38) = unaff_R15;
  *(undefined8 **)(unaff_RBP + -0x1c) = unaff_RBX;
  FUN_14018ba20();
  FUN_14018ba20((longlong)register0x00000020 + 0x70,unaff_R12[4]);
  FUN_14018b8e0((longlong)register0x00000020 + 0x60,unaff_R12[8]);
  FUN_1400cb3d0((longlong)register0x00000020 + 0x50,unaff_R12[0x14]);
  iVar5 = 6;
  cVar16 = (char)unaff_RBX;
  iVar17 = (int)unaff_RBX;
  if ((*(longlong *)(unaff_RBP + -0x1c) != 0) &&
     (*(longlong *)(*(longlong *)(unaff_RBP + -0x1c) + -0x18) != 1)) {
    lVar9 = *(longlong *)(unaff_RBP + -0x1c);
    if (lVar9 == 0) {
      iVar4 = FUN_1400db8b0(unaff_RBP + -0x1c,(ulonglong)unaff_RBX & 0xffffffff);
    }
    else {
      puVar7 = *(undefined8 **)(lVar9 + -0x10);
      puVar19 = *(undefined8 **)(lVar9 + -8);
      if (*(longlong *)(lVar9 + -0x18) == 1) {
        if (*(undefined8 **)(unaff_RBP + -0x1c) == unaff_RBX) {
          puVar6 = unaff_RBX;
        }
        else {
          puVar6 = *(undefined8 **)(*(longlong *)(unaff_RBP + -0x1c) + -0x10);
        }
        if ((puVar6 < puVar7) && (iVar4 = FUN_1401177d0(unaff_RBP + -0x1c,puVar7), iVar4 != 0))
        goto LAB_14185d35a;
        if (*(undefined8 **)(unaff_RBP + -0x1c) == unaff_RBX) {
          puVar7 = unaff_RBX;
        }
        else {
          puVar7 = *(undefined8 **)(*(longlong *)(unaff_RBP + -0x1c) + -8);
        }
        if (puVar19 != puVar7) {
          if (*(undefined8 **)(unaff_RBP + -0x1c) == unaff_RBX) {
            puVar7 = unaff_RBX;
          }
          else {
            puVar7 = *(undefined8 **)(*(longlong *)(unaff_RBP + -0x1c) + -8);
          }
          lVar9 = *(longlong *)(unaff_RBP + -0x1c) + (longlong)puVar19 * 0xc;
          FUN_1458e0bf0(lVar9,lVar9,((longlong)puVar7 - (longlong)puVar19) * 0xc);
        }
      }
      else {
        puVar6 = (undefined8 *)FUN_144d5e2b0(((longlong)puVar7 + 2) * 0xc,0);
        if (puVar6 == (undefined8 *)0x0) {
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,
                        (ulonglong)unaff_RBX & 0xff);
          iVar4 = 6;
          goto LAB_14185d356;
        }
        puVar8 = puVar6 + 3;
        *puVar6 = 1;
        puVar6[2] = unaff_RBX;
        puVar6[1] = puVar7;
        lVar18 = (longlong)puVar19 * 0xc;
        FUN_1458e0bf0(puVar8,*(undefined8 *)(unaff_RBP + -0x1c),lVar18);
        lVar9 = *(longlong *)(unaff_RBP + -0x1c);
        puVar7 = unaff_RBX;
        if (lVar9 != 0) {
          puVar7 = *(undefined8 **)(lVar9 + -8);
        }
        FUN_1458e0bf0(lVar18 + (longlong)puVar8,lVar18 + lVar9,
                      ((longlong)puVar7 - (longlong)puVar19) * 0xc);
        if (*(longlong *)(unaff_RBP + -0x1c) == 0) {
          puVar7 = unaff_RBX;
        }
        else {
          puVar7 = *(undefined8 **)(*(longlong *)(unaff_RBP + -0x1c) + -8);
        }
        puVar6[2] = puVar7;
        lVar9 = *(longlong *)(unaff_RBP + -0x1c);
        *(undefined8 **)(unaff_RBP + -0x1c) = puVar8;
        if (lVar9 != 0) {
          plVar15 = (longlong *)(lVar9 + -0x18);
          LOCK();
          lVar9 = *plVar15;
          *plVar15 = *plVar15 + -1;
          UNLOCK();
          if (lVar9 == 1) {
            FUN_144d5e390(plVar15,0);
          }
        }
      }
      iVar4 = iVar17;
    }
LAB_14185d356:
    if (iVar4 != 0) {
LAB_14185d35a:
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,(ulonglong)unaff_RBX & 0xff);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
  }
  FUN_1458e0bf0(*(undefined8 *)(unaff_RBP + -0x1c),*(undefined8 *)(unaff_R12 + 2),
                (ulonglong)*unaff_R12 * 0xc);
  puVar7 = unaff_RBX;
  if ((unaff_RBX != (undefined8 *)0x0) && (unaff_RBX[-3] != 1)) {
    if (unaff_RBX == (undefined8 *)0x0) {
      iVar4 = FUN_1400db8b0((longlong)register0x00000020 + 0x70,0);
    }
    else {
      puVar19 = (undefined8 *)unaff_RBX[-2];
      puVar6 = (undefined8 *)unaff_RBX[-1];
      if (unaff_RBX[-3] == 1) {
        if ((unaff_RBX < puVar19) &&
           (iVar4 = FUN_1401177d0((longlong)register0x00000020 + 0x70,puVar19), iVar4 != 0))
        goto LAB_14185d567;
        if (puVar6 != unaff_RBX) {
          lVar9 = (longlong)unaff_RBX + (longlong)puVar6 * 0xc;
          FUN_1458e0bf0(lVar9,lVar9,((longlong)unaff_RBX - (longlong)puVar6) * 0xc);
        }
      }
      else {
        puVar8 = (undefined8 *)FUN_144d5e2b0(((longlong)puVar19 + 2) * 0xc,0);
        if (puVar8 == (undefined8 *)0x0) {
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,
                        (ulonglong)unaff_RBX & 0xff);
          iVar4 = 6;
          goto LAB_14185d563;
        }
        puVar7 = puVar8 + 3;
        *puVar8 = 1;
        puVar8[2] = unaff_RBX;
        puVar8[1] = puVar19;
        lVar18 = (longlong)puVar6 * 0xc;
        FUN_1458e0bf0(puVar7,unaff_RBX,lVar18);
        lVar9 = 0;
        if (unaff_RBX != (undefined8 *)0x0) {
          lVar9 = unaff_RBX[-1];
        }
        FUN_1458e0bf0((longlong)puVar7 + lVar18,(longlong)unaff_RBX + lVar18,
                      (lVar9 - (longlong)puVar6) * 0xc);
        if (unaff_RBX == (undefined8 *)0x0) {
          uVar12 = 0;
        }
        else {
          uVar12 = unaff_RBX[-1];
        }
        puVar8[2] = uVar12;
        if (unaff_RBX != (undefined8 *)0x0) {
          plVar15 = unaff_RBX + -3;
          LOCK();
          lVar9 = *plVar15;
          *plVar15 = *plVar15 + -1;
          UNLOCK();
          if (lVar9 == 1) {
            FUN_144d5e390(plVar15,0);
          }
        }
      }
      iVar4 = iVar17;
    }
LAB_14185d563:
    if (iVar4 != 0) {
LAB_14185d567:
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,(ulonglong)unaff_RBX & 0xff);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
  }
  FUN_1458e0bf0(puVar7,*(undefined8 *)(unaff_R12 + 6),(ulonglong)unaff_R12[4] * 0xc);
  puVar19 = unaff_RBX;
  if ((unaff_RBX != (undefined8 *)0x0) && (unaff_RBX[-3] != 1)) {
    if (unaff_RBX == (undefined8 *)0x0) {
      iVar4 = FUN_14018e150((longlong)register0x00000020 + 0x60,0);
    }
    else {
      puVar6 = (undefined8 *)unaff_RBX[-2];
      puVar8 = (undefined8 *)unaff_RBX[-1];
      if (unaff_RBX[-3] == 1) {
        if ((unaff_RBX < puVar6) &&
           (iVar4 = FUN_1401aa330((longlong)register0x00000020 + 0x60,puVar6), iVar4 != 0))
        goto LAB_14185d762;
        if (puVar8 != unaff_RBX) {
          FUN_1458e0bf0(unaff_RBX + (longlong)puVar8,unaff_RBX + (longlong)puVar8,
                        ((longlong)unaff_RBX - (longlong)puVar8) * 8);
        }
      }
      else {
        puVar10 = (undefined8 *)FUN_144d5e2b0((longlong)puVar6 * 8 + 0x18,0);
        if (puVar10 == (undefined8 *)0x0) {
          FUN_144d5d2d0(&UNK_145da2480,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,
                        (ulonglong)unaff_RBX & 0xff);
          iVar4 = 6;
          goto LAB_14185d75e;
        }
        puVar19 = puVar10 + 3;
        *puVar10 = 1;
        puVar10[2] = unaff_RBX;
        puVar10[1] = puVar6;
        FUN_1458e0bf0(puVar19,unaff_RBX,(longlong)puVar8 * 8);
        lVar9 = 0;
        if (unaff_RBX != (undefined8 *)0x0) {
          lVar9 = unaff_RBX[-1];
        }
        FUN_1458e0bf0(puVar19 + (longlong)puVar8,unaff_RBX + (longlong)puVar8,
                      (lVar9 - (longlong)puVar8) * 8);
        if (unaff_RBX == (undefined8 *)0x0) {
          uVar12 = 0;
        }
        else {
          uVar12 = unaff_RBX[-1];
        }
        puVar10[2] = uVar12;
        if (unaff_RBX != (undefined8 *)0x0) {
          plVar15 = unaff_RBX + -3;
          LOCK();
          lVar9 = *plVar15;
          *plVar15 = *plVar15 + -1;
          UNLOCK();
          if (lVar9 == 1) {
            FUN_144d5e390(plVar15,0);
          }
        }
      }
      iVar4 = iVar17;
    }
LAB_14185d75e:
    if (iVar4 != 0) {
LAB_14185d762:
      FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440,(ulonglong)unaff_RBX & 0xff);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
  }
  FUN_1458e0bf0(puVar19,*(undefined8 *)(unaff_R12 + 10),(ulonglong)unaff_R12[8] << 3);
  puVar6 = unaff_RBX;
  if ((unaff_RBX == (undefined8 *)0x0) || (unaff_RBX[-3] == 1)) goto LAB_14185d990;
  if (unaff_RBX == (undefined8 *)0x0) {
    iVar5 = FUN_14004a240((longlong)register0x00000020 + 0x50,0);
  }
  else {
    puVar8 = (undefined8 *)unaff_RBX[-2];
    puVar10 = (undefined8 *)unaff_RBX[-1];
    if (unaff_RBX[-3] == 1) {
      if ((puVar8 <= unaff_RBX) ||
         (iVar5 = FUN_140055230((longlong)register0x00000020 + 0x50,puVar8), iVar5 == 0)) {
        if (puVar10 != unaff_RBX) {
          lVar9 = (longlong)unaff_RBX + (longlong)puVar10 * 4;
          FUN_1458e0bf0(lVar9,lVar9,((longlong)unaff_RBX - (longlong)puVar10) * 4);
        }
LAB_14185d95a:
        iVar5 = iVar17;
      }
    }
    else {
      puVar11 = (undefined8 *)FUN_144d5e2b0((longlong)puVar8 * 4 + 0x18,0);
      if (puVar11 != (undefined8 *)0x0) {
        puVar6 = puVar11 + 3;
        *puVar11 = 1;
        puVar11[2] = unaff_RBX;
        puVar11[1] = puVar8;
        lVar9 = (longlong)puVar10 * 4;
        FUN_1458e0bf0(puVar6,unaff_RBX,lVar9);
        lVar18 = 0;
        if (unaff_RBX != (undefined8 *)0x0) {
          lVar18 = unaff_RBX[-1];
        }
        FUN_1458e0bf0(lVar9 + (longlong)puVar6,lVar9 + (longlong)unaff_RBX,
                      (lVar18 - (longlong)puVar10) * 4);
        if (unaff_RBX == (undefined8 *)0x0) {
          uVar12 = 0;
        }
        else {
          uVar12 = unaff_RBX[-1];
        }
        puVar11[2] = uVar12;
        if (unaff_RBX != (undefined8 *)0x0) {
          plVar15 = unaff_RBX + -3;
          LOCK();
          lVar9 = *plVar15;
          *plVar15 = *plVar15 + -1;
          UNLOCK();
          if (lVar9 == 1) {
            FUN_144d5e390(plVar15,0);
          }
        }
        goto LAB_14185d95a;
      }
      FUN_144d5d2d0(&UNK_145936d18,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,(ulonglong)unaff_RBX & 0xff);
    }
  }
  if (iVar5 != 0) {
    FUN_144d5d2d0(&UNK_145d93cd8,&UNK_14592f0b8,0xb1,&UNK_14592f440,(ulonglong)unaff_RBX & 0xff);
    FUN_144d5cf00();
    pcVar2 = (code *)swi(3);
    (*pcVar2)();
    return;
  }
LAB_14185d990:
  FUN_1458e0bf0(puVar6,*(undefined8 *)(unaff_R12 + 0x16),(ulonglong)unaff_R12[0x14] << 2);
  FUN_144e664a0(unaff_RBP + -0x1a);
  FUN_144e6d6a0(unaff_RBP + -0x1a,0xd);
  FUN_144db3bd0(unaff_RBP + -0x14,unaff_RBP + -0x1e);
  piVar13 = (int *)FUN_144e66560(unaff_RBP + -0x1a,0);
  if (piVar13 == unaff_RBP + -0x14) {
    iVar5 = unaff_RBP[-0x14];
  }
  else {
    if ((&UNK_14592c548)[*piVar13] != cVar16) {
      FUN_144db7760(piVar13);
    }
    *piVar13 = iVar17;
    *piVar13 = unaff_RBP[-0x14];
    iVar5 = unaff_RBP[-0x11];
    iVar4 = unaff_RBP[-0x10];
    iVar3 = unaff_RBP[-0xf];
    piVar13[2] = unaff_RBP[-0x12];
    piVar13[3] = iVar5;
    piVar13[4] = iVar4;
    piVar13[5] = iVar3;
    unaff_RBP[-0x14] = iVar17;
    iVar5 = iVar17;
  }
  if ((&UNK_14592c548)[iVar5] != cVar16) {
    FUN_144db7760(unaff_RBP + -0x14);
  }
  FUN_144db3bd0(unaff_RBP + -0xe,&uStack0000000000000068);
  piVar13 = (int *)FUN_144e66560(unaff_RBP + -0x1a,1);
  if (piVar13 == unaff_RBP + -0xe) {
    iVar5 = unaff_RBP[-0xe];
  }
  else {
    if ((&UNK_14592c548)[*piVar13] != cVar16) {
      FUN_144db7760(piVar13);
    }
    *piVar13 = iVar17;
    *piVar13 = unaff_RBP[-0xe];
    iVar5 = unaff_RBP[-0xb];
    iVar4 = unaff_RBP[-10];
    iVar3 = unaff_RBP[-9];
    piVar13[2] = unaff_RBP[-0xc];
    piVar13[3] = iVar5;
    piVar13[4] = iVar4;
    piVar13[5] = iVar3;
    unaff_RBP[-0xe] = iVar17;
    iVar5 = iVar17;
  }
  if ((&UNK_14592c548)[iVar5] != cVar16) {
    FUN_144db7760(unaff_RBP + -0xe);
  }
  FUN_144db3b10(unaff_RBP + -8,&uStack0000000000000058);
  piVar13 = (int *)FUN_144e66560(unaff_RBP + -0x1a,4);
  if (piVar13 == unaff_RBP + -8) {
    iVar5 = unaff_RBP[-8];
  }
  else {
    if ((&UNK_14592c548)[*piVar13] != cVar16) {
      FUN_144db7760(piVar13);
    }
    *piVar13 = iVar17;
    *piVar13 = unaff_RBP[-8];
    iVar5 = unaff_RBP[-5];
    iVar4 = unaff_RBP[-4];
    iVar3 = unaff_RBP[-3];
    piVar13[2] = unaff_RBP[-6];
    piVar13[3] = iVar5;
    piVar13[4] = iVar4;
    piVar13[5] = iVar3;
    unaff_RBP[-8] = iVar17;
    iVar5 = iVar17;
  }
  if ((&UNK_14592c548)[iVar5] != cVar16) {
    FUN_144db7760(unaff_RBP + -8);
  }
  uVar1 = unaff_R12[0x10];
  if (uVar1 == *unaff_R12) {
    *(undefined8 **)(unaff_RBP + -0x20) = unaff_RBX;
    FUN_14018b640(unaff_RBP + -0x20,uVar1);
    uVar1 = unaff_R12[0x10];
    uVar12 = 0;
    if (*(longlong *)(unaff_RBP + -0x20) != 0) {
      if ((*(longlong *)(*(longlong *)(unaff_RBP + -0x20) + -0x18) != 1) &&
         (iVar5 = FUN_140112f70(unaff_RBP + -0x20), iVar5 != 0)) {
        FUN_144d5d2d0(&UNK_145da2230,&UNK_14592f0b8,0xb1,&UNK_14592f440,(ulonglong)unaff_RBX & 0xff)
        ;
        FUN_144d5cf00();
        pcVar2 = (code *)swi(3);
        (*pcVar2)();
        return;
      }
      uVar12 = *(undefined8 *)(unaff_RBP + -0x20);
    }
    FUN_1458e0bf0(uVar12,*(undefined8 *)(unaff_R12 + 0x12),(ulonglong)uVar1 << 4);
    FUN_144db34c0(unaff_RBP + -2,&uStack0000000000000078);
    piVar13 = (int *)FUN_144e66560(unaff_RBP + -0x1a,3);
    if (piVar13 == unaff_RBP + -2) {
      iVar5 = unaff_RBP[-2];
    }
    else {
      if ((&UNK_14592c548)[*piVar13] != cVar16) {
        FUN_144db7760(piVar13);
      }
      *piVar13 = iVar17;
      *piVar13 = unaff_RBP[-2];
      iVar5 = unaff_RBP[1];
      iVar4 = unaff_RBP[2];
      iVar3 = unaff_RBP[3];
      piVar13[2] = *unaff_RBP;
      piVar13[3] = iVar5;
      piVar13[4] = iVar4;
      piVar13[5] = iVar3;
      unaff_RBP[-2] = iVar17;
      iVar5 = iVar17;
    }
    if ((&UNK_14592c548)[iVar5] != cVar16) {
      FUN_144db7760(unaff_RBP + -2);
    }
    if (*(longlong *)(unaff_RBP + -0x20) != 0) {
      LOCK();
      plVar15 = (longlong *)(*(longlong *)(unaff_RBP + -0x20) + -0x18);
      lVar9 = *plVar15;
      *plVar15 = *plVar15 + -1;
      UNLOCK();
      if (lVar9 == 1) {
        lVar9 = *(longlong *)(unaff_RBP + -0x20);
        *(undefined8 **)(unaff_RBP + -0x20) = unaff_RBX;
        FUN_144d5e390(lVar9 + -0x18,0);
        if (*(undefined8 **)(unaff_RBP + -0x20) != unaff_RBX) {
          FUN_144d5cf20(&UNK_145d92668,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
        }
      }
      else {
        *(undefined8 **)(unaff_RBP + -0x20) = unaff_RBX;
      }
    }
  }
  uVar1 = unaff_R12[0xc];
  if (uVar1 == *unaff_R12) {
    *(undefined8 **)(unaff_RBP + -0x20) = unaff_RBX;
    FUN_14018b8e0(unaff_RBP + -0x20,uVar1);
    uVar12 = 0;
    if (*(longlong *)(unaff_RBP + -0x20) != 0) {
      if ((*(longlong *)(*(longlong *)(unaff_RBP + -0x20) + -0x18) != 1) &&
         (iVar5 = FUN_1401983a0(unaff_RBP + -0x20), iVar5 != 0)) {
        FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440,(ulonglong)unaff_RBX & 0xff)
        ;
        FUN_144d5cf00();
        pcVar2 = (code *)swi(3);
        (*pcVar2)();
        return;
      }
      uVar12 = *(undefined8 *)(unaff_RBP + -0x20);
    }
    FUN_1458e0bf0(uVar12,*(undefined8 *)(unaff_R12 + 0xe),(ulonglong)unaff_R12[0xc] << 3);
    FUN_144db3b10(unaff_RBP + 4,&uStack0000000000000078);
    piVar13 = (int *)FUN_144e66560(unaff_RBP + -0x1a,5);
    if (piVar13 == unaff_RBP + 4) {
      iVar5 = unaff_RBP[4];
    }
    else {
      if ((&UNK_14592c548)[*piVar13] != cVar16) {
        FUN_144db7760(piVar13);
      }
      *piVar13 = iVar17;
      *piVar13 = unaff_RBP[4];
      iVar5 = unaff_RBP[7];
      iVar4 = unaff_RBP[8];
      iVar3 = unaff_RBP[9];
      piVar13[2] = unaff_RBP[6];
      piVar13[3] = iVar5;
      piVar13[4] = iVar4;
      piVar13[5] = iVar3;
      unaff_RBP[4] = iVar17;
      iVar5 = iVar17;
    }
    if ((&UNK_14592c548)[iVar5] != cVar16) {
      FUN_144db7760(unaff_RBP + 4);
    }
    FUN_14005a480(unaff_RBP + -0x20);
  }
  FUN_144db3280(unaff_RBP + 10,&uStack0000000000000048);
  piVar13 = (int *)FUN_144e66560(unaff_RBP + -0x1a,0xc);
  if (piVar13 == unaff_RBP + 10) {
    iVar5 = unaff_RBP[10];
  }
  else {
    if ((&UNK_14592c548)[*piVar13] != cVar16) {
      FUN_144db7760(piVar13);
    }
    *piVar13 = iVar17;
    *piVar13 = unaff_RBP[10];
    iVar5 = unaff_RBP[0xd];
    iVar4 = unaff_RBP[0xe];
    iVar3 = unaff_RBP[0xf];
    piVar13[2] = unaff_RBP[0xc];
    piVar13[3] = iVar5;
    piVar13[4] = iVar4;
    piVar13[5] = iVar3;
    unaff_RBP[10] = iVar17;
    iVar5 = iVar17;
  }
  if ((&UNK_14592c548)[iVar5] != cVar16) {
    FUN_144db7760(unaff_RBP + 10);
  }
  puVar8 = uStack0000000000000040;
  uVar12 = *uStack0000000000000040;
  uVar14 = FUN_144d88c40(&uStack0000000000000078);
  FUN_144e664a0(&uStack0000000000000040);
  unaff_RBP[0x10] = iVar17;
  unaff_RBP[0x12] = 0;
  unaff_RBP[0x13] = 0;
  unaff_RBP[0x14] = 0;
  unaff_RBP[0x15] = 0;
  FUN_144e6e7b0(&uStack0000000000000040,0x1c,0x1495d1d28,unaff_RBP + 0x10);
  if ((&UNK_14592c548)[unaff_RBP[0x10]] != cVar16) {
    FUN_144db7760(unaff_RBP + 0x10);
  }
  FUN_142ff47b0(uVar12,3,unaff_RBP + -0x1a,&uStack0000000000000040,uVar14);
  func_0x000144e66510(&uStack0000000000000040);
  func_0x000144d88d50(&uStack0000000000000078);
  lVar9 = *(longlong *)(unaff_RBP + -0x18);
  uVar12 = *puVar8;
  uStack0000000000000040 = unaff_RBX;
  if (lVar9 == 0) {
    *(undefined8 **)(unaff_RBP + -0x16) = unaff_RBX;
  }
  else {
    uVar14 = FUN_1458e1830(lVar9);
    *(undefined8 *)(unaff_RBP + -0x16) = uVar14;
  }
  *(longlong *)(unaff_RBP + -0x18) = lVar9;
  FUN_144d66330(&uStack0000000000000040,unaff_RBP + -0x18);
  iVar5 = (**(code **)(*(longlong *)*puVar8 + 0x1c8))();
  FUN_143011000(uVar12,iVar5 + -1,&uStack0000000000000040);
  if (uStack0000000000000040 != (undefined8 *)0x0) {
    LOCK();
    plVar15 = uStack0000000000000040 + -3;
    lVar9 = *plVar15;
    *plVar15 = *plVar15 + -1;
    UNLOCK();
    if ((lVar9 == 1) &&
       (puVar8 = uStack0000000000000040 + -3, uStack0000000000000040 = unaff_RBX,
       FUN_144d5e390(puVar8,0), uStack0000000000000040 != unaff_RBX)) {
      FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
    }
  }
  func_0x000144e66510(unaff_RBP + -0x1a);
  if (puVar6 != (undefined8 *)0x0) {
    LOCK();
    plVar15 = puVar6 + -3;
    lVar9 = *plVar15;
    *plVar15 = *plVar15 + -1;
    UNLOCK();
    if (lVar9 == 1) {
      FUN_144d5e390(puVar6 + -3,0);
    }
  }
  if (puVar19 != (undefined8 *)0x0) {
    LOCK();
    plVar15 = puVar19 + -3;
    lVar9 = *plVar15;
    *plVar15 = *plVar15 + -1;
    UNLOCK();
    if (lVar9 == 1) {
      FUN_144d5e390(puVar19 + -3,0);
    }
  }
  if (puVar7 != (undefined8 *)0x0) {
    LOCK();
    plVar15 = puVar7 + -3;
    lVar9 = *plVar15;
    *plVar15 = *plVar15 + -1;
    UNLOCK();
    if (lVar9 == 1) {
      FUN_144d5e390(puVar7 + -3,0);
    }
  }
  if (*(longlong *)(unaff_RBP + -0x1c) != 0) {
    LOCK();
    plVar15 = (longlong *)(*(longlong *)(unaff_RBP + -0x1c) + -0x18);
    lVar9 = *plVar15;
    *plVar15 = *plVar15 + -1;
    UNLOCK();
    if (lVar9 == 1) {
      lVar9 = *(longlong *)(unaff_RBP + -0x1c);
      *(undefined8 **)(unaff_RBP + -0x1c) = unaff_RBX;
      FUN_144d5e390(lVar9 + -0x18,0);
      if (*(undefined8 **)(unaff_RBP + -0x1c) != unaff_RBX) {
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x16) ^ (ulonglong)&uStack0000000000000000);
  return;
}


