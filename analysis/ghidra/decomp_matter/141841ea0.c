
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141841ea0(longlong param_1,int *param_2,undefined4 param_3)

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
  uint uVar10;
  ulonglong uVar11;
  ulonglong uVar12;
  uint uVar13;
  int iVar14;
  float fVar15;
  ulonglong in_stack_ffffffffffffff68;
  ulonglong in_stack_ffffffffffffff70;
  ulonglong in_stack_ffffffffffffff78;
  undefined1 auStack_68 [64];
  
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  if (((*param_2 < 1) || (param_2[1] < 1)) || (param_2[2] < 1)) {
    FUN_144d5d2d0(&UNK_14619aeb0,&UNK_14619ae60,0x82,&UNK_14619ae10,
                  in_stack_ffffffffffffff68 & 0xffffffffffffff00,
                  in_stack_ffffffffffffff70 & 0xffffffff00000000);
    return;
  }
  *(undefined8 *)(param_1 + 0x150) = *(undefined8 *)param_2;
  *(int *)(param_1 + 0x158) = param_2[2];
  iVar5 = *(int *)(param_1 + 0x150);
  *(undefined4 *)(param_1 + 0x170) = param_3;
  iVar14 = *(int *)(param_1 + 0x158) * *(int *)(param_1 + 0x154) * iVar5;
  iVar5 = iVar5 + 0xf;
  *(int *)(param_1 + 0x168) = iVar14;
  *(int *)(param_1 + 0x15c) = (int)(iVar5 + (iVar5 >> 0x1f & 0xfU)) >> 4;
  iVar5 = *(int *)(param_1 + 0x154) + 0xf;
  *(int *)(param_1 + 0x160) = (int)(iVar5 + (iVar5 >> 0x1f & 0xfU)) >> 4;
  iVar5 = *(int *)(param_1 + 0x158) + 0xf;
  *(int *)(param_1 + 0x164) = (int)(iVar5 + (iVar5 >> 0x1f & 0xfU)) >> 4;
  FUN_140518db0(param_1 + 0xd1b8,iVar14);
  FUN_140518db0(param_1 + 0xd1c8,*(undefined4 *)(param_1 + 0x168));
  uVar13 = *(uint *)(param_1 + 0x168);
  if (uVar13 < *(uint *)(param_1 + 0xd1d8)) {
LAB_141842063:
    *(uint *)(param_1 + 0xd1d8) = uVar13;
  }
  else if (*(uint *)(param_1 + 0xd1d8) < uVar13) {
    uVar9 = *(uint *)(param_1 + 0xd1dc);
    if (uVar9 < uVar13) {
      uVar9 = uVar9 + (uVar9 + 1 >> 1);
      if (uVar9 < 2) {
        uVar9 = 2;
      }
      *(uint *)(param_1 + 0xd1dc) = uVar9;
      if (uVar9 < uVar13) {
        *(uint *)(param_1 + 0xd1dc) = uVar13;
        uVar9 = uVar13;
      }
      lVar6 = FUN_144d5e4c0(*(undefined8 *)(param_1 + 0xd1e0),(ulonglong)uVar9 << 2,0);
      *(longlong *)(param_1 + 0xd1e0) = lVar6;
      if (lVar6 == 0) {
        FUN_144d5cf20(&UNK_145ef64c8,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848,
                      in_stack_ffffffffffffff70 & 0xffffffffffffff00,
                      in_stack_ffffffffffffff78 & 0xffffffff00000000);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    goto LAB_141842063;
  }
  FUN_140518db0(param_1 + 0xd1e8,*(undefined4 *)(param_1 + 0x168));
  FUN_140518db0(param_1 + 0xd1f8,*(undefined4 *)(param_1 + 0x168));
  FUN_140518db0(param_1 + 0xd208,*(undefined4 *)(param_1 + 0x168));
  uVar9 = (uint)(in_stack_ffffffffffffff78 >> 0x20);
  uVar13 = *(uint *)(param_1 + 0x168);
  if (uVar13 < *(uint *)(param_1 + 0xd218)) {
LAB_141842135:
    *(uint *)(param_1 + 0xd218) = uVar13;
  }
  else if (*(uint *)(param_1 + 0xd218) < uVar13) {
    uVar10 = *(uint *)(param_1 + 0xd21c);
    if (uVar10 < uVar13) {
      uVar10 = uVar10 + (uVar10 + 1 >> 1);
      if (uVar10 < 2) {
        uVar10 = 2;
      }
      *(uint *)(param_1 + 0xd21c) = uVar10;
      if (uVar10 < uVar13) {
        *(uint *)(param_1 + 0xd21c) = uVar13;
        uVar10 = uVar13;
      }
      lVar6 = FUN_144d5e4c0(*(undefined8 *)(param_1 + 0xd220),(ulonglong)uVar10 * 2,0);
      uVar9 = (uint)(in_stack_ffffffffffffff78 >> 0x20);
      *(longlong *)(param_1 + 0xd220) = lVar6;
      if (lVar6 == 0) {
        FUN_144d5cf20(&UNK_14619e220,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848,
                      in_stack_ffffffffffffff70 & 0xffffffffffffff00,
                      in_stack_ffffffffffffff78 & 0xffffffff00000000);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    goto LAB_141842135;
  }
  FUN_140518db0(param_1 + 0xd228,*(undefined4 *)(param_1 + 0x168));
  FUN_140518db0(param_1 + 0xd238,*(undefined4 *)(param_1 + 0x168));
  FUN_140518db0(param_1 + 0xd248,*(undefined4 *)(param_1 + 0x168));
  FUN_140518db0(param_1 + 0xd258,*(undefined4 *)(param_1 + 0x168));
  FUN_140518db0(param_1 + 0xd268,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd1c0),0,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd1d0),0,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd1f0),0,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd200),0,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd210),0xff,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd220),0,(ulonglong)*(uint *)(param_1 + 0x168) * 2);
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd230),0,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd240),0,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd250),0,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd260),0,*(undefined4 *)(param_1 + 0x168));
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd270),0,*(undefined4 *)(param_1 + 0x168));
  uVar13 = 0;
  if (*(int *)(param_1 + 0x168) != 0) {
    do {
      uVar11 = (ulonglong)uVar13;
      if (*(uint *)(param_1 + 0xd1d8) <= uVar13) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar13,*(uint *)(param_1 + 0xd1d8),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      uVar13 = uVar13 + 1;
      *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + uVar11 * 4) =
           *(undefined4 *)(param_1 + 0x16c);
    } while (uVar13 < *(uint *)(param_1 + 0x168));
  }
  uVar13 = *(int *)(param_1 + 0x164) * *(int *)(param_1 + 0x160) * *(int *)(param_1 + 0x15c);
  uVar11 = (ulonglong)uVar13;
  lVar6 = func_0x00014588f8b0(uVar13);
  if (lVar6 == 0) {
    lVar6 = 0;
  }
  else if (uVar13 != 0) {
    FUN_1458e1290(lVar6,0,uVar13);
  }
  lVar2 = *(longlong *)(param_1 + 0xd2f8);
  *(longlong *)(param_1 + 0xd2f8) = lVar6;
  if (lVar2 != 0) {
    func_0x00014588f8b8();
  }
  if (uVar13 != 0) {
    lVar6 = 0;
    uVar12 = uVar11;
    do {
      *(undefined1 *)(lVar6 + *(longlong *)(param_1 + 0xd2f8)) = 0x3c;
      uVar12 = uVar12 - 1;
      lVar6 = lVar6 + 1;
    } while (uVar12 != 0);
  }
  FUN_140518db0(param_1 + 0xd310,uVar13);
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd318),0,uVar11);
  FUN_140518db0(param_1 + 0xd300,uVar13);
  FUN_1458e1290(*(undefined8 *)(param_1 + 0xd308),0,uVar11);
  if (*(uint *)(param_1 + 0xd2e8) <= uVar13) {
    if (uVar13 <= *(uint *)(param_1 + 0xd2e8)) goto LAB_1418424d0;
    uVar10 = *(uint *)(param_1 + 0xd2ec);
    if (uVar10 < uVar13) {
      uVar10 = uVar10 + (uVar10 + 1 >> 1);
      if (uVar10 < 2) {
        uVar10 = 2;
      }
      *(uint *)(param_1 + 0xd2ec) = uVar10;
      if (uVar10 < uVar13) {
        *(uint *)(param_1 + 0xd2ec) = uVar13;
        uVar10 = uVar13;
      }
      lVar6 = FUN_144d5e4c0(*(undefined8 *)(param_1 + 54000),(ulonglong)uVar10 << 5,0);
      *(longlong *)(param_1 + 54000) = lVar6;
      if (lVar6 == 0) {
        FUN_144d5cf20(&UNK_14619e1a0,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848,
                      in_stack_ffffffffffffff70 & 0xffffffffffffff00,(ulonglong)uVar9 << 0x20);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
    }
    uVar9 = uVar13 - *(uint *)(param_1 + 0xd2e8);
    uVar11 = (ulonglong)uVar9;
    if (uVar9 != 0) {
      puVar7 = (undefined8 *)
               ((ulonglong)*(uint *)(param_1 + 0xd2e8) * 0x20 + *(longlong *)(param_1 + 54000) + 8);
      do {
        puVar7[-1] = 0;
        *puVar7 = 0;
        puVar7[1] = 0;
        puVar7[2] = 0;
        puVar7 = puVar7 + 4;
        uVar11 = uVar11 - 1;
      } while (uVar11 != 0);
    }
  }
  *(uint *)(param_1 + 0xd2e8) = uVar13;
LAB_1418424d0:
  uVar9 = 0;
  if (uVar13 != 0) {
    lVar6 = 0;
    do {
      if (*(uint *)(param_1 + 0xd2e8) <= uVar9) {
        FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xf2,uVar9,*(uint *)(param_1 + 0xd2e8),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      lVar2 = *(longlong *)(param_1 + 54000);
      uVar9 = uVar9 + 1;
      *(undefined8 *)(lVar6 + lVar2) = 0;
      *(undefined8 *)(lVar6 + 8 + lVar2) = 0;
      *(undefined8 *)(lVar6 + 0x10 + lVar2) = 0;
      *(undefined8 *)(lVar6 + 0x18 + lVar2) = 0;
      lVar6 = lVar6 + 0x20;
    } while (uVar9 < uVar13);
  }
  *(undefined4 *)(param_1 + 0xd288) = 0;
  pfVar8 = (float *)func_0x0001453f0ca0(param_1 + 0x150,auStack_68);
  fVar4 = _DAT_145d9473c;
  fVar1 = pfVar8[2];
  fVar15 = pfVar8[1] * _DAT_145d9473c;
  *(float *)(param_1 + 0xd350) = *pfVar8 * _DAT_145d9473c;
  *(float *)(param_1 + 0xd354) = fVar15;
  *(float *)(param_1 + 0xd358) = fVar1 * fVar4;
  return;
}


