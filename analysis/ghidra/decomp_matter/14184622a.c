
void FUN_14184622a(void)

{
  longlong lVar1;
  code *pcVar2;
  char cVar3;
  undefined4 uVar4;
  int iVar5;
  undefined8 uVar6;
  int iVar7;
  longlong unaff_RBP;
  longlong unaff_RSI;
  uint unaff_EDI;
  char cVar8;
  int unaff_R13D;
  undefined4 *puVar9;
  uint unaff_R15D;
  undefined4 extraout_XMM0_Da;
  undefined4 extraout_XMM0_Da_00;
  undefined4 extraout_XMM0_Da_01;
  undefined4 extraout_XMM0_Da_02;
  undefined4 extraout_XMM0_Da_03;
  undefined4 extraout_XMM0_Da_04;
  undefined4 extraout_XMM0_Da_05;
  undefined4 extraout_XMM0_Da_06;
  undefined4 extraout_XMM0_Da_07;
  undefined4 extraout_XMM0_Da_08;
  undefined4 extraout_XMM0_Da_09;
  undefined4 extraout_XMM0_Da_10;
  undefined1 uStack0000000000000000;
  
  puVar9 = (undefined4 *)(unaff_RSI + 0x1ac);
  do {
    cVar8 = (char)unaff_R13D;
    if (*(uint *)(unaff_RSI + 0xd278) <= unaff_R15D) {
      FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xf2,unaff_R15D,*(uint *)(unaff_RSI + 0xd278));
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
    lVar1 = *(longlong *)(unaff_RSI + 0xd280);
    *(int *)(unaff_RBP + -0x21) = unaff_R13D;
    *(undefined8 *)(unaff_RBP + -0x19) = 0;
    *(undefined8 *)(unaff_RBP + -0x11) = 0;
    lVar1 = lVar1 + (ulonglong)unaff_R15D * 8;
    FUN_144db4a10(unaff_RBP + -9,&UNK_14619b118);
    uVar6 = FUN_144d8d890(lVar1,unaff_RBP + 0xf,unaff_RBP + -9,unaff_RBP + -0x21);
    uVar4 = FUN_141831590(extraout_XMM0_Da,uVar6);
    puVar9[-2] = uVar4;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0xf)] != cVar8) {
      FUN_144db7760(unaff_RBP + 0xf);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    *(int *)(unaff_RBP + -0x21) = unaff_R13D;
    *(undefined8 *)(unaff_RBP + -0x19) = 0;
    *(undefined8 *)(unaff_RBP + -0x11) = 0;
    FUN_144db4a10(unaff_RBP + -9,&UNK_14619b128);
    uVar6 = FUN_144d8d890(lVar1,unaff_RBP + 0xf,unaff_RBP + -9,unaff_RBP + -0x21);
    uVar4 = FUN_141831590(extraout_XMM0_Da_00,uVar6);
    *puVar9 = uVar4;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0xf)] != cVar8) {
      FUN_144db7760(unaff_RBP + 0xf);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    *(int *)(unaff_RBP + -0x21) = unaff_R13D;
    *(undefined8 *)(unaff_RBP + -0x19) = 0;
    *(undefined8 *)(unaff_RBP + -0x11) = 0;
    FUN_144db4a10(unaff_RBP + -9,&UNK_14619b138);
    uVar6 = FUN_144d8d890(lVar1,unaff_RBP + 0xf,unaff_RBP + -9,unaff_RBP + -0x21);
    uVar4 = FUN_141831590(extraout_XMM0_Da_01,uVar6);
    puVar9[2] = uVar4;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0xf)] != cVar8) {
      FUN_144db7760(unaff_RBP + 0xf);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    *(int *)(unaff_RBP + -0x21) = unaff_R13D;
    *(undefined8 *)(unaff_RBP + -0x19) = 0;
    *(undefined8 *)(unaff_RBP + -0x11) = 0;
    FUN_144db4a10(unaff_RBP + -9,&UNK_14619b148);
    uVar6 = FUN_144d8d890(lVar1,unaff_RBP + 0xf,unaff_RBP + -9,unaff_RBP + -0x21);
    uVar4 = FUN_141831590(extraout_XMM0_Da_02,uVar6);
    puVar9[4] = uVar4;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0xf)] != cVar8) {
      FUN_144db7760(unaff_RBP + 0xf);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    FUN_144db4a10(unaff_RBP + -0x21,&UNK_14619b158);
    cVar3 = FUN_144d8e330(lVar1,unaff_RBP + -0x21);
    iVar7 = unaff_R13D;
    if (cVar3 != '\0') {
      FUN_144db4a10(unaff_RBP + -9,&UNK_14619b158);
      unaff_EDI = unaff_EDI | 1;
      uVar6 = FUN_144d8a7f0(lVar1,unaff_RBP + -9);
      iVar5 = FUN_141831590(extraout_XMM0_Da_03,uVar6);
      if (0 < iVar5) {
        iVar7 = iVar5;
      }
    }
    puVar9[8] = iVar7;
    if (((unaff_EDI & 1) != 0) &&
       (unaff_EDI = unaff_EDI & 0xfffffffe, (&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8)) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    *(int *)(unaff_RBP + -0x21) = unaff_R13D;
    *(undefined8 *)(unaff_RBP + -0x19) = 0;
    *(undefined8 *)(unaff_RBP + -0x11) = 0;
    FUN_144db4a10(unaff_RBP + -9,&UNK_14619b164);
    uVar6 = FUN_144d8d890(lVar1,unaff_RBP + 0xf,unaff_RBP + -9,unaff_RBP + -0x21);
    uVar4 = FUN_141831590(extraout_XMM0_Da_04,uVar6);
    puVar9[9] = uVar4;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0xf)] != cVar8) {
      FUN_144db7760(unaff_RBP + 0xf);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    *(int *)(unaff_RBP + -0x21) = unaff_R13D;
    *(undefined8 *)(unaff_RBP + -0x19) = 0;
    *(undefined8 *)(unaff_RBP + -0x11) = 0;
    FUN_144db4a10(unaff_RBP + -9,&UNK_14619b16c);
    uVar6 = FUN_144d8d890(lVar1,unaff_RBP + 0xf,unaff_RBP + -9,unaff_RBP + -0x21);
    uVar4 = FUN_141831590(extraout_XMM0_Da_05,uVar6);
    puVar9[10] = uVar4;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0xf)] != cVar8) {
      FUN_144db7760(unaff_RBP + 0xf);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    FUN_144db4a10(unaff_RBP + -0x21,&UNK_14619b178);
    cVar3 = FUN_144d8e330(lVar1,unaff_RBP + -0x21);
    iVar7 = unaff_R13D;
    if (cVar3 != '\0') {
      FUN_144db4a10(unaff_RBP + -9,&UNK_14619b178);
      unaff_EDI = unaff_EDI | 2;
      uVar6 = FUN_144d8a7f0(lVar1,unaff_RBP + -9);
      iVar5 = FUN_141831590(extraout_XMM0_Da_06,uVar6);
      if (0 < iVar5) {
        iVar7 = iVar5;
      }
    }
    puVar9[0x11] = iVar7;
    if (((unaff_EDI & 2) != 0) &&
       (unaff_EDI = unaff_EDI & 0xfffffffd, (&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8)) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    *(int *)(unaff_RBP + -0x21) = unaff_R13D;
    *(undefined8 *)(unaff_RBP + -0x19) = 0;
    *(undefined8 *)(unaff_RBP + -0x11) = 0;
    FUN_144db4a10(unaff_RBP + -9,&UNK_14619b188);
    uVar6 = FUN_144d8d890(lVar1,unaff_RBP + 0xf,unaff_RBP + -9,unaff_RBP + -0x21);
    uVar4 = FUN_141831590(extraout_XMM0_Da_07,uVar6);
    puVar9[0x12] = uVar4;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0xf)] != cVar8) {
      FUN_144db7760(unaff_RBP + 0xf);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    *(int *)(unaff_RBP + -0x21) = unaff_R13D;
    *(undefined8 *)(unaff_RBP + -0x19) = 0;
    *(undefined8 *)(unaff_RBP + -0x11) = 0;
    FUN_144db4a10(unaff_RBP + -9,&UNK_14619b194);
    uVar6 = FUN_144d8d890(lVar1,unaff_RBP + 0xf,unaff_RBP + -9,unaff_RBP + -0x21);
    uVar4 = FUN_141831590(extraout_XMM0_Da_08,uVar6);
    puVar9[0x13] = uVar4;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0xf)] != cVar8) {
      FUN_144db7760(unaff_RBP + 0xf);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    FUN_144db4a10(unaff_RBP + -0x21,&UNK_14619b1a0);
    cVar3 = FUN_144d8e330(lVar1,unaff_RBP + -0x21);
    iVar7 = unaff_R13D;
    if (cVar3 != '\0') {
      FUN_144db4a10(unaff_RBP + -9,&UNK_14619b1a0);
      unaff_EDI = unaff_EDI | 4;
      uVar6 = FUN_144d8a7f0(lVar1,unaff_RBP + -9);
      iVar5 = FUN_141831590(extraout_XMM0_Da_09,uVar6);
      if (0 < iVar5) {
        iVar7 = iVar5;
      }
    }
    puVar9[0x1a] = iVar7;
    if (((unaff_EDI & 4) != 0) &&
       (unaff_EDI = unaff_EDI & 0xfffffffb, (&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8)) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    *(int *)(unaff_RBP + -0x21) = unaff_R13D;
    *(undefined8 *)(unaff_RBP + -0x19) = 0;
    *(undefined8 *)(unaff_RBP + -0x11) = 0;
    FUN_144db4a10(unaff_RBP + -9,&UNK_14619b1b0);
    uVar6 = FUN_144d8d890(lVar1,unaff_RBP + 0xf,unaff_RBP + -9,unaff_RBP + -0x21);
    uVar4 = FUN_141831590(extraout_XMM0_Da_10,uVar6);
    puVar9[0x17] = uVar4;
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + 0xf)] != cVar8) {
      FUN_144db7760(unaff_RBP + 0xf);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -9)] != cVar8) {
      FUN_144db7760(unaff_RBP + -9);
    }
    if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x21)] != cVar8) {
      FUN_144db7760(unaff_RBP + -0x21);
    }
    unaff_R15D = unaff_R15D + 1;
    puVar9 = puVar9 + 0x34;
  } while ((int)unaff_R15D < *(int *)(unaff_RSI + 0xd178));
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x27) ^ (ulonglong)&uStack0000000000000000);
  return;
}


