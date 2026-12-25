
void FUN_141843f79(void)

{
  code *pcVar1;
  longlong lVar2;
  longlong lVar3;
  longlong *plVar4;
  longlong unaff_RBX;
  undefined8 unaff_RBP;
  longlong unaff_RSI;
  longlong unaff_R13;
  longlong unaff_R14;
  longlong unaff_R15;
  
  *(undefined8 *)(unaff_RBX + -0x10) = unaff_RBP;
  FUN_1458e0bf0();
  lVar3 = *(longlong *)(unaff_R15 + 8);
  lVar2 = unaff_R13;
  if (lVar3 != 0) {
    lVar2 = *(longlong *)(lVar3 + -8);
  }
  FUN_1458e0bf0(unaff_R14 * 0xc + unaff_RBX,lVar3 + unaff_R14 * 0xc,(lVar2 - unaff_R14) * 0xc);
  if (*(longlong *)(unaff_R15 + 8) == 0) {
    lVar3 = unaff_R13;
  }
  else {
    lVar3 = *(longlong *)(*(longlong *)(unaff_R15 + 8) + -8);
  }
  *(longlong *)(unaff_RBX + -8) = lVar3;
  lVar3 = *(longlong *)(unaff_R15 + 8);
  *(longlong *)(unaff_R15 + 8) = unaff_RBX;
  if (lVar3 != 0) {
    plVar4 = (longlong *)(lVar3 + -0x18);
    LOCK();
    lVar3 = *plVar4;
    *plVar4 = *plVar4 + -1;
    UNLOCK();
    if (lVar3 == 1) {
      FUN_144d5e390(plVar4,0);
    }
  }
  if ((int)unaff_R13 == 0) {
    FUN_1458e0bf0(*(undefined8 *)(unaff_R15 + 8),*(undefined8 *)(unaff_RSI + 0xd388),
                  (ulonglong)*(uint *)(unaff_RSI + 0xd380) * 0xc);
    return;
  }
  FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


