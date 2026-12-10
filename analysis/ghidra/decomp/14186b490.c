
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14186b490(longlong param_1,undefined8 param_2,int param_3,undefined4 param_4,
                  undefined8 *param_5,char param_6)

{
  code *pcVar1;
  longlong *plVar2;
  undefined8 *puVar3;
  char cVar4;
  int iVar5;
  undefined8 uVar6;
  int *piVar7;
  ulonglong uVar8;
  longlong lVar9;
  undefined8 *puVar10;
  longlong lVar11;
  longlong *plVar12;
  ulonglong uVar13;
  uint uVar14;
  uint uVar15;
  longlong lVar16;
  longlong lVar17;
  uint uVar18;
  longlong unaff_GS_OFFSET;
  undefined1 auStack_198 [32];
  undefined8 *puStack_178;
  undefined *puStack_170;
  undefined *puStack_168;
  undefined *puStack_160;
  ulonglong uStack_158;
  undefined1 uStack_150;
  undefined8 uStack_148;
  undefined8 *puStack_140;
  undefined1 auStack_138 [16];
  int iStack_128;
  uint uStack_124;
  undefined4 uStack_120;
  undefined8 uStack_11c;
  undefined4 uStack_114;
  char cStack_110;
  ulonglong uStack_108;
  longlong lStack_100;
  undefined8 uStack_f8;
  longlong lStack_f0;
  int iStack_e8;
  longlong lStack_e0;
  int iStack_d8;
  int iStack_d4;
  undefined8 uStack_d0;
  longlong *plStack_c8;
  int aiStack_c0 [6];
  int aiStack_a8 [2];
  int iStack_a0;
  int iStack_9c;
  int iStack_98;
  int iStack_94;
  int aiStack_90 [2];
  int iStack_88;
  int iStack_84;
  int iStack_80;
  int iStack_7c;
  int aiStack_78 [2];
  int iStack_70;
  int iStack_6c;
  int iStack_68;
  int iStack_64;
  ulonglong uStack_60;
  
  uStack_60 = _DAT_1492dbf00 ^ (ulonglong)auStack_198;
  lVar16 = 0;
  iStack_e8 = param_3;
  uStack_d0 = param_2;
  FUN_144e664a0(param_2);
  if (*(int *)(param_1 + 0x160) == 0) {
    puStack_168 = (undefined *)((ulonglong)puStack_168 & 0xffffffff00000000);
    puStack_170 = (undefined *)((ulonglong)puStack_170 & 0xffffffffffffff00);
    puStack_178 = (undefined8 *)&UNK_14619f748;
    FUN_144d5cf20(&UNK_14619f8a0,&UNK_14619f470,0x22f,&UNK_14619f868);
    goto code_r0x00014186bee4;
  }
  if (param_3 < 1) {
    puStack_170 = (undefined *)((ulonglong)puStack_170 & 0xffffffff00000000);
    puStack_178 = (undefined8 *)((ulonglong)puStack_178 & 0xffffffffffffff00);
    FUN_144d5d2d0(&UNK_14619f8a0,&UNK_14619f470,0x230,&UNK_14619f8c0);
    goto code_r0x00014186bee4;
  }
  uStack_114 = *(undefined4 *)(param_5 + 1);
  uStack_11c = *param_5;
  uStack_124 = (*(int *)(param_1 + 0x150) + -1 + param_3) / param_3;
  uStack_108 = 0;
  lStack_100 = 0;
  uStack_f8 = 0;
  uVar15 = ((*(int *)(param_1 + 0x158) + -1 + param_3) / param_3) * uStack_124;
  lStack_f0 = 0;
  cStack_110 = param_6;
  iStack_128 = param_3;
  uStack_120 = param_4;
  FUN_14185e870(&uStack_108,uVar15 * 3);
  if (uVar15 < (uint)uStack_f8) {
    uVar18 = (uint)uStack_f8;
    uVar14 = uVar15;
    do {
      lVar9 = lStack_f0;
      uVar13 = (ulonglong)uVar14;
      lVar17 = *(longlong *)(lStack_f0 + 8 + uVar13 * 0x10);
      if (lVar17 != 0) {
        *(undefined4 *)(lStack_f0 + uVar13 * 0x10) = 0;
        FUN_144d5e390(lVar17,0);
        *(undefined8 *)(lVar9 + 8 + uVar13 * 0x10) = 0;
        *(undefined4 *)(lVar9 + 4 + uVar13 * 0x10) = 0;
        uVar18 = (uint)uStack_f8;
      }
      uVar14 = uVar14 + 1;
    } while (uVar14 < uVar18);
    param_2 = uStack_d0;
LAB_14186b6b8:
    uStack_f8 = CONCAT44(uStack_f8._4_4_,uVar15);
  }
  else if ((uint)uStack_f8 < uVar15) {
    if (uStack_f8._4_4_ < uVar15) {
      uStack_f8._4_4_ = uStack_f8._4_4_ + (uStack_f8._4_4_ + 1 >> 1);
      if (uStack_f8._4_4_ < 2) {
        uStack_f8._4_4_ = 2;
      }
      if (uStack_f8._4_4_ < uVar15) {
        uStack_f8._4_4_ = uVar15;
      }
      lStack_f0 = FUN_144d5e4c0(lStack_f0,(ulonglong)uStack_f8._4_4_ << 4,0);
      if (lStack_f0 == 0) {
        puStack_168 = (undefined *)((ulonglong)puStack_168 & 0xffffffff00000000);
        puStack_170 = (undefined *)((ulonglong)puStack_170 & 0xffffffffffffff00);
        puStack_178 = (undefined8 *)&UNK_14592f848;
        FUN_144d5cf20(&UNK_1461a1940,&UNK_14592f2a8,0xd7,&UNK_14592f858);
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
    }
    FUN_1458e1290((ulonglong)(uint)uStack_f8 * 0x10 + lStack_f0,0,
                  (ulonglong)(uVar15 - (uint)uStack_f8) << 4);
    goto LAB_14186b6b8;
  }
  uVar6 = _DAT_1496d6908;
  if ((*(int *)(*(longlong *)(*(longlong *)(unaff_GS_OFFSET + 0x58) + (ulonglong)__tls_index * 8) +
               0x1018) < _DAT_149528638) && (FUN_14588fb6c(&DAT_149528638), _DAT_149528638 == -1)) {
    FUN_144d86a00(&DAT_149528630,&UNK_14619f850,1);
    FUN_14588fae8(&UNK_1458ed0b0);
    FUN_14588fb00(&DAT_149528638);
  }
  uVar13 = _DAT_149528630 + 8;
  if (_DAT_149528630 == 0) {
    uVar13 = 0x149551cc8;
  }
  puStack_178 = (undefined8 *)FUN_144d5e2b0(0x20,0);
  if (puStack_178 == (undefined8 *)0x0) {
    puStack_178 = (undefined8 *)0x0;
  }
  else {
    *puStack_178 = &UNK_14619fb80;
  }
  puStack_178[2] = FUN_1418673d0;
  puStack_160 = (undefined *)CONCAT71(puStack_160._1_7_,1);
  puStack_178[3] = &iStack_128;
  puStack_168 = (undefined *)CONCAT44(puStack_168._4_4_,0xffffffff);
  puStack_170 = (undefined *)CONCAT44(puStack_170._4_4_,uVar15);
  puStack_178[1] = param_1;
  uStack_148 = 0;
  puStack_140 = (undefined8 *)0x0;
  uStack_158 = uVar13;
  uVar6 = FUN_1450655f0(uVar6,&uStack_148,0,0);
  FUN_144e6f8b0(&uStack_148);
  FUN_14506e060(_DAT_1496d6908,uVar6);
  uVar18 = 0;
  if (uVar15 != 0) {
    lStack_e0 = 0;
    do {
      lVar17 = lStack_e0;
      uVar14 = uVar18 * 3;
      if ((uint)uStack_108 <= uVar14) {
        uStack_150 = 1;
        uStack_158 = uStack_158 & 0xffffffffffffff00;
        puStack_160 = &UNK_14592c57b;
        puStack_168 = &UNK_14592f2a0;
        puStack_170 = &UNK_14592f1f8;
        puStack_178 = (undefined8 *)(uStack_108 & 0xffffffff);
        FUN_144d5d680(&UNK_14619fc00,&UNK_14592f2a8,0xf2,uVar14);
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
      FUN_141864610(&plStack_c8,(ulonglong)uVar14 * 0x60 + lStack_100);
      plVar2 = plStack_c8;
      iVar5 = (**(code **)(*plStack_c8 + 0x1c8))(plStack_c8);
      if (iVar5 != 0) {
        FUN_144d88c40(auStack_138);
        FUN_144db4950(aiStack_a8,plVar2);
        FUN_144db4a10(aiStack_c0,&UNK_145d9ed54);
        piVar7 = (int *)FUN_144d89320(auStack_138);
        if (piVar7 != aiStack_a8) {
          if ((&UNK_14592c548)[*piVar7] != '\0') {
            FUN_144db7760();
          }
          *piVar7 = 0;
          *piVar7 = aiStack_a8[0];
          piVar7[2] = iStack_a0;
          piVar7[3] = iStack_9c;
          piVar7[4] = iStack_98;
          piVar7[5] = iStack_94;
          aiStack_a8[0] = 0;
        }
        if ((&UNK_14592c548)[aiStack_c0[0]] != '\0') {
          FUN_144db7760(aiStack_c0);
        }
        if ((&UNK_14592c548)[aiStack_a8[0]] != '\0') {
          FUN_144db7760(aiStack_a8);
        }
        iStack_d8 = (uVar18 % uStack_124) * iStack_e8;
        iStack_d4 = (uVar18 / uStack_124) * iStack_e8;
        func_0x000144db30f0(aiStack_90,&iStack_d8);
        FUN_144db4a10(aiStack_c0,&UNK_1460c15b8);
        piVar7 = (int *)FUN_144d89320(auStack_138,aiStack_c0);
        if (piVar7 != aiStack_90) {
          if ((&UNK_14592c548)[*piVar7] != '\0') {
            FUN_144db7760(piVar7);
          }
          *piVar7 = 0;
          *piVar7 = aiStack_90[0];
          piVar7[2] = iStack_88;
          piVar7[3] = iStack_84;
          piVar7[4] = iStack_80;
          piVar7[5] = iStack_7c;
          aiStack_90[0] = 0;
        }
        if ((&UNK_14592c548)[aiStack_c0[0]] != '\0') {
          FUN_144db7760(aiStack_c0);
        }
        if ((&UNK_14592c548)[aiStack_90[0]] != '\0') {
          FUN_144db7760(aiStack_90);
        }
        if (param_6 != '\0') {
          puStack_140 = (undefined8 *)0x0;
          if ((uint)uStack_f8 <= uVar18) {
            uStack_150 = 1;
            uStack_158 = uStack_158 & 0xffffffffffffff00;
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = &UNK_14592f1f8;
            puStack_178 = (undefined8 *)(uStack_f8 & 0xffffffff);
            FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,uVar18);
            FUN_144d5cf00();
            pcVar1 = (code *)swi(3);
            (*pcVar1)();
            return;
          }
          FUN_14018ba20(&puStack_140,*(undefined4 *)(lStack_f0 + lVar16));
          if ((uint)uStack_f8 <= uVar18) {
            uStack_150 = 1;
            uStack_158 = uStack_158 & 0xffffffffffffff00;
            puStack_178 = (undefined8 *)(uStack_f8 & 0xffffffff);
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = &UNK_14592f1f8;
            FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,uVar18);
            FUN_144d5cf00();
            pcVar1 = (code *)swi(3);
            (*pcVar1)();
            return;
          }
          if (*(int *)(lStack_f0 + lVar16) != 0) {
            if (puStack_140 != (undefined8 *)0x0) {
              if (puStack_140[-3] != 1) {
                if (puStack_140 == (undefined8 *)0x0) {
                  iVar5 = FUN_1400db8b0(&puStack_140,0);
                }
                else {
                  uVar13 = puStack_140[-2];
                  lVar17 = puStack_140[-1];
                  if (puStack_140[-3] == 1) {
                    if (puStack_140 == (undefined8 *)0x0) {
                      uVar8 = 0;
                    }
                    else {
                      uVar8 = puStack_140[-2];
                    }
                    if ((uVar8 < uVar13) && (iVar5 = FUN_1401177d0(&puStack_140,uVar13), iVar5 != 0)
                       ) goto LAB_14186bc46;
                    if (puStack_140 == (undefined8 *)0x0) {
                      lVar9 = 0;
                    }
                    else {
                      lVar9 = puStack_140[-1];
                    }
                    puVar3 = puStack_140;
                    if (lVar17 != lVar9) {
                      if (puStack_140 == (undefined8 *)0x0) {
                        lVar9 = 0;
                      }
                      else {
                        lVar9 = puStack_140[-1];
                      }
                      lVar11 = (longlong)puStack_140 + lVar17 * 0xc;
                      FUN_1458e0bf0(lVar11,lVar11,(lVar9 - lVar17) * 0xc);
                      puVar3 = puStack_140;
                    }
                  }
                  else {
                    puVar10 = (undefined8 *)FUN_144d5e2b0((uVar13 + 2) * 0xc,0);
                    if (puVar10 == (undefined8 *)0x0) {
                      puStack_170 = (undefined *)((ulonglong)puStack_170 & 0xffffffff00000000);
                      puStack_178 = (undefined8 *)((ulonglong)puStack_178 & 0xffffffffffffff00);
                      FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
                      iVar5 = 6;
                      goto LAB_14186bc42;
                    }
                    puVar3 = puVar10 + 3;
                    *puVar10 = 1;
                    puVar10[2] = 0;
                    puVar10[1] = uVar13;
                    lVar9 = lVar17 * 0xc;
                    FUN_1458e0bf0(puVar3,puStack_140,lVar9);
                    if (puStack_140 == (undefined8 *)0x0) {
                      lVar11 = 0;
                    }
                    else {
                      lVar11 = puStack_140[-1];
                    }
                    FUN_1458e0bf0(lVar9 + (longlong)puVar3,(longlong)puStack_140 + lVar9,
                                  (lVar11 - lVar17) * 0xc);
                    uVar6 = 0;
                    if (puStack_140 != (undefined8 *)0x0) {
                      uVar6 = puStack_140[-1];
                    }
                    puVar10[2] = uVar6;
                    if (puStack_140 != (undefined8 *)0x0) {
                      plVar12 = puStack_140 + -3;
                      LOCK();
                      lVar17 = *plVar12;
                      *plVar12 = *plVar12 + -1;
                      UNLOCK();
                      if (lVar17 == 1) {
                        puStack_140 = puVar3;
                        FUN_144d5e390(plVar12,0);
                        puVar3 = puStack_140;
                      }
                    }
                  }
                  puStack_140 = puVar3;
                  iVar5 = 0;
                }
LAB_14186bc42:
                if (iVar5 != 0) {
LAB_14186bc46:
                  puStack_170 = (undefined *)((ulonglong)puStack_170 & 0xffffffff00000000);
                  puStack_178 = (undefined8 *)((ulonglong)puStack_178 & 0xffffffffffffff00);
                  FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
                  FUN_144d5cf00();
                  pcVar1 = (code *)swi(3);
                  (*pcVar1)();
                  return;
                }
                lVar17 = lStack_e0;
              }
            }
            if ((uint)uStack_f8 <= uVar18) {
              puStack_178 = (undefined8 *)(ulonglong)(uint)uStack_f8;
              uStack_150 = 1;
              uStack_158 = (ulonglong)uStack_158._1_7_ << 8;
              puStack_160 = &UNK_14592c57b;
              puStack_168 = &UNK_14592f2a0;
              puStack_170 = &UNK_14592f1f8;
              FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,uVar18);
              FUN_144d5cf00();
              pcVar1 = (code *)swi(3);
              (*pcVar1)();
              return;
            }
            if ((uint)uStack_f8 <= uVar18) {
              puStack_178 = (undefined8 *)(ulonglong)(uint)uStack_f8;
              uStack_150 = 1;
              uStack_158 = (ulonglong)uStack_158._1_7_ << 8;
              puStack_160 = &UNK_14592c57b;
              puStack_168 = &UNK_14592f2a0;
              puStack_170 = &UNK_14592f1f8;
              FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,lVar17);
              FUN_144d5cf00();
              pcVar1 = (code *)swi(3);
              (*pcVar1)();
              return;
            }
            FUN_1458e0bf0(puStack_140,*(undefined8 *)(lStack_f0 + 8 + lVar16),
                          (ulonglong)*(uint *)(lStack_f0 + lVar16) * 0xc);
          }
          FUN_144db3bd0(aiStack_78,&uStack_148);
          FUN_144db4a10(aiStack_c0,&UNK_145fa9ecc);
          piVar7 = (int *)FUN_144d89320(auStack_138,aiStack_c0);
          if (piVar7 != aiStack_78) {
            if ((&UNK_14592c548)[*piVar7] != '\0') {
              FUN_144db7760();
            }
            *piVar7 = 0;
            *piVar7 = aiStack_78[0];
            piVar7[2] = iStack_70;
            piVar7[3] = iStack_6c;
            piVar7[4] = iStack_68;
            piVar7[5] = iStack_64;
            aiStack_78[0] = 0;
          }
          if ((&UNK_14592c548)[aiStack_c0[0]] != '\0') {
            FUN_144db7760(aiStack_c0);
          }
          if ((&UNK_14592c548)[aiStack_78[0]] != '\0') {
            FUN_144db7760(aiStack_78);
          }
          FUN_14013b000(&puStack_140);
          param_2 = uStack_d0;
        }
        FUN_144db46d0(aiStack_c0,auStack_138);
        FUN_144e6c7a0(param_2,aiStack_c0);
        if ((&UNK_14592c548)[aiStack_c0[0]] != '\0') {
          FUN_144db7760(aiStack_c0);
        }
        func_0x000144d88d50(auStack_138);
      }
      if (plVar2 != (longlong *)0x0) {
        cVar4 = FUN_144de8da0(plVar2);
        if ((cVar4 != '\0') && (cVar4 = FUN_144dde600(plVar2), cVar4 != '\0')) {
          (**(code **)(*plVar2 + 0x148))(plVar2,0);
          FUN_144d5e390(plVar2,0);
        }
        plStack_c8 = (longlong *)0x0;
      }
      lStack_e0 = lVar17 + 1;
      uVar18 = uVar18 + 1;
      lVar16 = lVar16 + 0x10;
    } while (uVar18 < uVar15);
  }
  if ((lStack_f0 != 0) && (FUN_141867560(&uStack_f8), lStack_f0 != 0)) {
    FUN_144d5e390(lStack_f0,0);
    lStack_f0 = 0;
    uStack_f8 = uStack_f8 & 0xffffffff;
  }
  FUN_141863f00(&uStack_108);
code_r0x00014186bee4:
  FUN_14588fce0(uStack_60 ^ (ulonglong)auStack_198);
  return;
}


