
void FUN_141843fcf(void)

{
  longlong lVar1;
  code *pcVar2;
  longlong *plVar3;
  longlong unaff_RBX;
  longlong unaff_RSI;
  undefined8 unaff_R13;
  longlong unaff_R15;
  
  *(undefined8 *)(unaff_RBX + -8) = unaff_R13;
  lVar1 = *(longlong *)(unaff_R15 + 8);
  *(longlong *)(unaff_R15 + 8) = unaff_RBX;
  if (lVar1 != 0) {
    plVar3 = (longlong *)(lVar1 + -0x18);
    LOCK();
    lVar1 = *plVar3;
    *plVar3 = *plVar3 + -1;
    UNLOCK();
    if (lVar1 == 1) {
      FUN_144d5e390(plVar3,0);
    }
  }
  if ((int)unaff_R13 == 0) {
    FUN_1458e0bf0(*(undefined8 *)(unaff_R15 + 8),*(undefined8 *)(unaff_RSI + 0xd388),
                  (ulonglong)*(uint *)(unaff_RSI + 0xd380) * 0xc);
    return;
  }
  FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  (*pcVar2)();
  return;
}


