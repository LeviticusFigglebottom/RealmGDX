
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141864610(longlong *param_1,longlong param_2)

{
  longlong lVar1;
  ulonglong uVar2;
  code *pcVar3;
  undefined8 *puVar4;
  char cVar5;
  int iVar6;
  longlong lVar7;
  longlong lVar8;
  longlong lVar9;
  ulonglong uVar10;
  longlong lVar11;
  undefined8 *puVar12;
  undefined *puVar13;
  longlong *plVar14;
  undefined8 uVar15;
  undefined8 uVar16;
  int *piVar17;
  undefined1 auStack_1c8 [32];
  undefined *puStack_1a8;
  ulonglong uStack_1a0;
  undefined4 uStack_198;
  undefined1 auStack_188 [8];
  undefined8 *puStack_180;
  undefined1 auStack_178 [8];
  undefined8 *puStack_170;
  undefined1 auStack_168 [8];
  undefined8 *puStack_160;
  undefined1 auStack_158 [8];
  undefined8 *puStack_150;
  undefined1 auStack_148 [8];
  longlong lStack_140;
  undefined1 auStack_138 [8];
  longlong lStack_130;
  undefined1 auStack_128 [8];
  longlong lStack_120;
  longlong lStack_118;
  undefined1 auStack_110 [8];
  longlong lStack_108;
  longlong lStack_100;
  undefined8 uStack_f8;
  undefined1 auStack_f0 [8];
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
  
  uStack_40 = _DAT_1492dbf00 ^ (ulonglong)auStack_1c8;
  *param_1 = 0;
  lStack_108 = param_2;
  lVar7 = FUN_144d5e2b0(0x2e0,0);
  if (lVar7 != 0) {
    lVar8 = FUN_142fddd80(lVar7);
    lVar7 = 0;
    if ((lVar8 == 0) || (cVar5 = FUN_144de8880(lVar8), lVar7 = lVar8, cVar5 != '\0'))
    goto LAB_141864681;
  }
  lVar7 = 0;
LAB_141864681:
  FUN_144dde580(lVar7);
  plVar14 = (longlong *)*param_1;
  *param_1 = lVar7;
  if (((plVar14 != (longlong *)0x0) && (cVar5 = FUN_144de8da0(plVar14), cVar5 != '\0')) &&
     (cVar5 = FUN_144dde600(plVar14), cVar5 != '\0')) {
    (**(code **)(*plVar14 + 0x148))(plVar14,0);
    FUN_144d5e390(plVar14,0);
  }
  lVar7 = 0;
  lStack_118 = 0;
  do {
    lVar8 = lStack_118;
    piVar17 = (int *)(lVar7 * 0x60 + param_2);
    if (*piVar17 != 0) {
      FUN_144e664a0(auStack_148);
      FUN_144e6d6a0(auStack_148,0xd);
      puStack_160 = (undefined8 *)0x0;
      puStack_150 = (undefined8 *)0x0;
      puStack_170 = (undefined8 *)0x0;
      puStack_180 = (undefined8 *)0x0;
      lStack_120 = 0;
      lStack_130 = 0;
      FUN_14018ba20(&puStack_160,*(undefined4 *)(param_2 + lVar8));
      FUN_14018ba20(&puStack_150,piVar17[4]);
      FUN_14018b640(&puStack_170,piVar17[8]);
      FUN_14018b8e0(&puStack_180,piVar17[0xc]);
      FUN_14018b8e0(&lStack_120,piVar17[0x10]);
      FUN_1400cb3d0(&lStack_130,piVar17[0x14]);
      if ((puStack_160 != (undefined8 *)0x0) && (puStack_160[-3] != 1)) {
        if (puStack_160 == (undefined8 *)0x0) {
          iVar6 = FUN_1400db8b0(&puStack_160,0);
        }
        else {
          uVar2 = puStack_160[-2];
          lVar11 = puStack_160[-1];
          if (puStack_160[-3] == 1) {
            if (puStack_160 == (undefined8 *)0x0) {
              uVar10 = 0;
            }
            else {
              uVar10 = puStack_160[-2];
            }
            if ((uVar10 < uVar2) && (iVar6 = FUN_1401177d0(&puStack_160,uVar2), iVar6 != 0))
            goto LAB_14186493c;
            if (puStack_160 == (undefined8 *)0x0) {
              lVar9 = 0;
            }
            else {
              lVar9 = puStack_160[-1];
            }
            if (lVar11 != lVar9) {
              if (puStack_160 == (undefined8 *)0x0) {
                lVar9 = 0;
              }
              else {
                lVar9 = puStack_160[-1];
              }
              lVar1 = (longlong)puStack_160 + lVar11 * 0xc;
              FUN_1458e0bf0(lVar1,lVar1,(lVar9 - lVar11) * 0xc);
            }
          }
          else {
            puVar12 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
            if (puVar12 == (undefined8 *)0x0) {
              uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
              puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
              FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
              iVar6 = 6;
              goto LAB_141864938;
            }
            puVar4 = puVar12 + 3;
            *puVar12 = 1;
            puVar12[2] = 0;
            puVar12[1] = uVar2;
            lVar8 = lVar11 * 0xc;
            FUN_1458e0bf0(puVar4,puStack_160,lVar8);
            lVar9 = 0;
            if (puStack_160 != (undefined8 *)0x0) {
              lVar9 = puStack_160[-1];
            }
            FUN_1458e0bf0((longlong)puVar4 + lVar8,(longlong)puStack_160 + lVar8,
                          (lVar9 - lVar11) * 0xc);
            if (puStack_160 == (undefined8 *)0x0) {
              uVar16 = 0;
            }
            else {
              uVar16 = puStack_160[-1];
            }
            puVar12[2] = uVar16;
            if (puStack_160 != (undefined8 *)0x0) {
              plVar14 = puStack_160 + -3;
              LOCK();
              lVar8 = *plVar14;
              *plVar14 = *plVar14 + -1;
              UNLOCK();
              if (lVar8 == 1) {
                puStack_160 = puVar4;
                FUN_144d5e390(plVar14,0);
                puVar4 = puStack_160;
              }
            }
            puStack_160 = puVar4;
            lVar8 = lStack_118;
          }
          iVar6 = 0;
        }
LAB_141864938:
        if (iVar6 != 0) {
LAB_14186493c:
          uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
          puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        param_2 = lStack_108;
      }
      FUN_1458e0bf0(puStack_160,*(undefined8 *)(param_2 + 8 + lVar8),
                    (ulonglong)*(uint *)(param_2 + lVar8) * 0xc);
      if ((puStack_150 != (undefined8 *)0x0) && (puStack_150[-3] != 1)) {
        if (puStack_150 == (undefined8 *)0x0) {
          iVar6 = FUN_1400db8b0(&puStack_150,0);
        }
        else {
          uVar2 = puStack_150[-2];
          lVar8 = puStack_150[-1];
          if (puStack_150[-3] == 1) {
            if (puStack_150 == (undefined8 *)0x0) {
              uVar10 = 0;
            }
            else {
              uVar10 = puStack_150[-2];
            }
            if ((uVar10 < uVar2) && (iVar6 = FUN_1401177d0(&puStack_150,uVar2), iVar6 != 0))
            goto LAB_141864b58;
            if (puStack_150 == (undefined8 *)0x0) {
              lVar11 = 0;
            }
            else {
              lVar11 = puStack_150[-1];
            }
            puVar4 = puStack_150;
            if (lVar8 != lVar11) {
              if (puStack_150 == (undefined8 *)0x0) {
                lVar11 = 0;
              }
              else {
                lVar11 = puStack_150[-1];
              }
              lVar9 = (longlong)puStack_150 + lVar8 * 0xc;
              FUN_1458e0bf0(lVar9,lVar9,(lVar11 - lVar8) * 0xc);
              puVar4 = puStack_150;
            }
          }
          else {
            puVar12 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
            if (puVar12 == (undefined8 *)0x0) {
              uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
              puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
              FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
              iVar6 = 6;
              goto LAB_141864b54;
            }
            puVar4 = puVar12 + 3;
            *puVar12 = 1;
            puVar12[2] = 0;
            puVar12[1] = uVar2;
            lVar11 = lVar8 * 0xc;
            FUN_1458e0bf0(puVar4,puStack_150,lVar11);
            lVar9 = 0;
            if (puStack_150 != (undefined8 *)0x0) {
              lVar9 = puStack_150[-1];
            }
            FUN_1458e0bf0((longlong)puVar4 + lVar11,(longlong)puStack_150 + lVar11,
                          (lVar9 - lVar8) * 0xc);
            if (puStack_150 == (undefined8 *)0x0) {
              uVar16 = 0;
            }
            else {
              uVar16 = puStack_150[-1];
            }
            puVar12[2] = uVar16;
            if (puStack_150 != (undefined8 *)0x0) {
              plVar14 = puStack_150 + -3;
              LOCK();
              lVar8 = *plVar14;
              *plVar14 = *plVar14 + -1;
              UNLOCK();
              if (lVar8 == 1) {
                puStack_150 = puVar4;
                FUN_144d5e390(plVar14,0);
                puVar4 = puStack_150;
              }
            }
          }
          puStack_150 = puVar4;
          iVar6 = 0;
        }
LAB_141864b54:
        if (iVar6 != 0) {
LAB_141864b58:
          uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
          puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
      }
      FUN_1458e0bf0(puStack_150,*(undefined8 *)(piVar17 + 6),(ulonglong)(uint)piVar17[4] * 0xc);
      if ((puStack_170 != (undefined8 *)0x0) && (puStack_170[-3] != 1)) {
        if (puStack_170 == (undefined8 *)0x0) {
          iVar6 = FUN_1400db550(&puStack_170,0);
        }
        else {
          uVar2 = puStack_170[-2];
          lVar8 = puStack_170[-1];
          if (puStack_170[-3] == 1) {
            if (puStack_170 == (undefined8 *)0x0) {
              uVar10 = 0;
            }
            else {
              uVar10 = puStack_170[-2];
            }
            if ((uVar10 < uVar2) && (iVar6 = FUN_1401176c0(&puStack_170,uVar2), iVar6 != 0))
            goto LAB_141864d60;
            if (puStack_170 == (undefined8 *)0x0) {
              lVar11 = 0;
            }
            else {
              lVar11 = puStack_170[-1];
            }
            puVar4 = puStack_170;
            if (lVar8 != lVar11) {
              if (puStack_170 == (undefined8 *)0x0) {
                lVar11 = 0;
              }
              else {
                lVar11 = puStack_170[-1];
              }
              FUN_1458e0bf0(puStack_170 + lVar8 * 2,puStack_170 + lVar8 * 2,(lVar11 - lVar8) * 0x10)
              ;
              puVar4 = puStack_170;
            }
          }
          else {
            puVar12 = (undefined8 *)FUN_144d5e2b0(uVar2 * 0x10 + 0x18,0);
            if (puVar12 == (undefined8 *)0x0) {
              uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
              puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
              FUN_144d5d2d0(&UNK_145d941d8,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
              iVar6 = 6;
              goto LAB_141864d5c;
            }
            puVar4 = puVar12 + 3;
            *puVar12 = 1;
            puVar12[2] = 0;
            puVar12[1] = uVar2;
            FUN_1458e0bf0(puVar4,puStack_170,lVar8 * 0x10);
            lVar11 = 0;
            if (puStack_170 != (undefined8 *)0x0) {
              lVar11 = puStack_170[-1];
            }
            FUN_1458e0bf0(puVar4 + lVar8 * 2,puStack_170 + lVar8 * 2,(lVar11 - lVar8) * 0x10);
            if (puStack_170 == (undefined8 *)0x0) {
              uVar16 = 0;
            }
            else {
              uVar16 = puStack_170[-1];
            }
            puVar12[2] = uVar16;
            if (puStack_170 != (undefined8 *)0x0) {
              plVar14 = puStack_170 + -3;
              LOCK();
              lVar8 = *plVar14;
              *plVar14 = *plVar14 + -1;
              UNLOCK();
              if (lVar8 == 1) {
                puStack_170 = puVar4;
                FUN_144d5e390(plVar14,0);
                puVar4 = puStack_170;
              }
            }
          }
          puStack_170 = puVar4;
          iVar6 = 0;
        }
LAB_141864d5c:
        if (iVar6 != 0) {
LAB_141864d60:
          uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
          puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145da2230,&UNK_14592f0b8,0xb1,&UNK_14592f440);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
      }
      FUN_1458e0bf0(puStack_170,*(undefined8 *)(piVar17 + 10),(ulonglong)(uint)piVar17[8] << 4);
      if ((puStack_180 != (undefined8 *)0x0) && (puStack_180[-3] != 1)) {
        if (puStack_180 == (undefined8 *)0x0) {
          iVar6 = FUN_14018e150(&puStack_180,0);
        }
        else {
          uVar2 = puStack_180[-2];
          lVar8 = puStack_180[-1];
          if (puStack_180[-3] == 1) {
            if (puStack_180 == (undefined8 *)0x0) {
              uVar10 = 0;
            }
            else {
              uVar10 = puStack_180[-2];
            }
            if ((uVar10 < uVar2) && (iVar6 = FUN_1401aa330(&puStack_180,uVar2), iVar6 != 0))
            goto LAB_141864f5b;
            if (puStack_180 == (undefined8 *)0x0) {
              lVar11 = 0;
            }
            else {
              lVar11 = puStack_180[-1];
            }
            puVar4 = puStack_180;
            if (lVar8 != lVar11) {
              if (puStack_180 == (undefined8 *)0x0) {
                lVar11 = 0;
              }
              else {
                lVar11 = puStack_180[-1];
              }
              FUN_1458e0bf0(puStack_180 + lVar8,puStack_180 + lVar8,(lVar11 - lVar8) * 8);
              puVar4 = puStack_180;
            }
          }
          else {
            puVar12 = (undefined8 *)FUN_144d5e2b0(uVar2 * 8 + 0x18,0);
            if (puVar12 == (undefined8 *)0x0) {
              uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
              puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
              FUN_144d5d2d0(&UNK_145da2480,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
              iVar6 = 6;
              goto LAB_141864f57;
            }
            puVar4 = puVar12 + 3;
            *puVar12 = 1;
            puVar12[2] = 0;
            puVar12[1] = uVar2;
            FUN_1458e0bf0(puVar4,puStack_180,lVar8 * 8);
            lVar11 = 0;
            if (puStack_180 != (undefined8 *)0x0) {
              lVar11 = puStack_180[-1];
            }
            FUN_1458e0bf0(puVar4 + lVar8,puStack_180 + lVar8,(lVar11 - lVar8) * 8);
            if (puStack_180 == (undefined8 *)0x0) {
              uVar16 = 0;
            }
            else {
              uVar16 = puStack_180[-1];
            }
            puVar12[2] = uVar16;
            if (puStack_180 != (undefined8 *)0x0) {
              plVar14 = puStack_180 + -3;
              LOCK();
              lVar8 = *plVar14;
              *plVar14 = *plVar14 + -1;
              UNLOCK();
              if (lVar8 == 1) {
                puStack_180 = puVar4;
                FUN_144d5e390(plVar14,0);
                puVar4 = puStack_180;
              }
            }
          }
          puStack_180 = puVar4;
          iVar6 = 0;
        }
LAB_141864f57:
        if (iVar6 != 0) {
LAB_141864f5b:
          uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
          puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
      }
      FUN_1458e0bf0(puStack_180,*(undefined8 *)(piVar17 + 0xe),(ulonglong)(uint)piVar17[0xc] << 3);
      if ((lStack_120 != 0) && (*(longlong *)(lStack_120 + -0x18) != 1)) {
        uVar16 = 0;
        if (lStack_120 == 0) {
          uVar15 = 0;
        }
        else {
          uVar16 = *(undefined8 *)(lStack_120 + -0x10);
          uVar15 = *(undefined8 *)(lStack_120 + -8);
        }
        iVar6 = FUN_1401983a0(&lStack_120,uVar15,0,uVar16);
        if (iVar6 != 0) {
          uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
          puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
      }
      FUN_1458e0bf0(lStack_120,*(undefined8 *)(piVar17 + 0x12),(ulonglong)(uint)piVar17[0x10] << 3);
      if ((lStack_130 != 0) && (*(longlong *)(lStack_130 + -0x18) != 1)) {
        uVar16 = 0;
        if (lStack_130 == 0) {
          uVar15 = 0;
        }
        else {
          uVar16 = *(undefined8 *)(lStack_130 + -0x10);
          uVar15 = *(undefined8 *)(lStack_130 + -8);
        }
        iVar6 = FUN_140051f60(&lStack_130,uVar15,0,uVar16);
        if (iVar6 != 0) {
          uStack_1a0 = uStack_1a0 & 0xffffffff00000000;
          puStack_1a8 = (undefined *)((ulonglong)puStack_1a8 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145d93cd8,&UNK_14592f0b8,0xb1,&UNK_14592f440);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
      }
      FUN_1458e0bf0(lStack_130,*(undefined8 *)(piVar17 + 0x16),(ulonglong)(uint)piVar17[0x14] << 2);
      FUN_144db3bd0(aiStack_e8,auStack_168);
      piVar17 = (int *)FUN_144e66560(auStack_148,0);
      if (piVar17 != aiStack_e8) {
        if ((&UNK_14592c548)[*piVar17] != '\0') {
          FUN_144db7760(piVar17);
        }
        *piVar17 = 0;
        *piVar17 = aiStack_e8[0];
        piVar17[2] = iStack_e0;
        piVar17[3] = iStack_dc;
        piVar17[4] = iStack_d8;
        piVar17[5] = iStack_d4;
        aiStack_e8[0] = 0;
      }
      if ((&UNK_14592c548)[aiStack_e8[0]] != '\0') {
        FUN_144db7760(aiStack_e8);
      }
      FUN_144db3bd0(aiStack_d0,auStack_158);
      piVar17 = (int *)FUN_144e66560(auStack_148,1);
      if (piVar17 != aiStack_d0) {
        if ((&UNK_14592c548)[*piVar17] != '\0') {
          FUN_144db7760(piVar17);
        }
        *piVar17 = 0;
        *piVar17 = aiStack_d0[0];
        piVar17[2] = iStack_c8;
        piVar17[3] = iStack_c4;
        piVar17[4] = iStack_c0;
        piVar17[5] = iStack_bc;
        aiStack_d0[0] = 0;
      }
      if ((&UNK_14592c548)[aiStack_d0[0]] != '\0') {
        FUN_144db7760(aiStack_d0);
      }
      FUN_144db34c0(aiStack_b8,auStack_178);
      piVar17 = (int *)FUN_144e66560(auStack_148,3);
      if (piVar17 != aiStack_b8) {
        if ((&UNK_14592c548)[*piVar17] != '\0') {
          FUN_144db7760(piVar17);
        }
        *piVar17 = 0;
        *piVar17 = aiStack_b8[0];
        piVar17[2] = iStack_b0;
        piVar17[3] = iStack_ac;
        piVar17[4] = iStack_a8;
        piVar17[5] = iStack_a4;
        aiStack_b8[0] = 0;
      }
      if ((&UNK_14592c548)[aiStack_b8[0]] != '\0') {
        FUN_144db7760(aiStack_b8);
      }
      FUN_144db3b10(aiStack_a0,auStack_188);
      piVar17 = (int *)FUN_144e66560(auStack_148,4);
      if (piVar17 != aiStack_a0) {
        if ((&UNK_14592c548)[*piVar17] != '\0') {
          FUN_144db7760(piVar17);
        }
        *piVar17 = 0;
        *piVar17 = aiStack_a0[0];
        piVar17[2] = iStack_98;
        piVar17[3] = iStack_94;
        piVar17[4] = iStack_90;
        piVar17[5] = iStack_8c;
        aiStack_a0[0] = 0;
      }
      if ((&UNK_14592c548)[aiStack_a0[0]] != '\0') {
        FUN_144db7760(aiStack_a0);
      }
      FUN_144db3b10(aiStack_88,auStack_128);
      piVar17 = (int *)FUN_144e66560(auStack_148,5);
      if (piVar17 != aiStack_88) {
        if ((&UNK_14592c548)[*piVar17] != '\0') {
          FUN_144db7760(piVar17);
        }
        *piVar17 = 0;
        *piVar17 = aiStack_88[0];
        piVar17[2] = iStack_80;
        piVar17[3] = iStack_7c;
        piVar17[4] = iStack_78;
        piVar17[5] = iStack_74;
        aiStack_88[0] = 0;
      }
      if ((&UNK_14592c548)[aiStack_88[0]] != '\0') {
        FUN_144db7760(aiStack_88);
      }
      FUN_144db3280(aiStack_70,auStack_138);
      piVar17 = (int *)FUN_144e66560(auStack_148,0xc);
      if (piVar17 != aiStack_70) {
        if ((&UNK_14592c548)[*piVar17] != '\0') {
          FUN_144db7760(piVar17);
        }
        *piVar17 = 0;
        *piVar17 = aiStack_70[0];
        piVar17[2] = iStack_68;
        piVar17[3] = iStack_64;
        piVar17[4] = iStack_60;
        piVar17[5] = iStack_5c;
        aiStack_70[0] = 0;
      }
      if ((&UNK_14592c548)[aiStack_70[0]] != '\0') {
        FUN_144db7760(aiStack_70);
      }
      lVar8 = *param_1;
      puVar13 = (undefined *)FUN_144d88c40(auStack_f0);
      FUN_144e664a0(auStack_110);
      aiStack_58[0] = 0;
      uStack_50 = 0;
      uStack_48 = 0;
      FUN_144e6e7b0(auStack_110,0x1c,0x1495d1d28,aiStack_58);
      if ((&UNK_14592c548)[aiStack_58[0]] != '\0') {
        FUN_144db7760(aiStack_58);
      }
      uStack_1a0 = 0;
      puStack_1a8 = puVar13;
      FUN_142ff47b0(lVar8,3,auStack_148,auStack_110);
      func_0x000144e66510(auStack_110);
      func_0x000144d88d50(auStack_f0);
      lVar8 = *(longlong *)(lVar7 * 8 + 0x149289c60);
      lVar11 = *param_1;
      lStack_140 = 0;
      if (lVar8 == 0) {
        uStack_f8 = 0;
      }
      else {
        uStack_f8 = FUN_1458e1830(lVar8);
      }
      lStack_100 = lVar8;
      FUN_144d66330(&lStack_140,&lStack_100);
      iVar6 = (**(code **)(*(longlong *)*param_1 + 0x1c8))();
      FUN_143011000(lVar11,iVar6 + -1,&lStack_140);
      if (lStack_140 != 0) {
        LOCK();
        plVar14 = (longlong *)(lStack_140 + -0x18);
        lVar8 = *plVar14;
        *plVar14 = *plVar14 + -1;
        UNLOCK();
        if (lVar8 == 1) {
          lVar8 = lStack_140 + -0x18;
          lStack_140 = 0;
          FUN_144d5e390(lVar8,0);
          if (lStack_140 != 0) {
            uStack_198 = 0;
            uStack_1a0 = uStack_1a0 & 0xffffffffffffff00;
            puStack_1a8 = &UNK_14592f530;
            FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578);
          }
        }
        else {
          lStack_140 = 0;
        }
      }
      if (lStack_130 != 0) {
        LOCK();
        plVar14 = (longlong *)(lStack_130 + -0x18);
        lVar8 = *plVar14;
        *plVar14 = *plVar14 + -1;
        UNLOCK();
        if (lVar8 == 1) {
          lVar8 = lStack_130 + -0x18;
          lStack_130 = 0;
          FUN_144d5e390(lVar8,0);
          if (lStack_130 != 0) {
            uStack_198 = 0;
            uStack_1a0 = uStack_1a0 & 0xffffffffffffff00;
            puStack_1a8 = &UNK_14592f530;
            FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578);
          }
        }
        else {
          lStack_130 = 0;
        }
      }
      if (lStack_120 != 0) {
        LOCK();
        plVar14 = (longlong *)(lStack_120 + -0x18);
        lVar8 = *plVar14;
        *plVar14 = *plVar14 + -1;
        UNLOCK();
        if (lVar8 == 1) {
          lVar8 = lStack_120 + -0x18;
          lStack_120 = 0;
          FUN_144d5e390(lVar8,0);
          if (lStack_120 != 0) {
            uStack_198 = 0;
            uStack_1a0 = uStack_1a0 & 0xffffffffffffff00;
            puStack_1a8 = &UNK_14592f530;
            FUN_144d5cf20(&UNK_145935a28,&UNK_14592f0b8,0x11b,&UNK_14592f578);
          }
        }
        else {
          lStack_120 = 0;
        }
      }
      if (puStack_180 != (undefined8 *)0x0) {
        LOCK();
        plVar14 = puStack_180 + -3;
        lVar8 = *plVar14;
        *plVar14 = *plVar14 + -1;
        UNLOCK();
        if (lVar8 == 1) {
          puVar12 = puStack_180 + -3;
          puStack_180 = (undefined8 *)0x0;
          FUN_144d5e390(puVar12,0);
          if (puStack_180 != (undefined8 *)0x0) {
            uStack_198 = 0;
            uStack_1a0 = uStack_1a0 & 0xffffffffffffff00;
            puStack_1a8 = &UNK_14592f530;
            FUN_144d5cf20(&UNK_145935a28,&UNK_14592f0b8,0x11b,&UNK_14592f578);
          }
        }
        else {
          puStack_180 = (undefined8 *)0x0;
        }
      }
      if (puStack_170 != (undefined8 *)0x0) {
        LOCK();
        plVar14 = puStack_170 + -3;
        lVar8 = *plVar14;
        *plVar14 = *plVar14 + -1;
        UNLOCK();
        if (lVar8 == 1) {
          puVar12 = puStack_170 + -3;
          puStack_170 = (undefined8 *)0x0;
          FUN_144d5e390(puVar12,0);
          if (puStack_170 != (undefined8 *)0x0) {
            uStack_198 = 0;
            uStack_1a0 = uStack_1a0 & 0xffffffffffffff00;
            puStack_1a8 = &UNK_14592f530;
            FUN_144d5cf20(&UNK_145d92668,&UNK_14592f0b8,0x11b,&UNK_14592f578);
          }
        }
        else {
          puStack_170 = (undefined8 *)0x0;
        }
      }
      FUN_14013b000(&puStack_150);
      if (puStack_160 != (undefined8 *)0x0) {
        LOCK();
        plVar14 = puStack_160 + -3;
        lVar8 = *plVar14;
        *plVar14 = *plVar14 + -1;
        UNLOCK();
        if (lVar8 == 1) {
          puVar12 = puStack_160 + -3;
          puStack_160 = (undefined8 *)0x0;
          FUN_144d5e390(puVar12,0);
          if (puStack_160 != (undefined8 *)0x0) {
            uStack_198 = 0;
            uStack_1a0 = uStack_1a0 & 0xffffffffffffff00;
            puStack_1a8 = &UNK_14592f530;
            FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578);
          }
        }
        else {
          puStack_160 = (undefined8 *)0x0;
        }
      }
      func_0x000144e66510(auStack_148);
      param_2 = lStack_108;
    }
    lStack_118 = lStack_118 + 0x60;
    lVar7 = lVar7 + 1;
    if (2 < lVar7) {
      FUN_14588fce0(uStack_40 ^ (ulonglong)auStack_1c8);
      return;
    }
  } while( true );
}


