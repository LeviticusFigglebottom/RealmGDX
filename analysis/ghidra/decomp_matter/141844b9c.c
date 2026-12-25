
void FUN_141844b9c(void)

{
  float *pfVar1;
  float fVar2;
  float fVar3;
  float fVar4;
  float fVar5;
  undefined8 uVar6;
  longlong lVar7;
  code *pcVar8;
  int iVar9;
  int iVar10;
  int iVar11;
  int iVar12;
  undefined8 uVar13;
  ulonglong uVar14;
  int *piVar15;
  longlong lVar16;
  ulonglong uVar17;
  float *pfVar18;
  ulonglong unaff_RBX;
  longlong unaff_RBP;
  uint unaff_ESI;
  ulonglong uVar19;
  longlong lVar20;
  float *unaff_RDI;
  ulonglong uVar21;
  ulonglong uVar22;
  ulonglong uVar23;
  uint uVar24;
  undefined4 in_XMM3_Da;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000050;
  undefined8 uStack0000000000000058;
  undefined8 uStack0000000000000060;
  float in_stack_00000068;
  float *in_stack_00000070;
  int in_stack_00000078;
  
  if (unaff_ESI == 0) {
LAB_141844d3e:
    FUN_144e664a0(*(undefined8 *)(unaff_RBP + -0x80));
    if (unaff_ESI == 0) goto LAB_14184505a;
  }
  else {
    lVar16 = 0;
    uVar21 = (ulonglong)unaff_ESI;
    for (uVar14 = uVar21; uVar14 != unaff_RBX; uVar14 = (longlong)uVar14 >> 1) {
      lVar16 = lVar16 + 1;
    }
    uVar14 = lVar16 * 2;
    FUN_141845fb0(&uStack0000000000000050,0,uVar21,in_XMM3_Da,uVar14);
    if (unaff_ESI < 0x11) {
      for (; unaff_RBX != uVar21; unaff_RBX = unaff_RBX + 1) {
        uStack0000000000000060 = *(undefined8 *)(unaff_RDI + unaff_RBX * 2);
        uVar14 = unaff_RBX;
        if ((float)uStack0000000000000060 < *unaff_RDI ||
            (float)uStack0000000000000060 == *unaff_RDI) {
          FUN_14184dc70(&uStack0000000000000050,unaff_RBX);
        }
        else {
          for (; 0 < (longlong)uVar14; uVar14 = uVar14 - 1) {
            *(undefined8 *)(unaff_RDI + uVar14 * 2) = *(undefined8 *)(unaff_RDI + uVar14 * 2 + -2);
          }
          *(undefined8 *)unaff_RDI = uStack0000000000000060;
        }
      }
      goto LAB_141844d3e;
    }
    do {
      uStack0000000000000060 = *(undefined8 *)(unaff_RDI + unaff_RBX * 2);
      uVar19 = unaff_RBX;
      if ((float)uStack0000000000000060 < *unaff_RDI || (float)uStack0000000000000060 == *unaff_RDI)
      {
        FUN_14184dc70(&uStack0000000000000050,unaff_RBX);
      }
      else {
        for (; 0 < (longlong)uVar19; uVar19 = uVar19 - 1) {
          *(undefined8 *)(unaff_RDI + uVar19 * 2) = *(undefined8 *)(unaff_RDI + uVar19 * 2 + -2);
        }
        *(undefined8 *)unaff_RDI = uStack0000000000000060;
      }
      unaff_RBX = unaff_RBX + 1;
    } while (unaff_RBX != 0x10);
    if (uVar21 != 0x10) {
      uVar19 = 0x10;
      pfVar18 = unaff_RDI + 0x1e;
      do {
        uVar6 = *(undefined8 *)(pfVar18 + 2);
        pfVar1 = pfVar18 + 2;
        uStack0000000000000060._0_4_ = (float)uVar6;
        uVar23 = uVar19;
        uVar13 = uVar6;
        if (*pfVar18 <= (float)uStack0000000000000060 && (float)uStack0000000000000060 != *pfVar18)
        {
          lVar16 = (longlong)pfVar18 + (8 - (longlong)unaff_RDI);
          uVar17 = uVar19 - 1;
          uVar22 = uVar19;
          do {
            uVar23 = uVar17;
            if (uVar23 == 0) {
              uVar14 = uVar14 & 0xffffffffffffff00;
              uStack0000000000000060 = uVar6;
              FUN_144d5d2d0(&UNK_14619e330,&UNK_145d94648,0xfc,&UNK_145d94618,uVar14);
              uVar23 = uVar22;
              uVar13 = uStack0000000000000060;
              break;
            }
            *(undefined8 *)(lVar16 + (longlong)unaff_RDI) = *(undefined8 *)pfVar18;
            lVar16 = uVar23 * 8;
            uVar17 = uVar23 - 1;
            pfVar18 = unaff_RDI + uVar17 * 2;
            uVar22 = uVar23;
          } while (unaff_RDI[uVar17 * 2] <= (float)uStack0000000000000060 &&
                   (float)uStack0000000000000060 != unaff_RDI[uVar17 * 2]);
        }
        uStack0000000000000060 = uVar13;
        uVar19 = uVar19 + 1;
        *(undefined8 *)(unaff_RDI + uVar23 * 2) = uVar6;
        pfVar18 = pfVar1;
      } while (uVar19 != uVar21);
    }
    FUN_144e664a0(*(undefined8 *)(unaff_RBP + -0x80));
  }
  iVar12 = in_stack_00000078;
  lVar16 = uStack0000000000000058;
  uVar24 = 0;
  pfVar18 = unaff_RDI + 1;
  do {
    if (iVar12 <= (int)uVar24) break;
    fVar4 = *pfVar18;
    fVar5 = *(float *)(lVar16 + 0xd2e8);
    if ((uint)fVar5 <= (uint)fVar4) {
      FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xee,fVar4,fVar5);
      FUN_144d5cf00();
      pcVar8 = (code *)swi(3);
      (*pcVar8)();
      return;
    }
    lVar7 = *(longlong *)(lVar16 + 54000);
    lVar20 = (ulonglong)(uint)fVar4 * 0x20;
    FUN_144d88c40(&uStack0000000000000058);
    fVar4 = *(float *)(lVar7 + 0x1c + lVar20);
    in_stack_00000068 = *(float *)(lVar7 + 8 + lVar20) / fVar4;
    uStack0000000000000060 =
         CONCAT44(*(float *)(lVar7 + 4 + lVar20) / fVar4,*(float *)(lVar7 + lVar20) / fVar4);
    func_0x000144db3110(unaff_RBP + -0x50,&uStack0000000000000060);
    FUN_144db4a10(unaff_RBP + -0x68,&UNK_14615769c);
    piVar15 = (int *)FUN_144d89320(&uStack0000000000000058,unaff_RBP + -0x68);
    if (piVar15 != (int *)(unaff_RBP + -0x50)) {
      if ((&UNK_14592c548)[*piVar15] != '\0') {
        FUN_144db7760();
      }
      *piVar15 = 0;
      *piVar15 = *(int *)(unaff_RBP + -0x50);
      iVar9 = *(int *)(unaff_RBP + -0x44);
      iVar10 = *(int *)(unaff_RBP + -0x40);
      iVar11 = *(int *)(unaff_RBP + -0x3c);
      piVar15[2] = *(int *)(unaff_RBP + -0x48);
      piVar15[3] = iVar9;
      piVar15[4] = iVar10;
      piVar15[5] = iVar11;
      *(undefined4 *)(unaff_RBP + -0x50) = 0;
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x68)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x68);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x50)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x50);
    }
    fVar4 = *(float *)(lVar7 + 0x1c + lVar20);
    fVar5 = *(float *)(lVar7 + 0x14 + lVar20);
    fVar2 = *(float *)(lVar7 + 0x10 + lVar20);
    fVar3 = *(float *)(lVar7 + 0xc + lVar20);
    *(undefined4 *)(unaff_RBP + -0x6c) = 0x3f800000;
    *(float *)(unaff_RBP + -0x74) = fVar2 / fVar4;
    *(float *)(unaff_RBP + -0x78) = fVar3 / fVar4;
    *(float *)(unaff_RBP + -0x70) = fVar5 / fVar4;
    func_0x000144db2f00(unaff_RBP + -0x38,unaff_RBP + -0x78);
    FUN_144db4a10(unaff_RBP + -0x68,&UNK_145d9cf30);
    piVar15 = (int *)FUN_144d89320(&uStack0000000000000058,unaff_RBP + -0x68);
    if (piVar15 != (int *)(unaff_RBP + -0x38)) {
      if ((&UNK_14592c548)[*piVar15] != '\0') {
        FUN_144db7760();
      }
      *piVar15 = 0;
      *piVar15 = *(int *)(unaff_RBP + -0x38);
      iVar9 = *(int *)(unaff_RBP + -0x2c);
      iVar10 = *(int *)(unaff_RBP + -0x28);
      iVar11 = *(int *)(unaff_RBP + -0x24);
      piVar15[2] = *(int *)(unaff_RBP + -0x30);
      piVar15[3] = iVar9;
      piVar15[4] = iVar10;
      piVar15[5] = iVar11;
      *(undefined4 *)(unaff_RBP + -0x38) = 0;
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x68)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x68);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x38)] != '\0') {
      FUN_144db7760(unaff_RBP + -0x38);
    }
    func_0x000144db4910(unaff_RBP + -0x20,*(undefined4 *)(lVar7 + 0x1c + lVar20));
    FUN_144db4a10(unaff_RBP + -0x68,&UNK_14619b65c);
    piVar15 = (int *)FUN_144d89320(&uStack0000000000000058,unaff_RBP + -0x68);
    if (piVar15 != (int *)(unaff_RBP + -0x20)) {
      if ((&UNK_14592c548)[*piVar15] != '\0') {
        FUN_144db7760();
      }
      *piVar15 = 0;
      *piVar15 = *(int *)(unaff_RBP + -0x20);
      iVar9 = *(int *)(unaff_RBP + -0x14);
      iVar10 = *(int *)(unaff_RBP + -0x10);
      iVar11 = *(int *)(unaff_RBP + -0xc);
      piVar15[2] = *(int *)(unaff_RBP + -0x18);
      piVar15[3] = iVar9;
      piVar15[4] = iVar10;
      piVar15[5] = iVar11;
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
    uVar24 = uVar24 + 1;
    pfVar18 = pfVar18 + 2;
  } while (uVar24 < uStack0000000000000050._4_4_);
  unaff_RDI = in_stack_00000070;
LAB_14184505a:
  if (unaff_RDI != (float *)0x0) {
    FUN_144d5e390(unaff_RDI,0);
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + -8) ^ (ulonglong)&uStack0000000000000000);
  return;
}


