
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418324ad(void)

{
  byte *pbVar1;
  undefined8 uVar2;
  ulonglong uVar3;
  code *pcVar4;
  float fVar5;
  float fVar6;
  float fVar7;
  float fVar8;
  float fVar9;
  char cVar10;
  uint uVar11;
  ulonglong uVar12;
  ulonglong uVar13;
  undefined8 *puVar14;
  float *pfVar15;
  longlong lVar16;
  int iVar17;
  uint uVar18;
  uint *puVar19;
  undefined4 *puVar20;
  longlong unaff_RBP;
  int iVar21;
  int iVar22;
  uint uVar23;
  int iVar24;
  int iVar25;
  int iVar26;
  undefined1 uVar27;
  uint *puVar28;
  int *piVar29;
  uint *puVar30;
  ulonglong unaff_R13;
  longlong lVar31;
  longlong unaff_R14;
  uint uVar32;
  float fVar33;
  float fVar34;
  float extraout_XMM0_Da;
  float extraout_XMM0_Da_00;
  float fVar35;
  float fVar36;
  float fVar37;
  float fVar38;
  float unaff_XMM12_Da;
  float unaff_XMM13_Da;
  undefined1 uStack0000000000000000;
  ulonglong in_stack_00000020;
  uint uStack0000000000000050;
  undefined5 uStack0000000000000058;
  undefined3 uStack000000000000005d;
  uint in_stack_00000060;
  uint in_stack_00000068;
  uint in_stack_00000070;
  uint uStack0000000000000078;
  
  uVar18 = (uint)unaff_R13;
  fVar33 = (float)FUN_145890b1c();
  fVar7 = _DAT_145e775dc;
  fVar9 = _DAT_145e77318;
  fVar6 = _DAT_145d9e398;
  fVar8 = _DAT_145d9473c;
  fVar5 = _DAT_14593ca6c;
  uVar23 = *(uint *)(unaff_R14 + 0xd390);
  uVar11 = 0;
  uStack0000000000000078 = 0;
  uVar32 = *(int *)(unaff_R14 + 0xd360) * 0x2c9277b5 + 1;
  uStack0000000000000050 = uVar32;
  if (uVar23 != 0) {
    do {
      uVar13 = (ulonglong)uVar11;
      if (uVar23 <= uVar11) {
        FUN_144d5d680(&UNK_14619ba00,&UNK_14592f2a8,0xf2,uVar11,uVar23);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
      lVar16 = *(longlong *)(unaff_R14 + 0xd398);
      *(ulonglong *)(unaff_RBP + -0x50) = uVar13 * 5;
      *(longlong *)(unaff_RBP + -0x58) = lVar16;
      fVar33 = *(float *)(lVar16 + 0x10 + uVar13 * 0x14) - unaff_XMM13_Da;
      *(float *)(lVar16 + 0x10 + uVar13 * 0x14) = fVar33;
      if (unaff_XMM12_Da < fVar33) {
        uVar2 = *(undefined8 *)(lVar16 + uVar13 * 0x14);
        fVar33 = (float)uVar2;
        *(undefined8 *)(unaff_RBP + -0x80) = uVar2;
        lVar31 = 0x30;
        iVar17 = *(int *)(lVar16 + 8 + uVar13 * 0x14);
        iVar25 = *(int *)(unaff_RBP + -0x7c);
        iVar26 = *(int *)(unaff_RBP + -0x80);
        *(int *)(unaff_RBP + -0x78) = iVar17;
        uStack0000000000000050 = 0xffffffff;
        fVar36 = fVar7;
        do {
          uVar32 = uVar32 << 0xd ^ uVar32;
          uVar32 = uVar32 >> 0x11 ^ uVar32;
          uVar11 = uVar32 << 5 ^ uVar32;
          uVar23 = uVar11 << 0xd ^ uVar11;
          uVar23 = uVar23 >> 0x11 ^ uVar23;
          uVar23 = uVar23 << 5 ^ uVar23;
          uVar32 = uVar23 << 0xd ^ uVar23;
          uVar32 = uVar32 >> 0x11 ^ uVar32;
          uVar32 = uVar32 << 5 ^ uVar32;
          iVar24 = (uVar23 % 0xd - 6) + iVar25;
          iVar22 = (uVar11 % 0xd - 6) + iVar17;
          iVar21 = (uVar32 - 6) + iVar26 + (uVar32 / 0xd) * -0xd;
          if (((((-1 < iVar21) && (-1 < iVar24)) && (-1 < iVar22)) &&
              ((iVar21 < *(int *)(unaff_R14 + 0x150) && (iVar24 < *(int *)(unaff_R14 + 0x154))))) &&
             (iVar22 < *(int *)(unaff_R14 + 0x158))) {
            uVar23 = (iVar22 + *(int *)(unaff_R14 + 0x158) * iVar24) * *(int *)(unaff_R14 + 0x150) +
                     iVar21;
            fVar33 = (float)FUN_14182e460(fVar33,uVar23);
            if (fVar9 <= fVar33) {
              *(int *)(unaff_RBP + -0x48) = iVar21 - *(int *)(unaff_RBP + -0x80);
              *(int *)(unaff_RBP + -0x44) = iVar24 - *(int *)(unaff_RBP + -0x7c);
              *(int *)(unaff_RBP + -0x40) = iVar22 - *(int *)(unaff_RBP + -0x78);
              pfVar15 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x48,unaff_RBP + -0x30);
              fVar34 = (float)FUN_1458b9110(pfVar15[1] * pfVar15[1] + *pfVar15 * *pfVar15 +
                                            pfVar15[2] * pfVar15[2]);
              fVar33 = fVar34 - fVar33 * fVar6;
              if (fVar33 < fVar36) {
                iVar17 = *(int *)(unaff_RBP + -0x78);
                iVar25 = *(int *)(unaff_RBP + -0x7c);
                iVar26 = *(int *)(unaff_RBP + -0x80);
                fVar36 = fVar33;
                uStack0000000000000050 = uVar23;
                goto LAB_141832806;
              }
            }
            iVar17 = *(int *)(unaff_RBP + -0x78);
            iVar25 = *(int *)(unaff_RBP + -0x7c);
            iVar26 = *(int *)(unaff_RBP + -0x80);
          }
LAB_141832806:
          lVar31 = lVar31 + -1;
        } while (lVar31 != 0);
        unaff_R13 = (ulonglong)in_stack_00000068;
        if (uStack0000000000000050 == 0xffffffff) {
          if (((-1 < iVar26) && (-1 < iVar25)) &&
             ((-1 < iVar17 &&
              (((iVar26 < *(int *)(unaff_R14 + 0x150) && (iVar25 < *(int *)(unaff_R14 + 0x154))) &&
               (iVar17 < *(int *)(unaff_R14 + 0x158))))))) {
            uVar23 = (*(int *)(unaff_R14 + 0x158) * iVar25 + iVar17) * *(int *)(unaff_R14 + 0x150) +
                     iVar26;
            if (*(uint *)(unaff_R14 + 0xd1d8) <= uVar23) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar23,*(uint *)(unaff_R14 + 0xd1d8))
              ;
              FUN_144d5cf00();
              pcVar4 = (code *)swi(3);
              (*pcVar4)();
              return;
            }
            in_stack_00000020 = CONCAT71((int7)(in_stack_00000020 >> 8),0x28);
            *(float *)(*(longlong *)(unaff_R14 + 0xd1e0) + (ulonglong)uVar23 * 4) =
                 *(float *)(*(longlong *)(unaff_RBP + -0x58) + 0xc +
                           *(longlong *)(unaff_RBP + -0x50) * 4) * fVar5 +
                 *(float *)(*(longlong *)(unaff_R14 + 0xd1e0) + (ulonglong)uVar23 * 4);
            fVar33 = (float)FUN_141839410(fVar33,*(undefined4 *)(unaff_RBP + -0x80),
                                          *(undefined4 *)(unaff_RBP + -0x7c),
                                          *(undefined4 *)(unaff_RBP + -0x78),in_stack_00000020);
          }
        }
        else {
          iVar17 = (int)*(float *)(*(longlong *)(unaff_RBP + -0x58) + 0xc +
                                  *(longlong *)(unaff_RBP + -0x50) * 4);
          if (iVar17 < 1) {
            iVar17 = 1;
          }
          else if (0xff < iVar17) {
            iVar17 = 0xff;
          }
          uStack0000000000000058 = CONCAT14((char)iVar17,uStack0000000000000050);
          if (in_stack_00000068 == in_stack_00000060) {
            uVar23 = in_stack_00000068 + 1;
            if (in_stack_00000060 < uVar23) {
              uVar11 = (in_stack_00000060 + 1 >> 1) + in_stack_00000060;
              if (uVar11 < 2) {
                uVar11 = 2;
              }
              in_stack_00000060 = uVar23;
              if (uVar23 <= uVar11) {
                in_stack_00000060 = uVar11;
              }
              lVar16 = FUN_144d5e4c0(*(undefined8 *)(unaff_RBP + -0x70),
                                     (ulonglong)in_stack_00000060 << 3,0);
              *(longlong *)(unaff_RBP + -0x70) = lVar16;
              if (lVar16 == 0) {
                FUN_144d5cf20(&UNK_14619c5a0,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
                FUN_144d5cf00();
                pcVar4 = (code *)swi(3);
                (*pcVar4)();
                return;
              }
            }
            else if ((uVar23 < in_stack_00000068) && (cVar10 = FUN_144d5ff70(), cVar10 != '\0')) {
              in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
              FUN_144d5d2d0(&UNK_14619c5a0,&UNK_14592f2a8,0xd9,&UNK_14592f100,in_stack_00000020);
            }
          }
          *(uint **)(*(longlong *)(unaff_RBP + -0x70) + unaff_R13 * 8) = _uStack0000000000000058;
          in_stack_00000068 = in_stack_00000068 + 1;
          unaff_R13 = (ulonglong)in_stack_00000068;
          pfVar15 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x80,unaff_RBP + -0x24);
          puVar30 = (uint *)(unaff_R14 + 0xd380);
          fVar33 = pfVar15[2];
          fVar36 = pfVar15[1];
          fVar34 = *pfVar15;
          uVar23 = *puVar30;
          if (uVar23 == *(uint *)(unaff_R14 + 0xd384)) {
            FUN_14055c1c0(puVar30,uVar23 + 1);
            uVar23 = *puVar30;
            *puVar30 = uVar23 + 1;
          }
          else {
            *puVar30 = uVar23 + 1;
          }
          uVar13 = (ulonglong)uVar23;
          lVar16 = *(longlong *)(unaff_R14 + 0xd388);
          *(float *)(lVar16 + uVar13 * 0xc) = fVar34 + fVar8;
          *(float *)(lVar16 + 4 + uVar13 * 0xc) = fVar36 + fVar8;
          *(float *)(lVar16 + 8 + uVar13 * 0xc) = fVar33 + fVar8;
          uVar23 = *(uint *)(unaff_R14 + 0x150);
          uVar11 = *(uint *)(unaff_R14 + 0x158);
          *(uint *)(unaff_RBP + -0x3c) = uStack0000000000000050 % uVar23;
          *(uint *)(unaff_RBP + -0x38) = uStack0000000000000050 / (uVar11 * uVar23);
          *(int *)(unaff_RBP + -0x34) =
               (int)(((ulonglong)uStack0000000000000050 / (ulonglong)uVar23) % (ulonglong)uVar11);
          pfVar15 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x3c,unaff_RBP + -0x18);
          fVar36 = pfVar15[2];
          fVar34 = pfVar15[1];
          fVar35 = *pfVar15;
          uVar23 = *puVar30;
          uVar13 = (ulonglong)uVar23;
          if (uVar23 == *(uint *)(unaff_R14 + 0xd384)) {
            fVar33 = (float)FUN_14055c1c0(puVar30);
            uVar13 = (ulonglong)*puVar30;
            lVar16 = *(longlong *)(unaff_R14 + 0xd388);
            *puVar30 = *puVar30 + 1;
            *(float *)(lVar16 + uVar13 * 0xc) = fVar35 + fVar8;
            *(float *)(lVar16 + 4 + uVar13 * 0xc) = fVar34 + fVar8;
            *(float *)(lVar16 + 8 + uVar13 * 0xc) = fVar36 + fVar8;
          }
          else {
            *puVar30 = uVar23 + 1;
            lVar16 = *(longlong *)(unaff_R14 + 0xd388);
            *(float *)(lVar16 + uVar13 * 0xc) = fVar35 + fVar8;
            *(float *)(lVar16 + 4 + uVar13 * 0xc) = fVar34 + fVar8;
            *(float *)(lVar16 + 8 + uVar13 * 0xc) = fVar36 + fVar8;
            fVar33 = extraout_XMM0_Da;
          }
        }
        uVar11 = uStack0000000000000078 + 1;
        uStack0000000000000050 = uVar32;
        uStack0000000000000078 = uVar11;
      }
      else {
        uVar23 = *(uint *)(unaff_R14 + 0xd390);
        uVar12 = (ulonglong)uVar23;
        if (uVar11 < uVar23) {
          uVar23 = uVar23 - 1;
          *(uint *)(unaff_R14 + 0xd390) = uVar23;
          if (uVar11 < uVar23) {
            lVar16 = *(longlong *)(unaff_R14 + 0xd398);
            pfVar15 = (float *)(lVar16 + (ulonglong)uVar23 * 0x14);
            fVar33 = *pfVar15;
            fVar36 = pfVar15[1];
            fVar34 = pfVar15[2];
            fVar35 = pfVar15[3];
            pfVar15 = (float *)(lVar16 + uVar13 * 0x14);
            *pfVar15 = fVar33;
            pfVar15[1] = fVar36;
            pfVar15[2] = fVar34;
            pfVar15[3] = fVar35;
            *(undefined4 *)(lVar16 + 0x10 + uVar13 * 0x14) =
                 *(undefined4 *)(lVar16 + 0x10 + (ulonglong)uVar23 * 0x14);
          }
        }
        else {
          fVar33 = (float)FUN_144d5d680(&UNK_14619ba50,&UNK_14592f2a8,0x8a,uVar13,uVar12);
          in_stack_00000020 = uVar12;
        }
      }
      uVar18 = (uint)unaff_R13;
      uVar23 = *(uint *)(unaff_R14 + 0xd390);
    } while (uVar11 < uVar23);
  }
  if (uVar18 == 0) {
    *(undefined4 *)(unaff_R14 + 0xd3d0) = 0;
  }
  else {
    lVar16 = 0x100;
    puVar14 = (undefined8 *)(unaff_RBP + 0x18);
    do {
      puVar14[-1] = 0;
      *puVar14 = 0;
      puVar14 = puVar14 + 2;
      lVar16 = lVar16 + -1;
    } while (lVar16 != 0);
    puVar19 = *(uint **)(unaff_RBP + -0x70);
    puVar30 = puVar19 + (ulonglong)uVar18 * 2;
    fVar5 = _DAT_145937014;
    fVar6 = _DAT_14593ca70;
    fVar7 = _DAT_145e72bbc;
    fVar36 = _DAT_145eceaf4;
    fVar34 = _DAT_14619e428;
    while( true ) {
      _DAT_145937014 = fVar5;
      _DAT_14593ca70 = fVar6;
      _DAT_145e72bbc = fVar7;
      _DAT_145eceaf4 = fVar36;
      _DAT_14619e428 = fVar34;
      if (puVar19 == puVar30) break;
      uVar23 = *puVar19;
      if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,*(uint *)(unaff_R14 + 0xd248));
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
      if (*(byte *)((ulonglong)uVar23 + *(longlong *)(unaff_R14 + 0xd250)) < (byte)puVar19[1]) {
        uVar23 = *puVar19;
        if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,*(uint *)(unaff_R14 + 0xd248));
          FUN_144d5cf00();
          pcVar4 = (code *)swi(3);
          (*pcVar4)();
          return;
        }
        *(byte *)((ulonglong)uVar23 + *(longlong *)(unaff_R14 + 0xd250)) = (byte)puVar19[1];
        puVar28 = (uint *)(unaff_RBP + 0x10 + (ulonglong)(byte)puVar19[1] * 0x10);
        uVar23 = *puVar28;
        if (uVar23 == puVar28[1]) {
          uVar32 = *puVar19;
          fVar33 = (float)FUN_140141bf0(puVar28,uVar23 + 1);
          uVar23 = *puVar28;
          *puVar28 = uVar23 + 1;
          *(uint *)(*(longlong *)(puVar28 + 2) + (ulonglong)uVar23 * 4) = uVar32;
        }
        else {
          *puVar28 = uVar23 + 1;
          *(uint *)(*(longlong *)(puVar28 + 2) + (ulonglong)uVar23 * 4) = *puVar19;
        }
      }
      puVar19 = puVar19 + 2;
      fVar5 = _DAT_145937014;
      fVar6 = _DAT_14593ca70;
      fVar7 = _DAT_145e72bbc;
      fVar36 = _DAT_145eceaf4;
      fVar34 = _DAT_14619e428;
    }
    _uStack0000000000000058 = (uint *)(unaff_RBP + 0x1000);
    uVar23 = 0xff;
    _in_stack_00000060 = 0xff;
    do {
      uVar13 = 0;
      if (249999 < *(uint *)(unaff_R14 + 0xd370)) break;
      uVar32 = *_uStack0000000000000058;
      uStack0000000000000078 = 0;
      if (uVar32 != 0) {
        do {
          puVar30 = (uint *)(unaff_R14 + 0xd370);
          if (249999 < *puVar30) break;
          if (uVar32 <= (uint)uVar13) {
            FUN_144d5d680(&UNK_145fa2e18,&UNK_14592f2a8,0xf2,uVar13,uVar32);
            FUN_144d5cf00();
            pcVar4 = (code *)swi(3);
            (*pcVar4)();
            return;
          }
          uVar32 = *(uint *)(*(longlong *)(_uStack0000000000000058 + 2) + uVar13 * 4);
          uVar13 = (ulonglong)uVar32;
          if (*(uint *)(unaff_R14 + 0xd248) <= uVar32) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar32,*(uint *)(unaff_R14 + 0xd248));
            FUN_144d5cf00();
            pcVar4 = (code *)swi(3);
            (*pcVar4)();
            return;
          }
          if (*(byte *)(*(longlong *)(unaff_R14 + 0xd250) + uVar13) == uVar23) {
            if (*(uint *)(unaff_R14 + 0xd228) <= uVar32) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13,*(uint *)(unaff_R14 + 0xd228))
              ;
              FUN_144d5cf00();
              pcVar4 = (code *)swi(3);
              (*pcVar4)();
              return;
            }
            if ((*(byte *)(uVar13 + *(longlong *)(unaff_R14 + 0xd230)) & 8) == 0) {
              if (*(uint *)(unaff_R14 + 0xd228) <= uVar32) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13,
                              *(uint *)(unaff_R14 + 0xd228));
                FUN_144d5cf00();
                pcVar4 = (code *)swi(3);
                (*pcVar4)();
                return;
              }
              pbVar1 = (byte *)(*(longlong *)(unaff_R14 + 0xd230) + uVar13);
              *pbVar1 = *pbVar1 | 8;
              uVar23 = *puVar30;
              if (uVar23 == *(uint *)(unaff_R14 + 0xd374)) {
                fVar33 = (float)FUN_140141bf0(puVar30);
                uVar23 = *puVar30;
                *puVar30 = uVar23 + 1;
              }
              else {
                *puVar30 = uVar23 + 1;
              }
              *(uint *)(*(longlong *)(unaff_R14 + 0xd378) + (ulonglong)uVar23 * 4) = uVar32;
              uVar23 = *(uint *)(unaff_R14 + 0x150);
              uVar11 = *(uint *)(unaff_R14 + 0x158);
              uVar12 = (ulonglong)uVar32 % (ulonglong)uVar23;
              *(int *)(unaff_RBP + -0x68) = (int)uVar12;
              uVar13 = (ulonglong)uVar32 / (ulonglong)(uVar11 * uVar23);
              *(int *)(unaff_RBP + -100) = (int)uVar13;
              uVar3 = ((ulonglong)uVar32 / (ulonglong)uVar23) % (ulonglong)uVar11;
              *(int *)(unaff_RBP + -0x60) = (int)uVar3;
              fVar33 = (float)FUN_141839410(fVar33,uVar12,uVar13,uVar3,10);
              piVar29 = (int *)&UNK_14619ac04;
              do {
                iVar17 = *(int *)(unaff_RBP + -100) + *piVar29;
                iVar25 = *(int *)(unaff_RBP + -0x60) + piVar29[1];
                iVar26 = piVar29[-1] + *(int *)(unaff_RBP + -0x68);
                if (((-1 < iVar26) && (-1 < iVar17)) &&
                   ((-1 < iVar25 &&
                    (((iVar26 < *(int *)(unaff_R14 + 0x150) &&
                      (iVar17 < *(int *)(unaff_R14 + 0x154))) &&
                     (iVar25 < *(int *)(unaff_R14 + 0x158))))))) {
                  uVar23 = (iVar25 + *(int *)(unaff_R14 + 0x158) * iVar17) *
                           *(int *)(unaff_R14 + 0x150) + iVar26;
                  uVar13 = (ulonglong)uVar23;
                  fVar33 = (float)FUN_14182e460(fVar33,uVar13);
                  if (fVar9 <= fVar33) {
                    iVar25 = in_stack_00000070 - (int)((fVar5 - fVar33) * fVar34);
                    iVar17 = iVar25 + -1;
                    if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,
                                    *(uint *)(unaff_R14 + 0xd248));
                      FUN_144d5cf00();
                      pcVar4 = (code *)swi(3);
                      (*pcVar4)();
                      return;
                    }
                    if ((int)(uint)*(byte *)(*(longlong *)(unaff_R14 + 0xd250) + uVar13) < iVar17) {
                      if (*(uint *)(unaff_R14 + 0xd248) <= uVar23) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar23,
                                      *(uint *)(unaff_R14 + 0xd248));
                        FUN_144d5cf00();
                        pcVar4 = (code *)swi(3);
                        (*pcVar4)();
                        return;
                      }
                      lVar16 = (longlong)iVar25;
                      puVar30 = (uint *)(unaff_RBP + lVar16 * 0x10);
                      *(char *)(uVar13 + *(longlong *)(unaff_R14 + 0xd250)) = (char)iVar17;
                      uVar32 = *puVar30;
                      if (uVar32 == *(uint *)(unaff_RBP + 4 + lVar16 * 0x10)) {
                        fVar33 = (float)FUN_140141bf0(puVar30,uVar32 + 1);
                        uVar32 = *puVar30;
                        *puVar30 = uVar32 + 1;
                      }
                      else {
                        *puVar30 = uVar32 + 1;
                      }
                      *(uint *)(*(longlong *)(unaff_RBP + 8 + lVar16 * 0x10) + (ulonglong)uVar32 * 4
                               ) = uVar23;
                    }
                  }
                }
                piVar29 = piVar29 + 3;
              } while ((longlong)piVar29 < 0x14619ac4c);
              uVar23 = in_stack_00000070;
              if (_in_stack_00000060 < 0x8d) {
                if (_in_stack_00000060 < 0x3d) goto LAB_14183394e;
              }
              else {
                uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
                uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050;
                uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                if ((uStack0000000000000050 & 0xf) == 0) {
                  iVar17 = 2;
                  uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
                  uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050;
                  uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                  lVar16 = (longlong)(int)(uStack0000000000000050 % 6) * 3;
                  *(longlong *)(unaff_RBP + -0x58) = lVar16;
                  while( true ) {
                    iVar25 = iVar17 * *(int *)(&UNK_14619ac00 + lVar16 * 4) +
                             *(int *)(unaff_RBP + -0x68);
                    iVar26 = iVar17 * *(int *)(&UNK_14619ac04 + lVar16 * 4) +
                             *(int *)(unaff_RBP + -100);
                    iVar24 = iVar17 * *(int *)(&UNK_14619ac08 + lVar16 * 4) +
                             *(int *)(unaff_RBP + -0x60);
                    if (((iVar25 < 0) || (iVar26 < 0)) ||
                       (((iVar24 < 0 ||
                         ((*(int *)(unaff_R14 + 0x150) <= iVar25 ||
                          (*(int *)(unaff_R14 + 0x154) <= iVar26)))) ||
                        (*(int *)(unaff_R14 + 0x158) <= iVar24)))) goto LAB_14183358f;
                    uVar32 = (iVar24 + *(int *)(unaff_R14 + 0x158) * iVar26) *
                             *(int *)(unaff_R14 + 0x150) + iVar25;
                    uVar13 = (ulonglong)uVar32;
                    fVar33 = (float)FUN_14182e460(fVar33,uVar13);
                    if (fVar7 <= fVar33) break;
                    if (*(uint *)(unaff_R14 + 0xd1b8) <= uVar32) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar32,
                                    *(uint *)(unaff_R14 + 0xd1b8));
                      FUN_144d5cf00();
                      pcVar4 = (code *)swi(3);
                      (*pcVar4)();
                      return;
                    }
                    if ((*(char *)((ulonglong)*(byte *)(*(longlong *)(unaff_R14 + 0xd1c0) + uVar13)
                                   * 0xd0 + 0x180 + unaff_R14) != '\x03') ||
                       (iVar17 = iVar17 + 1, 4 < iVar17)) goto LAB_14183358f;
                    lVar16 = *(longlong *)(unaff_RBP + -0x58);
                  }
                  iVar17 = in_stack_00000070 + iVar17 * -0x1e;
                  if (*(uint *)(unaff_R14 + 0xd248) <= uVar32) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar32,
                                  *(uint *)(unaff_R14 + 0xd248));
                    FUN_144d5cf00();
                    pcVar4 = (code *)swi(3);
                    (*pcVar4)();
                    return;
                  }
                  if ((int)(uint)*(byte *)(*(longlong *)(unaff_R14 + 0xd250) + uVar13) < iVar17) {
                    if (*(uint *)(unaff_R14 + 0xd248) <= uVar32) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar32,
                                    *(uint *)(unaff_R14 + 0xd248));
                      FUN_144d5cf00();
                      pcVar4 = (code *)swi(3);
                      (*pcVar4)();
                      return;
                    }
                    lVar16 = (longlong)iVar17 * 0x10;
                    *(char *)(uVar13 + *(longlong *)(unaff_R14 + 0xd250)) = (char)iVar17;
                    puVar30 = (uint *)(unaff_RBP + 0x10 + lVar16);
                    uVar11 = *puVar30;
                    if (uVar11 == *(uint *)(unaff_RBP + 0x14 + lVar16)) {
                      FUN_140141bf0(puVar30,uVar11 + 1);
                      uVar11 = *puVar30;
                      *puVar30 = uVar11 + 1;
                    }
                    else {
                      *puVar30 = uVar11 + 1;
                    }
                    *(uint *)(*(longlong *)(unaff_RBP + 0x18 + lVar16) + (ulonglong)uVar11 * 4) =
                         uVar32;
                    pfVar15 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x68,unaff_RBP + -0xc);
                    puVar30 = (uint *)(unaff_R14 + 0xd380);
                    fVar35 = pfVar15[2];
                    fVar37 = pfVar15[1];
                    fVar38 = *pfVar15;
                    uVar32 = *puVar30;
                    uVar13 = (ulonglong)uVar32;
                    if (uVar32 == *(uint *)(unaff_R14 + 0xd384)) {
                      fVar33 = (float)FUN_14055c1c0(puVar30);
                      uVar13 = (ulonglong)*puVar30;
                      lVar16 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar30 = *puVar30 + 1;
                      *(float *)(lVar16 + uVar13 * 0xc) = fVar38 + fVar8;
                      *(float *)(lVar16 + 4 + uVar13 * 0xc) = fVar37 + fVar8;
                      *(float *)(lVar16 + 8 + uVar13 * 0xc) = fVar35 + fVar8;
                    }
                    else {
                      *puVar30 = uVar32 + 1;
                      lVar16 = *(longlong *)(unaff_R14 + 0xd388);
                      *(float *)(lVar16 + uVar13 * 0xc) = fVar38 + fVar8;
                      *(float *)(lVar16 + 4 + uVar13 * 0xc) = fVar37 + fVar8;
                      *(float *)(lVar16 + 8 + uVar13 * 0xc) = fVar35 + fVar8;
                      fVar33 = extraout_XMM0_Da_00;
                    }
                    uVar32 = *puVar30;
                    uVar13 = (ulonglong)uVar32;
                    if (uVar32 == *(uint *)(unaff_R14 + 0xd384)) {
                      fVar33 = (float)FUN_14055c1c0(puVar30);
                      uVar13 = (ulonglong)*puVar30;
                      lVar16 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar30 = *puVar30 + 1;
                      *(float *)(lVar16 + uVar13 * 0xc) = (float)iVar25 + fVar8;
                      *(float *)(lVar16 + 4 + uVar13 * 0xc) = (float)iVar26 + fVar8;
                      *(float *)(lVar16 + 8 + uVar13 * 0xc) = (float)iVar24 + fVar8;
                    }
                    else {
                      lVar16 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar30 = uVar32 + 1;
                      *(float *)(lVar16 + uVar13 * 0xc) = (float)iVar25 + fVar8;
                      *(float *)(lVar16 + 4 + uVar13 * 0xc) = (float)iVar26 + fVar8;
                      *(float *)(lVar16 + 8 + uVar13 * 0xc) = (float)iVar24 + fVar8;
                    }
                  }
                }
              }
LAB_14183358f:
              puVar30 = (uint *)(unaff_R14 + 0xd380);
              uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
              uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050;
              uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
              if (uStack0000000000000050 == (uStack0000000000000050 / 0x5a) * 0x5a) {
                uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
                uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050;
                uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                uVar32 = uStack0000000000000050 % 6;
                lVar16 = (longlong)(int)uVar32;
                iVar25 = *(int *)(unaff_RBP + -100) + *(int *)(&UNK_14619ac04 + lVar16 * 0xc);
                iVar17 = *(int *)(unaff_RBP + -0x60) + *(int *)(&UNK_14619ac08 + lVar16 * 0xc);
                iVar26 = *(int *)(&UNK_14619ac00 + lVar16 * 0xc) + *(int *)(unaff_RBP + -0x68);
                if (((((-1 < iVar26) && (-1 < iVar25)) && (-1 < iVar17)) &&
                    ((iVar26 < *(int *)(unaff_R14 + 0x150) && (iVar25 < *(int *)(unaff_R14 + 0x154))
                     ))) && (iVar17 < *(int *)(unaff_R14 + 0x158))) {
                  uVar11 = (*(int *)(unaff_R14 + 0x158) * iVar25 + iVar17) *
                           *(int *)(unaff_R14 + 0x150) + iVar26;
                  if (*(uint *)(unaff_R14 + 0xd1b8) <= uVar11) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar11,
                                  *(uint *)(unaff_R14 + 0xd1b8));
                    FUN_144d5cf00();
                    pcVar4 = (code *)swi(3);
                    (*pcVar4)();
                    return;
                  }
                  if (*(char *)((ulonglong)uVar11 + *(longlong *)(unaff_R14 + 0xd1c0)) == '\0') {
                    pfVar15 = (float *)func_0x0001453f0ca0(unaff_RBP + -0x68);
                    uVar11 = *puVar30;
                    uVar13 = (ulonglong)uVar11;
                    fVar35 = (float)*(int *)(&UNK_14619ac08 + (longlong)(int)uVar32 * 0xc) * fVar8 +
                             pfVar15[2] + fVar8;
                    fVar33 = (float)*(int *)(&UNK_14619ac00 + (longlong)(int)uVar32 * 0xc) * fVar8 +
                             *pfVar15 + fVar8;
                    fVar37 = (float)*(int *)(&UNK_14619ac04 + (longlong)(int)uVar32 * 0xc) * fVar8 +
                             pfVar15[1] + fVar8;
                    if (uVar11 == *(uint *)(unaff_R14 + 0xd384)) {
                      FUN_14055c1c0(puVar30);
                      uVar13 = (ulonglong)*puVar30;
                      lVar16 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar30 = *puVar30 + 1;
                      *(float *)(lVar16 + uVar13 * 0xc) = fVar33;
                      *(float *)(lVar16 + 4 + uVar13 * 0xc) = fVar37;
                      *(float *)(lVar16 + 8 + uVar13 * 0xc) = fVar35;
                    }
                    else {
                      *puVar30 = uVar11 + 1;
                      lVar16 = *(longlong *)(unaff_R14 + 0xd388);
                      *(float *)(lVar16 + uVar13 * 0xc) = fVar33;
                      *(float *)(lVar16 + 4 + uVar13 * 0xc) = fVar37;
                      *(float *)(lVar16 + 8 + uVar13 * 0xc) = fVar35;
                    }
                    uStack0000000000000050 = uStack0000000000000050 << 0xd ^ uStack0000000000000050;
                    uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050
                    ;
                    uVar18 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                    uVar11 = uVar18 << 0xd ^ uVar18;
                    uVar11 = uVar11 >> 0x11 ^ uVar11;
                    uVar11 = uVar11 << 5 ^ uVar11;
                    uStack0000000000000050 = uVar11 << 0xd ^ uVar11;
                    uStack0000000000000050 = uStack0000000000000050 >> 0x11 ^ uStack0000000000000050
                    ;
                    uStack0000000000000050 = uStack0000000000000050 << 5 ^ uStack0000000000000050;
                    lVar16 = (longlong)(int)uVar32;
                    fVar33 = ((float)(uStack0000000000000050 & 0xffffff) / fVar36 - fVar8) * fVar6 +
                             fVar33;
                    uVar32 = *puVar30;
                    uVar13 = (ulonglong)uVar32;
                    fVar35 = (float)*(int *)(&UNK_14619ac08 + lVar16 * 0xc) * _DAT_1459560e8 +
                             ((float)(uVar18 & 0xffffff) / fVar36 - fVar8) * fVar6 + fVar35;
                    fVar37 = (float)*(int *)(&UNK_14619ac04 + lVar16 * 0xc) * _DAT_1459560e8 +
                             ((float)(uVar11 & 0xffffff) / fVar36 - fVar8) * fVar6 + fVar37;
                    fVar38 = (float)*(int *)(&UNK_14619ac00 + lVar16 * 0xc) * _DAT_1459560e8 +
                             fVar33;
                    if (uVar32 == *(uint *)(unaff_R14 + 0xd384)) {
                      fVar33 = (float)FUN_14055c1c0(puVar30);
                      uVar13 = (ulonglong)*puVar30;
                      lVar16 = *(longlong *)(unaff_R14 + 0xd388);
                      *puVar30 = *puVar30 + 1;
                      *(float *)(lVar16 + uVar13 * 0xc) = fVar38;
                      *(float *)(lVar16 + 4 + uVar13 * 0xc) = fVar37;
                      *(float *)(lVar16 + 8 + uVar13 * 0xc) = fVar35;
                    }
                    else {
                      *puVar30 = uVar32 + 1;
                      lVar16 = *(longlong *)(unaff_R14 + 0xd388);
                      *(float *)(lVar16 + uVar13 * 0xc) = fVar38;
                      *(float *)(lVar16 + 4 + uVar13 * 0xc) = fVar37;
                      *(float *)(lVar16 + 8 + uVar13 * 0xc) = fVar35;
                    }
                  }
                }
              }
            }
          }
LAB_14183394e:
          uVar32 = *_uStack0000000000000058;
          uStack0000000000000078 = uStack0000000000000078 + 1;
          uVar13 = (ulonglong)uStack0000000000000078;
        } while (uStack0000000000000078 < uVar32);
      }
      uVar23 = uVar23 - 1;
      *_uStack0000000000000058 = 0;
      _uStack0000000000000058 = _uStack0000000000000058 + -4;
      _in_stack_00000060 = _in_stack_00000060 - 1;
      in_stack_00000070 = uVar23;
    } while (0 < (longlong)_in_stack_00000060);
    puVar19 = *(uint **)(unaff_R14 + 0xd378);
    puVar30 = puVar19 + *(uint *)(unaff_R14 + 0xd370);
    for (; puVar19 != puVar30; puVar19 = puVar19 + 1) {
      uVar23 = *puVar19;
      uVar13 = (ulonglong)uVar23;
      if (*(uint *)(unaff_R14 + 0xd1b8) <= uVar23) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar23,*(uint *)(unaff_R14 + 0xd1b8));
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
      if (((*(char *)((ulonglong)*(byte *)(*(longlong *)(unaff_R14 + 0xd1c0) + uVar13) * 0xd0 +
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
      uVar32 = *(uint *)(unaff_R14 + 0xd238);
      if (uVar32 <= uVar23) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13,uVar32);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
      if (*(char *)(uVar13 + *(longlong *)(unaff_R14 + 0xd240)) == '\x01') {
        uVar27 = 0xe;
      }
      else {
        if (uVar32 <= uVar23) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13,uVar32);
          FUN_144d5cf00();
          pcVar4 = (code *)swi(3);
          (*pcVar4)();
          return;
        }
        uVar27 = *(undefined1 *)(uVar13 + *(longlong *)(unaff_R14 + 0xd240));
      }
      if (uVar32 <= uVar23) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13,uVar32);
        FUN_144d5cf00();
        pcVar4 = (code *)swi(3);
        (*pcVar4)();
        return;
      }
      *(undefined1 *)(uVar13 + *(longlong *)(unaff_R14 + 0xd240)) = uVar27;
    }
    *(undefined4 *)(unaff_R14 + 0xd3d0) = *(undefined4 *)(unaff_R14 + 0xd370);
    lVar16 = 0x100;
    puVar20 = (undefined4 *)(unaff_RBP + 0x1010);
    do {
      lVar16 = lVar16 + -1;
      if (*(longlong *)(puVar20 + -2) != 0) {
        puVar20[-4] = 0;
        FUN_144d5e390(*(longlong *)(puVar20 + -2),0);
        *(undefined8 *)(puVar20 + -2) = 0;
        puVar20[-3] = 0;
      }
      puVar20 = puVar20 + -4;
    } while (lVar16 != 0);
  }
  if (*(longlong *)(unaff_RBP + -0x70) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBP + -0x70),0);
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x1010) ^ (ulonglong)&uStack0000000000000000);
  return;
}


