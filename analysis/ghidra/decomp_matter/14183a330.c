
/* WARNING: Removing unreachable block (ram,0x00014183a94b) */
/* WARNING: Removing unreachable block (ram,0x00014183a8e2) */
/* WARNING: Removing unreachable block (ram,0x00014183a9b4) */

void FUN_14183a330(longlong param_1)

{
  longlong *plVar1;
  code *pcVar2;
  int iVar3;
  int iVar4;
  undefined8 *puVar5;
  int iVar6;
  int iVar7;
  int *piVar8;
  undefined8 uVar9;
  undefined8 uVar10;
  longlong lVar11;
  char cVar12;
  ulonglong unaff_RBX;
  int *unaff_RBP;
  longlong unaff_R13;
  longlong unaff_R15;
  undefined1 uStack0000000000000000;
  undefined8 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  longlong in_stack_00000050;
  undefined1 uStack0000000000000058;
  longlong in_stack_00000060;
  undefined1 uStack0000000000000068;
  longlong in_stack_00000070;
  undefined1 uStack0000000000000078;
  
  cVar12 = (char)unaff_RBX;
  iVar7 = (int)unaff_RBX;
  if ((*(longlong *)(param_1 + -0x18) != 1) &&
     (iVar6 = FUN_1401983a0(unaff_RBP + -0x16), iVar6 != 0)) {
    FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440,unaff_RBX & 0xff);
    FUN_144d5cf00();
    pcVar2 = (code *)swi(3);
    (*pcVar2)();
    return;
  }
  FUN_1458e0bf0(*(undefined8 *)(unaff_RBP + -0x16),*(undefined8 *)(unaff_R15 + 0x48),
                (ulonglong)*(uint *)(unaff_R15 + 0x40) << 3);
  uVar10 = 0;
  if (*(longlong *)(unaff_RBP + -0x1a) != 0) {
    if ((*(longlong *)(*(longlong *)(unaff_RBP + -0x1a) + -0x18) != 1) &&
       (iVar6 = FUN_140051f60(unaff_RBP + -0x1a), iVar6 != 0)) {
      FUN_144d5d2d0(&UNK_145d93cd8,&UNK_14592f0b8,0xb1,&UNK_14592f440,unaff_RBX & 0xff);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
    uVar10 = *(undefined8 *)(unaff_RBP + -0x1a);
  }
  FUN_1458e0bf0(uVar10,*(undefined8 *)(unaff_R15 + 0x58),(ulonglong)*(uint *)(unaff_R15 + 0x50) << 2
               );
  FUN_144db3bd0(unaff_RBP + -0xe,&uStack0000000000000078);
  piVar8 = (int *)FUN_144e66560(unaff_RBP + -0x1e,0);
  if (piVar8 == unaff_RBP + -0xe) {
    iVar6 = unaff_RBP[-0xe];
  }
  else {
    if ((&UNK_14592c548)[*piVar8] != cVar12) {
      FUN_144db7760(piVar8);
    }
    *piVar8 = iVar7;
    *piVar8 = unaff_RBP[-0xe];
    iVar6 = unaff_RBP[-0xb];
    iVar3 = unaff_RBP[-10];
    iVar4 = unaff_RBP[-9];
    piVar8[2] = unaff_RBP[-0xc];
    piVar8[3] = iVar6;
    piVar8[4] = iVar3;
    piVar8[5] = iVar4;
    unaff_RBP[-0xe] = iVar7;
    iVar6 = iVar7;
  }
  if ((&UNK_14592c548)[iVar6] != cVar12) {
    FUN_144db7760(unaff_RBP + -0xe);
  }
  FUN_144db3bd0(unaff_RBP + -8,&uStack0000000000000068);
  piVar8 = (int *)FUN_144e66560(unaff_RBP + -0x1e,1);
  if (piVar8 == unaff_RBP + -8) {
    iVar6 = unaff_RBP[-8];
  }
  else {
    if ((&UNK_14592c548)[*piVar8] != cVar12) {
      FUN_144db7760(piVar8);
    }
    *piVar8 = iVar7;
    *piVar8 = unaff_RBP[-8];
    iVar6 = unaff_RBP[-5];
    iVar3 = unaff_RBP[-4];
    iVar4 = unaff_RBP[-3];
    piVar8[2] = unaff_RBP[-6];
    piVar8[3] = iVar6;
    piVar8[4] = iVar3;
    piVar8[5] = iVar4;
    unaff_RBP[-8] = iVar7;
    iVar6 = iVar7;
  }
  if ((&UNK_14592c548)[iVar6] != cVar12) {
    FUN_144db7760(unaff_RBP + -8);
  }
  FUN_144db34c0(unaff_RBP + -2,&uStack0000000000000058);
  piVar8 = (int *)FUN_144e66560(unaff_RBP + -0x1e,3);
  if (piVar8 == unaff_RBP + -2) {
    iVar6 = unaff_RBP[-2];
  }
  else {
    if ((&UNK_14592c548)[*piVar8] != cVar12) {
      FUN_144db7760(piVar8);
    }
    *piVar8 = iVar7;
    *piVar8 = unaff_RBP[-2];
    iVar6 = unaff_RBP[1];
    iVar3 = unaff_RBP[2];
    iVar4 = unaff_RBP[3];
    piVar8[2] = *unaff_RBP;
    piVar8[3] = iVar6;
    piVar8[4] = iVar3;
    piVar8[5] = iVar4;
    unaff_RBP[-2] = iVar7;
    iVar6 = iVar7;
  }
  if ((&UNK_14592c548)[iVar6] != cVar12) {
    FUN_144db7760(unaff_RBP + -2);
  }
  FUN_144db3b10(unaff_RBP + 4,&uStack0000000000000048);
  piVar8 = (int *)FUN_144e66560(unaff_RBP + -0x1e,4);
  if (piVar8 == unaff_RBP + 4) {
    iVar6 = unaff_RBP[4];
  }
  else {
    if ((&UNK_14592c548)[*piVar8] != cVar12) {
      FUN_144db7760(piVar8);
    }
    *piVar8 = iVar7;
    *piVar8 = unaff_RBP[4];
    iVar6 = unaff_RBP[7];
    iVar3 = unaff_RBP[8];
    iVar4 = unaff_RBP[9];
    piVar8[2] = unaff_RBP[6];
    piVar8[3] = iVar6;
    piVar8[4] = iVar3;
    piVar8[5] = iVar4;
    unaff_RBP[4] = iVar7;
    iVar6 = iVar7;
  }
  if ((&UNK_14592c548)[iVar6] != cVar12) {
    FUN_144db7760(unaff_RBP + 4);
  }
  FUN_144db3b10(unaff_RBP + 10,unaff_RBP + -0x18);
  piVar8 = (int *)FUN_144e66560(unaff_RBP + -0x1e,5);
  if (piVar8 == unaff_RBP + 10) {
    iVar6 = unaff_RBP[10];
  }
  else {
    if ((&UNK_14592c548)[*piVar8] != cVar12) {
      FUN_144db7760(piVar8);
    }
    *piVar8 = iVar7;
    *piVar8 = unaff_RBP[10];
    iVar6 = unaff_RBP[0xd];
    iVar3 = unaff_RBP[0xe];
    iVar4 = unaff_RBP[0xf];
    piVar8[2] = unaff_RBP[0xc];
    piVar8[3] = iVar6;
    piVar8[4] = iVar3;
    piVar8[5] = iVar4;
    unaff_RBP[10] = iVar7;
    iVar6 = iVar7;
  }
  if ((&UNK_14592c548)[iVar6] != cVar12) {
    FUN_144db7760(unaff_RBP + 10);
  }
  FUN_144db3280(unaff_RBP + 0x10,unaff_RBP + -0x1c);
  piVar8 = (int *)FUN_144e66560(unaff_RBP + -0x1e,0xc);
  if (piVar8 == unaff_RBP + 0x10) {
    iVar6 = unaff_RBP[0x10];
  }
  else {
    if ((&UNK_14592c548)[*piVar8] != cVar12) {
      FUN_144db7760(piVar8);
    }
    *piVar8 = iVar7;
    *piVar8 = unaff_RBP[0x10];
    iVar6 = unaff_RBP[0x13];
    iVar3 = unaff_RBP[0x14];
    iVar4 = unaff_RBP[0x15];
    piVar8[2] = unaff_RBP[0x12];
    piVar8[3] = iVar6;
    piVar8[4] = iVar3;
    piVar8[5] = iVar4;
    unaff_RBP[0x10] = iVar7;
    iVar6 = iVar7;
  }
  if ((&UNK_14592c548)[iVar6] != cVar12) {
    FUN_144db7760(unaff_RBP + 0x10);
  }
  puVar5 = uStack0000000000000040;
  uVar10 = *uStack0000000000000040;
  uVar9 = FUN_144d88c40(unaff_RBP + -0x10);
  FUN_144e664a0(&uStack0000000000000040);
  unaff_RBP[0x16] = iVar7;
  unaff_RBP[0x18] = 0;
  unaff_RBP[0x19] = 0;
  unaff_RBP[0x1a] = 0;
  unaff_RBP[0x1b] = 0;
  FUN_144e6e7b0(&uStack0000000000000040,0x1c,0x1495d1d28,unaff_RBP + 0x16);
  if ((&UNK_14592c548)[unaff_RBP[0x16]] != cVar12) {
    FUN_144db7760(unaff_RBP + 0x16);
  }
  FUN_142ff47b0(uVar10,3,unaff_RBP + -0x1e,&uStack0000000000000040,uVar9);
  func_0x000144e66510(&uStack0000000000000040);
  func_0x000144d88d50(unaff_RBP + -0x10);
  lVar11 = *(longlong *)(unaff_RBP + -0x14);
  uVar10 = *puVar5;
  uStack0000000000000040 = (undefined8 *)unaff_RBX;
  if (lVar11 == 0) {
    *(ulonglong *)(unaff_RBP + -0x12) = unaff_RBX;
  }
  else {
    uVar9 = FUN_1458e1830(lVar11);
    *(undefined8 *)(unaff_RBP + -0x12) = uVar9;
  }
  *(longlong *)(unaff_RBP + -0x14) = lVar11;
  FUN_144d66330(&uStack0000000000000040,unaff_RBP + -0x14);
  iVar7 = (**(code **)(*(longlong *)*puVar5 + 0x1c8))();
  FUN_143011000(uVar10,iVar7 + -1,&uStack0000000000000040);
  if (uStack0000000000000040 != (undefined8 *)0x0) {
    LOCK();
    plVar1 = (longlong *)((longlong)uStack0000000000000040 - 0x18);
    lVar11 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if ((lVar11 == 1) &&
       (lVar11 = (longlong)uStack0000000000000040 - 0x18,
       uStack0000000000000040 = (undefined8 *)unaff_RBX, FUN_144d5e390(lVar11,0),
       uStack0000000000000040 != (undefined8 *)unaff_RBX)) {
      FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
    }
  }
  if (*(longlong *)(unaff_RBP + -0x1a) != 0) {
    LOCK();
    plVar1 = (longlong *)(*(longlong *)(unaff_RBP + -0x1a) + -0x18);
    lVar11 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar11 == 1) {
      lVar11 = *(longlong *)(unaff_RBP + -0x1a);
      *(ulonglong *)(unaff_RBP + -0x1a) = unaff_RBX;
      FUN_144d5e390(lVar11 + -0x18,0);
      if (*(ulonglong *)(unaff_RBP + -0x1a) != unaff_RBX) {
        FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      *(ulonglong *)(unaff_RBP + -0x1a) = unaff_RBX;
    }
  }
  if (*(longlong *)(unaff_RBP + -0x16) != 0) {
    LOCK();
    plVar1 = (longlong *)(*(longlong *)(unaff_RBP + -0x16) + -0x18);
    lVar11 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar11 == 1) {
      lVar11 = *(longlong *)(unaff_RBP + -0x16);
      *(ulonglong *)(unaff_RBP + -0x16) = unaff_RBX;
      FUN_144d5e390(lVar11 + -0x18,0);
      if (*(ulonglong *)(unaff_RBP + -0x16) != unaff_RBX) {
        FUN_144d5cf20(&UNK_145935a28,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      *(ulonglong *)(unaff_RBP + -0x16) = unaff_RBX;
    }
  }
  if (in_stack_00000050 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000050 + -0x18);
    lVar11 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar11 == 1) {
      FUN_144d5e390(in_stack_00000050 + -0x18,0);
    }
  }
  if (in_stack_00000060 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000060 + -0x18);
    lVar11 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar11 == 1) {
      FUN_144d5e390(in_stack_00000060 + -0x18,0);
    }
  }
  if (in_stack_00000070 != 0) {
    LOCK();
    plVar1 = (longlong *)(in_stack_00000070 + -0x18);
    lVar11 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar11 == 1) {
      FUN_144d5e390(in_stack_00000070 + -0x18,0);
    }
  }
  if (*(longlong *)(unaff_RBP + -0x20) != 0) {
    LOCK();
    plVar1 = (longlong *)(*(longlong *)(unaff_RBP + -0x20) + -0x18);
    lVar11 = *plVar1;
    *plVar1 = *plVar1 + unaff_R13;
    UNLOCK();
    if (lVar11 == 1) {
      lVar11 = *(longlong *)(unaff_RBP + -0x20);
      *(ulonglong *)(unaff_RBP + -0x20) = unaff_RBX;
      FUN_144d5e390(lVar11 + -0x18,0);
      if (*(ulonglong *)(unaff_RBP + -0x20) != unaff_RBX) {
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      *(ulonglong *)(unaff_RBP + -0x20) = unaff_RBX;
    }
  }
  func_0x000144e66510(unaff_RBP + -0x1e);
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x1c) ^ (ulonglong)&uStack0000000000000000);
  return;
}


