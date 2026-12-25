
void FUN_141871d3f(void)

{
  longlong lVar1;
  code *pcVar2;
  longlong in_RAX;
  longlong lVar3;
  longlong *plVar4;
  longlong unaff_RSI;
  longlong lVar5;
  longlong unaff_R12;
  longlong unaff_R14;
  longlong unaff_R15;
  
  lVar1 = in_RAX + 0x18;
  FUN_1458e0bf0(lVar1);
  lVar3 = *(longlong *)(unaff_R15 + 8);
  lVar5 = unaff_R12;
  if (lVar3 != 0) {
    lVar5 = *(longlong *)(lVar3 + -8);
  }
  FUN_1458e0bf0(lVar1 + unaff_RSI,lVar3 + unaff_RSI,lVar5 - unaff_RSI);
  if (*(longlong *)(unaff_R15 + 8) == 0) {
    lVar3 = unaff_R12;
  }
  else {
    lVar3 = *(longlong *)(*(longlong *)(unaff_R15 + 8) + -8);
  }
  *(longlong *)(in_RAX + 0x10) = lVar3;
  lVar3 = *(longlong *)(unaff_R15 + 8);
  *(longlong *)(unaff_R15 + 8) = lVar1;
  if (lVar3 != 0) {
    plVar4 = (longlong *)(lVar3 + -0x18);
    LOCK();
    lVar1 = *plVar4;
    *plVar4 = *plVar4 + -1;
    UNLOCK();
    if (lVar1 == 1) {
      FUN_144d5e390(plVar4,0);
    }
  }
  if ((int)unaff_R12 == 0) {
    FUN_1458e0bf0(*(undefined8 *)(unaff_R15 + 8),*(undefined8 *)(unaff_R14 + 0x168),
                  *(undefined4 *)(unaff_R14 + 0x160));
    return;
  }
  FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  (*pcVar2)();
  return;
}


