
void FUN_14186a2d9(void)

{
  longlong *plVar1;
  longlong lVar2;
  longlong unaff_RBP;
  
  *(undefined8 *)(unaff_RBP + 0x7f) = 0;
  FUN_140552c80();
  *(undefined8 *)(unaff_RBP + -0x29) = 0;
  FUN_14009c250();
  if (*(longlong *)(unaff_RBP + -0x29) != 0) {
    plVar1 = (longlong *)(*(longlong *)(unaff_RBP + -0x29) + -0x18);
    LOCK();
    lVar2 = *plVar1;
    *plVar1 = *plVar1 + -1;
    UNLOCK();
    if (lVar2 == 1) {
      FUN_144d5e390(plVar1,0);
    }
  }
  if (*(longlong *)(unaff_RBP + 0x7f) != 0) {
    FUN_144d88270(unaff_RBP + 0x7f);
  }
  return;
}


