
undefined8 FUN_14186c5bf(undefined8 param_1,undefined8 param_2,undefined8 param_3)

{
  longlong *plVar1;
  longlong lVar2;
  undefined8 uVar3;
  longlong unaff_RBP;
  undefined8 unaff_R12;
  undefined4 *unaff_R15;
  ulonglong uStack0000000000000028;
  
  uVar3 = *(undefined8 *)(unaff_RBP + 0x5f);
  uStack0000000000000028 = unaff_RBP - 0x31;
  FUN_144f59990(uVar3,*unaff_R15,param_3,0,9);
  if (*(longlong *)(unaff_RBP + -0x29) != 0) {
    LOCK();
    plVar1 = (longlong *)(*(longlong *)(unaff_RBP + -0x29) + -0x18);
    lVar2 = *plVar1;
    *plVar1 = *plVar1 + -1;
    UNLOCK();
    if (lVar2 == 1) {
      lVar2 = *(longlong *)(unaff_RBP + -0x29);
      *(undefined8 *)(unaff_RBP + -0x29) = unaff_R12;
      FUN_144d5e390(lVar2 + -0x18,0);
      if (*(longlong *)(unaff_RBP + -0x29) != 0) {
        uStack0000000000000028 = uStack0000000000000028 & 0xffffffffffffff00;
        FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  return uVar3;
}


