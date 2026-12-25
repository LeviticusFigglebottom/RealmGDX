
void FUN_1418443ce(void)

{
  code *pcVar1;
  int iVar2;
  int iVar3;
  int *piVar4;
  int iVar5;
  longlong unaff_RBP;
  longlong unaff_RSI;
  uint uVar6;
  int iVar7;
  int unaff_R13D;
  int iVar8;
  undefined1 uStack0000000000000000;
  
  do {
    iVar7 = 0;
    if (0 < *(int *)(unaff_RSI + 0x164)) {
      do {
        iVar5 = *(int *)(unaff_RSI + 0x15c);
        iVar8 = 0;
        if (0 < iVar5) {
          do {
            uVar6 = (unaff_R13D * *(int *)(unaff_RSI + 0x164) + iVar7) * iVar5 + iVar8;
            if ((uVar6 < *(uint *)(unaff_RSI + 0xd300)) &&
               (*(char *)((ulonglong)uVar6 + *(longlong *)(unaff_RSI + 0xd308)) != '\0')) {
              FUN_144d88c40(unaff_RBP + -0x49);
              *(int *)(unaff_RBP + -0x41) = iVar8;
              *(int *)(unaff_RBP + -0x3d) = unaff_R13D;
              *(int *)(unaff_RBP + -0x39) = iVar7;
              func_0x000144db3130(unaff_RBP + -0x11,unaff_RBP + -0x41);
              FUN_144db4a10(unaff_RBP + -0x29,&UNK_14619b554);
              piVar4 = (int *)FUN_144d89320(unaff_RBP + -0x49,unaff_RBP + -0x29);
              if (piVar4 != (int *)(unaff_RBP + -0x11)) {
                if ((&UNK_14592c548)[*piVar4] != '\0') {
                  FUN_144db7760();
                }
                *piVar4 = 0;
                *piVar4 = *(int *)(unaff_RBP + -0x11);
                iVar5 = *(int *)(unaff_RBP + -5);
                iVar2 = *(int *)(unaff_RBP + -1);
                iVar3 = *(int *)(unaff_RBP + 3);
                piVar4[2] = *(int *)(unaff_RBP + -9);
                piVar4[3] = iVar5;
                piVar4[4] = iVar2;
                piVar4[5] = iVar3;
                *(undefined4 *)(unaff_RBP + -0x11) = 0;
              }
              if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x29)] != '\0') {
                FUN_144db7760(unaff_RBP + -0x29);
              }
              if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x11)] != '\0') {
                FUN_144db7760(unaff_RBP + -0x11);
              }
              if (*(uint *)(unaff_RSI + 0xd300) <= uVar6) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar6,*(uint *)(unaff_RSI + 0xd300)
                             );
                FUN_144d5cf00();
                pcVar1 = (code *)swi(3);
                (*pcVar1)();
                return;
              }
              func_0x000144db48d0(unaff_RBP + 7,
                                  *(byte *)((ulonglong)uVar6 + *(longlong *)(unaff_RSI + 0xd308)) -
                                  1);
              FUN_144db4a10(unaff_RBP + -0x29,&UNK_145d9eb20);
              piVar4 = (int *)FUN_144d89320(unaff_RBP + -0x49,unaff_RBP + -0x29);
              if (piVar4 != (int *)(unaff_RBP + 7)) {
                if ((&UNK_14592c548)[*piVar4] != '\0') {
                  FUN_144db7760(piVar4);
                }
                *piVar4 = 0;
                *piVar4 = *(int *)(unaff_RBP + 7);
                iVar5 = *(int *)(unaff_RBP + 0x13);
                iVar2 = *(int *)(unaff_RBP + 0x17);
                iVar3 = *(int *)(unaff_RBP + 0x1b);
                piVar4[2] = *(int *)(unaff_RBP + 0xf);
                piVar4[3] = iVar5;
                piVar4[4] = iVar2;
                piVar4[5] = iVar3;
                *(undefined4 *)(unaff_RBP + 7) = 0;
              }
              if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x29)] != '\0') {
                FUN_144db7760(unaff_RBP + -0x29);
              }
              if ((&UNK_14592c548)[*(int *)(unaff_RBP + 7)] != '\0') {
                FUN_144db7760(unaff_RBP + 7);
              }
              FUN_144db46d0(unaff_RBP + -0x29,unaff_RBP + -0x49);
              FUN_144e6c7a0(*(undefined8 *)(unaff_RBP + -0x31),unaff_RBP + -0x29);
              if ((&UNK_14592c548)[*(int *)(unaff_RBP + -0x29)] != '\0') {
                FUN_144db7760(unaff_RBP + -0x29);
              }
              func_0x000144d88d50(unaff_RBP + -0x49);
            }
            iVar5 = *(int *)(unaff_RSI + 0x15c);
            iVar8 = iVar8 + 1;
          } while (iVar8 < iVar5);
        }
        iVar7 = iVar7 + 1;
      } while (iVar7 < *(int *)(unaff_RSI + 0x164));
    }
    unaff_R13D = unaff_R13D + 1;
    if (*(int *)(unaff_RSI + 0x160) <= unaff_R13D) {
      FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x1f) ^ (ulonglong)&uStack0000000000000000);
      return;
    }
  } while( true );
}


