
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14184498e(longlong param_1)

{
  float *pfVar1;
  float fVar2;
  float fVar3;
  float fVar4;
  float fVar5;
  ulonglong uVar6;
  longlong lVar7;
  code *pcVar8;
  int iVar9;
  int iVar10;
  int iVar11;
  int iVar12;
  ulonglong uVar13;
  char cVar14;
  uint uVar15;
  ulonglong uVar16;
  int *piVar17;
  ulonglong uVar18;
  uint uVar19;
  float *pfVar20;
  ulonglong unaff_RBX;
  longlong unaff_RBP;
  uint unaff_ESI;
  ulonglong uVar21;
  longlong lVar22;
  float *unaff_RDI;
  longlong lVar23;
  ulonglong uVar24;
  uint unaff_R13D;
  uint unaff_R14D;
  ulonglong uVar25;
  ulonglong uVar26;
  longlong unaff_R15;
  undefined1 uStack0000000000000000;
  ulonglong in_stack_00000020;
  undefined8 uStack0000000000000050;
  undefined8 uStack0000000000000058;
  undefined8 uStack0000000000000060;
  float in_stack_00000068;
  float *in_stack_00000070;
  int in_stack_00000078;
  
  fVar4 = _DAT_145d9473c;
  lVar23 = 0;
  do {
    if (*(uint *)(param_1 + 0xd2e8) <= unaff_R14D) {
      FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,lVar23,*(uint *)(param_1 + 0xd2e8));
      FUN_144d5cf00();
      pcVar8 = (code *)swi(3);
      (*pcVar8)();
      return;
    }
    if (fVar4 < *(float *)(unaff_R15 + 0x1c + *(longlong *)(param_1 + 54000))) {
      if (*(uint *)(param_1 + 0xd2e8) <= unaff_R14D) {
        FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,lVar23,*(uint *)(param_1 + 0xd2e8));
        FUN_144d5cf00();
        pcVar8 = (code *)swi(3);
        (*pcVar8)();
        return;
      }
      unaff_ESI = unaff_ESI + 1;
      in_stack_00000070 =
           (float *)CONCAT44(unaff_R14D,
                             *(undefined4 *)(unaff_R15 + 0x1c + *(longlong *)(param_1 + 54000)));
      uVar19 = (uint)uStack0000000000000060;
      if (uStack0000000000000050._4_4_ == uVar19) {
        if (uVar19 < unaff_ESI) {
          uVar19 = (uVar19 + 1 >> 1) + uVar19;
          if (uVar19 < 2) {
            uVar19 = 2;
          }
          uVar15 = unaff_ESI;
          if (unaff_ESI <= uVar19) {
            uVar15 = uVar19;
          }
          uStack0000000000000060 = (ulonglong)uVar15;
          unaff_RDI = (float *)FUN_144d5e4c0(unaff_RDI,uStack0000000000000060 << 3,0);
          if (unaff_RDI == (float *)0x0) {
            FUN_144d5cf20(&UNK_14619c520,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
            FUN_144d5cf00();
            pcVar8 = (code *)swi(3);
            (*pcVar8)();
            return;
          }
        }
        else if ((unaff_ESI < uStack0000000000000050._4_4_) &&
                (cVar14 = FUN_144d5ff70(), cVar14 != '\0')) {
          in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
          FUN_144d5d2d0(&UNK_14619c520,&UNK_14592f2a8,0xd9,&UNK_14592f100,in_stack_00000020);
        }
      }
      *(float **)(unaff_RDI + (ulonglong)uStack0000000000000050._4_4_ * 2) = in_stack_00000070;
      param_1 = uStack0000000000000058;
      uStack0000000000000050._4_4_ = unaff_ESI;
    }
    unaff_R14D = unaff_R14D + 1;
    lVar23 = lVar23 + 1;
    unaff_R15 = unaff_R15 + 0x20;
  } while (unaff_R14D < unaff_R13D);
  in_stack_00000070 = unaff_RDI;
  if (unaff_ESI == 0) {
LAB_141844d3e:
    FUN_144e664a0(*(undefined8 *)(unaff_RBP + -0x80));
    if (unaff_ESI == 0) goto LAB_14184505a;
  }
  else {
    lVar23 = 0;
    uVar24 = (ulonglong)unaff_ESI;
    for (uVar16 = uVar24; uVar16 != unaff_RBX; uVar16 = (longlong)uVar16 >> 1) {
      lVar23 = lVar23 + 1;
    }
    uVar16 = lVar23 * 2;
    FUN_141845fb0(&uStack0000000000000050,0,uVar24,unaff_RDI,uVar16);
    if (unaff_ESI < 0x11) {
      for (; unaff_RBX != uVar24; unaff_RBX = unaff_RBX + 1) {
        uStack0000000000000060 = *(ulonglong *)(unaff_RDI + unaff_RBX * 2);
        uVar16 = unaff_RBX;
        if ((float)uStack0000000000000060 < *unaff_RDI ||
            (float)uStack0000000000000060 == *unaff_RDI) {
          FUN_14184dc70(&uStack0000000000000050,unaff_RBX,uStack0000000000000060,unaff_RDI);
        }
        else {
          for (; 0 < (longlong)uVar16; uVar16 = uVar16 - 1) {
            *(undefined8 *)(unaff_RDI + uVar16 * 2) = *(undefined8 *)(unaff_RDI + uVar16 * 2 + -2);
          }
          *(ulonglong *)unaff_RDI = uStack0000000000000060;
        }
      }
      goto LAB_141844d3e;
    }
    do {
      uStack0000000000000060 = *(ulonglong *)(unaff_RDI + unaff_RBX * 2);
      uVar21 = unaff_RBX;
      if ((float)uStack0000000000000060 < *unaff_RDI || (float)uStack0000000000000060 == *unaff_RDI)
      {
        FUN_14184dc70(&uStack0000000000000050,unaff_RBX,uStack0000000000000060,unaff_RDI);
      }
      else {
        for (; 0 < (longlong)uVar21; uVar21 = uVar21 - 1) {
          *(undefined8 *)(unaff_RDI + uVar21 * 2) = *(undefined8 *)(unaff_RDI + uVar21 * 2 + -2);
        }
        *(ulonglong *)unaff_RDI = uStack0000000000000060;
      }
      unaff_RBX = unaff_RBX + 1;
    } while (unaff_RBX != 0x10);
    if (uVar24 != 0x10) {
      uVar21 = 0x10;
      pfVar20 = unaff_RDI + 0x1e;
      do {
        uVar6 = *(ulonglong *)(pfVar20 + 2);
        pfVar1 = pfVar20 + 2;
        uStack0000000000000060._0_4_ = (float)uVar6;
        uVar26 = uVar21;
        uVar13 = uVar6;
        if (*pfVar20 <= (float)uStack0000000000000060 && (float)uStack0000000000000060 != *pfVar20)
        {
          lVar23 = (longlong)pfVar20 + (8 - (longlong)unaff_RDI);
          uVar18 = uVar21 - 1;
          uVar25 = uVar21;
          do {
            uVar26 = uVar18;
            if (uVar26 == 0) {
              uVar16 = uVar16 & 0xffffffffffffff00;
              uStack0000000000000060 = uVar6;
              FUN_144d5d2d0(&UNK_14619e330,&UNK_145d94648,0xfc,&UNK_145d94618,uVar16);
              uVar26 = uVar25;
              uVar13 = uStack0000000000000060;
              break;
            }
            *(undefined8 *)(lVar23 + (longlong)unaff_RDI) = *(undefined8 *)pfVar20;
            lVar23 = uVar26 * 8;
            uVar18 = uVar26 - 1;
            pfVar20 = unaff_RDI + uVar18 * 2;
            uVar25 = uVar26;
          } while (unaff_RDI[uVar18 * 2] <= (float)uStack0000000000000060 &&
                   (float)uStack0000000000000060 != unaff_RDI[uVar18 * 2]);
        }
        uStack0000000000000060 = uVar13;
        uVar21 = uVar21 + 1;
        *(ulonglong *)(unaff_RDI + uVar26 * 2) = uVar6;
        pfVar20 = pfVar1;
      } while (uVar21 != uVar24);
    }
    FUN_144e664a0(*(undefined8 *)(unaff_RBP + -0x80));
  }
  iVar12 = in_stack_00000078;
  lVar23 = uStack0000000000000058;
  uVar19 = 0;
  pfVar20 = unaff_RDI + 1;
  do {
    if (iVar12 <= (int)uVar19) break;
    fVar4 = *pfVar20;
    fVar5 = *(float *)(lVar23 + 0xd2e8);
    if ((uint)fVar5 <= (uint)fVar4) {
      FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,fVar4,fVar5);
      FUN_144d5cf00();
      pcVar8 = (code *)swi(3);
      (*pcVar8)();
      return;
    }
    lVar7 = *(longlong *)(lVar23 + 54000);
    lVar22 = (ulonglong)(uint)fVar4 * 0x20;
    FUN_144d88c40(&uStack0000000000000058);
    fVar4 = *(float *)(lVar7 + 0x1c + lVar22);
    in_stack_00000068 = *(float *)(lVar7 + 8 + lVar22) / fVar4;
    uStack0000000000000060 =
         CONCAT44(*(float *)(lVar7 + 4 + lVar22) / fVar4,*(float *)(lVar7 + lVar22) / fVar4);
    func_0x000144db3110(unaff_RBP + -0x50,&uStack0000000000000060);
    FUN_144db4a10(unaff_RBP + -0x68,&UNK_14615769c);
    piVar17 = (int *)FUN_144d89320(&uStack0000000000000058,unaff_RBP + -0x68);
    if (piVar17 != (int *)(unaff_RBP + -0x50)) {
      if ((&UNK_14592c548)[*piVar17] != '\0') {
        FUN_144db7760();
      }
      *piVar17 = 0;
      *piVar17 = *(int *)(unaff_RBP + -0x50);
      iVar9 = *(int *)(unaff_RBP + -0x44);
      iVar10 = *(int *)(unaff_RBP + -0x40);
      iVar11 = *(int *)(unaff_RBP + -0x3c);
      piVar17[2] = *(int *)(unaff_RBP + -0x48);
      piVar17[3] = iVar9;
      piVar17[4] = iVar10;
      piVar17[5] = iVar11;
      *(undefined4 *)(unaff_RBP + -0x50) = 0;
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x68)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x68);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x50)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x50);
    }
    fVar4 = *(float *)(lVar7 + 0x1c + lVar22);
    fVar5 = *(float *)(lVar7 + 0x14 + lVar22);
    fVar2 = *(float *)(lVar7 + 0x10 + lVar22);
    fVar3 = *(float *)(lVar7 + 0xc + lVar22);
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
      iVar9 = *(int *)(unaff_RBP + -0x2c);
      iVar10 = *(int *)(unaff_RBP + -0x28);
      iVar11 = *(int *)(unaff_RBP + -0x24);
      piVar17[2] = *(int *)(unaff_RBP + -0x30);
      piVar17[3] = iVar9;
      piVar17[4] = iVar10;
      piVar17[5] = iVar11;
      *(undefined4 *)(unaff_RBP + -0x38) = 0;
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x68)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x68);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x38)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x38);
    }
    func_0x000144db4910(unaff_RBP + -0x20,*(undefined4 *)(lVar7 + 0x1c + lVar22));
    FUN_144db4a10(unaff_RBP + -0x68,&UNK_14619b65c);
    piVar17 = (int *)FUN_144d89320(&uStack0000000000000058,unaff_RBP + -0x68);
    if (piVar17 != (int *)(unaff_RBP + -0x20)) {
      if ((&UNK_14592c548)[*piVar17] != '\0') {
        FUN_144db7760();
      }
      *piVar17 = 0;
      *piVar17 = *(int *)(unaff_RBP + -0x20);
      iVar9 = *(int *)(unaff_RBP + -0x14);
      iVar10 = *(int *)(unaff_RBP + -0x10);
      iVar11 = *(int *)(unaff_RBP + -0xc);
      piVar17[2] = *(int *)(unaff_RBP + -0x18);
      piVar17[3] = iVar9;
      piVar17[4] = iVar10;
      piVar17[5] = iVar11;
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
    uVar19 = uVar19 + 1;
    pfVar20 = pfVar20 + 2;
  } while (uVar19 < uStack0000000000000050._4_4_);
  unaff_RDI = in_stack_00000070;
LAB_14184505a:
  if (unaff_RDI != (float *)0x0) {
    FUN_144d5e390(unaff_RDI,0);
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + -8) ^ (ulonglong)&uStack0000000000000000);
  return;
}


