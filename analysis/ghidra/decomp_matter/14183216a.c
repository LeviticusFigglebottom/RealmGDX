
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14183216a(ulonglong param_1,uint param_2)

{
  byte *pbVar1;
  undefined8 uVar2;
  code *pcVar3;
  float fVar4;
  float fVar5;
  float fVar6;
  float fVar7;
  float fVar8;
  char cVar9;
  longlong lVar10;
  ulonglong uVar11;
  undefined8 *puVar12;
  float *pfVar13;
  int iVar14;
  uint uVar15;
  uint unaff_EBX;
  uint uVar16;
  uint *puVar17;
  undefined4 *puVar18;
  longlong unaff_RBP;
  uint uVar19;
  int iVar20;
  ulonglong uVar21;
  int iVar22;
  uint uVar23;
  int iVar24;
  ulonglong uVar25;
  int iVar26;
  int iVar27;
  undefined1 uVar28;
  longlong unaff_R12;
  uint *puVar29;
  int *piVar30;
  uint *puVar31;
  ulonglong unaff_R13;
  longlong lVar32;
  longlong unaff_R14;
  ulonglong unaff_R15;
  float fVar33;
  float fVar34;
  float extraout_XMM0_Da;
  float extraout_XMM0_Da_00;
  float fVar35;
  float fVar36;
  float fVar37;
  float fVar38;
  float unaff_XMM13_Da;
  undefined1 uStack0000000000000000;
  ulonglong in_stack_00000020;
  uint uStack0000000000000050;
  undefined5 uStack0000000000000058;
  undefined3 uStack000000000000005d;
  undefined5 uStack0000000000000060;
  undefined3 uStack0000000000000065;
  uint in_stack_00000068;
  ulonglong uStack0000000000000070;
  uint uStack0000000000000078;
  
  uVar21 = (ulonglong)unaff_EBX;
  uVar23 = 0;
  uVar19 = unaff_EBX;
  uStack0000000000000070 = param_1;
  if (param_2 != 0) {
    do {
      if (param_2 <= uVar19) {
        FUN_144d5d680(&UNK_145fa2e18,&UNK_14592f2a8,0xf2,(ulonglong)uVar19,param_2);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      uVar23 = *(uint *)(*(longlong *)(unaff_R14 + 0xd290) + (ulonglong)uVar19 * 4);
      uVar11 = (ulonglong)uVar23;
      if (*(uint *)(unaff_R14 + 0xd1b8) <= uVar23) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar11,*(uint *)(unaff_R14 + 0xd1b8));
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      uVar25 = uVar21;
      if (0.0 < *(float *)((ulonglong)*(byte *)(uVar11 + *(longlong *)(unaff_R14 + 0xd1c0)) * 0xd0 +
                           0x1e4 + unaff_R14)) {
        if (param_2 <= (uint)uVar21) {
          FUN_144d5d680(&UNK_145fa2e18,&UNK_14592f2a8,0xf2,uVar21,param_2);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        uVar25 = (ulonglong)((uint)uVar21 + 1);
        *(uint *)(*(longlong *)(unaff_R14 + 0xd290) + uVar21 * 4) = uVar23;
        if (*(uint *)(unaff_R14 + 0xd1b8) <= uVar23) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar11,*(uint *)(unaff_R14 + 0xd1b8));
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        iVar14 = (int)*(float *)((ulonglong)*(byte *)(*(longlong *)(unaff_R14 + 0xd1c0) + uVar11) *
                                 0xd0 + 0x1e4 + unaff_R14);
        if (iVar14 < 1) {
          uVar28 = 1;
        }
        else {
          uVar28 = (undefined1)iVar14;
          if ((int)param_1 < iVar14) {
            uVar28 = (undefined1)param_1;
          }
        }
        uStack0000000000000060 = CONCAT14(uVar28,uVar23);
        uVar23 = (uint)unaff_R13;
        uVar16 = uVar23 + 1;
        uVar15 = (uint)unaff_R15;
        if (uVar23 == uVar15) {
          if (uVar15 < uVar16) {
            uVar15 = (uVar15 + 1 >> 1) + uVar15;
            if (uVar15 < 2) {
              uVar15 = 2;
            }
            uVar23 = uVar16;
            if (uVar16 <= uVar15) {
              uVar23 = uVar15;
            }
            unaff_R15 = (ulonglong)uVar23;
            lVar10 = FUN_144d5e4c0(*(undefined8 *)(unaff_RBP + -0x70),(ulonglong)uVar23 << 3);
            *(longlong *)(unaff_RBP + -0x70) = lVar10;
            if (lVar10 == 0) {
              FUN_144d5cf20(&UNK_14619c5a0,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              (*pcVar3)();
              return;
            }
          }
          else if ((uVar16 < uVar23) && (cVar9 = FUN_144d5ff70(), cVar9 != '\0')) {
            in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
            FUN_144d5d2d0(&UNK_14619c5a0,&UNK_14592f2a8,0xd9,&UNK_14592f100,in_stack_00000020);
          }
        }
        uVar21 = unaff_R13 & 0xffffffff;
        unaff_R13 = (ulonglong)uVar16;
        *(ulonglong *)(*(longlong *)(unaff_RBP + -0x70) + uVar21 * 8) = _uStack0000000000000060;
      }
      unaff_EBX = (uint)uVar25;
      uVar23 = *(uint *)(unaff_R14 + 0xd288);
      uVar19 = uVar19 + 1;
      uVar21 = uVar25;
      param_2 = uVar23;
    } while (uVar19 < uVar23);
    unaff_R12 = unaff_R14 + 0xd298;
    in_stack_00000068 = (uint)unaff_R13;
    _uStack0000000000000060 = unaff_R15;
  }
  uVar19 = (uint)unaff_R13;
  if (uVar23 <= unaff_EBX) {
    if (unaff_EBX <= uVar23) goto FUN_1418324ad;
    FUN_140141bf0(unaff_R14 + 0xd288,unaff_EBX);
  }
  *(uint *)(unaff_R14 + 0xd288) = unaff_EBX;
FUN_1418324ad:
  fVar33 = (float)FUN_145890b1c(unaff_R12);
  fVar6 = _DAT_145e775dc;
  fVar8 = _DAT_145e77318;
  fVar5 = _DAT_145d9e398;
  fVar7 = _DAT_145d9473c;
  fVar4 = _DAT_14593ca6c;
  uVar23 = *(uint *)(unaff_R14 + 0xd390);
  uVar16 = 0;
  uStack0000000000000078 = 0;
  uVar15 = *(int *)(unaff_R14 + 0xd360) * 0x2c9277b5 + 1;
  uStack0000000000000050 = uVar15;
  if (uVar23 != 0) {
    do {
      uVar21 = (ulonglong)uVar16;
      if (uVar23 <= uVar16) {
        FUN_144d5d680(&UNK_14619ba00,&UNK_14592f2a8,0xf2,uVar16,uVar23);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      lVar10 = *(longlong *)(unaff_R14 + 0xd398);
      *(ulonglong *)(unaff_RBP + -0x50) = uVar21 * 5;
      *(longlong *)(unaff_RBP + -0x58) = lVar10;
      fVar33 = *(float *)(lVar10 + 0x10 + uVar21 * 0x14) - unaff_XMM13_Da;
      *(float *)(lVar10 + 0x10 + uVar21 * 0x14) = fVar33;
      if (0.0 < fVar33) {
        uVar2 = *(undefined8 *)(lVar10 + uVar21 * 0x14);
        fVar33 = (float)uVar2;
        *(undefined8 *)(unaff_RBP + -0x80) = uVar2;
        lVar32 = 0x30;
        iVar14 = *(int *)(lVar10 + 8 + uVar21 * 0x14);
        iVar26 = *(int *)(unaff_RBP + -0x7c);
        iVar27 = *(int *)(unaff_RBP + -0x80);
        *(int *)(unaff_RBP + -0x78) = iVar14;
        uStack0000000000000050 = 0xffffffff;
        fVar36 = fVar6;
        do {
          uVar15 = uVar15 << 0xd ^ uVar15;
          uVar15 = uVar15 >> 0x11 ^ uVar15;
          uVar19 = uVar15 << 5 ^ uVar15;
          uVar23 = uVar19 << 0xd ^ uVar19;
          uVar23 = uVar23 >> 0x11 ^ uVar23;
          uVar23 = uVar23 << 5 ^ uVar23;
          uVar15 = uVar23 << 0xd ^ uVar23;
          uVar15 = uVar15 >> 0x11 ^ uVar15;
          uVar15 = uVar15 << 5 ^ uVar15;
          iVar24 = (uVar23 % 0xd - 6) + iVar26;
          iVar22 = (uVar19 % 0xd - 6) + iVar14;
          iVar20 = (uVar15 - 6) + iVar27 + (uVar15 / 0xd) * -0xd;
          if (((((-1 < iVar20) && (-1 < iVar24)) && (-1 < iVar22)) &&
              ((iVar20 < *(int *)(unaff_R14 + 0x150) && (iVar24 < *(int *)(unaff_R14 + 0x154))))) &&
             (iVar22 < *(int *)(unaff_R14 + 0x158))) {
            uVar23 = (iVar22 + *(int *)(unaff_R14 + 0x158) * iVar24) * *(int *)(unaff_R14 + 0x150) +
                     iVar20;
            fVar33 = (float)FUN_14182e460(fVar33,uVar23);
            if (fVar8 <= fVar33) {
              *(int *)(unaff_RBP + -0x48) = iVar20 - *(int *)(unaff_RBP + -0x80);
              *(int *)(unaff_RBP + -0x44) = iVar24 - *(int *)(unaff_RBP + -0x7c);
              *(int *)(unaff_RBP + -0x40) = iVar22 - *(int *)(unaff_RBP + -0x78);
              pfVar13 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x48,unaff_RBP + -0x30);
              fVar34 = (float)FUN_1458b9110(pfVar13[1] * pfVar13[1] + *pfVar13 * *pfVar13 +
                                            pfVar13[2] * pfVar13[2]);
              fVar33 = fVar34 - fVar33 * fVar5;
              if (fVar33 < fVar36) {
                iVar14 = *(int *)(unaff_RBP + -0x78);
                iVar26 = *(int *)(unaff_RBP + -0x7c);
                iVar27 = *(int *)(unaff_RBP + -0x80);
                fVar36 = fVar33;
                uStack0000000000000050 = uVar23;
                goto LAB_141832806;
              }
            }
            iVar14 = *(int *)(unaff_RBP + -0x78);
            iVar26 = *(int *)(unaff_RBP + -0x7c);
            iVar27 = *(int *)(unaff_RBP + -0x80);
          }
LAB_141832806:
          lVar32 = lVar32 + -1;
        } while (lVar32 != 0);
        unaff_R13 = (ulonglong)in_stack_00000068;
        if (uStack0000000000000050 == 0xffffffff) {
          if (((-1 < iVar27) && (-1 < iVar26)) &&
             ((-1 < iVar14 &&
              (((iVar27 < *(int *)(unaff_R14 + 0x150) && (iVar26 < *(int *)(unaff_R14 + 0x154))) &&
               (iVar14 < *(int *)(unaff_R14 + 0x158))))))) {
            uVar23 = (*(int *)(unaff_R14 + 0x158) * iVar26 + iVar14) * *(int *)(unaff_R14 + 0x150) +
                     iVar27;
            if (*(uint *)(unaff_R14 + 0xd1d8) <= uVar23) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar23,*(uint *)(unaff_R14 + 0xd1d8))
              ;
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              (*pcVar3)();
              return;
            }
            in_stack_00000020 = CONCAT71((int7)(in_stack_00000020 >> 8),0x28);
            *(float *)(*(longlong *)(unaff_R14 + 0xd1e0) + (ulonglong)uVar23 * 4) =
                 *(float *)(*(longlong *)(unaff_RBP + -0x58) + 0xc +
                           *(longlong *)(unaff_RBP + -0x50) * 4) * fVar4 +
                 *(float *)(*(longlong *)(unaff_R14 + 0xd1e0) + (ulonglong)uVar23 * 4);
            fVar33 = (float)FUN_141839410(fVar33,*(undefined4 *)(unaff_RBP + -0x80),
                                          *(undefined4 *)(unaff_RBP + -0x7c),
                                          *(undefined4 *)(unaff_RBP + -0x78),in_stack_00000020);
          }
        }
        else {
          iVar14 = (int)*(float *)(*(longlong *)(unaff_RBP + -0x58) + 0xc +
                                  *(longlong *)(unaff_RBP + -0x50) * 4);
          if (iVar14 < 1) {
            iVar14 = 1;
          }
          else if (0xff < iVar14) {
            iVar14 = 0xff;
          }
          uStack0000000000000058 = CONCAT14((char)iVar14,uStack0000000000000050);
          uVar23 = (uint)_uStack0000000000000060;
          if (in_stack_00000068 == uVar23) {
            uVar19 = in_stack_00000068 + 1;
            if (uVar23 < uVar19) {
              uVar23 = (uVar23 + 1 >> 1) + uVar23;
              if (uVar23 < 2) {
                uVar23 = 2;
              }
              if (uVar19 <= uVar23) {
                uVar19 = uVar23;
              }
              lVar10 = FUN_144d5e4c0(*(undefined8 *)(unaff_RBP + -0x70),(ulonglong)uVar19 << 3,0);
              *(longlong *)(unaff_RBP + -0x70) = lVar10;
              if (lVar10 == 0) {
                FUN_144d5cf20(&UNK_14619c5a0,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              _uStack0000000000000060 = (ulonglong)uVar19;
            }
            else if ((uVar19 < in_stack_00000068) && (cVar9 = FUN_144d5ff70(), cVar9 != '\0')) {
              in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
              FUN_144d5d2d0(&UNK_14619c5a0,&UNK_14592f2a8,0xd9,&UNK_14592f100,in_stack_00000020);
            }
          }
          *(uint **)(*(longlong *)(unaff_RBP + -0x70) + unaff_R13 * 8) = _uStack0000000000000058;
          in_stack_00000068 = in_stack_00000068 + 1;
          unaff_R13 = (ulonglong)in_stack_00000068;
          pfVar13 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x80,unaff_RBP + -0x24);
          puVar31 = (uint *)(unaff_R14 + 0xd380);
          fVar33 = pfVar13[2];
          fVar36 = pfVar13[1];
          fVar34 = *pfVar13;
          uVar23 = *puVar31;
          if (uVar23 == *(uint *)(unaff_R14 + 0xd384)) {
            FUN_14055c1c0(puVar31,uVar23 + 1);
            uVar23 = *puVar31;
            *puVar31 = uVar23 + 1;
          }
          else {
            *puVar31 = uVar23 + 1;
          }
          uVar21 = (ulonglong)uVar23;
          lVar10 = *(longlong *)(unaff_R14 + 0xd388);
          *(float *)(lVar10 + uVar21 * 0xc) = fVar34 + fVar7;
          *(float *)(lVar10 + 4 + uVar21 * 0xc) = fVar36 + fVar7;
          *(float *)(lVar10 + 8 + uVar21 * 0xc) = fVar33 + fVar7;
          uVar23 = *(uint *)(unaff_R14 + 0x150);
          uVar19 = *(uint *)(unaff_R14 + 0x158);
          *(uint *)(unaff_RBP + -0x3c) = uStack0000000000000050 % uVar23;
          *(uint *)(unaff_RBP + -0x38) = uStack0000000000000050 / (uVar19 * uVar23);
          *(int *)(unaff_RBP + -0x34) =
               (int)(((ulonglong)uStack0000000000000050 / (ulonglong)uVar23) % (ulonglong)uVar19);
          pfVar13 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x3c,unaff_RBP + -0x18);
          fVar36 = pfVar13[2];
          fVar34 = pfVar13[1];
          fVar35 = *pfVar13;
          uVar23 = *puVar31;
          uVar21 = (ulonglong)uVar23;
          if (uVar23 == *(uint *)(unaff_R14 + 0xd384)) {
            fVar33 = (float)FUN_14055c1c0(puVar31);
            uVar21 = (ulonglong)*puVar31;
            lVar10 = *(longlong *)(unaff_R14 + 0xd388);
            *puVar31 = *puVar31 + 1;
            *(float *)(lVar10 + uVar21 * 0xc) = fVar35 + fVar7;
            *(float *)(lVar10 + 4 + uVar21 * 0xc) = fVar34 + fVar7;
            *(float *)(lVar10 + 8 + uVar21 * 0xc) = fVar36 + fVar7;
          }
          else {
            *puVar31 = uVar23 + 1;
            lVar10 = *(longlong *)(unaff_R14 + 0xd388);
            *(float *)(lVar10 + uVar21 * 0xc) = fVar35 + fVar7;
            *(float *)(lVar10 + 4 + uVar21 * 0xc) = fVar34 + fVar7;
            *(float *)(lVar10 + 8 + uVar21 * 0xc) = fVar36 + fVar7;
            fVar33 = extraout_XMM0_Da;
          }
        }
        uVar16 = uStack0000000000000078 + 1;
        uStack0000000000000050 = uVar15;
        uStack0000000000000078 = uVar16;
      }
      else {
        uVar23 = *(uint *)(unaff_R14 + 0xd390);
        uVar11 = (ulonglong)uVar23;
        if (uVar16 < uVar23) {
          uVar23 = uVar23 - 1;
          *(uint *)(unaff_R14 + 0xd390) = uVar23;
          if (uVar16 < uVar23) {
            lVar10 = *(longlong *)(unaff_R14 + 0xd398);
            pfVar13 = (float *)(lVar10 + (ulonglong)uVar23 * 0x14);
            fVar33 = *pfVar13;
            fVar36 = pfVar13[1];
            fVar34 = pfVar13[2];
            fVar35 = pfVar13[3];
            pfVar13 = (float *)(lVar10 + uVar21 * 0x14);
            *pfVar13 = fVar33;
            pfVar13[1] = fVar36;
            pfVar13[2] = fVar34;
            pfVar13[3] = fVar35;
            *(undefined4 *)(lVar10 + 0x10 + uVar21 * 0x14) =
                 *(undefined4 *)(lVar10 + 0x10 + (ulonglong)uVar23 * 0x14);
          }
        }
        else {
          fVar33 = (float)FUN_144d5d680(&UNK_14619ba50,&UNK_14592f2a8,0x8a,uVar21,uVar11);
          in_stack_00000020 = uVar11;
        }
      }
      uVar19 = (uint)unaff_R13;
      uVar23 = *(uint *)(unaff_R14 + 0xd390);
    } while (uVar16 < uVar23);
  }
  if (uVar19 == 0) {
    *(undefined4 *)(unaff_R14 + 0xd3d0) = 0;
  }
  else {
    lVar10 = 0x100;
    puVar12 = (undefined8 *)(unaff_RBP + 0x18);
    do {
      puVar12[-1] = 0;
      *puVar12 = 0;
      puVar12 = puVar12 + 2;
      lVar10 = lVar10 + -1;
    } while (lVar10 != 0);
    puVar17 = *(uint **)(unaff_RBP + -0x70);
    puVar31 = puVar17 + (ulonglong)uVar19 * 2;
    fVar4 = _DAT_145937014;
    fVar5 = _DAT_14593ca70;
    fVar6 = _DAT_145e72bbc;
    fVar36 = _DAT_145eceaf4;
    fVar34 = _DAT_14619e428;
    while( true ) {
      _DAT_145937014 = fVar4;
      _DAT_14593ca70 = fVar5;
      _DAT_145e72bbc = fVar6;
      _DAT_145eceaf4 = fVar36;
      _DAT_14619e428 = fVar34;
      if (puVar17 == puVar31) break;
      uVar23 = *puVar17;
      if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,*(uint *)(unaff_R14 + 0xd248));
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if (*(byte *)((ulonglong)uVar23 + *(longlong *)(unaff_R14 + 0xd250)) < (byte)puVar17[1]) {
        uVar23 = *puVar17;
        if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,*(uint *)(unaff_R14 + 0xd248));
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        *(byte *)((ulonglong)uVar23 + *(longlong *)(unaff_R14 + 0xd250)) = (byte)puVar17[1];
        puVar29 = (uint *)(unaff_RBP + 0x10 + (ulonglong)(byte)puVar17[1] * 0x10);
        uVar23 = *puVar29;
        if (uVar23 == puVar29[1]) {
          uVar19 = *puVar17;
          fVar33 = (float)FUN_140141bf0(puVar29,uVar23 + 1);
          uVar23 = *puVar29;
          *puVar29 = uVar23 + 1;
          *(uint *)(*(longlong *)(puVar29 + 2) + (ulonglong)uVar23 * 4) = uVar19;
        }
        else {
          *puVar29 = uVar23 + 1;
          *(uint *)(*(longlong *)(puVar29 + 2) + (ulonglong)uVar23 * 4) = *puVar17;
        }
      }
      puVar17 = puVar17 + 2;
      fVar4 = _DAT_145937014;
      fVar5 = _DAT_14593ca70;
      fVar6 = _DAT_145e72bbc;
      fVar36 = _DAT_145eceaf4;
      fVar34 = _DAT_14619e428;
    }
    _uStack0000000000000058 = (uint *)(unaff_RBP + 0x1000);
    uVar21 = 0xff;
    _uStack0000000000000060 = 0xff;
    do {
      uVar11 = 0;
      uVar23 = (uint)uVar21;
      if (249999 < *(uint *)(unaff_R14 + 0xd370)) break;
      uVar19 = *_uStack0000000000000058;
      uStack0000000000000078 = 0;
      if (uVar19 != 0) {
        do {
          uVar23 = (uint)uVar21;
          puVar31 = (uint *)(unaff_R14 + 0xd370);
          if (249999 < *puVar31) break;
          if (uVar19 <= (uint)uVar11) {
            FUN_144d5d680(&UNK_145fa2e18,&UNK_14592f2a8,0xf2,uVar11,uVar19);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
          uVar19 = *(uint *)(*(longlong *)(_uStack0000000000000058 + 2) + uVar11 * 4);
          uVar11 = (ulonglong)uVar19;
          if (*(uint *)(unaff_R14 + 0xd248) <= uVar19) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,*(uint *)(unaff_R14 + 0xd248));
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
          if (*(byte *)(*(longlong *)(unaff_R14 + 0xd250) + uVar11) == uVar23) {
            if (*(uint *)(unaff_R14 + 0xd228) <= uVar19) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar11,*(uint *)(unaff_R14 + 0xd228))
              ;
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              (*pcVar3)();
              return;
            }
            if ((*(byte *)(uVar11 + *(longlong *)(unaff_R14 + 0xd230)) & 8) == 0) {
              if (*(uint *)(unaff_R14 + 0xd228) <= uVar19) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar11,
                              *(uint *)(unaff_R14 + 0xd228));
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              pbVar1 = (byte *)(*(longlong *)(unaff_R14 + 0xd230) + uVar11);
              *pbVar1 = *pbVar1 | 8;
              uVar23 = *puVar31;
              if (uVar23 == *(uint *)(unaff_R14 + 0xd374)) {
                fVar33 = (float)FUN_140141bf0(puVar31);
                uVar23 = *puVar31;
                *puVar31 = uVar23 + 1;
              }
              else {
                *puVar31 = uVar23 + 1;
              }
              *(uint *)(*(longlong *)(unaff_R14 + 0xd378) + (ulonglong)uVar23 * 4) = uVar19;
              uVar23 = *(uint *)(unaff_R14 + 0x150);
              uVar15 = *(uint *)(unaff_R14 + 0x158);
              uVar11 = (ulonglong)uVar19 % (ulonglong)uVar23;
              *(int *)(unaff_RBP + -0x68) = (int)uVar11;
              uVar21 = (ulonglong)uVar19 / (ulonglong)(uVar15 * uVar23);
              *(int *)(unaff_RBP + -100) = (int)uVar21;
              uVar25 = ((ulonglong)uVar19 / (ulonglong)uVar23) % (ulonglong)uVar15;
              *(int *)(unaff_RBP + -0x60) = (int)uVar25;
              fVar33 = (float)FUN_141839410(fVar33,uVar11,uVar21,uVar25,10);
              uVar21 = uStack0000000000000070;
              piVar30 = (int *)&UNK_14619ac04;
              do {
                iVar14 = *(int *)(unaff_RBP + -100) + *piVar30;
                iVar26 = *(int *)(unaff_RBP + -0x60) + piVar30[1];
                iVar27 = piVar30[-1] + *(int *)(unaff_RBP + -0x68);
                if (((-1 < iVar27) && (-1 < iVar14)) &&
                   ((-1 < iVar26 &&
                    (((iVar27 < *(int *)(unaff_R14 + 0x150) &&
                      (iVar14 < *(int *)(unaff_R14 + 0x154))) &&
                     (iVar26 < *(int *)(unaff_R14 + 0x158))))))) {
                  uVar23 = (iVar26 + *(int *)(unaff_R14 + 0x158) * iVar14) *
                           *(int *)(unaff_R14 + 0x150) + iVar27;
                  uVar11 = (ulonglong)uVar23;
                  fVar33 = (float)FUN_14182e460(fVar33,uVar11);
                  if (fVar8 <= fVar33) {
                    iVar26 = (int)uVar21 - (int)((fVar4 - fVar33) * fVar34);
                    iVar14 = iVar26 + -1;
                    if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,
                                    *(uint *)(unaff_R14 + 0xd248));
                      FUN_144d5cf00();
                      pcVar3 = (code *)swi(3);
                      (*pcVar3)();
                      return;
                    }
                    if ((int)(uint)*(byte *)(*(longlong *)(unaff_R14 + 0xd250) + uVar11) < iVar14) {
                      if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,
                                      *(uint *)(unaff_R14 + 0xd248));
                        FUN_144d5cf00();
                        pcVar3 = (code *)swi(3);
                        (*pcVar3)();
                        return;
                      }
                      lVar10 = (longlong)iVar26;
                      puVar31 = (uint *)(unaff_RBP + lVar10 * 0x10);
                      *(char *)(uVar11 + *(longlong *)(unaff_R14 + 0xd250)) = (char)iVar14;
                      uVar19 = *puVar31;
                      if (uVar19 == *(uint *)(unaff_RBP + 4 + lVar10 * 0x10)) {
                        fVar33 = (float)FUN_140141bf0(puVar31,uVar19 + 1);
                        uVar19 = *puVar31;
                        *puVar31 = uVar19 + 1;
                      }
                      else {
                        *puVar31 = uVar19 + 1;
                      }
                      *(uint *)(*(longlong *)(unaff_RBP + 8 + lVar10 * 0x10) + (ulonglong)uVar19 * 4
                               ) = uVar23;
                    }
                  }
                }
                piVar30 = piVar30 + 3;
              } while ((longlong)piVar30 < 0x14619ac4c);
              if (_uStack0000000000000060 < 0x8d) {
                uVar21 = uStack0000000000000070;
                if (_uStack0000000000000060 < 0x3d) goto LAB_14183394e;
              }
              else {
                uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
                uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050;
                uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                if ((uStack0000000000000050 & 0xf) == 0) {
                  iVar14 = 2;
                  uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
                  uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050;
                  uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                  lVar10 = (longlong)(int)(uStack0000000000000050 % 6) * 3;
                  *(longlong *)(unaff_RBP + -0x58) = lVar10;
                  while( true ) {
                    iVar26 = iVar14 * *(int *)(&UNK_14619ac00 + lVar10 * 4) +
                             *(int *)(unaff_RBP + -0x68);
                    iVar27 = iVar14 * *(int *)(&UNK_14619ac04 + lVar10 * 4) +
                             *(int *)(unaff_RBP + -100);
                    iVar24 = iVar14 * *(int *)(&UNK_14619ac08 + lVar10 * 4) +
                             *(int *)(unaff_RBP + -0x60);
                    if (((iVar26 < 0) || (iVar27 < 0)) ||
                       (((iVar24 < 0 ||
                         ((*(int *)(unaff_R14 + 0x150) <= iVar26 ||
                          (*(int *)(unaff_R14 + 0x154) <= iVar27)))) ||
                        (*(int *)(unaff_R14 + 0x158) <= iVar24)))) goto LAB_14183358f;
                    uVar23 = (iVar24 + *(int *)(unaff_R14 + 0x158) * iVar27) *
                             *(int *)(unaff_R14 + 0x150) + iVar26;
                    uVar21 = (ulonglong)uVar23;
                    fVar33 = (float)FUN_14182e460(fVar33,uVar21);
                    if (fVar6 <= fVar33) break;
                    if (*(uint *)(unaff_R14 + 0xd1b8) <= uVar23) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar23,
                                    *(uint *)(unaff_R14 + 0xd1b8));
                      FUN_144d5cf00();
                      pcVar3 = (code *)swi(3);
                      (*pcVar3)();
                      return;
                    }
                    if ((*(char *)((ulonglong)*(byte *)(*(longlong *)(unaff_R14 + 0xd1c0) + uVar21)
                                   * 0xd0 + 0x180 + unaff_R14) != '\x03') ||
                       (iVar14 = iVar14 + 1, 4 < iVar14)) goto LAB_14183358f;
                    lVar10 = *(longlong *)(unaff_RBP + -0x58);
                  }
                  iVar14 = (int)uStack0000000000000070 + iVar14 * -0x1e;
                  if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,
                                  *(uint *)(unaff_R14 + 0xd248));
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    (*pcVar3)();
                    return;
                  }
                  if ((int)(uint)*(byte *)(*(longlong *)(unaff_R14 + 0xd250) + uVar21) < iVar14) {
                    if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,
                                    *(uint *)(unaff_R14 + 0xd248));
                      FUN_144d5cf00();
                      pcVar3 = (code *)swi(3);
                      (*pcVar3)();
                      return;
                    }
                    lVar10 = (longlong)iVar14 * 0x10;
                    *(char *)(uVar21 + *(longlong *)(unaff_R14 + 0xd250)) = (char)iVar14;
                    puVar31 = (uint *)(unaff_RBP + 0x10 + lVar10);
                    uVar19 = *puVar31;
                    if (uVar19 == *(uint *)(unaff_RBP + 0x14 + lVar10)) {
                      FUN_140141bf0(puVar31,uVar19 + 1);
                      uVar19 = *puVar31;
                      *puVar31 = uVar19 + 1;
                    }
                    else {
                      *puVar31 = uVar19 + 1;
                    }
                    *(uint *)(*(longlong *)(unaff_RBP + 0x18 + lVar10) + (ulonglong)uVar19 * 4) =
                         uVar23;
                    pfVar13 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x68,unaff_RBP + -0xc);
                    puVar31 = (uint *)(unaff_R14 + 0xd380);
                    fVar35 = pfVar13[2];
                    fVar37 = pfVar13[1];
                    fVar38 = *pfVar13;
                    uVar23 = *puVar31;
                    uVar21 = (ulonglong)uVar23;
                    if (uVar23 == *(uint *)(unaff_R14 + 0xd384)) {
                      fVar33 = (float)FUN_14055c1c0(puVar31);
                      uVar21 = (ulonglong)*puVar31;
                      lVar10 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar31 = *puVar31 + 1;
                      *(float *)(lVar10 + uVar21 * 0xc) = fVar38 + fVar7;
                      *(float *)(lVar10 + 4 + uVar21 * 0xc) = fVar37 + fVar7;
                      *(float *)(lVar10 + 8 + uVar21 * 0xc) = fVar35 + fVar7;
                    }
                    else {
                      *puVar31 = uVar23 + 1;
                      lVar10 = *(longlong *)(unaff_R14 + 0xd388);
                      *(float *)(lVar10 + uVar21 * 0xc) = fVar38 + fVar7;
                      *(float *)(lVar10 + 4 + uVar21 * 0xc) = fVar37 + fVar7;
                      *(float *)(lVar10 + 8 + uVar21 * 0xc) = fVar35 + fVar7;
                      fVar33 = extraout_XMM0_Da_00;
                    }
                    uVar23 = *puVar31;
                    uVar21 = (ulonglong)uVar23;
                    if (uVar23 == *(uint *)(unaff_R14 + 0xd384)) {
                      fVar33 = (float)FUN_14055c1c0(puVar31);
                      uVar21 = (ulonglong)*puVar31;
                      lVar10 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar31 = *puVar31 + 1;
                      *(float *)(lVar10 + uVar21 * 0xc) = (float)iVar26 + fVar7;
                      *(float *)(lVar10 + 4 + uVar21 * 0xc) = (float)iVar27 + fVar7;
                      *(float *)(lVar10 + 8 + uVar21 * 0xc) = (float)iVar24 + fVar7;
                    }
                    else {
                      lVar10 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar31 = uVar23 + 1;
                      *(float *)(lVar10 + uVar21 * 0xc) = (float)iVar26 + fVar7;
                      *(float *)(lVar10 + 4 + uVar21 * 0xc) = (float)iVar27 + fVar7;
                      *(float *)(lVar10 + 8 + uVar21 * 0xc) = (float)iVar24 + fVar7;
                    }
                  }
                }
              }
LAB_14183358f:
              puVar31 = (uint *)(unaff_R14 + 0xd380);
              uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
              uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050;
              uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
              uVar21 = uStack0000000000000070;
              if (uStack0000000000000050 == (uStack0000000000000050 / 0x5a) * 0x5a) {
                uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
                uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050;
                uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                uVar23 = uStack0000000000000050 % 6;
                lVar10 = (longlong)(int)uVar23;
                iVar26 = *(int *)(unaff_RBP + -100) + *(int *)(&UNK_14619ac04 + lVar10 * 0xc);
                iVar14 = *(int *)(unaff_RBP + -0x60) + *(int *)(&UNK_14619ac08 + lVar10 * 0xc);
                iVar27 = *(int *)(&UNK_14619ac00 + lVar10 * 0xc) + *(int *)(unaff_RBP + -0x68);
                if (((((-1 < iVar27) && (-1 < iVar26)) && (-1 < iVar14)) &&
                    ((iVar27 < *(int *)(unaff_R14 + 0x150) && (iVar26 < *(int *)(unaff_R14 + 0x154))
                     ))) && (iVar14 < *(int *)(unaff_R14 + 0x158))) {
                  uVar19 = (*(int *)(unaff_R14 + 0x158) * iVar26 + iVar14) *
                           *(int *)(unaff_R14 + 0x150) + iVar27;
                  if (*(uint *)(unaff_R14 + 0xd1b8) <= uVar19) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19,
                                  *(uint *)(unaff_R14 + 0xd1b8));
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    (*pcVar3)();
                    return;
                  }
                  if (*(char *)((ulonglong)uVar19 + *(longlong *)(unaff_R14 + 0xd1c0)) == '\0') {
                    pfVar13 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x68);
                    uVar19 = *puVar31;
                    uVar21 = (ulonglong)uVar19;
                    fVar35 = (float)*(int *)(&UNK_14619ac08 + (longlong)(int)uVar23 * 0xc) * fVar7 +
                             pfVar13[2] + fVar7;
                    fVar33 = (float)*(int *)(&UNK_14619ac00 + (longlong)(int)uVar23 * 0xc) * fVar7 +
                             *pfVar13 + fVar7;
                    fVar37 = (float)*(int *)(&UNK_14619ac04 + (longlong)(int)uVar23 * 0xc) * fVar7 +
                             pfVar13[1] + fVar7;
                    if (uVar19 == *(uint *)(unaff_R14 + 0xd384)) {
                      FUN_14055c1c0(puVar31);
                      uVar21 = (ulonglong)*puVar31;
                      lVar10 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar31 = *puVar31 + 1;
                      *(float *)(lVar10 + uVar21 * 0xc) = fVar33;
                      *(float *)(lVar10 + 4 + uVar21 * 0xc) = fVar37;
                      *(float *)(lVar10 + 8 + uVar21 * 0xc) = fVar35;
                    }
                    else {
                      *puVar31 = uVar19 + 1;
                      lVar10 = *(longlong *)(unaff_R14 + 0xd388);
                      *(float *)(lVar10 + uVar21 * 0xc) = fVar33;
                      *(float *)(lVar10 + 4 + uVar21 * 0xc) = fVar37;
                      *(float *)(lVar10 + 8 + uVar21 * 0xc) = fVar35;
                    }
                    uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
                    uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050
                    ;
                    uVar15 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                    uVar19 = uVar15 << 0xd ^ uVar15;
                    uVar19 = uVar19 >> 0x11 ^ uVar19;
                    uVar19 = uVar19 << 5 ^ uVar19;
                    uStack0000000000000050 = uVar19 << 0xd ^ uVar19;
                    uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050
                    ;
                    uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                    lVar10 = (longlong)(int)uVar23;
                    fVar33 = ((float)(uStack0000000000000050 & 0xffffff) / fVar36 - fVar7) * fVar5 +
                             fVar33;
                    uVar23 = *puVar31;
                    uVar21 = (ulonglong)uVar23;
                    fVar35 = (float)*(int *)(&UNK_14619ac08 + lVar10 * 0xc) * _DAT_1459560e8 +
                             ((float)(uVar15 & 0xffffff) / fVar36 - fVar7) * fVar5 + fVar35;
                    fVar37 = (float)*(int *)(&UNK_14619ac04 + lVar10 * 0xc) * _DAT_1459560e8 +
                             ((float)(uVar19 & 0xffffff) / fVar36 - fVar7) * fVar5 + fVar37;
                    fVar38 = (float)*(int *)(&UNK_14619ac00 + lVar10 * 0xc) * _DAT_1459560e8 +
                             fVar33;
                    if (uVar23 == *(uint *)(unaff_R14 + 0xd384)) {
                      fVar33 = (float)FUN_14055c1c0(puVar31);
                      uVar21 = (ulonglong)*puVar31;
                      lVar10 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar31 = *puVar31 + 1;
                      *(float *)(lVar10 + uVar21 * 0xc) = fVar38;
                      *(float *)(lVar10 + 4 + uVar21 * 0xc) = fVar37;
                      *(float *)(lVar10 + 8 + uVar21 * 0xc) = fVar35;
                      uVar21 = uStack0000000000000070;
                    }
                    else {
                      *puVar31 = uVar23 + 1;
                      lVar10 = *(longlong *)(unaff_R14 + 0xd388);
                      *(float *)(lVar10 + uVar21 * 0xc) = fVar38;
                      *(float *)(lVar10 + 4 + uVar21 * 0xc) = fVar37;
                      *(float *)(lVar10 + 8 + uVar21 * 0xc) = fVar35;
                      uVar21 = uStack0000000000000070;
                    }
                  }
                }
              }
            }
          }
LAB_14183394e:
          uVar23 = (uint)uVar21;
          uVar19 = *_uStack0000000000000058;
          uStack0000000000000078 = uStack0000000000000078 + 1;
          uVar11 = (ulonglong)uStack0000000000000078;
        } while (uStack0000000000000078 < uVar19);
      }
      uVar21 = (ulonglong)(uVar23 - 1);
      *_uStack0000000000000058 = 0;
      _uStack0000000000000058 = _uStack0000000000000058 + -4;
      _uStack0000000000000060 = _uStack0000000000000060 - 1;
      uStack0000000000000070 = uVar21;
    } while (0 < (longlong)_uStack0000000000000060);
    puVar17 = *(uint **)(unaff_R14 + 0xd378);
    puVar31 = puVar17 + *(uint *)(unaff_R14 + 0xd370);
    for (; puVar17 != puVar31; puVar17 = puVar17 + 1) {
      uVar23 = *puVar17;
      uVar21 = (ulonglong)uVar23;
      if (*(uint *)(unaff_R14 + 0xd1b8) <= uVar23) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar23,*(uint *)(unaff_R14 + 0xd1b8));
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if (((*(char *)((ulonglong)*(byte *)(*(longlong *)(unaff_R14 + 0xd1c0) + uVar21) * 0xd0 +
                      0x180 + unaff_R14) == '\x02') && ((*(byte *)(unaff_R14 + 0xd360) & 0xf) == 0))
         && (*(longlong *)(unaff_R14 + 0xd340) != 0)) {
        *(undefined1 *)
         ((ulonglong)
          (uint)(((int)(((ulonglong)uVar23 / (ulonglong)*(uint *)(unaff_R14 + 0x150)) %
                       (ulonglong)*(uint *)(unaff_R14 + 0x158)) / *(int *)(unaff_R14 + 0xd328)) *
                 *(int *)(unaff_R14 + 0xd32c) +
                (int)(uVar23 % *(uint *)(unaff_R14 + 0x150)) / *(int *)(unaff_R14 + 0xd328)) +
         *(longlong *)(unaff_R14 + 0xd340)) = 1;
      }
      uVar19 = *(uint *)(unaff_R14 + 0xd238);
      if (uVar19 <= uVar23) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar21,uVar19);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if (*(char *)(uVar21 + *(longlong *)(unaff_R14 + 0xd240)) == '\x01') {
        uVar28 = 0xe;
      }
      else {
        if (uVar19 <= uVar23) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar21,uVar19);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        uVar28 = *(undefined1 *)(uVar21 + *(longlong *)(unaff_R14 + 0xd240));
      }
      if (uVar19 <= uVar23) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar21,uVar19);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      *(undefined1 *)(uVar21 + *(longlong *)(unaff_R14 + 0xd240)) = uVar28;
    }
    *(undefined4 *)(unaff_R14 + 0xd3d0) = *(undefined4 *)(unaff_R14 + 0xd370);
    lVar10 = 0x100;
    puVar18 = (undefined4 *)(unaff_RBP + 0x1010);
    do {
      lVar10 = lVar10 + -1;
      if (*(longlong *)(puVar18 + -2) != 0) {
        puVar18[-4] = 0;
        FUN_144d5e390(*(longlong *)(puVar18 + -2),0);
        *(undefined8 *)(puVar18 + -2) = 0;
        puVar18[-3] = 0;
      }
      puVar18 = puVar18 + -4;
    } while (lVar10 != 0);
  }
  if (*(longlong *)(unaff_RBP + -0x70) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + -0x70),0);
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x1010) ^ (ulonglong)&uStack0000000000000000);
  return;
}


