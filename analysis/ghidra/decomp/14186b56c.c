
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14186b56c(int param_1,uint param_2)

{
  longlong *plVar1;
  ulonglong uVar2;
  code *pcVar3;
  int iVar4;
  int iVar5;
  undefined8 *puVar6;
  char cVar7;
  int iVar8;
  ulonglong in_RAX;
  longlong lVar9;
  undefined8 *puVar10;
  undefined8 uVar11;
  int *piVar12;
  ulonglong uVar13;
  longlong lVar14;
  longlong lVar15;
  longlong *plVar16;
  uint uVar17;
  ulonglong uVar18;
  int *unaff_RBP;
  uint uVar19;
  undefined8 unaff_RSI;
  int unaff_EDI;
  uint uVar20;
  undefined8 *unaff_R13;
  longlong unaff_R14;
  undefined8 *puVar21;
  longlong unaff_GS_OFFSET;
  undefined8 in_XMM0_Qa;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000050;
  undefined8 uStack0000000000000058;
  undefined1 uStack0000000000000060;
  undefined1 uStack0000000000000070;
  uint uStack0000000000000074;
  undefined8 uStack000000000000007c;
  
  unaff_RBP[-0x1f] = param_1;
  uStack0000000000000074 =
       (uint)((longlong)((ulonglong)param_2 << 0x20 | in_RAX & 0xffffffff) / (longlong)unaff_EDI);
  iVar8 = *(int *)(unaff_R14 + 0x158);
  *(undefined8 **)(unaff_RBP + -0x1c) = unaff_R13;
  *(undefined8 **)(unaff_RBP + -0x1a) = unaff_R13;
  *(undefined8 **)(unaff_RBP + -0x18) = unaff_R13;
  uVar20 = ((iVar8 + -1 + unaff_EDI) / unaff_EDI) * uStack0000000000000074;
  *(undefined8 **)(unaff_RBP + -0x16) = unaff_R13;
  *(char *)(unaff_RBP + -0x1e) = (char)unaff_RBP[0x32];
  uStack000000000000007c = in_XMM0_Qa;
  FUN_14185e870(unaff_RBP + -0x1c,uVar20 * 3);
  uVar17 = unaff_RBP[-0x18];
  if (uVar20 < uVar17) {
    uVar19 = uVar20;
    do {
      lVar9 = *(longlong *)(unaff_RBP + -0x16);
      uVar18 = (ulonglong)uVar19;
      lVar14 = *(longlong *)(lVar9 + 8 + uVar18 * 0x10);
      if (lVar14 != 0) {
        *(int *)(lVar9 + uVar18 * 0x10) = (int)unaff_R13;
        FUN_144d5e390(lVar14,0);
        *(undefined8 **)(lVar9 + 8 + uVar18 * 0x10) = unaff_R13;
        *(int *)(lVar9 + 4 + uVar18 * 0x10) = (int)unaff_R13;
        uVar17 = unaff_RBP[-0x18];
      }
      uVar19 = uVar19 + 1;
    } while (uVar19 < uVar17);
    unaff_RSI = *(undefined8 *)(unaff_RBP + -0xe);
  }
  else {
    if (uVar20 <= uVar17) goto LAB_14186b6bc;
    uVar19 = unaff_RBP[-0x17];
    if (uVar19 < uVar20) {
      uVar19 = uVar19 + (uVar19 + 1 >> 1);
      if (uVar19 < 2) {
        uVar19 = 2;
      }
      if (uVar19 < uVar20) {
        uVar19 = uVar20;
      }
      unaff_RBP[-0x17] = uVar19;
      lVar9 = FUN_144d5e4c0(*(undefined8 *)(unaff_RBP + -0x16),(ulonglong)uVar19 << 4,0);
      *(longlong *)(unaff_RBP + -0x16) = lVar9;
      if (lVar9 == 0) {
        FUN_144d5cf20(&UNK_1461a1940,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      uVar17 = unaff_RBP[-0x18];
    }
    FUN_1458e1290((ulonglong)uVar17 * 0x10 + *(longlong *)(unaff_RBP + -0x16),0,
                  (ulonglong)(uVar20 - uVar17) << 4);
  }
  unaff_RBP[-0x18] = uVar20;
LAB_14186b6bc:
  uVar11 = _DAT_1496d6908;
  if ((*(int *)(*(longlong *)(*(longlong *)(unaff_GS_OFFSET + 0x58) + (ulonglong)__tls_index * 8) +
               0x1018) < _DAT_149528638) && (FUN_14588fb6c(&DAT_149528638), _DAT_149528638 == -1)) {
    FUN_144d86a00(&DAT_149528630,&UNK_14619f850,1);
    FUN_14588fae8(&UNK_1458ed0b0);
    FUN_14588fb00(&DAT_149528638);
  }
  puVar10 = (undefined8 *)FUN_144d5e2b0(0x20,0);
  if (puVar10 == (undefined8 *)0x0) {
    puVar10 = unaff_R13;
  }
  else {
    *puVar10 = &UNK_14619fb80;
  }
  puVar10[2] = FUN_1418673d0;
  puVar10[3] = &uStack0000000000000070;
  puVar10[1] = unaff_R14;
  uStack0000000000000058 = unaff_R13;
  uVar11 = FUN_1450655f0(uVar11,&uStack0000000000000050,0,0,puVar10);
  FUN_144e6f8b0(&uStack0000000000000050);
  FUN_14506e060(_DAT_1496d6908,uVar11);
  uVar18 = (ulonglong)unaff_R13 & 0xffffffff;
  if (uVar20 != 0) {
    *(undefined8 **)(unaff_RBP + -0x12) = unaff_R13;
    puVar21 = unaff_R13;
    do {
      uVar19 = (uint)uVar18;
      uVar17 = uVar19 * 3;
      if ((uint)unaff_RBP[-0x1c] <= uVar17) {
        FUN_144d5d680(&UNK_14619fc00,&UNK_14592f2a8,0xf2,uVar17,unaff_RBP[-0x1c]);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      FUN_141864610(unaff_RBP + -0xc,(ulonglong)uVar17 * 0x60 + *(longlong *)(unaff_RBP + -0x1a));
      plVar1 = *(longlong **)(unaff_RBP + -0xc);
      iVar8 = (**(code **)(*plVar1 + 0x1c8))(plVar1);
      if (iVar8 != 0) {
        FUN_144d88c40(&uStack0000000000000060);
        FUN_144db4950(unaff_RBP + -4,plVar1);
        FUN_144db4a10(unaff_RBP + -10,&UNK_145d9ed54);
        piVar12 = (int *)FUN_144d89320(&uStack0000000000000060);
        if (piVar12 != unaff_RBP + -4) {
          if ((&UNK_14592c548)[*piVar12] != '\0') {
            FUN_144db7760();
          }
          *piVar12 = 0;
          *piVar12 = unaff_RBP[-4];
          iVar8 = unaff_RBP[-1];
          iVar4 = *unaff_RBP;
          iVar5 = unaff_RBP[1];
          piVar12[2] = unaff_RBP[-2];
          piVar12[3] = iVar8;
          piVar12[4] = iVar4;
          piVar12[5] = iVar5;
          unaff_RBP[-4] = 0;
        }
        if ((&UNK_14592c548)[unaff_RBP[-10]] != '\0') {
          FUN_144db7760(unaff_RBP + -10);
        }
        if ((&UNK_14592c548)[unaff_RBP[-4]] != '\0') {
          FUN_144db7760(unaff_RBP + -4);
        }
        unaff_RBP[-0x10] = (int)(uVar18 % (ulonglong)uStack0000000000000074) * unaff_RBP[-0x14];
        unaff_RBP[-0xf] = (int)(uVar18 / uStack0000000000000074) * unaff_RBP[-0x14];
        func_0x000144db30f0(unaff_RBP + 2,unaff_RBP + -0x10);
        FUN_144db4a10(unaff_RBP + -10,&UNK_1460c15b8);
        piVar12 = (int *)FUN_144d89320(&uStack0000000000000060,unaff_RBP + -10);
        if (piVar12 != unaff_RBP + 2) {
          if ((&UNK_14592c548)[*piVar12] != '\0') {
            FUN_144db7760(piVar12);
          }
          *piVar12 = 0;
          *piVar12 = unaff_RBP[2];
          iVar8 = unaff_RBP[5];
          iVar4 = unaff_RBP[6];
          iVar5 = unaff_RBP[7];
          piVar12[2] = unaff_RBP[4];
          piVar12[3] = iVar8;
          piVar12[4] = iVar4;
          piVar12[5] = iVar5;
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
          if ((uint)unaff_RBP[-0x18] <= uVar19) {
            FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,uVar18,unaff_RBP[-0x18]);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
          FUN_14018ba20(&uStack0000000000000058,
                        *(undefined4 *)(*(longlong *)(unaff_RBP + -0x16) + (longlong)unaff_R13));
          uVar17 = unaff_RBP[-0x18];
          if (uVar17 <= uVar19) {
            FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,uVar18,uVar17);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
          if (*(int *)(*(longlong *)(unaff_RBP + -0x16) + (longlong)unaff_R13) != 0) {
            if (uStack0000000000000058 != (undefined8 *)0x0) {
              if (uStack0000000000000058[-3] != 1) {
                if (uStack0000000000000058 == (undefined8 *)0x0) {
                  iVar8 = FUN_1400db8b0(&uStack0000000000000058,0);
                }
                else {
                  uVar2 = uStack0000000000000058[-2];
                  lVar9 = uStack0000000000000058[-1];
                  if (uStack0000000000000058[-3] == 1) {
                    if (uStack0000000000000058 == (undefined8 *)0x0) {
                      uVar13 = 0;
                    }
                    else {
                      uVar13 = uStack0000000000000058[-2];
                    }
                    if ((uVar13 < uVar2) &&
                       (iVar8 = FUN_1401177d0(&uStack0000000000000058,uVar2), iVar8 != 0))
                    goto LAB_14186bc46;
                    if (uStack0000000000000058 == (undefined8 *)0x0) {
                      lVar14 = 0;
                    }
                    else {
                      lVar14 = uStack0000000000000058[-1];
                    }
                    puVar6 = uStack0000000000000058;
                    if (lVar9 != lVar14) {
                      if (uStack0000000000000058 == (undefined8 *)0x0) {
                        lVar14 = 0;
                      }
                      else {
                        lVar14 = uStack0000000000000058[-1];
                      }
                      lVar15 = (longlong)uStack0000000000000058 + lVar9 * 0xc;
                      FUN_1458e0bf0(lVar15,lVar15,(lVar14 - lVar9) * 0xc);
                      puVar6 = uStack0000000000000058;
                    }
                  }
                  else {
                    puVar21 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
                    if (puVar21 == (undefined8 *)0x0) {
                      puVar10 = (undefined8 *)((ulonglong)puVar10 & 0xffffffffffffff00);
                      FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,puVar10);
                      iVar8 = 6;
                      goto LAB_14186bc42;
                    }
                    puVar6 = puVar21 + 3;
                    *puVar21 = 1;
                    puVar21[2] = 0;
                    puVar21[1] = uVar2;
                    lVar14 = lVar9 * 0xc;
                    FUN_1458e0bf0(puVar6,uStack0000000000000058,lVar14);
                    if (uStack0000000000000058 == (undefined8 *)0x0) {
                      lVar15 = 0;
                    }
                    else {
                      lVar15 = uStack0000000000000058[-1];
                    }
                    FUN_1458e0bf0(lVar14 + (longlong)puVar6,
                                  (longlong)uStack0000000000000058 + lVar14,(lVar15 - lVar9) * 0xc);
                    uVar11 = 0;
                    if (uStack0000000000000058 != (undefined8 *)0x0) {
                      uVar11 = uStack0000000000000058[-1];
                    }
                    puVar21[2] = uVar11;
                    if (uStack0000000000000058 != (undefined8 *)0x0) {
                      plVar16 = uStack0000000000000058 + -3;
                      LOCK();
                      lVar9 = *plVar16;
                      *plVar16 = *plVar16 + -1;
                      UNLOCK();
                      if (lVar9 == 1) {
                        uStack0000000000000058 = puVar6;
                        FUN_144d5e390(plVar16,0);
                        puVar6 = uStack0000000000000058;
                      }
                    }
                  }
                  uStack0000000000000058 = puVar6;
                  iVar8 = 0;
                }
LAB_14186bc42:
                if (iVar8 != 0) {
LAB_14186bc46:
                  FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                                (ulonglong)puVar10 & 0xffffffffffffff00);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  (*pcVar3)();
                  return;
                }
                puVar21 = *(undefined8 **)(unaff_RBP + -0x12);
              }
              uVar17 = unaff_RBP[-0x18];
            }
            if (uVar17 <= uVar19) {
              FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,uVar18,uVar17);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              (*pcVar3)();
              return;
            }
            if (uVar17 <= uVar19) {
              FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,puVar21,uVar17);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              (*pcVar3)();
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
          piVar12 = (int *)FUN_144d89320(&uStack0000000000000060,unaff_RBP + -10);
          if (piVar12 != unaff_RBP + 8) {
            if ((&UNK_14592c548)[*piVar12] != '\0') {
              FUN_144db7760();
            }
            *piVar12 = 0;
            *piVar12 = unaff_RBP[8];
            iVar8 = unaff_RBP[0xb];
            iVar4 = unaff_RBP[0xc];
            iVar5 = unaff_RBP[0xd];
            piVar12[2] = unaff_RBP[10];
            piVar12[3] = iVar8;
            piVar12[4] = iVar4;
            piVar12[5] = iVar5;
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
      if (plVar1 != (longlong *)0x0) {
        cVar7 = FUN_144de8da0(plVar1);
        if ((cVar7 != '\0') && (cVar7 = FUN_144dde600(plVar1), cVar7 != '\0')) {
          (**(code **)(*plVar1 + 0x148))(plVar1,0);
          FUN_144d5e390(plVar1,0);
        }
        unaff_RBP[-0xc] = 0;
        unaff_RBP[-0xb] = 0;
      }
      puVar21 = (undefined8 *)((longlong)puVar21 + 1);
      uVar18 = (ulonglong)(uVar19 + 1);
      *(undefined8 **)(unaff_RBP + -0x12) = puVar21;
      unaff_R13 = unaff_R13 + 2;
    } while (uVar19 + 1 < uVar20);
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


