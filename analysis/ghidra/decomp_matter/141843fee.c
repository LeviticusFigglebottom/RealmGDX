
void FUN_141843fee(longlong param_1)

{
  longlong lVar1;
  code *pcVar2;
  longlong *plVar3;
  longlong unaff_RSI;
  int unaff_R13D;
  longlong unaff_R15;
  
  plVar3 = (longlong *)(param_1 + -0x18);
  LOCK();
  lVar1 = *plVar3;
  *plVar3 = *plVar3 + -1;
  UNLOCK();
  if (lVar1 == 1) {
    FUN_144d5e390(plVar3,0);
  }
  if (unaff_R13D == 0) {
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


