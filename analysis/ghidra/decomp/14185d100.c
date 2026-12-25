
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14185d100(uint *param_1,undefined8 *param_2,longlong param_3)

{
  uint uVar1;
  ulonglong uVar2;
  code *pcVar3;
  undefined8 *puVar4;
  int iVar5;
  int iVar6;
  ulonglong uVar7;
  longlong lVar8;
  undefined8 *puVar9;
  int *piVar10;
  undefined *puVar11;
  longlong *plVar12;
  longlong lVar13;
  undefined8 uVar14;
  longlong lVar15;
  undefined8 uVar16;
  undefined1 auStack_198 [32];
  undefined *puStack_178;
  ulonglong uStack_170;
  undefined4 uStack_168;
  undefined8 *puStack_158;
  undefined1 auStack_150 [8];
  undefined8 *puStack_148;
  undefined1 auStack_140 [8];
  undefined8 *puStack_138;
  undefined1 auStack_130 [8];
  undefined8 *puStack_128;
  undefined1 auStack_120 [8];
  longlong lStack_118;
  undefined1 auStack_110 [8];
  undefined8 *puStack_108;
  undefined1 auStack_100 [8];
  longlong lStack_f8;
  undefined8 uStack_f0;
  int aiStack_e8 [2];
  int iStack_e0;
  int iStack_dc;
  int iStack_d8;
  int iStack_d4;
  int aiStack_d0 [2];
  int iStack_c8;
  int iStack_c4;
  int iStack_c0;
  int iStack_bc;
  int aiStack_b8 [2];
  int iStack_b0;
  int iStack_ac;
  int iStack_a8;
  int iStack_a4;
  int aiStack_a0 [2];
  int iStack_98;
  int iStack_94;
  int iStack_90;
  int iStack_8c;
  int aiStack_88 [2];
  int iStack_80;
  int iStack_7c;
  int iStack_78;
  int iStack_74;
  int aiStack_70 [2];
  int iStack_68;
  int iStack_64;
  int iStack_60;
  int iStack_5c;
  int aiStack_58 [2];
  undefined8 uStack_50;
  undefined8 uStack_48;
  ulonglong uStack_40;
  
  uStack_40 = _DAT_1492dbf00 ^ (ulonglong)auStack_198;
  puStack_158 = param_2;
  lStack_f8 = param_3;
  if (*param_1 == 0) goto FUN_14185e0fb;
  puStack_108 = (undefined8 *)0x0;
  puStack_128 = (undefined8 *)0x0;
  puStack_138 = (undefined8 *)0x0;
  puStack_148 = (undefined8 *)0x0;
  FUN_14018ba20(&puStack_108,*param_1);
  FUN_14018ba20(&puStack_128,param_1[4]);
  FUN_14018b8e0(&puStack_138,param_1[8]);
  FUN_1400cb3d0(&puStack_148,param_1[0x14]);
  iVar6 = 6;
  if ((puStack_108 != (undefined8 *)0x0) && (puStack_108[-3] != 1)) {
    if (puStack_108 == (undefined8 *)0x0) {
      iVar5 = FUN_1400db8b0(&puStack_108,0);
    }
    else {
      uVar2 = puStack_108[-2];
      lVar13 = puStack_108[-1];
      if (puStack_108[-3] == 1) {
        if (puStack_108 == (undefined8 *)0x0) {
          uVar7 = 0;
        }
        else {
          uVar7 = puStack_108[-2];
        }
        if ((uVar7 < uVar2) && (iVar5 = FUN_1401177d0(&puStack_108,uVar2), iVar5 != 0))
        goto LAB_14185d35a;
        if (puStack_108 == (undefined8 *)0x0) {
          lVar8 = 0;
        }
        else {
          lVar8 = puStack_108[-1];
        }
        puVar4 = puStack_108;
        if (lVar13 != lVar8) {
          if (puStack_108 == (undefined8 *)0x0) {
            lVar8 = 0;
          }
          else {
            lVar8 = puStack_108[-1];
          }
          lVar15 = (longlong)puStack_108 + lVar13 * 0xc;
          FUN_1458e0bf0(lVar15,lVar15,(lVar8 - lVar13) * 0xc);
          puVar4 = puStack_108;
        }
      }
      else {
        puVar9 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
        if (puVar9 == (undefined8 *)0x0) {
          uStack_170 = uStack_170 & 0xffffffff00000000;
          puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
          iVar5 = 6;
          goto LAB_14185d356;
        }
        puVar4 = puVar9 + 3;
        *puVar9 = 1;
        puVar9[2] = 0;
        puVar9[1] = uVar2;
        lVar15 = lVar13 * 0xc;
        FUN_1458e0bf0(puVar4,puStack_108,lVar15);
        lVar8 = 0;
        if (puStack_108 != (undefined8 *)0x0) {
          lVar8 = puStack_108[-1];
        }
        FUN_1458e0bf0(lVar15 + (longlong)puVar4,lVar15 + (longlong)puStack_108,
                      (lVar8 - lVar13) * 0xc);
        if (puStack_108 == (undefined8 *)0x0) {
          uVar16 = 0;
        }
        else {
          uVar16 = puStack_108[-1];
        }
        puVar9[2] = uVar16;
        if (puStack_108 != (undefined8 *)0x0) {
          plVar12 = puStack_108 + -3;
          LOCK();
          lVar13 = *plVar12;
          *plVar12 = *plVar12 + -1;
          UNLOCK();
          if (lVar13 == 1) {
            puStack_108 = puVar4;
            FUN_144d5e390(plVar12,0);
            puVar4 = puStack_108;
          }
        }
      }
      puStack_108 = puVar4;
      iVar5 = 0;
    }
LAB_14185d356:
    if (iVar5 != 0) {
LAB_14185d35a:
      uStack_170 = uStack_170 & 0xffffffff00000000;
      puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(puStack_108,*(undefined8 *)(param_1 + 2),(ulonglong)*param_1 * 0xc);
  if ((puStack_128 != (undefined8 *)0x0) && (puStack_128[-3] != 1)) {
    if (puStack_128 == (undefined8 *)0x0) {
      iVar5 = FUN_1400db8b0(&puStack_128,0);
    }
    else {
      uVar2 = puStack_128[-2];
      lVar13 = puStack_128[-1];
      if (puStack_128[-3] == 1) {
        if (puStack_128 == (undefined8 *)0x0) {
          uVar7 = 0;
        }
        else {
          uVar7 = puStack_128[-2];
        }
        if ((uVar7 < uVar2) && (iVar5 = FUN_1401177d0(&puStack_128,uVar2), iVar5 != 0))
        goto LAB_14185d567;
        if (puStack_128 == (undefined8 *)0x0) {
          lVar8 = 0;
        }
        else {
          lVar8 = puStack_128[-1];
        }
        puVar4 = puStack_128;
        if (lVar13 != lVar8) {
          if (puStack_128 == (undefined8 *)0x0) {
            lVar8 = 0;
          }
          else {
            lVar8 = puStack_128[-1];
          }
          lVar15 = (longlong)puStack_128 + lVar13 * 0xc;
          FUN_1458e0bf0(lVar15,lVar15,(lVar8 - lVar13) * 0xc);
          puVar4 = puStack_128;
        }
      }
      else {
        puVar9 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
        if (puVar9 == (undefined8 *)0x0) {
          uStack_170 = uStack_170 & 0xffffffff00000000;
          puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
          iVar5 = 6;
          goto LAB_14185d563;
        }
        puVar4 = puVar9 + 3;
        *puVar9 = 1;
        puVar9[2] = 0;
        puVar9[1] = uVar2;
        lVar15 = lVar13 * 0xc;
        FUN_1458e0bf0(puVar4,puStack_128,lVar15);
        lVar8 = 0;
        if (puStack_128 != (undefined8 *)0x0) {
          lVar8 = puStack_128[-1];
        }
        FUN_1458e0bf0((longlong)puVar4 + lVar15,(longlong)puStack_128 + lVar15,
                      (lVar8 - lVar13) * 0xc);
        if (puStack_128 == (undefined8 *)0x0) {
          uVar16 = 0;
        }
        else {
          uVar16 = puStack_128[-1];
        }
        puVar9[2] = uVar16;
        if (puStack_128 != (undefined8 *)0x0) {
          plVar12 = puStack_128 + -3;
          LOCK();
          lVar13 = *plVar12;
          *plVar12 = *plVar12 + -1;
          UNLOCK();
          if (lVar13 == 1) {
            puStack_128 = puVar4;
            FUN_144d5e390(plVar12,0);
            puVar4 = puStack_128;
          }
        }
      }
      puStack_128 = puVar4;
      iVar5 = 0;
    }
LAB_14185d563:
    if (iVar5 != 0) {
LAB_14185d567:
      uStack_170 = uStack_170 & 0xffffffff00000000;
      puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(puStack_128,*(undefined8 *)(param_1 + 6),(ulonglong)param_1[4] * 0xc);
  if ((puStack_138 != (undefined8 *)0x0) && (puStack_138[-3] != 1)) {
    if (puStack_138 == (undefined8 *)0x0) {
      iVar5 = FUN_14018e150(&puStack_138,0);
    }
    else {
      uVar2 = puStack_138[-2];
      lVar13 = puStack_138[-1];
      if (puStack_138[-3] == 1) {
        if (puStack_138 == (undefined8 *)0x0) {
          uVar7 = 0;
        }
        else {
          uVar7 = puStack_138[-2];
        }
        if ((uVar7 < uVar2) && (iVar5 = FUN_1401aa330(&puStack_138,uVar2), iVar5 != 0))
        goto LAB_14185d762;
        if (puStack_138 == (undefined8 *)0x0) {
          lVar8 = 0;
        }
        else {
          lVar8 = puStack_138[-1];
        }
        puVar4 = puStack_138;
        if (lVar13 != lVar8) {
          if (puStack_138 == (undefined8 *)0x0) {
            lVar8 = 0;
          }
          else {
            lVar8 = puStack_138[-1];
          }
          FUN_1458e0bf0(puStack_138 + lVar13,puStack_138 + lVar13,(lVar8 - lVar13) * 8);
          puVar4 = puStack_138;
        }
      }
      else {
        puVar9 = (undefined8 *)FUN_144d5e2b0(uVar2 * 8 + 0x18,0);
        if (puVar9 == (undefined8 *)0x0) {
          uStack_170 = uStack_170 & 0xffffffff00000000;
          puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145da2480,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
          iVar5 = 6;
          goto LAB_14185d75e;
        }
        puVar4 = puVar9 + 3;
        *puVar9 = 1;
        puVar9[2] = 0;
        puVar9[1] = uVar2;
        FUN_1458e0bf0(puVar4,puStack_138,lVar13 * 8);
        lVar8 = 0;
        if (puStack_138 != (undefined8 *)0x0) {
          lVar8 = puStack_138[-1];
        }
        FUN_1458e0bf0(puVar4 + lVar13,puStack_138 + lVar13,(lVar8 - lVar13) * 8);
        if (puStack_138 == (undefined8 *)0x0) {
          uVar16 = 0;
        }
        else {
          uVar16 = puStack_138[-1];
        }
        puVar9[2] = uVar16;
        if (puStack_138 != (undefined8 *)0x0) {
          plVar12 = puStack_138 + -3;
          LOCK();
          lVar13 = *plVar12;
          *plVar12 = *plVar12 + -1;
          UNLOCK();
          if (lVar13 == 1) {
            puStack_138 = puVar4;
            FUN_144d5e390(plVar12,0);
            puVar4 = puStack_138;
          }
        }
      }
      puStack_138 = puVar4;
      iVar5 = 0;
    }
LAB_14185d75e:
    if (iVar5 != 0) {
LAB_14185d762:
      uStack_170 = uStack_170 & 0xffffffff00000000;
      puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(puStack_138,*(undefined8 *)(param_1 + 10),(ulonglong)param_1[8] << 3);
  if ((puStack_148 != (undefined8 *)0x0) && (puStack_148[-3] != 1)) {
    if (puStack_148 == (undefined8 *)0x0) {
      iVar6 = FUN_14004a240(&puStack_148,0);
    }
    else {
      uVar2 = puStack_148[-2];
      lVar13 = puStack_148[-1];
      if (puStack_148[-3] == 1) {
        if (puStack_148 == (undefined8 *)0x0) {
          uVar7 = 0;
        }
        else {
          uVar7 = puStack_148[-2];
        }
        if ((uVar2 <= uVar7) || (iVar6 = FUN_140055230(&puStack_148,uVar2), iVar6 == 0)) {
          if (puStack_148 == (undefined8 *)0x0) {
            lVar8 = 0;
          }
          else {
            lVar8 = puStack_148[-1];
          }
          puVar4 = puStack_148;
          if (lVar13 != lVar8) {
            if (puStack_148 == (undefined8 *)0x0) {
              lVar8 = 0;
            }
            else {
              lVar8 = puStack_148[-1];
            }
            lVar15 = (longlong)puStack_148 + lVar13 * 4;
            FUN_1458e0bf0(lVar15,lVar15,(lVar8 - lVar13) * 4);
            puVar4 = puStack_148;
          }
LAB_14185d95a:
          puStack_148 = puVar4;
          iVar6 = 0;
        }
      }
      else {
        puVar9 = (undefined8 *)FUN_144d5e2b0(uVar2 * 4 + 0x18,0);
        if (puVar9 != (undefined8 *)0x0) {
          puVar4 = puVar9 + 3;
          *puVar9 = 1;
          puVar9[2] = 0;
          puVar9[1] = uVar2;
          lVar8 = lVar13 * 4;
          FUN_1458e0bf0(puVar4,puStack_148,lVar8);
          lVar15 = 0;
          if (puStack_148 != (undefined8 *)0x0) {
            lVar15 = puStack_148[-1];
          }
          FUN_1458e0bf0(lVar8 + (longlong)puVar4,lVar8 + (longlong)puStack_148,(lVar15 - lVar13) * 4
                       );
          if (puStack_148 == (undefined8 *)0x0) {
            uVar16 = 0;
          }
          else {
            uVar16 = puStack_148[-1];
          }
          puVar9[2] = uVar16;
          if (puStack_148 != (undefined8 *)0x0) {
            plVar12 = puStack_148 + -3;
            LOCK();
            lVar13 = *plVar12;
            *plVar12 = *plVar12 + -1;
            UNLOCK();
            if (lVar13 == 1) {
              puStack_148 = puVar4;
              FUN_144d5e390(plVar12,0);
              puVar4 = puStack_148;
            }
          }
          goto LAB_14185d95a;
        }
        uStack_170 = uStack_170 & 0xffffffff00000000;
        puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
        FUN_144d5d2d0(&UNK_145936d18,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
      }
    }
    if (iVar6 != 0) {
      uStack_170 = uStack_170 & 0xffffffff00000000;
      puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145d93cd8,&UNK_14592f0b8,0xb1,&UNK_14592f440);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(puStack_148,*(undefined8 *)(param_1 + 0x16),(ulonglong)param_1[0x14] << 2);
  FUN_144e664a0(auStack_100);
  FUN_144e6d6a0(auStack_100,0xd);
  FUN_144db3bd0(aiStack_e8,auStack_110);
  piVar10 = (int *)FUN_144e66560(auStack_100,0);
  if (piVar10 != aiStack_e8) {
    if ((&UNK_14592c548)[*piVar10] != '\0') {
      FUN_144db7760(piVar10);
    }
    *piVar10 = 0;
    *piVar10 = aiStack_e8[0];
    piVar10[2] = iStack_e0;
    piVar10[3] = iStack_dc;
    piVar10[4] = iStack_d8;
    piVar10[5] = iStack_d4;
    aiStack_e8[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_e8[0]] != '\0') {
    FUN_144db7760(aiStack_e8);
  }
  FUN_144db3bd0(aiStack_d0,auStack_130);
  piVar10 = (int *)FUN_144e66560(auStack_100,1);
  if (piVar10 != aiStack_d0) {
    if ((&UNK_14592c548)[*piVar10] != '\0') {
      FUN_144db7760(piVar10);
    }
    *piVar10 = 0;
    *piVar10 = aiStack_d0[0];
    piVar10[2] = iStack_c8;
    piVar10[3] = iStack_c4;
    piVar10[4] = iStack_c0;
    piVar10[5] = iStack_bc;
    aiStack_d0[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_d0[0]] != '\0') {
    FUN_144db7760(aiStack_d0);
  }
  FUN_144db3b10(aiStack_b8,auStack_140);
  piVar10 = (int *)FUN_144e66560(auStack_100,4);
  if (piVar10 != aiStack_b8) {
    if ((&UNK_14592c548)[*piVar10] != '\0') {
      FUN_144db7760(piVar10);
    }
    *piVar10 = 0;
    *piVar10 = aiStack_b8[0];
    piVar10[2] = iStack_b0;
    piVar10[3] = iStack_ac;
    piVar10[4] = iStack_a8;
    piVar10[5] = iStack_a4;
    aiStack_b8[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_b8[0]] != '\0') {
    FUN_144db7760(aiStack_b8);
  }
  if (param_1[0x10] == *param_1) {
    lStack_118 = 0;
    FUN_14018b640(&lStack_118,param_1[0x10]);
    uVar1 = param_1[0x10];
    if ((lStack_118 != 0) && (*(longlong *)(lStack_118 + -0x18) != 1)) {
      uVar16 = 0;
      if (lStack_118 == 0) {
        uVar14 = 0;
      }
      else {
        uVar16 = *(undefined8 *)(lStack_118 + -0x10);
        uVar14 = *(undefined8 *)(lStack_118 + -8);
      }
      iVar6 = FUN_140112f70(&lStack_118,uVar14,0,uVar16);
      if (iVar6 != 0) {
        uStack_170 = uStack_170 & 0xffffffff00000000;
        puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
        FUN_144d5d2d0(&UNK_145da2230,&UNK_14592f0b8,0xb1,&UNK_14592f440);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    FUN_1458e0bf0(lStack_118,*(undefined8 *)(param_1 + 0x12),(ulonglong)uVar1 << 4);
    FUN_144db34c0(aiStack_a0,auStack_120);
    piVar10 = (int *)FUN_144e66560(auStack_100,3);
    if (piVar10 != aiStack_a0) {
      if ((&UNK_14592c548)[*piVar10] != '\0') {
        FUN_144db7760(piVar10);
      }
      *piVar10 = 0;
      *piVar10 = aiStack_a0[0];
      piVar10[2] = iStack_98;
      piVar10[3] = iStack_94;
      piVar10[4] = iStack_90;
      piVar10[5] = iStack_8c;
      aiStack_a0[0] = 0;
    }
    if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
      FUN_144db7760(aiStack_a0);
    }
    if (lStack_118 != 0) {
      LOCK();
      plVar12 = (longlong *)(lStack_118 + -0x18);
      lVar13 = *plVar12;
      *plVar12 = *plVar12 + -1;
      UNLOCK();
      if (lVar13 == 1) {
        lVar13 = lStack_118 + -0x18;
        lStack_118 = 0;
        FUN_144d5e390(lVar13,0);
        if (lStack_118 != 0) {
          uStack_168 = 0;
          uStack_170 = uStack_170 & 0xffffffffffffff00;
          puStack_178 = &UNK_14592f530;
          FUN_144d5cf20(&UNK_145d92668,&UNK_14592f0b8,0x11b,&UNK_14592f578);
        }
      }
      else {
        lStack_118 = 0;
      }
    }
  }
  if (param_1[0xc] == *param_1) {
    lStack_118 = 0;
    FUN_14018b8e0(&lStack_118,param_1[0xc]);
    if ((lStack_118 != 0) && (*(longlong *)(lStack_118 + -0x18) != 1)) {
      uVar16 = 0;
      if (lStack_118 == 0) {
        uVar14 = 0;
      }
      else {
        uVar16 = *(undefined8 *)(lStack_118 + -0x10);
        uVar14 = *(undefined8 *)(lStack_118 + -8);
      }
      iVar6 = FUN_1401983a0(&lStack_118,uVar14,0,uVar16);
      if (iVar6 != 0) {
        uStack_170 = uStack_170 & 0xffffffff00000000;
        puStack_178 = (undefined *)((ulonglong)puStack_178 & 0xffffffffffffff00);
        FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    FUN_1458e0bf0(lStack_118,*(undefined8 *)(param_1 + 0xe),(ulonglong)param_1[0xc] << 3);
    FUN_144db3b10(aiStack_88,auStack_120);
    piVar10 = (int *)FUN_144e66560(auStack_100,5);
    if (piVar10 != aiStack_88) {
      if ((&UNK_14592c548)[*piVar10] != '\0') {
        FUN_144db7760(piVar10);
      }
      *piVar10 = 0;
      *piVar10 = aiStack_88[0];
      piVar10[2] = iStack_80;
      piVar10[3] = iStack_7c;
      piVar10[4] = iStack_78;
      piVar10[5] = iStack_74;
      aiStack_88[0] = 0;
    }
    if ((&UNK_14592c548)[aiStack_88[0]] != '\0') {
      FUN_144db7760(aiStack_88);
    }
    FUN_14005a480(&lStack_118);
  }
  FUN_144db3280(aiStack_70,auStack_150);
  piVar10 = (int *)FUN_144e66560(auStack_100,0xc);
  if (piVar10 != aiStack_70) {
    if ((&UNK_14592c548)[*piVar10] != '\0') {
      FUN_144db7760(piVar10);
    }
    *piVar10 = 0;
    *piVar10 = aiStack_70[0];
    piVar10[2] = iStack_68;
    piVar10[3] = iStack_64;
    piVar10[4] = iStack_60;
    piVar10[5] = iStack_5c;
    aiStack_70[0] = 0;
  }
  if ((&UNK_14592c548)[aiStack_70[0]] != '\0') {
    FUN_144db7760(aiStack_70);
  }
  puVar9 = puStack_158;
  uVar16 = *puStack_158;
  puVar11 = (undefined *)FUN_144d88c40(auStack_120);
  FUN_144e664a0(&puStack_158);
  aiStack_58[0] = 0;
  uStack_50 = 0;
  uStack_48 = 0;
  FUN_144e6e7b0(&puStack_158,0x1c,0x1495d1d28,aiStack_58);
  if ((&UNK_14592c548)[aiStack_58[0]] != '\0') {
    FUN_144db7760(aiStack_58);
  }
  uStack_170 = 0;
  puStack_178 = puVar11;
  FUN_142ff47b0(uVar16,3,auStack_100,&puStack_158);
  func_0x000144e66510(&puStack_158);
  func_0x000144d88d50(auStack_120);
  lVar13 = lStack_f8;
  uVar16 = *puVar9;
  puStack_158 = (undefined8 *)0x0;
  if (lStack_f8 == 0) {
    uStack_f0 = 0;
  }
  else {
    uStack_f0 = FUN_1458e1830(lStack_f8);
  }
  lStack_f8 = lVar13;
  FUN_144d66330(&puStack_158,&lStack_f8);
  iVar6 = (**(code **)(*(longlong *)*puVar9 + 0x1c8))();
  FUN_143011000(uVar16,iVar6 + -1,&puStack_158);
  if (puStack_158 != (undefined8 *)0x0) {
    LOCK();
    plVar12 = puStack_158 + -3;
    lVar13 = *plVar12;
    *plVar12 = *plVar12 + -1;
    UNLOCK();
    if (lVar13 == 1) {
      puVar9 = puStack_158 + -3;
      puStack_158 = (undefined8 *)0x0;
      FUN_144d5e390(puVar9,0);
      if (puStack_158 != (undefined8 *)0x0) {
        uStack_168 = 0;
        uStack_170 = uStack_170 & 0xffffffffffffff00;
        puStack_178 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
  }
  func_0x000144e66510(auStack_100);
  if (puStack_148 != (undefined8 *)0x0) {
    LOCK();
    plVar12 = puStack_148 + -3;
    lVar13 = *plVar12;
    *plVar12 = *plVar12 + -1;
    UNLOCK();
    if (lVar13 == 1) {
      puVar9 = puStack_148 + -3;
      puStack_148 = (undefined8 *)0x0;
      FUN_144d5e390(puVar9,0);
      if (puStack_148 != (undefined8 *)0x0) {
        uStack_168 = 0;
        uStack_170 = uStack_170 & 0xffffffffffffff00;
        puStack_178 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      puStack_148 = (undefined8 *)0x0;
    }
  }
  if (puStack_138 != (undefined8 *)0x0) {
    LOCK();
    plVar12 = puStack_138 + -3;
    lVar13 = *plVar12;
    *plVar12 = *plVar12 + -1;
    UNLOCK();
    if (lVar13 == 1) {
      puVar9 = puStack_138 + -3;
      puStack_138 = (undefined8 *)0x0;
      FUN_144d5e390(puVar9,0);
      if (puStack_138 != (undefined8 *)0x0) {
        uStack_168 = 0;
        uStack_170 = uStack_170 & 0xffffffffffffff00;
        puStack_178 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_145935a28,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      puStack_138 = (undefined8 *)0x0;
    }
  }
  if (puStack_128 != (undefined8 *)0x0) {
    LOCK();
    plVar12 = puStack_128 + -3;
    lVar13 = *plVar12;
    *plVar12 = *plVar12 + -1;
    UNLOCK();
    if (lVar13 == 1) {
      puVar9 = puStack_128 + -3;
      puStack_128 = (undefined8 *)0x0;
      FUN_144d5e390(puVar9,0);
      if (puStack_128 != (undefined8 *)0x0) {
        uStack_168 = 0;
        uStack_170 = uStack_170 & 0xffffffffffffff00;
        puStack_178 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
    else {
      puStack_128 = (undefined8 *)0x0;
    }
  }
  if (puStack_108 != (undefined8 *)0x0) {
    LOCK();
    plVar12 = puStack_108 + -3;
    lVar13 = *plVar12;
    *plVar12 = *plVar12 + -1;
    UNLOCK();
    if (lVar13 == 1) {
      puVar9 = puStack_108 + -3;
      puStack_108 = (undefined8 *)0x0;
      FUN_144d5e390(puVar9,0);
      if (puStack_108 != (undefined8 *)0x0) {
        uStack_168 = 0;
        uStack_170 = uStack_170 & 0xffffffffffffff00;
        puStack_178 = &UNK_14592f530;
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578);
      }
    }
  }
FUN_14185e0fb:
  FUN_14588fce0(uStack_40 ^ (ulonglong)auStack_198);
  return;
}


