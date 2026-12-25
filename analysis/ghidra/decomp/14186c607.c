
void FUN_14186c607(void)

{
  longlong *plVar1;
  longlong lVar2;
  longlong in_RAX;
  longlong unaff_RBP;
  undefined8 unaff_R12;
  
  LOCK();
  plVar1 = (longlong *)(in_RAX + -0x18);
  lVar2 = *plVar1;
  *plVar1 = *plVar1 + -1;
  UNLOCK();
  if (lVar2 == 1) {
    lVar2 = *(longlong *)(unaff_RBP + -0x29);
    *(undefined8 *)(unaff_RBP + -0x29) = unaff_R12;
    FUN_144d5e390(lVar2 + -0x18,0);
    if (*(longlong *)(unaff_RBP + -0x29) != 0) {
      FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
    }
  }
  return;
}


