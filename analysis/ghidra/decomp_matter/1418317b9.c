
ulonglong FUN_1418317b9(undefined8 param_1,longlong param_2)

{
  longlong *plVar1;
  longlong lVar2;
  undefined8 uVar3;
  ulonglong unaff_RBX;
  longlong unaff_RBP;
  longlong unaff_RSI;
  
  if (param_2 == 0) {
    *(longlong *)(unaff_RBP + 0x38) = unaff_RSI;
  }
  else {
    *(undefined8 *)(unaff_RBP + 0x38) = *(undefined8 *)(unaff_RBP + 0x30);
  }
  *(longlong *)(unaff_RBP + 0x28) = unaff_RSI;
  *(undefined **)(unaff_RBP + -0x18) = &UNK_14619aec8;
  *(undefined8 *)(unaff_RBP + -0x10) = 0x21;
  FUN_144d66330(unaff_RBP + 0x28,unaff_RBP + -0x18);
  uVar3 = FUN_1400208e0(unaff_RBP + -0x20,unaff_RBP + 0x28,unaff_RBP + 0x38);
  FUN_144d5d230(&UNK_14619af08,&UNK_14619ae60,0xb9,&UNK_14619aef0,uVar3);
  FUN_14002df10(unaff_RBP + -0x20);
  if (*(longlong *)(unaff_RBP + 0x28) != 0) {
    LOCK();
    plVar1 = (longlong *)(*(longlong *)(unaff_RBP + 0x28) + -0x18);
    lVar2 = *plVar1;
    *plVar1 = *plVar1 + unaff_RBX;
    UNLOCK();
    if (lVar2 == 1) {
      lVar2 = *(longlong *)(unaff_RBP + 0x28);
      *(longlong *)(unaff_RBP + 0x28) = unaff_RSI;
      FUN_144d5e390(lVar2 + -0x18,0);
      if (*(longlong *)(unaff_RBP + 0x28) != unaff_RSI) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  FUN_14002df10(unaff_RBP + 0x30);
  return unaff_RBX & 0xffffffff;
}


