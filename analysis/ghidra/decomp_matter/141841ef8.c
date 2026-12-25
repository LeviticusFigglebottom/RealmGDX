
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141841ef8(undefined8 param_1)

{
  float fVar1;
  longlong lVar2;
  code *pcVar3;
  float fVar4;
  int iVar5;
  longlong lVar6;
  undefined8 *puVar7;
  float *pfVar8;
  uint uVar9;
  ulonglong uVar10;
  ulonglong uVar11;
  longlong unaff_RBX;
  uint uVar12;
  longlong unaff_RDI;
  int iVar13;
  float fVar14;
  undefined4 unaff_XMM6_Da;
  undefined1 uStack0000000000000050;
  
  *(undefined8 *)(unaff_RBX + 0x150) = param_1;
  *(undefined4 *)(unaff_RBX + 0x158) = *(undefined4 *)(unaff_RDI + 8);
  iVar5 = *(int *)(unaff_RBX + 0x150);
  *(undefined4 *)(unaff_RBX + 0x170) = unaff_XMM6_Da;
  iVar13 = *(int *)(unaff_RBX + 0x158) * *(int *)(unaff_RBX + 0x154) * iVar5;
  iVar5 = iVar5 + 0xf;
  *(int *)(unaff_RBX + 0x168) = iVar13;
  *(int *)(unaff_RBX + 0x15c) = (int)(iVar5 + (iVar5 >> 0x1f & 0xfU)) >> 4;
  iVar5 = *(int *)(unaff_RBX + 0x154) + 0xf;
  *(int *)(unaff_RBX + 0x160) = (int)(iVar5 + (iVar5 >> 0x1f & 0xfU)) >> 4;
  iVar5 = *(int *)(unaff_RBX + 0x158) + 0xf;
  *(int *)(unaff_RBX + 0x164) = (int)(iVar5 + (iVar5 >> 0x1f & 0xfU)) >> 4;
  FUN_140518db0(unaff_RBX + 0xd1b8,iVar13);
  FUN_140518db0(unaff_RBX + 0xd1c8,*(undefined4 *)(unaff_RBX + 0x168));
  uVar12 = *(uint *)(unaff_RBX + 0x168);
  if (uVar12 < *(uint *)(unaff_RBX + 0xd1d8)) {
LAB_141842063:
    *(uint *)(unaff_RBX + 0xd1d8) = uVar12;
  }
  else if (*(uint *)(unaff_RBX + 0xd1d8) < uVar12) {
    uVar9 = *(uint *)(unaff_RBX + 0xd1dc);
    if (uVar9 < uVar12) {
      uVar9 = uVar9 + (uVar9 + 1 >> 1);
      if (uVar9 < 2) {
        uVar9 = 2;
      }
      *(uint *)(unaff_RBX + 0xd1dc) = uVar9;
      if (uVar9 < uVar12) {
        *(uint *)(unaff_RBX + 0xd1dc) = uVar12;
        uVar9 = uVar12;
      }
      lVar6 = FUN_144d5e4c0(*(undefined8 *)(unaff_RBX + 0xd1e0),(ulonglong)uVar9 << 2,0);
      *(longlong *)(unaff_RBX + 0xd1e0) = lVar6;
      if (lVar6 == 0) {
        FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    goto LAB_141842063;
  }
  FUN_140518db0(unaff_RBX + 0xd1e8,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_140518db0(unaff_RBX + 0xd1f8,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_140518db0(unaff_RBX + 0xd208,*(undefined4 *)(unaff_RBX + 0x168));
  uVar12 = *(uint *)(unaff_RBX + 0x168);
  if (uVar12 < *(uint *)(unaff_RBX + 0xd218)) {
LAB_141842135:
    *(uint *)(unaff_RBX + 0xd218) = uVar12;
  }
  else if (*(uint *)(unaff_RBX + 0xd218) < uVar12) {
    uVar9 = *(uint *)(unaff_RBX + 0xd21c);
    if (uVar9 < uVar12) {
      uVar9 = uVar9 + (uVar9 + 1 >> 1);
      if (uVar9 < 2) {
        uVar9 = 2;
      }
      *(uint *)(unaff_RBX + 0xd21c) = uVar9;
      if (uVar9 < uVar12) {
        *(uint *)(unaff_RBX + 0xd21c) = uVar12;
        uVar9 = uVar12;
      }
      lVar6 = FUN_144d5e4c0(*(undefined8 *)(unaff_RBX + 0xd220),(ulonglong)uVar9 * 2,0);
      *(longlong *)(unaff_RBX + 0xd220) = lVar6;
      if (lVar6 == 0) {
        FUN_144d5cf20(&UNK_14619e220,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    goto LAB_141842135;
  }
  FUN_140518db0(unaff_RBX + 0xd228,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_140518db0(unaff_RBX + 0xd238,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_140518db0(unaff_RBX + 0xd248,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_140518db0(unaff_RBX + 0xd258,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_140518db0(unaff_RBX + 0xd268,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd1c0),0,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd1d0),0,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd1f0),0,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd200),0,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd210),0xff,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd220),0,(ulonglong)*(uint *)(unaff_RBX + 0x168) * 2);
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd230),0,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd240),0,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd250),0,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd260),0,*(undefined4 *)(unaff_RBX + 0x168));
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd270),0,*(undefined4 *)(unaff_RBX + 0x168));
  uVar12 = 0;
  if (*(int *)(unaff_RBX + 0x168) != 0) {
    do {
      uVar10 = (ulonglong)uVar12;
      if (*(uint *)(unaff_RBX + 0xd1d8) <= uVar12) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(unaff_RBX + 0xd1d8));
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      uVar12 = uVar12 + 1;
      *(undefined4 *)(*(longlong *)(unaff_RBX + 0xd1e0) + uVar10 * 4) =
           *(undefined4 *)(unaff_RBX + 0x16c);
    } while (uVar12 < *(uint *)(unaff_RBX + 0x168));
  }
  uVar12 = *(int *)(unaff_RBX + 0x164) * *(int *)(unaff_RBX + 0x160) * *(int *)(unaff_RBX + 0x15c);
  uVar10 = (ulonglong)uVar12;
  lVar6 = func_0x00014588f8b0(uVar12);
  if (lVar6 == 0) {
    lVar6 = 0;
  }
  else if (uVar12 != 0) {
    FUN_1458e1290(lVar6,0,uVar12);
  }
  lVar2 = *(longlong *)(unaff_RBX + 0xd2f8);
  *(longlong *)(unaff_RBX + 0xd2f8) = lVar6;
  if (lVar2 != 0) {
    func_0x00014588f8b8();
  }
  if (uVar12 != 0) {
    lVar6 = 0;
    uVar11 = uVar10;
    do {
      *(undefined1 *)(lVar6 + *(longlong *)(unaff_RBX + 0xd2f8)) = 0x3c;
      uVar11 = uVar11 - 1;
      lVar6 = lVar6 + 1;
    } while (uVar11 != 0);
  }
  FUN_140518db0(unaff_RBX + 0xd310,uVar12);
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd318),0,uVar10);
  FUN_140518db0(unaff_RBX + 0xd300,uVar12);
  FUN_1458e1290(*(undefined8 *)(unaff_RBX + 0xd308),0,uVar10);
  if (*(uint *)(unaff_RBX + 0xd2e8) <= uVar12) {
    if (uVar12 <= *(uint *)(unaff_RBX + 0xd2e8)) goto LAB_1418424d0;
    uVar9 = *(uint *)(unaff_RBX + 0xd2ec);
    if (uVar9 < uVar12) {
      uVar9 = uVar9 + (uVar9 + 1 >> 1);
      if (uVar9 < 2) {
        uVar9 = 2;
      }
      *(uint *)(unaff_RBX + 0xd2ec) = uVar9;
      if (uVar9 < uVar12) {
        *(uint *)(unaff_RBX + 0xd2ec) = uVar12;
        uVar9 = uVar12;
      }
      lVar6 = FUN_144d5e4c0(*(undefined8 *)(unaff_RBX + 54000),(ulonglong)uVar9 << 5,0);
      *(longlong *)(unaff_RBX + 54000) = lVar6;
      if (lVar6 == 0) {
        FUN_144d5cf20(&UNK_14619e1a0,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    uVar9 = uVar12 - *(uint *)(unaff_RBX + 0xd2e8);
    uVar10 = (ulonglong)uVar9;
    if (uVar9 != 0) {
      puVar7 = (undefined8 *)
               ((ulonglong)*(uint *)(unaff_RBX + 0xd2e8) * 0x20 + *(longlong *)(unaff_RBX + 54000) +
               8);
      do {
        puVar7[-1] = 0;
        *puVar7 = 0;
        puVar7[1] = 0;
        puVar7[2] = 0;
        puVar7 = puVar7 + 4;
        uVar10 = uVar10 - 1;
      } while (uVar10 != 0);
    }
  }
  *(uint *)(unaff_RBX + 0xd2e8) = uVar12;
LAB_1418424d0:
  uVar9 = 0;
  if (uVar12 != 0) {
    lVar6 = 0;
    do {
      if (*(uint *)(unaff_RBX + 0xd2e8) <= uVar9) {
        FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xf2,uVar9,*(uint *)(unaff_RBX + 0xd2e8));
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      lVar2 = *(longlong *)(unaff_RBX + 54000);
      uVar9 = uVar9 + 1;
      *(undefined8 *)(lVar6 + lVar2) = 0;
      *(undefined8 *)(lVar6 + 8 + lVar2) = 0;
      *(undefined8 *)(lVar6 + 0x10 + lVar2) = 0;
      *(undefined8 *)(lVar6 + 0x18 + lVar2) = 0;
      lVar6 = lVar6 + 0x20;
    } while (uVar9 < uVar12);
  }
  *(undefined4 *)(unaff_RBX + 0xd288) = 0;
  pfVar8 = (float *)func_0x0001453f0ca0(unaff_RBX + 0x150,&uStack0000000000000050);
  fVar4 = _DAT_145d9473c;
  fVar1 = pfVar8[2];
  fVar14 = pfVar8[1] * _DAT_145d9473c;
  *(float *)(unaff_RBX + 0xd350) = *pfVar8 * _DAT_145d9473c;
  *(float *)(unaff_RBX + 0xd354) = fVar14;
  *(float *)(unaff_RBX + 0xd358) = fVar1 * fVar4;
  return;
}


