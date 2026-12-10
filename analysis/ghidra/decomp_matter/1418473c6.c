
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418473c6(int param_1,int param_2,int param_3,int param_4)

{
  longlong lVar1;
  longlong *plVar2;
  longlong lVar3;
  code *pcVar4;
  int iVar5;
  int iVar6;
  int iVar7;
  bool bVar8;
  int in_EAX;
  int *piVar9;
  longlong lVar10;
  ulonglong uVar11;
  undefined8 uVar12;
  uint uVar13;
  undefined8 *puVar14;
  longlong unaff_RBX;
  int *unaff_RBP;
  longlong lVar15;
  uint uVar16;
  longlong lVar17;
  ulonglong uVar18;
  bool bVar19;
  undefined4 uVar20;
  int extraout_XMM0_Da;
  int iVar21;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000050;
  undefined8 uStack0000000000000058;
  undefined8 uStack0000000000000060;
  undefined8 uStack0000000000000068;
  undefined8 in_stack_00000070;
  int iStack0000000000000078;
  
  uVar16 = (param_2 + in_EAX * param_1) * param_4 + param_3;
  uVar11 = (ulonglong)uVar16;
  uVar18 = (ulonglong)uVar16;
  if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd1b8));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  lVar17 = (ulonglong)*(byte *)(uVar11 + *(longlong *)(unaff_RBX + 0xd1c0)) * 0xd0;
  func_0x000144db47c0(&iStack0000000000000078,unaff_RBX + 0x178 + lVar17);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x2c,&UNK_145d9eb20);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x2c);
  if (piVar9 != &iStack0000000000000078) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = iStack0000000000000078;
    iVar21 = unaff_RBP[-0x1f];
    iVar5 = unaff_RBP[-0x1e];
    iVar6 = unaff_RBP[-0x1d];
    piVar9[2] = unaff_RBP[-0x20];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    iStack0000000000000078 = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x2c]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x2c);
  }
  if ((&UNK_14592c548)[iStack0000000000000078] != '\0') {
    FUN_144db7760(&iStack0000000000000078);
  }
  func_0x000144db4870(unaff_RBP + -0x1c,*(undefined1 *)(lVar17 + 0x180 + unaff_RBX));
  uVar20 = FUN_144db4a10(unaff_RBP + 0x32,&UNK_14619afbc);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x32);
  if (piVar9 != unaff_RBP + -0x1c) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[-0x1c];
    iVar21 = unaff_RBP[-0x19];
    iVar5 = unaff_RBP[-0x18];
    iVar6 = unaff_RBP[-0x17];
    piVar9[2] = unaff_RBP[-0x1a];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[-0x1c] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x32]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x32);
  }
  if ((&UNK_14592c548)[unaff_RBP[-0x1c]] != '\0') {
    FUN_144db7760(unaff_RBP + -0x1c);
  }
  if (*(uint *)(unaff_RBX + 0xd1d8) <= uVar16) {
    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd1d8));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  func_0x000144db4910(unaff_RBP + -0x16);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x38,&UNK_14619b4f8);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x38);
  if (piVar9 != unaff_RBP + -0x16) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[-0x16];
    iVar21 = unaff_RBP[-0x13];
    iVar5 = unaff_RBP[-0x12];
    iVar6 = unaff_RBP[-0x11];
    piVar9[2] = unaff_RBP[-0x14];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[-0x16] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x38]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x38);
  }
  if ((&UNK_14592c548)[unaff_RBP[-0x16]] != '\0') {
    FUN_144db7760(unaff_RBP + -0x16);
  }
  if (*(uint *)(unaff_RBX + 0xd208) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd208));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  func_0x000144db4870(unaff_RBP + -0x10,*(undefined1 *)(*(longlong *)(unaff_RBX + 0xd210) + uVar11))
  ;
  uVar20 = FUN_144db4a10(unaff_RBP + 0x3e,&UNK_14619b508);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x3e);
  if (piVar9 != unaff_RBP + -0x10) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[-0x10];
    iVar21 = unaff_RBP[-0xd];
    iVar5 = unaff_RBP[-0xc];
    iVar6 = unaff_RBP[-0xb];
    piVar9[2] = unaff_RBP[-0xe];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[-0x10] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x3e]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x3e);
  }
  if ((&UNK_14592c548)[unaff_RBP[-0x10]] != '\0') {
    FUN_144db7760(unaff_RBP + -0x10);
  }
  if (*(uint *)(unaff_RBX + 0xd228) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd228));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  func_0x000144db4ab0(unaff_RBP + -10,*(byte *)(uVar11 + *(longlong *)(unaff_RBX + 0xd230)) & 1);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x44,&UNK_14619b518);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x44);
  if (piVar9 != unaff_RBP + -10) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[-10];
    iVar21 = unaff_RBP[-7];
    iVar5 = unaff_RBP[-6];
    iVar6 = unaff_RBP[-5];
    piVar9[2] = unaff_RBP[-8];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[-10] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x44]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x44);
  }
  if ((&UNK_14592c548)[unaff_RBP[-10]] != '\0') {
    FUN_144db7760(unaff_RBP + -10);
  }
  if (*(uint *)(unaff_RBX + 0xd228) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd228));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  func_0x000144db4ab0(unaff_RBP + -4,*(byte *)(uVar11 + *(longlong *)(unaff_RBX + 0xd230)) >> 1 & 1)
  ;
  uVar20 = FUN_144db4a10(unaff_RBP + 0x4a,&UNK_145f00548);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x4a);
  if (piVar9 != unaff_RBP + -4) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[-4];
    iVar21 = unaff_RBP[-1];
    iVar5 = *unaff_RBP;
    iVar6 = unaff_RBP[1];
    piVar9[2] = unaff_RBP[-2];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[-4] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x4a]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x4a);
  }
  if ((&UNK_14592c548)[unaff_RBP[-4]] != '\0') {
    FUN_144db7760(unaff_RBP + -4);
  }
  if (*(uint *)(unaff_RBX + 0xd248) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd248));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  func_0x000144db4870(unaff_RBP + 2,*(undefined1 *)(*(longlong *)(unaff_RBX + 0xd250) + uVar11));
  uVar20 = FUN_144db4a10(unaff_RBP + 0x50,&UNK_14619b448);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x50);
  iVar21 = extraout_XMM0_Da;
  if (piVar9 != unaff_RBP + 2) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[2];
    iVar21 = unaff_RBP[4];
    iVar5 = unaff_RBP[5];
    iVar6 = unaff_RBP[6];
    iVar7 = unaff_RBP[7];
    piVar9[2] = iVar21;
    piVar9[3] = iVar5;
    piVar9[4] = iVar6;
    piVar9[5] = iVar7;
    unaff_RBP[2] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x50]] != '\0') {
    iVar21 = FUN_144db7760(unaff_RBP + 0x50);
  }
  if ((&UNK_14592c548)[unaff_RBP[2]] != '\0') {
    iVar21 = FUN_144db7760(unaff_RBP + 2);
  }
  FUN_14182e460(iVar21,uVar16);
  func_0x000144db4910(unaff_RBP + 8);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x56,&UNK_14619b520);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x56);
  if (piVar9 != unaff_RBP + 8) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[8];
    iVar21 = unaff_RBP[0xb];
    iVar5 = unaff_RBP[0xc];
    iVar6 = unaff_RBP[0xd];
    piVar9[2] = unaff_RBP[10];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[8] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x56]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x56);
  }
  if ((&UNK_14592c548)[unaff_RBP[8]] != '\0') {
    FUN_144db7760(unaff_RBP + 8);
  }
  if (*(uint *)(unaff_RBX + 0xd1e8) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd1e8));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  func_0x000144db4910(unaff_RBP + 0xe,
                      (float)*(byte *)(uVar11 + *(longlong *)(unaff_RBX + 0xd1f0)) / _DAT_14593704c)
  ;
  uVar20 = FUN_144db4a10(unaff_RBP + 0x5c,&UNK_14619b52c);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x5c);
  if (piVar9 != unaff_RBP + 0xe) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760(piVar9);
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[0xe];
    iVar21 = unaff_RBP[0x11];
    iVar5 = unaff_RBP[0x12];
    iVar6 = unaff_RBP[0x13];
    piVar9[2] = unaff_RBP[0x10];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[0xe] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x5c]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x5c);
  }
  if ((&UNK_14592c548)[unaff_RBP[0xe]] != '\0') {
    FUN_144db7760(unaff_RBP + 0xe);
  }
  if (*(uint *)(unaff_RBX + 0xd1e8) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd1e8));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  if (*(char *)(uVar11 + *(longlong *)(unaff_RBX + 0xd1f0)) == '\0') {
    uStack0000000000000060 = 0;
    puVar14 = &uStack0000000000000060;
    bVar8 = false;
    bVar19 = true;
  }
  else {
    if (*(uint *)(unaff_RBX + 0xd1f8) <= uVar16) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd1f8));
      FUN_144d5cf00();
      pcVar4 = (code *)swi(3);
      (*pcVar4)();
      return;
    }
    lVar15 = (ulonglong)*(byte *)(*(longlong *)(unaff_RBX + 0xd200) + uVar11) * 0xd0;
    lVar17 = *(longlong *)(lVar15 + 0x178 + unaff_RBX);
    if (lVar17 != 0) {
      lVar10 = *(longlong *)(lVar17 + -0x18);
      do {
        if (lVar10 == 0) goto LAB_141847da6;
        lVar1 = lVar10 + 1;
        LOCK();
        lVar3 = *(longlong *)(lVar17 + -0x18);
        bVar19 = lVar10 == lVar3;
        if (bVar19) {
          *(longlong *)(lVar17 + -0x18) = lVar1;
        }
        else {
          lVar10 = lVar3;
        }
        UNLOCK();
      } while (!bVar19);
      if (lVar1 != 0) {
        uStack0000000000000050 = *(longlong *)(lVar15 + 0x178 + unaff_RBX);
        puVar14 = &uStack0000000000000050;
        bVar8 = true;
        bVar19 = false;
        goto LAB_141847de5;
      }
    }
LAB_141847da6:
    uStack0000000000000050 = 0;
    puVar14 = &uStack0000000000000050;
    bVar8 = true;
    bVar19 = false;
  }
LAB_141847de5:
  func_0x000144db47c0(unaff_RBP + 0x14,puVar14);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x62,&UNK_14619b538);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x62);
  if (piVar9 != unaff_RBP + 0x14) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[0x14];
    iVar21 = unaff_RBP[0x17];
    iVar5 = unaff_RBP[0x18];
    iVar6 = unaff_RBP[0x19];
    piVar9[2] = unaff_RBP[0x16];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[0x14] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x62]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x62);
  }
  if ((&UNK_14592c548)[unaff_RBP[0x14]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x14);
  }
  if ((bVar19) && (uStack0000000000000060 != 0)) {
    LOCK();
    plVar2 = (longlong *)(uStack0000000000000060 + -0x18);
    lVar17 = *plVar2;
    *plVar2 = *plVar2 + -1;
    UNLOCK();
    if (lVar17 == 1) {
      lVar17 = uStack0000000000000060 + -0x18;
      uStack0000000000000060 = 0;
      FUN_144d5e390(lVar17,0);
      if (uStack0000000000000060 != 0) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      uStack0000000000000060 = 0;
    }
  }
  if ((bVar8) && (uStack0000000000000050 != 0)) {
    LOCK();
    plVar2 = (longlong *)(uStack0000000000000050 + -0x18);
    lVar17 = *plVar2;
    *plVar2 = *plVar2 + -1;
    UNLOCK();
    if (lVar17 == 1) {
      lVar17 = uStack0000000000000050 + -0x18;
      uStack0000000000000050 = 0;
      FUN_144d5e390(lVar17,0);
      if (uStack0000000000000050 != 0) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      uStack0000000000000050 = 0;
    }
  }
  if (*(uint *)(unaff_RBX + 0xd218) <= uVar16) {
    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd218));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  func_0x000144db4910(unaff_RBP + 0x1a,
                      (float)*(ushort *)(*(longlong *)(unaff_RBX + 0xd220) + uVar11 * 2) /
                      _DAT_145dd42f0);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x68,&UNK_14619b544);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x68);
  if (piVar9 != unaff_RBP + 0x1a) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[0x1a];
    iVar21 = unaff_RBP[0x1d];
    iVar5 = unaff_RBP[0x1e];
    iVar6 = unaff_RBP[0x1f];
    piVar9[2] = unaff_RBP[0x1c];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[0x1a] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x68]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x68);
  }
  if ((&UNK_14592c548)[unaff_RBP[0x1a]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x1a);
  }
  if (*(uint *)(unaff_RBX + 0xd238) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd238));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  uVar13 = (uint)*(byte *)(*(longlong *)(unaff_RBX + 0xd240) + uVar11);
  uVar11 = 0x11;
  if (uVar13 < 0x11) {
    uVar11 = (ulonglong)uVar13;
  }
  lVar17 = *(longlong *)(uVar11 * 8 + 0x149289b80);
  uVar12 = 0;
  uStack0000000000000058 = 0;
  if (lVar17 != 0) {
    uVar12 = FUN_1458e1830(lVar17);
  }
  uStack0000000000000068 = lVar17;
  in_stack_00000070 = uVar12;
  FUN_144d66330(&uStack0000000000000058,&uStack0000000000000068);
  func_0x000144db47c0(unaff_RBP + 0x20,&uStack0000000000000058);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x6e,&UNK_14619b54c);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x6e);
  if (piVar9 != unaff_RBP + 0x20) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[0x20];
    iVar21 = unaff_RBP[0x23];
    iVar5 = unaff_RBP[0x24];
    iVar6 = unaff_RBP[0x25];
    piVar9[2] = unaff_RBP[0x22];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[0x20] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x6e]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x6e);
  }
  if ((&UNK_14592c548)[unaff_RBP[0x20]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x20);
  }
  if (uStack0000000000000058 != 0) {
    LOCK();
    plVar2 = (longlong *)(uStack0000000000000058 + -0x18);
    lVar17 = *plVar2;
    *plVar2 = *plVar2 + -1;
    UNLOCK();
    if (lVar17 == 1) {
      lVar17 = uStack0000000000000058 + -0x18;
      uStack0000000000000058 = 0;
      FUN_144d5e390(lVar17,0);
      if (uStack0000000000000058 != 0) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar16) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar18,*(uint *)(unaff_RBX + 0xd1b8));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  uVar16 = (uint)*(byte *)(uVar18 + *(longlong *)(unaff_RBX + 0xd1c0));
  if (*(uint *)(unaff_RBX + 0xd278) <= uVar16) {
    FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xee,uVar16,*(uint *)(unaff_RBX + 0xd278));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  FUN_144db46d0(unaff_RBP + 0x26,*(longlong *)(unaff_RBX + 0xd280) + (ulonglong)uVar16 * 8);
  uVar20 = FUN_144db4a10(unaff_RBP + 0x74,&UNK_14613d5c0);
  piVar9 = (int *)FUN_144d89320(uVar20,unaff_RBP + 0x74);
  if (piVar9 != unaff_RBP + 0x26) {
    if ((&UNK_14592c548)[*piVar9] != '\0') {
      FUN_144db7760();
    }
    *piVar9 = 0;
    *piVar9 = unaff_RBP[0x26];
    iVar21 = unaff_RBP[0x29];
    iVar5 = unaff_RBP[0x2a];
    iVar6 = unaff_RBP[0x2b];
    piVar9[2] = unaff_RBP[0x28];
    piVar9[3] = iVar21;
    piVar9[4] = iVar5;
    piVar9[5] = iVar6;
    unaff_RBP[0x26] = 0;
  }
  if ((&UNK_14592c548)[unaff_RBP[0x74]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x74);
  }
  if ((&UNK_14592c548)[unaff_RBP[0x26]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x26);
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x7a) ^ (ulonglong)&uStack0000000000000000);
  return;
}


