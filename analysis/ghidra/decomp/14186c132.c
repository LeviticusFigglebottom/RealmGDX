
void FUN_14186c132(undefined8 param_1,undefined8 param_2)

{
  longlong lVar1;
  code *pcVar2;
  longlong in_RAX;
  longlong lVar3;
  longlong lVar4;
  longlong *plVar5;
  longlong unaff_RSI;
  longlong lVar6;
  longlong unaff_R13;
  longlong unaff_R14;
  longlong unaff_R15;
  uint in_stack_00000040;
  longlong in_stack_00000048;
  
  lVar1 = in_RAX + 0x18;
  lVar6 = unaff_RSI * 4;
  FUN_1458e0bf0(lVar1,param_2,lVar6);
  lVar4 = *(longlong *)(unaff_R15 + 8);
  lVar3 = unaff_R13;
  if (lVar4 != 0) {
    lVar3 = *(longlong *)(lVar4 + -8);
  }
  FUN_1458e0bf0(lVar6 + lVar1,lVar4 + lVar6,(lVar3 - unaff_R14) * 0xc);
  if (*(longlong *)(unaff_R15 + 8) == 0) {
    lVar4 = unaff_R13;
  }
  else {
    lVar4 = *(longlong *)(*(longlong *)(unaff_R15 + 8) + -8);
  }
  *(longlong *)(in_RAX + 0x10) = lVar4;
  lVar4 = *(longlong *)(unaff_R15 + 8);
  *(longlong *)(unaff_R15 + 8) = lVar1;
  if (lVar4 != 0) {
    plVar5 = (longlong *)(lVar4 + -0x18);
    LOCK();
    lVar1 = *plVar5;
    *plVar5 = *plVar5 + -1;
    UNLOCK();
    if (lVar1 == 1) {
      FUN_144d5e390(plVar5,0);
    }
  }
  if ((int)unaff_R13 != 0) {
    FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
    FUN_144d5cf00();
    pcVar2 = (code *)swi(3);
    (*pcVar2)();
    return;
  }
  FUN_1458e0bf0(*(undefined8 *)(unaff_R15 + 8),in_stack_00000048,(ulonglong)in_stack_00000040 * 0xc)
  ;
  if (in_stack_00000048 != unaff_R13) {
    FUN_144d5e390(in_stack_00000048,0);
  }
  return;
}


