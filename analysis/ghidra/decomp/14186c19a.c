
void FUN_14186c19a(longlong param_1)

{
  longlong lVar1;
  code *pcVar2;
  longlong *plVar3;
  longlong unaff_R13;
  longlong unaff_R15;
  uint in_stack_00000040;
  longlong in_stack_00000048;
  
  plVar3 = (longlong *)(param_1 + -0x18);
  LOCK();
  lVar1 = *plVar3;
  *plVar3 = *plVar3 + -1;
  UNLOCK();
  if (lVar1 == 1) {
    FUN_144d5e390(plVar3,0);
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


