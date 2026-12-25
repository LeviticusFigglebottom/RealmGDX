
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141839a40(uint *param_1,undefined8 *param_2,longlong param_3)

{
  ulonglong uVar1;
  code *pcVar2;
  undefined8 *puVar3;
  int iVar4;
  int iVar5;
  ulonglong uVar6;
  longlong lVar7;
  undefined8 *puVar8;
  int *piVar9;
  undefined *puVar10;
  longlong *plVar11;
  longlong lVar12;
  undefined8 uVar13;
  longlong lVar14;
  undefined8 uVar15;
  undefined1 auStack_1b8 [32];
  undefined *puStack_198;
  ulonglong uStack_190;
  undefined4 uStack_188;
  undefined8 *puStack_178;
  undefined1 auStack_170 [8];
  undefined8 *puStack_168;
  undefined1 auStack_160 [8];
  undefined8 *puStack_158;
  undefined1 auStack_150 [8];
  undefined8 *puStack_148;
  undefined1 auStack_140 [8];
  undefined8 *puStack_138;
  undefined1 auStack_130 [8];
  undefined1 auStack_128 [8];
  longlong lStack_120;
  undefined1 auStack_118 [8];
  longlong lStack_110;
  longlong lStack_108;
  undefined8 uStack_100;
  undefined1 auStack_f8 [8];
  int aiStack_f0 [2];
  int iStack_e8;
  int iStack_e4;
  int iStack_e0;
  int iStack_dc;
  int aiStack_d8 [2];
  int iStack_d0;
  int iStack_cc;
  int iStack_c8;
  int iStack_c4;
  int aiStack_c0 [2];
  int iStack_b8;
  int iStack_b4;
  int iStack_b0;
  int iStack_ac;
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
  int aiStack_60 [2];
  undefined8 uStack_58;
  undefined8 uStack_50;
  ulonglong uStack_48;
  
  uStack_48 = _DAT_1492dbf00 ^ (ulonglong)auStack_1b8;
  puStack_178 = param_2;
  lStack_108 = param_3;
  if (*param_1 == 0) goto FUN_14183aa66;
  FUN_144e664a0(auStack_130);
  FUN_144e6d6a0(auStack_130,0xd);
  puStack_138 = (undefined8 *)0x0;
  puStack_148 = (undefined8 *)0x0;
  puStack_158 = (undefined8 *)0x0;
  puStack_168 = (undefined8 *)0x0;
  lStack_110 = 0;
  lStack_120 = 0;
  FUN_14018ba20(&puStack_138,*param_1);
  FUN_14018ba20(&puStack_148,param_1[4]);
  FUN_14018b640(&puStack_158,param_1[8]);
  FUN_14018b8e0(&puStack_168,param_1[0xc]);
  FUN_14018b8e0(&lStack_110,param_1[0x10]);
  FUN_1400cb3d0(&lStack_120,param_1[0x14]);
  iVar5 = 6;
  if ((puStack_138 != (undefined8 *)0x0) && (puStack_138[-3] != 1)) {
    if (puStack_138 == (undefined8 *)0x0) {
      iVar4 = FUN_1400db8b0(&puStack_138,0);
    }
    else {
      uVar1 = puStack_138[-2];
      lVar12 = puStack_138[-1];
      if (puStack_138[-3] == 1) {
        if (puStack_138 == (undefined8 *)0x0) {
          uVar6 = 0;
        }
        else {
          uVar6 = puStack_138[-2];
        }
        if ((uVar6 < uVar1) && (iVar4 = FUN_1401177d0(&puStack_138,uVar1), iVar4 != 0))
        goto LAB_141839cd0;
        if (puStack_138 == (undefined8 *)0x0) {
          lVar7 = 0;
        }
        else {
          lVar7 = puStack_138[-1];
        }
        puVar3 = puStack_138;
        if (lVar12 != lVar7) {
          if (puStack_138 == (undefined8 *)0x0) {
            lVar7 = 0;
          }
          else {
            lVar7 = puStack_138[-1];
          }
          lVar14 = (longlong)puStack_138 + lVar12 * 0xc;
          FUN_1458e0bf0(lVar14,lVar14,(lVar7 - lVar12) * 0xc);
          puVar3 = puStack_138;
        }
      }
      else {
        puVar8 = (undefined8 *)FUN_144d5e2b0((uVar1 + 2) * 0xc,0);
        if (puVar8 == (undefined8 *)0x0) {
          uStack_190 = uStack_190 & 0xffffffff00000000;
          puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
          iVar4 = 6;
          goto LAB_141839ccc;
        }
        puVar3 = puVar8 + 3;
        *puVar8 = 1;
        puVar8[2] = 0;
        puVar8[1] = uVar1;
        lVar14 = lVar12 * 0xc;
        FUN_1458e0bf0(puVar3,puStack_138,lVar14);
        lVar7 = 0;
        if (puStack_138 != (undefined8 *)0x0) {
          lVar7 = puStack_138[-1];
        }
        FUN_1458e0bf0(lVar14 + (longlong)puVar3,lVar14 + (longlong)puStack_138,
                      (lVar7 - lVar12) * 0xc);
        if (puStack_138 == (undefined8 *)0x0) {
          uVar15 = 0;
        }
        else {
          uVar15 = puStack_138[-1];
        }
        puVar8[2] = uVar15;
        if (puStack_138 != (undefined8 *)0x0) {
          plVar11 = puStack_138 + -3;
          LOCK();
          lVar12 = *plVar11;
          *plVar11 = *plVar11 + -1;
          UNLOCK();
          if (lVar12 == 1) {
            puStack_138 = puVar3;
            FUN_144d5e390(plVar11,0);
            puVar3 = puStack_138;
          }
        }
      }
      puStack_138 = puVar3;
      iVar4 = 0;
    }
LAB_141839ccc:
    if (iVar4 != 0) {
LAB_141839cd0:
      uStack_190 = uStack_190 & 0xffffffff00000000;
      puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
  }
  FUN_1458e0bf0(puStack_138,*(undefined8 *)(param_1 + 2),(ulonglong)*param_1 * 0xc);
  if ((puStack_148 != (undefined8 *)0x0) && (puStack_148[-3] != 1)) {
    if (puStack_148 == (undefined8 *)0x0) {
      iVar4 = FUN_1400db8b0(&puStack_148,0);
    }
    else {
      uVar1 = puStack_148[-2];
      lVar12 = puStack_148[-1];
      if (puStack_148[-3] == 1) {
        if (puStack_148 == (undefined8 *)0x0) {
          uVar6 = 0;
        }
        else {
          uVar6 = puStack_148[-2];
        }
        if ((uVar6 < uVar1) && (iVar4 = FUN_1401177d0(&puStack_148,uVar1), iVar4 != 0))
        goto LAB_141839edb;
        if (puStack_148 == (undefined8 *)0x0) {
          lVar7 = 0;
        }
        else {
          lVar7 = puStack_148[-1];
        }
        puVar3 = puStack_148;
        if (lVar12 != lVar7) {
          if (puStack_148 == (undefined8 *)0x0) {
            lVar7 = 0;
          }
          else {
            lVar7 = puStack_148[-1];
          }
          lVar14 = (longlong)puStack_148 + lVar12 * 0xc;
          FUN_1458e0bf0(lVar14,lVar14,(lVar7 - lVar12) * 0xc);
          puVar3 = puStack_148;
        }
      }
      else {
        puVar8 = (undefined8 *)FUN_144d5e2b0((uVar1 + 2) * 0xc,0);
        if (puVar8 == (undefined8 *)0x0) {
          uStack_190 = uStack_190 & 0xffffffff00000000;
          puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
          iVar4 = 6;
          goto LAB_141839ed7;
        }
        puVar3 = puVar8 + 3;
        *puVar8 = 1;
        puVar8[2] = 0;
        puVar8[1] = uVar1;
        lVar14 = lVar12 * 0xc;
        FUN_1458e0bf0(puVar3,puStack_148,lVar14);
        lVar7 = 0;
        if (puStack_148 != (undefined8 *)0x0) {
          lVar7 = puStack_148[-1];
        }
        FUN_1458e0bf0((longlong)puVar3 + lVar14,(longlong)puStack_148 + lVar14,
                      (lVar7 - lVar12) * 0xc);
        if (puStack_148 == (undefined8 *)0x0) {
          uVar15 = 0;
        }
        else {
          uVar15 = puStack_148[-1];
        }
        puVar8[2] = uVar15;
        if (puStack_148 != (undefined8 *)0x0) {
          plVar11 = puStack_148 + -3;
          LOCK();
          lVar12 = *plVar11;
          *plVar11 = *plVar11 + -1;
          UNLOCK();
          if (lVar12 == 1) {
            puStack_148 = puVar3;
            FUN_144d5e390(plVar11,0);
            puVar3 = puStack_148;
          }
        }
      }
      puStack_148 = puVar3;
      iVar4 = 0;
    }
LAB_141839ed7:
    if (iVar4 != 0) {
LAB_141839edb:
      uStack_190 = uStack_190 & 0xffffffff00000000;
      puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
  }
  FUN_1458e0bf0(puStack_148,*(undefined8 *)(param_1 + 6),(ulonglong)param_1[4] * 0xc);
  if ((puStack_158 != (undefined8 *)0x0) && (puStack_158[-3] != 1)) {
    if (puStack_158 == (undefined8 *)0x0) {
      iVar4 = FUN_1400db550(&puStack_158,0);
    }
    else {
      uVar1 = puStack_158[-2];
      lVar12 = puStack_158[-1];
      if (puStack_158[-3] == 1) {
        if (puStack_158 == (undefined8 *)0x0) {
          uVar6 = 0;
        }
        else {
          uVar6 = puStack_158[-2];
        }
        if ((uVar6 < uVar1) && (iVar4 = FUN_1401176c0(&puStack_158,uVar1), iVar4 != 0))
        goto LAB_14183a0dd;
        if (puStack_158 == (undefined8 *)0x0) {
          lVar7 = 0;
        }
        else {
          lVar7 = puStack_158[-1];
        }
        puVar3 = puStack_158;
        if (lVar12 != lVar7) {
          if (puStack_158 == (undefined8 *)0x0) {
            lVar7 = 0;
          }
          else {
            lVar7 = puStack_158[-1];
          }
          FUN_1458e0bf0(puStack_158 + lVar12 * 2,puStack_158 + lVar12 * 2,(lVar7 - lVar12) * 0x10);
          puVar3 = puStack_158;
        }
      }
      else {
        puVar8 = (undefined8 *)FUN_144d5e2b0(uVar1 * 0x10 + 0x18,0);
        if (puVar8 == (undefined8 *)0x0) {
          uStack_190 = uStack_190 & 0xffffffff00000000;
          puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145d941d8,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
          iVar4 = 6;
          goto LAB_14183a0d9;
        }
        puVar3 = puVar8 + 3;
        *puVar8 = 1;
        puVar8[2] = 0;
        puVar8[1] = uVar1;
        FUN_1458e0bf0(puVar3,puStack_158,lVar12 * 0x10);
        lVar7 = 0;
        if (puStack_158 != (undefined8 *)0x0) {
          lVar7 = puStack_158[-1];
        }
        FUN_1458e0bf0(puVar3 + lVar12 * 2,puStack_158 + lVar12 * 2,(lVar7 - lVar12) * 0x10);
        if (puStack_158 == (undefined8 *)0x0) {
          uVar15 = 0;
        }
        else {
          uVar15 = puStack_158[-1];
        }
        puVar8[2] = uVar15;
        if (puStack_158 != (undefined8 *)0x0) {
          plVar11 = puStack_158 + -3;
          LOCK();
          lVar12 = *plVar11;
          *plVar11 = *plVar11 + -1;
          UNLOCK();
          if (lVar12 == 1) {
            puStack_158 = puVar3;
            FUN_144d5e390(plVar11,0);
            puVar3 = puStack_158;
          }
        }
      }
      puStack_158 = puVar3;
      iVar4 = 0;
    }
LAB_14183a0d9:
    if (iVar4 != 0) {
LAB_14183a0dd:
      uStack_190 = uStack_190 & 0xffffffff00000000;
      puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145da2230,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
  }
  FUN_1458e0bf0(puStack_158,*(undefined8 *)(param_1 + 10),(ulonglong)param_1[8] << 4);
  if ((puStack_168 != (undefined8 *)0x0) && (puStack_168[-3] != 1)) {
    if (puStack_168 == (undefined8 *)0x0) {
      iVar5 = FUN_14018e150(&puStack_168,0);
    }
    else {
      uVar1 = puStack_168[-2];
      lVar12 = puStack_168[-1];
      if (puStack_168[-3] == 1) {
        if (puStack_168 == (undefined8 *)0x0) {
          uVar6 = 0;
        }
        else {
          uVar6 = puStack_168[-2];
        }
        if ((uVar1 <= uVar6) || (iVar5 = FUN_1401aa330(&puStack_168,uVar1), iVar5 == 0)) {
          if (puStack_168 == (undefined8 *)0x0) {
            lVar7 = 0;
          }
          else {
            lVar7 = puStack_168[-1];
          }
          puVar3 = puStack_168;
          if (lVar12 != lVar7) {
            if (puStack_168 == (undefined8 *)0x0) {
              lVar7 = 0;
            }
            else {
              lVar7 = puStack_168[-1];
            }
            FUN_1458e0bf0(puStack_168 + lVar12,puStack_168 + lVar12,(lVar7 - lVar12) * 8);
            puVar3 = puStack_168;
          }
LAB_14183a2d3:
          puStack_168 = puVar3;
          iVar5 = 0;
        }
      }
      else {
        puVar8 = (undefined8 *)FUN_144d5e2b0(uVar1 * 8 + 0x18,0);
        if (puVar8 != (undefined8 *)0x0) {
          puVar3 = puVar8 + 3;
          *puVar8 = 1;
          puVar8[2] = 0;
          puVar8[1] = uVar1;
          FUN_1458e0bf0(puVar3,puStack_168,lVar12 * 8);
          lVar7 = 0;
          if (puStack_168 != (undefined8 *)0x0) {
            lVar7 = puStack_168[-1];
          }
          FUN_1458e0bf0(puVar3 + lVar12,puStack_168 + lVar12,(lVar7 - lVar12) * 8);
          if (puStack_168 == (undefined8 *)0x0) {
            uVar15 = 0;
          }
          else {
            uVar15 = puStack_168[-1];
          }
          puVar8[2] = uVar15;
          if (puStack_168 != (undefined8 *)0x0) {
            plVar11 = puStack_168 + -3;
            LOCK();
            lVar12 = *plVar11;
            *plVar11 = *plVar11 + -1;
            UNLOCK();
            if (lVar12 == 1) {
              puStack_168 = puVar3;
              FUN_144d5e390(plVar11,0);
              puVar3 = puStack_168;
            }
          }
          goto LAB_14183a2d3;
        }
        uStack_190 = uStack_190 & 0xffffffff00000000;
        puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
        FUN_144d5d2d0(&UNK_145da2480,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
      }
    }
    if (iVar5 != 0) {
      uStack_190 = uStack_190 & 0xffffffff00000000;
      puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
  }
  FUN_1458e0bf0(puStack_168,*(undefined8 *)(param_1 + 0xe),(ulonglong)param_1[0xc] << 3);
  if ((lStack_110 != 0) && (*(longlong *)(lStack_110 + -0x18) != 1)) {
    uVar15 = 0;
    if (lStack_110 == 0) {
      uVar13 = 0;
    }
    else {
      uVar15 = *(undefined8 *)(lStack_110 + -0x10);
      uVar13 = *(undefined8 *)(lStack_110 + -8);
    }
    iVar5 = FUN_1401983a0(&lStack_110,uVar13,0,uVar15);
    if (iVar5 != 0) {
      uStack_190 = uStack_190 & 0xffffffff00000000;
      puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
  }
  FUN_1458e0bf0(lStack_110,*(undefined8 *)(param_1 + 0x12),(ulonglong)param_1[0x10] << 3);
  if ((lStack_120 != 0) && (*(longlong *)(lStack_120 + -0x18) != 1)) {
    uVar15 = 0;
    if (lStack_120 == 0) {
      uVar13 = 0;
    }
    else {
      uVar15 = *(undefined8 *)(lStack_120 + -0x10);
      uVar13 = *(undefined8 *)(lStack_120 + -8);
    }
    iVar5 = FUN_140051f60(&lStack_120,uVar13,0,uVar15);
    if (iVar5 != 0) {
      uStack_190 = uStack_190 & 0xffffffff00000000;
      puStack_198 = (undefined *)((ulonglong)puStack_198 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145d93cd8,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
  }
  FUN_1458e0bf0(lStack_120,*(undefined8 *)(param_1 + 0x16),(ulonglong)param_1[0x14] << 2);
  FUN_144db3bd0(aiStack_f0,auStack_140);
  piVar9 = (int *)FUN_144e66560(auStack_130,0);
  if (piVar9 != aiStack_f0) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_f0[0];
    piVar9[2] = iStack_e8;
    piVar9[3] = iStack_e4;
    piVar9[4] = iStack_e0;
    piVar9[5] = iStack_dc;
    aiStack_f0[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_f0[0]] != '\0') {
    FUN_144db7760(aiStack_f0);
  }
  FUN_144db3bd0(aiStack_d8,auStack_150);
  piVar9 = (int *)FUN_144e66560(auStack_130,1);
  if (piVar9 != aiStack_d8) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_d8[0];
    piVar9[2] = iStack_d0;
    piVar9[3] = iStack_cc;
    piVar9[4] = iStack_c8;
    piVar9[5] = iStack_c4;
    aiStack_d8[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_d8[0]] != '\0') {
    FUN_144db7760(aiStack_d8);
  }
  FUN_144db34c0(aiStack_c0,auStack_160);
  piVar9 = (int *)FUN_144e66560(auStack_130,3);
  if (piVar9 != aiStack_c0) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_c0[0];
    piVar9[2] = iStack_b8;
    piVar9[3] = iStack_b4;
    piVar9[4] = iStack_b0;
    piVar9[5] = iStack_ac;
    aiStack_c0[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_c0[0]] != '\0') {
    FUN_144db7760(aiStack_c0);
  }
  FUN_144db3b10(aiStack_a8,auStack_170);
  piVar9 = (int *)FUN_144e66560(auStack_130,4);
  if (piVar9 != aiStack_a8) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_a8[0];
    piVar9[2] = iStack_a0;
    piVar9[3] = iStack_9c;
    piVar9[4] = iStack_98;
    piVar9[5] = iStack_94;
    aiStack_a8[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_a8[0]] != '\0') {
    FUN_144db7760(aiStack_a8);
  }
  FUN_144db3b10(aiStack_90,auStack_118);
  piVar9 = (int *)FUN_144e66560(auStack_130,5);
  if (piVar9 != aiStack_90) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_90[0];
    piVar9[2] = iStack_88;
    piVar9[3] = iStack_84;
    piVar9[4] = iStack_80;
    piVar9[5] = iStack_7c;
    aiStack_90[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_90[0]] != '\0') {
    FUN_144db7760(aiStack_90);
  }
  FUN_144db3280(aiStack_78,auStack_128);
  piVar9 = (int *)FUN_144e66560(auStack_130,0xc);
  if (piVar9 != aiStack_78) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = aiStack_78[0];
    piVar9[2] = iStack_70;
    piVar9[3] = iStack_6c;
    piVar9[4] = iStack_68;
    piVar9[5] = iStack_64;
    aiStack_78[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_78[0]] != '\0') {
    FUN_144db7760(aiStack_78);
  }
  puVar8 = puStack_178;
  uVar15 = *puStack_178;
  puVar10 = (undefined *)FUN_144d88c40(auStack_f8);
  FUN_144e664a0(&puStack_178);
  aiStack_60[0] = 0;
  uStack_58 = 0;
  uStack_50 = 0;
  FUN_144e6e7b0(&puStack_178,0x1c,0x1495d1d28,aiStack_60);
  if ((&UNK_14592c548)[aiStack_60[0]] != '\0') {
    FUN_144db7760(aiStack_60);
  }
  uStack_190 = 0;
  puStack_198 = puVar10;
  FUN_142ff47b0(uVar15,3,auStack_130,&puStack_178);
  func_0x000144e66510(&puStack_178);
  func_0x000144d88d50(auStack_f8);
  lVar12 = lStack_108;
  uVar15 = *puVar8;
  puStack_178 = (undefined8 *)0x0;
  if (lStack_108 == 0) {
    uStack_100 = 0;
  }
  else {
    uStack_100 = FUN_1458e1830(lStack_108);
  }
  lStack_108 = lVar12;
  FUN_144d66330(&puStack_178,&lStack_108);
  iVar5 = (**(code **)(*(longlong *)*puVar8 + 0x1c8))();
  FUN_143011000(uVar15,iVar5 + -1,&puStack_178);
  if (puStack_178 != (undefined8 *)0x0) {
    LOCK();
    plVar11 = puStack_178 + -3;
    lVar12 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar12 == 1) {
      puVar8 = puStack_178 + -3;
      puStack_178 = (undefined8 *)0x0;
      FUN_144d5e390(puVar8,0);
      if (puStack_178 != (undefined8 *)0x0) {
        uStack_188 = 0;
        uStack_190 = uStack_190 & 0xffffffffffffff00;
        puStack_198 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
  }
  if (lStack_120 != 0) {
    LOCK();
    plVar11 = (longlong *)(lStack_120 + -0x18);
    lVar12 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar12 == 1) {
      lVar12 = lStack_120 + -0x18;
      lStack_120 = 0;
      FUN_144d5e390(lVar12,0);
      if (lStack_120 != 0) {
        uStack_188 = 0;
        uStack_190 = uStack_190 & 0xffffffffffffff00;
        puStack_198 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      lStack_120 = 0;
    }
  }
  if (lStack_110 != 0) {
    LOCK();
    plVar11 = (longlong *)(lStack_110 + -0x18);
    lVar12 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar12 == 1) {
      lVar12 = lStack_110 + -0x18;
      lStack_110 = 0;
      FUN_144d5e390(lVar12,0);
      if (lStack_110 != 0) {
        uStack_188 = 0;
        uStack_190 = uStack_190 & 0xffffffffffffff00;
        puStack_198 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_145935a28,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      lStack_110 = 0;
    }
  }
  if (puStack_168 != (undefined8 *)0x0) {
    LOCK();
    plVar11 = puStack_168 + -3;
    lVar12 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar12 == 1) {
      puVar8 = puStack_168 + -3;
      puStack_168 = (undefined8 *)0x0;
      FUN_144d5e390(puVar8,0);
      if (puStack_168 != (undefined8 *)0x0) {
        uStack_188 = 0;
        uStack_190 = uStack_190 & 0xffffffffffffff00;
        puStack_198 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_145935a28,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      puStack_168 = (undefined8 *)0x0;
    }
  }
  if (puStack_158 != (undefined8 *)0x0) {
    LOCK();
    plVar11 = puStack_158 + -3;
    lVar12 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar12 == 1) {
      puVar8 = puStack_158 + -3;
      puStack_158 = (undefined8 *)0x0;
      FUN_144d5e390(puVar8,0);
      if (puStack_158 != (undefined8 *)0x0) {
        uStack_188 = 0;
        uStack_190 = uStack_190 & 0xffffffffffffff00;
        puStack_198 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_145d92668,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      puStack_158 = (undefined8 *)0x0;
    }
  }
  if (puStack_148 != (undefined8 *)0x0) {
    LOCK();
    plVar11 = puStack_148 + -3;
    lVar12 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar12 == 1) {
      puVar8 = puStack_148 + -3;
      puStack_148 = (undefined8 *)0x0;
      FUN_144d5e390(puVar8,0);
      if (puStack_148 != (undefined8 *)0x0) {
        uStack_188 = 0;
        uStack_190 = uStack_190 & 0xffffffffffffff00;
        puStack_198 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      puStack_148 = (undefined8 *)0x0;
    }
  }
  if (puStack_138 != (undefined8 *)0x0) {
    LOCK();
    plVar11 = puStack_138 + -3;
    lVar12 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar12 == 1) {
      puVar8 = puStack_138 + -3;
      puStack_138 = (undefined8 *)0x0;
      FUN_144d5e390(puVar8,0);
      if (puStack_138 != (undefined8 *)0x0) {
        uStack_188 = 0;
        uStack_190 = uStack_190 & 0xffffffffffffff00;
        puStack_198 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      puStack_138 = (undefined8 *)0x0;
    }
  }
  func_0x000144e66510(auStack_130);
FUN_14183aa66:
  FUN_14588fce0(uStack_48 ^ (ulonglong)auStack_1b8);
  return;
}


