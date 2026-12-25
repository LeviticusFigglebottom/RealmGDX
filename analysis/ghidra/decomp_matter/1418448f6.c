
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418448f6(longlong param_1,undefined8 param_2,int param_3)

{
  float *pfVar1;
  float fVar2;
  float fVar3;
  float fVar4;
  float fVar5;
  ulonglong uVar6;
  code *pcVar7;
  int iVar8;
  int iVar9;
  int iVar10;
  int iVar11;
  ulonglong uVar12;
  char cVar13;
  uint uVar14;
  float *pfVar15;
  ulonglong uVar16;
  int *piVar17;
  longlong lVar18;
  ulonglong uVar19;
  uint uVar20;
  float *pfVar21;
  ulonglong uVar22;
  longlong unaff_RBP;
  uint uVar23;
  undefined8 unaff_RSI;
  longlong in_R11;
  longlong lVar24;
  ulonglong uVar25;
  uint uVar26;
  undefined8 unaff_R13;
  uint uVar27;
  undefined8 unaff_R14;
  ulonglong uVar28;
  ulonglong uVar29;
  longlong lVar30;
  bool in_ZF;
  undefined4 unaff_XMM6_Da;
  undefined4 unaff_XMM6_Dc;
  undefined1 uStack0000000000000000;
  ulonglong in_stack_00000020;
  undefined1 uStack0000000000000050;
  uint uStack0000000000000054;
  undefined1 uStack0000000000000058;
  undefined8 uStack0000000000000060;
  float in_stack_00000068;
  float *in_stack_00000070;
  int iStack0000000000000078;
  undefined4 in_stack_00000100;
  undefined4 in_stack_00000108;
  
  *(undefined8 *)(in_R11 + 0x18) = unaff_RSI;
  *(undefined8 *)(in_R11 + -0x28) = unaff_R13;
  *(undefined8 *)(in_R11 + -0x30) = unaff_R14;
  *(undefined8 *)(unaff_RBP + -0x80) = param_2;
  _uStack0000000000000058 = param_1;
  iStack0000000000000078 = param_3;
  if (!in_ZF) {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(_uStack0000000000000058 + 0xd3b8) = 0;
  }
  fVar4 = _DAT_145d9473c;
  uVar23 = 0;
  uStack0000000000000060 = 0;
  pfVar15 = (float *)0x0;
  uVar27 = 0;
  uStack0000000000000054 = 0;
  uVar26 = *(int *)(_uStack0000000000000058 + 0x164) * *(int *)(_uStack0000000000000058 + 0x160) *
           *(int *)(_uStack0000000000000058 + 0x15c);
  in_stack_00000070 = (float *)0x0;
  uVar22 = 1;
  if (uVar26 != 0) {
    lVar30 = 0;
    lVar24 = 0;
    lVar18 = _uStack0000000000000058;
    in_stack_00000100 = unaff_XMM6_Da;
    in_stack_00000108 = unaff_XMM6_Dc;
    do {
      if (*(uint *)(lVar18 + 0xd2e8) <= uVar27) {
        FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,lVar24,*(uint *)(lVar18 + 0xd2e8));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      if (fVar4 < *(float *)(lVar30 + 0x1c + *(longlong *)(lVar18 + 54000))) {
        if (*(uint *)(lVar18 + 0xd2e8) <= uVar27) {
          FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,lVar24,*(uint *)(lVar18 + 0xd2e8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        uVar23 = uVar23 + 1;
        in_stack_00000070 =
             (float *)CONCAT44(uVar27,*(undefined4 *)(lVar30 + 0x1c + *(longlong *)(lVar18 + 54000))
                              );
        uVar20 = (uint)uStack0000000000000060;
        if (uStack0000000000000054 == uVar20) {
          if (uVar20 < uVar23) {
            uVar20 = (uVar20 + 1 >> 1) + uVar20;
            if (uVar20 < 2) {
              uVar20 = 2;
            }
            uVar14 = uVar23;
            if (uVar23 <= uVar20) {
              uVar14 = uVar20;
            }
            uStack0000000000000060 = (ulonglong)uVar14;
            pfVar15 = (float *)FUN_144d5e4c0(pfVar15,uStack0000000000000060 << 3,0);
            if (pfVar15 == (float *)0x0) {
              FUN_144d5cf20(&UNK_14619c520,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
          }
          else if ((uVar23 < uStack0000000000000054) && (cVar13 = FUN_144d5ff70(), cVar13 != '\0'))
          {
            in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
            FUN_144d5d2d0(&UNK_14619c520,&UNK_14592f2a8,0xd9,&UNK_14592f100,in_stack_00000020);
          }
        }
        *(float **)(pfVar15 + (ulonglong)uStack0000000000000054 * 2) = in_stack_00000070;
        lVar18 = _uStack0000000000000058;
        uStack0000000000000054 = uVar23;
      }
      uVar27 = uVar27 + 1;
      lVar24 = lVar24 + 1;
      lVar30 = lVar30 + 0x20;
    } while (uVar27 < uVar26);
    in_stack_00000070 = pfVar15;
  }
  pfVar15 = in_stack_00000070;
  if (uVar23 == 0) {
LAB_141844d3e:
    FUN_144e664a0(*(undefined8 *)(unaff_RBP + -0x80));
    if (uVar23 == 0) goto LAB_14184505a;
  }
  else {
    lVar18 = 0;
    uVar25 = (ulonglong)uVar23;
    for (uVar16 = uVar25; uVar16 != 1; uVar16 = (longlong)uVar16 >> 1) {
      lVar18 = lVar18 + 1;
    }
    uVar16 = lVar18 * 2;
    FUN_141845fb0(&uStack0000000000000050,0,uVar25,in_stack_00000070,uVar16);
    if (uVar23 < 0x11) {
      if (uVar25 != 1) {
        do {
          uStack0000000000000060 = *(ulonglong *)(pfVar15 + uVar22 * 2);
          uVar16 = uVar22;
          if ((float)uStack0000000000000060 < *pfVar15 || (float)uStack0000000000000060 == *pfVar15)
          {
            FUN_14184dc70(&uStack0000000000000050,uVar22,uStack0000000000000060,pfVar15);
          }
          else {
            for (; 0 < (longlong)uVar16; uVar16 = uVar16 - 1) {
              *(undefined8 *)(pfVar15 + uVar16 * 2) = *(undefined8 *)(pfVar15 + uVar16 * 2 + -2);
            }
            *(ulonglong *)pfVar15 = uStack0000000000000060;
          }
          uVar22 = uVar22 + 1;
        } while (uVar22 != uVar25);
      }
      goto LAB_141844d3e;
    }
    do {
      uStack0000000000000060 = *(ulonglong *)(pfVar15 + uVar22 * 2);
      uVar6 = uVar22;
      if ((float)uStack0000000000000060 < *pfVar15 || (float)uStack0000000000000060 == *pfVar15) {
        FUN_14184dc70(&uStack0000000000000050,uVar22,uStack0000000000000060,pfVar15);
      }
      else {
        for (; 0 < (longlong)uVar6; uVar6 = uVar6 - 1) {
          *(undefined8 *)(pfVar15 + uVar6 * 2) = *(undefined8 *)(pfVar15 + uVar6 * 2 + -2);
        }
        *(ulonglong *)pfVar15 = uStack0000000000000060;
      }
      uVar22 = uVar22 + 1;
    } while (uVar22 != 0x10);
    if (uVar25 != 0x10) {
      uVar22 = 0x10;
      pfVar21 = pfVar15 + 0x1e;
      do {
        uVar6 = *(ulonglong *)(pfVar21 + 2);
        pfVar1 = pfVar21 + 2;
        uStack0000000000000060._0_4_ = (float)uVar6;
        uVar29 = uVar22;
        uVar12 = uVar6;
        if (*pfVar21 <= (float)uStack0000000000000060 && (float)uStack0000000000000060 != *pfVar21)
        {
          lVar18 = (longlong)pfVar21 + (8 - (longlong)pfVar15);
          uVar19 = uVar22 - 1;
          uVar28 = uVar22;
          do {
            uVar29 = uVar19;
            if (uVar29 == 0) {
              uVar16 = uVar16 & 0xffffffffffffff00;
              uStack0000000000000060 = uVar6;
              FUN_144d5d2d0(&UNK_14619e330,&UNK_145d94648,0xfc,&UNK_145d94618,uVar16);
              uVar29 = uVar28;
              uVar12 = uStack0000000000000060;
              break;
            }
            *(undefined8 *)(lVar18 + (longlong)pfVar15) = *(undefined8 *)pfVar21;
            lVar18 = uVar29 * 8;
            uVar19 = uVar29 - 1;
            pfVar21 = pfVar15 + uVar19 * 2;
            uVar28 = uVar29;
          } while (pfVar15[uVar19 * 2] <= (float)uStack0000000000000060 &&
                   (float)uStack0000000000000060 != pfVar15[uVar19 * 2]);
        }
        uStack0000000000000060 = uVar12;
        uVar22 = uVar22 + 1;
        *(ulonglong *)(pfVar15 + uVar29 * 2) = uVar6;
        pfVar21 = pfVar1;
      } while (uVar22 != uVar25);
    }
    FUN_144e664a0(*(undefined8 *)(unaff_RBP + -0x80));
  }
  iVar11 = iStack0000000000000078;
  lVar18 = _uStack0000000000000058;
  uVar23 = 0;
  pfVar15 = pfVar15 + 1;
  do {
    if (iVar11 <= (int)uVar23) break;
    fVar4 = *pfVar15;
    fVar5 = *(float *)(lVar18 + 0xd2e8);
    if ((uint)fVar5 <= (uint)fVar4) {
      FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,fVar4,fVar5);
      FUN_144d5cf00();
      pcVar7 = (code *)swi(3);
      (*pcVar7)();
      return;
    }
    lVar24 = *(longlong *)(lVar18 + 54000);
    lVar30 = (ulonglong)(uint)fVar4 * 0x20;
    FUN_144d88c40(&uStack0000000000000058);
    fVar4 = *(float *)(lVar24 + 0x1c + lVar30);
    in_stack_00000068 = *(float *)(lVar24 + 8 + lVar30) / fVar4;
    uStack0000000000000060 =
         CONCAT44(*(float *)(lVar24 + 4 + lVar30) / fVar4,*(float *)(lVar24 + lVar30) / fVar4);
    func_0x000144db3110(unaff_RBP + -0x50,&uStack0000000000000060);
    FUN_144db4a10(unaff_RBP + -0x68,&UNK_14615769c);
    piVar17 = (int *)FUN_144d89320(&uStack0000000000000058,unaff_RBP + -0x68);
    if (piVar17 != (int *)(unaff_RBP + -0x50)) {
      if ((&UNK_14592c548)[*piVar17] != '\0') {
        FUN_144db7760();
      }
      *piVar17 = 0;
      *piVar17 = *(int *)(unaff_RBP + -0x50);
      iVar8 = *(int *)(unaff_RBP + -0x44);
      iVar9 = *(int *)(unaff_RBP + -0x40);
      iVar10 = *(int *)(unaff_RBP + -0x3c);
      piVar17[2] = *(int *)(unaff_RBP + -0x48);
      piVar17[3] = iVar8;
      piVar17[4] = iVar9;
      piVar17[5] = iVar10;
      *(undefined4 *)(unaff_RBP + -0x50) = 0;
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x68)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x68);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x50)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x50);
    }
    fVar4 = *(float *)(lVar24 + 0x1c + lVar30);
    fVar5 = *(float *)(lVar24 + 0x14 + lVar30);
    fVar2 = *(float *)(lVar24 + 0x10 + lVar30);
    fVar3 = *(float *)(lVar24 + 0xc + lVar30);
    *(undefined4 *)(unaff_RBP + -0x6c) = 0x3f800000;
    *(float *)(unaff_RBP + -0x74) = fVar2 / fVar4;
    *(float *)(unaff_RBP + -0x78) = fVar3 / fVar4;
    *(float *)(unaff_RBP + -0x70) = fVar5 / fVar4;
    func_0x000144db2f00(unaff_RBP + -0x38,unaff_RBP + -0x78);
    FUN_144db4a10(unaff_RBP + -0x68,&UNK_145d9cf30);
    piVar17 = (int *)FUN_144d89320(&uStack0000000000000058,unaff_RBP + -0x68);
    if (piVar17 != (int *)(unaff_RBP + -0x38)) {
      if ((&UNK_14592c548)[*piVar17] != '\0') {
        FUN_144db7760();
      }
      *piVar17 = 0;
      *piVar17 = *(int *)(unaff_RBP + -0x38);
      iVar8 = *(int *)(unaff_RBP + -0x2c);
      iVar9 = *(int *)(unaff_RBP + -0x28);
      iVar10 = *(int *)(unaff_RBP + -0x24);
      piVar17[2] = *(int *)(unaff_RBP + -0x30);
      piVar17[3] = iVar8;
      piVar17[4] = iVar9;
      piVar17[5] = iVar10;
      *(undefined4 *)(unaff_RBP + -0x38) = 0;
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x68)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x68);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x38)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x38);
    }
    func_0x000144db4910(unaff_RBP + -0x20,*(undefined4 *)(lVar24 + 0x1c + lVar30));
    FUN_144db4a10(unaff_RBP + -0x68,&UNK_14619b65c);
    piVar17 = (int *)FUN_144d89320(&uStack0000000000000058,unaff_RBP + -0x68);
    if (piVar17 != (int *)(unaff_RBP + -0x20)) {
      if ((&UNK_14592c548)[*piVar17] != '\0') {
        FUN_144db7760();
      }
      *piVar17 = 0;
      *piVar17 = *(int *)(unaff_RBP + -0x20);
      iVar8 = *(int *)(unaff_RBP + -0x14);
      iVar9 = *(int *)(unaff_RBP + -0x10);
      iVar10 = *(int *)(unaff_RBP + -0xc);
      piVar17[2] = *(int *)(unaff_RBP + -0x18);
      piVar17[3] = iVar8;
      piVar17[4] = iVar9;
      piVar17[5] = iVar10;
      *(undefined4 *)(unaff_RBP + -0x20) = 0;
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x68)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x68);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x20)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x20);
    }
    FUN_144db46d0(unaff_RBP + -0x68,&uStack0000000000000058);
    FUN_144e6c7a0(*(undefined8 *)(unaff_RBP + -0x80),unaff_RBP + -0x68);
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x68)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x68);
    }
    func_0x000144d88d50(&uStack0000000000000058);
    uVar23 = uVar23 + 1;
    pfVar15 = pfVar15 + 2;
  } while (uVar23 < uStack0000000000000054);
  pfVar15 = in_stack_00000070;
LAB_14184505a:
  if (pfVar15 != (float *)0x0) {
    FUN_144d5e390(pfVar15,0);
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + -8) ^ (ulonglong)&uStack0000000000000000);
  return;
}


