
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14186bf0b(void)

{
  longlong lVar1;
  longlong *plVar2;
  ulonglong uVar3;
  code *pcVar4;
  uint uVar5;
  int iVar6;
  int iVar7;
  undefined8 *puVar8;
  char cVar9;
  int iVar10;
  undefined8 *puVar11;
  undefined8 uVar12;
  int *piVar13;
  ulonglong uVar14;
  longlong lVar15;
  longlong lVar16;
  uint uVar17;
  longlong *plVar18;
  int *unaff_RBP;
  undefined8 unaff_RSI;
  uint unaff_R12D;
  undefined8 *unaff_R13;
  undefined8 *puVar19;
  undefined8 unaff_R14;
  ulonglong uVar20;
  undefined4 extraout_XMM0_Da;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000050;
  undefined8 uStack0000000000000058;
  undefined1 uStack0000000000000060;
  undefined8 uStack0000000000000070;
  
  FUN_14588fb6c(&DAT_149528638);
  if (_DAT_149528638 == -1) {
    FUN_144d86a00(&DAT_149528630,&UNK_14619f850,1);
    FUN_14588fae8(&UNK_1458ed0b0);
    FUN_14588fb00(&DAT_149528638);
  }
  puVar11 = (undefined8 *)FUN_144d5e2b0(0x20,0);
  if (puVar11 == (undefined8 *)0x0) {
    puVar11 = unaff_R13;
  }
  else {
    *puVar11 = &UNK_14619fb80;
  }
  puVar11[2] = FUN_1418673d0;
  puVar11[3] = &uStack0000000000000070;
  puVar11[1] = unaff_R14;
  uStack0000000000000058 = unaff_R13;
  uVar12 = FUN_1450655f0(extraout_XMM0_Da,&uStack0000000000000050,0,0,puVar11);
  FUN_144e6f8b0(&uStack0000000000000050);
  FUN_14506e060(_DAT_1496d6908,uVar12);
  uVar20 = (ulonglong)unaff_R13 & 0xffffffff;
  if (unaff_R12D != 0) {
    *(undefined8 **)(unaff_RBP + -0x12) = unaff_R13;
    puVar19 = unaff_R13;
    do {
      uVar5 = (uint)uVar20;
      uVar17 = uVar5 * 3;
      if ((uint)unaff_RBP[-0x1c] <= uVar17) {
        FUN_144d5d680(&UNK_14619fc00,&UNK_14592f2a8,0xf2,uVar17,unaff_RBP[-0x1c]);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
      FUN_141864610(unaff_RBP + -0xc,(ulonglong)uVar17 * 0x60 + *(longlong *)(unaff_RBP + -0x1a));
      plVar2 = *(longlong **)(unaff_RBP + -0xc);
      iVar10 = (**(code **)(*plVar2 + 0x1c8))(plVar2);
      if (iVar10 != 0) {
        FUN_144d88c40(&uStack0000000000000060);
        FUN_144db4950(unaff_RBP + -4,plVar2);
        FUN_144db4a10(unaff_RBP + -10,&UNK_145d9ed54);
        piVar13 = (int *)FUN_144d89320(&uStack0000000000000060);
        if (piVar13 != unaff_RBP + -4) {
          if ((&UNK_14592c548)[*piVar13] != '\0') {
            FUN_144db7760();
          }
          *piVar13 = 0;
          *piVar13 = unaff_RBP[-4];
          iVar10 = unaff_RBP[-1];
          iVar6 = *unaff_RBP;
          iVar7 = unaff_RBP[1];
          piVar13[2] = unaff_RBP[-2];
          piVar13[3] = iVar10;
          piVar13[4] = iVar6;
          piVar13[5] = iVar7;
          unaff_RBP[-4] = 0;
        }
        if ((&UNK_14592c548)[unaff_RBP[-10]] != '\0') {
          FUN_144db7760(unaff_RBP + -10);
        }
        if ((&UNK_14592c548)[unaff_RBP[-4]] != '\0') {
          FUN_144db7760(unaff_RBP + -4);
        }
        unaff_RBP[-0x10] =
             (int)(uVar20 % (ulonglong)uStack0000000000000070._4_4_) * unaff_RBP[-0x14];
        unaff_RBP[-0xf] = (int)(uVar20 / uStack0000000000000070._4_4_) * unaff_RBP[-0x14];
        func_0x000144db30f0(unaff_RBP + 2,unaff_RBP + -0x10);
        FUN_144db4a10(unaff_RBP + -10,&UNK_1460c15b8);
        piVar13 = (int *)FUN_144d89320(&uStack0000000000000060,unaff_RBP + -10);
        if (piVar13 != unaff_RBP + 2) {
          if ((&UNK_14592c548)[*piVar13] != '\0') {
            FUN_144db7760(piVar13);
          }
          *piVar13 = 0;
          *piVar13 = unaff_RBP[2];
          iVar10 = unaff_RBP[5];
          iVar6 = unaff_RBP[6];
          iVar7 = unaff_RBP[7];
          piVar13[2] = unaff_RBP[4];
          piVar13[3] = iVar10;
          piVar13[4] = iVar6;
          piVar13[5] = iVar7;
          unaff_RBP[2] = 0;
        }
        if ((&UNK_14592c548)[unaff_RBP[-10]] != '\0') {
          FUN_144db7760(unaff_RBP + -10);
        }
        if ((&UNK_14592c548)[unaff_RBP[2]] != '\0') {
          FUN_144db7760(unaff_RBP + 2);
        }
        if ((char)unaff_RBP[0x32] != '\0') {
          uStack0000000000000058 = (undefined8 *)0x0;
          if ((uint)unaff_RBP[-0x18] <= uVar5) {
            FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,uVar20,unaff_RBP[-0x18]);
            FUN_144d5cf00();
            pcVar4 = (code *)swi(3);
            (*pcVar4)();
            return;
          }
          FUN_14018ba20(&uStack0000000000000058,
                        *(undefined4 *)(*(longlong *)(unaff_RBP + -0x16) + (longlong)unaff_R13));
          uVar17 = unaff_RBP[-0x18];
          if (uVar17 <= uVar5) {
            FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,uVar20,uVar17);
            FUN_144d5cf00();
            pcVar4 = (code *)swi(3);
            (*pcVar4)();
            return;
          }
          if (*(int *)(*(longlong *)(unaff_RBP + -0x16) + (longlong)unaff_R13) != 0) {
            if (uStack0000000000000058 != (undefined8 *)0x0) {
              if (uStack0000000000000058[-3] != 1) {
                if (uStack0000000000000058 == (undefined8 *)0x0) {
                  iVar10 = FUN_1400db8b0(&uStack0000000000000058,0);
                }
                else {
                  uVar3 = uStack0000000000000058[-2];
                  lVar1 = uStack0000000000000058[-1];
                  if (uStack0000000000000058[-3] == 1) {
                    if (uStack0000000000000058 == (undefined8 *)0x0) {
                      uVar14 = 0;
                    }
                    else {
                      uVar14 = uStack0000000000000058[-2];
                    }
                    if ((uVar14 < uVar3) &&
                       (iVar10 = FUN_1401177d0(&uStack0000000000000058,uVar3), iVar10 != 0))
                    goto LAB_14186bc46;
                    if (uStack0000000000000058 == (undefined8 *)0x0) {
                      lVar15 = 0;
                    }
                    else {
                      lVar15 = uStack0000000000000058[-1];
                    }
                    puVar8 = uStack0000000000000058;
                    if (lVar1 != lVar15) {
                      if (uStack0000000000000058 == (undefined8 *)0x0) {
                        lVar15 = 0;
                      }
                      else {
                        lVar15 = uStack0000000000000058[-1];
                      }
                      lVar16 = (longlong)uStack0000000000000058 + lVar1 * 0xc;
                      FUN_1458e0bf0(lVar16,lVar16,(lVar15 - lVar1) * 0xc);
                      puVar8 = uStack0000000000000058;
                    }
                  }
                  else {
                    puVar19 = (undefined8 *)FUN_144d5e2b0((uVar3 + 2) * 0xc,0);
                    if (puVar19 == (undefined8 *)0x0) {
                      puVar11 = (undefined8 *)((ulonglong)puVar11 & 0xffffffffffffff00);
                      FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,puVar11);
                      iVar10 = 6;
                      goto LAB_14186bc42;
                    }
                    puVar8 = puVar19 + 3;
                    *puVar19 = 1;
                    puVar19[2] = 0;
                    puVar19[1] = uVar3;
                    lVar15 = lVar1 * 0xc;
                    FUN_1458e0bf0(puVar8,uStack0000000000000058,lVar15);
                    if (uStack0000000000000058 == (undefined8 *)0x0) {
                      lVar16 = 0;
                    }
                    else {
                      lVar16 = uStack0000000000000058[-1];
                    }
                    FUN_1458e0bf0(lVar15 + (longlong)puVar8,
                                  (longlong)uStack0000000000000058 + lVar15,(lVar16 - lVar1) * 0xc);
                    uVar12 = 0;
                    if (uStack0000000000000058 != (undefined8 *)0x0) {
                      uVar12 = uStack0000000000000058[-1];
                    }
                    puVar19[2] = uVar12;
                    if (uStack0000000000000058 != (undefined8 *)0x0) {
                      plVar18 = uStack0000000000000058 + -3;
                      LOCK();
                      lVar1 = *plVar18;
                      *plVar18 = *plVar18 + -1;
                      UNLOCK();
                      if (lVar1 == 1) {
                        uStack0000000000000058 = puVar8;
                        FUN_144d5e390(plVar18,0);
                        puVar8 = uStack0000000000000058;
                      }
                    }
                  }
                  uStack0000000000000058 = puVar8;
                  iVar10 = 0;
                }
LAB_14186bc42:
                if (iVar10 != 0) {
LAB_14186bc46:
                  FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                                (ulonglong)puVar11 & 0xffffffffffffff00);
                  FUN_144d5cf00();
                  pcVar4 = (code *)swi(3);
                  (*pcVar4)();
                  return;
                }
                puVar19 = *(undefined8 **)(unaff_RBP + -0x12);
              }
              uVar17 = unaff_RBP[-0x18];
            }
            if (uVar17 <= uVar5) {
              FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,uVar20,uVar17);
              FUN_144d5cf00();
              pcVar4 = (code *)swi(3);
              (*pcVar4)();
              return;
            }
            if (uVar17 <= uVar5) {
              FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,puVar19,uVar17);
              FUN_144d5cf00();
              pcVar4 = (code *)swi(3);
              (*pcVar4)();
              return;
            }
            FUN_1458e0bf0(uStack0000000000000058,
                          *(undefined8 *)
                           (*(longlong *)(unaff_RBP + -0x16) + 8 + (longlong)unaff_R13),
                          (ulonglong)
                          *(uint *)(*(longlong *)(unaff_RBP + -0x16) + (longlong)unaff_R13) * 0xc);
          }
          FUN_144db3bd0(unaff_RBP + 8,&uStack0000000000000050);
          FUN_144db4a10(unaff_RBP + -10,&UNK_145fa9ecc);
          piVar13 = (int *)FUN_144d89320(&uStack0000000000000060,unaff_RBP + -10);
          if (piVar13 != unaff_RBP + 8) {
            if ((&UNK_14592c548)[*piVar13] != '\0') {
              FUN_144db7760();
            }
            *piVar13 = 0;
            *piVar13 = unaff_RBP[8];
            iVar10 = unaff_RBP[0xb];
            iVar6 = unaff_RBP[0xc];
            iVar7 = unaff_RBP[0xd];
            piVar13[2] = unaff_RBP[10];
            piVar13[3] = iVar10;
            piVar13[4] = iVar6;
            piVar13[5] = iVar7;
            unaff_RBP[8] = 0;
          }
          if ((&UNK_14592c548)[unaff_RBP[-10]] != '\0') {
            FUN_144db7760(unaff_RBP + -10);
          }
          if ((&UNK_14592c548)[unaff_RBP[8]] != '\0') {
            FUN_144db7760(unaff_RBP + 8);
          }
          FUN_14013b000(&uStack0000000000000058);
          unaff_RSI = *(undefined8 *)(unaff_RBP + -0xe);
        }
        FUN_144db46d0(unaff_RBP + -10,&uStack0000000000000060);
        FUN_144e6c7a0(unaff_RSI,unaff_RBP + -10);
        if ((&UNK_14592c548)[unaff_RBP[-10]] != '\0') {
          FUN_144db7760(unaff_RBP + -10);
        }
        func_0x000144d88d50(&uStack0000000000000060);
      }
      if (plVar2 != (longlong *)0x0) {
        cVar9 = FUN_144de8da0(plVar2);
        if ((cVar9 != '\0') && (cVar9 = FUN_144dde600(plVar2), cVar9 != '\0')) {
          (**(code **)(*plVar2 + 0x148))(plVar2,0);
          FUN_144d5e390(plVar2,0);
        }
        unaff_RBP[-0xc] = 0;
        unaff_RBP[-0xb] = 0;
      }
      puVar19 = (undefined8 *)((longlong)puVar19 + 1);
      uVar20 = (ulonglong)(uVar5 + 1);
      *(undefined8 **)(unaff_RBP + -0x12) = puVar19;
      unaff_R13 = unaff_R13 + 2;
    } while (uVar5 + 1 < unaff_R12D);
    unaff_R13 = (undefined8 *)0x0;
  }
  if (*(longlong *)(unaff_RBP + -0x16) != 0) {
    FUN_141867560(unaff_RBP + -0x18);
    if (*(longlong *)(unaff_RBP + -0x16) != 0) {
      FUN_144d5e390(*(longlong *)(unaff_RBP + -0x16),0);
      *(undefined8 **)(unaff_RBP + -0x16) = unaff_R13;
      unaff_RBP[-0x17] = (int)unaff_R13;
    }
  }
  FUN_141863f00(unaff_RBP + -0x1c);
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0xe) ^ (ulonglong)&uStack0000000000000000);
  return;
}


