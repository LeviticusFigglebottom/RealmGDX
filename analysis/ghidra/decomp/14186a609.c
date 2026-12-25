
void FUN_14186a609(void)

{
  longlong lVar1;
  longlong *plVar2;
  longlong lVar3;
  longlong lVar4;
  longlong lVar5;
  longlong unaff_RBP;
  undefined4 *unaff_RDI;
  bool bVar6;
  
  *(undefined8 *)(unaff_RBP + -0x39) = 0;
  *(undefined8 *)(unaff_RBP + 0x7f) = 0;
  *(undefined **)(unaff_RBP + -0x31) = &UNK_14592c57b;
  *(undefined8 *)(unaff_RBP + -0x29) = 0;
  FUN_144d66330(unaff_RBP + 0x7f,unaff_RBP + -0x31);
  lVar4 = *(longlong *)(unaff_RBP + 0x7f);
  *unaff_RDI = 0x24;
  *(undefined8 *)(unaff_RDI + 2) = 0;
  *(undefined8 *)(unaff_RDI + 4) = 0;
  unaff_RDI[6] = 0;
  *(undefined8 *)(unaff_RDI + 8) = 0;
  if (lVar4 != 0) {
    lVar5 = *(longlong *)(lVar4 + -0x18);
    do {
      if (lVar5 == 0) goto LAB_14186a671;
      lVar1 = lVar5 + 1;
      LOCK();
      lVar3 = *(longlong *)(lVar4 + -0x18);
      bVar6 = lVar5 == lVar3;
      if (bVar6) {
        *(longlong *)(lVar4 + -0x18) = lVar1;
      }
      else {
        lVar5 = lVar3;
      }
      UNLOCK();
    } while (!bVar6);
    if (lVar1 == 0) {
LAB_14186a671:
      *(undefined8 *)(unaff_RDI + 8) = 0;
    }
    else {
      *(undefined8 *)(unaff_RDI + 8) = *(undefined8 *)(unaff_RBP + 0x7f);
    }
  }
  unaff_RDI[10] = 6;
  if (unaff_RDI[6] == 0x11) {
    FUN_144d86780(unaff_RBP + -0x31,unaff_RDI + 8,0);
    if (*(longlong *)(unaff_RDI + 4) == *(longlong *)(unaff_RBP + -0x31)) {
      if (*(longlong *)(unaff_RBP + -0x31) != 0) {
        FUN_144d88270(unaff_RBP + -0x31);
      }
    }
    else {
      FUN_144d88270(unaff_RDI + 4);
      *(undefined8 *)(unaff_RDI + 4) = *(undefined8 *)(unaff_RBP + -0x31);
    }
  }
  else {
    FUN_144d86e70(unaff_RDI + 4,unaff_RBP + -0x39);
  }
  if (*(longlong *)(unaff_RBP + 0x7f) != 0) {
    LOCK();
    plVar2 = (longlong *)(*(longlong *)(unaff_RBP + 0x7f) + -0x18);
    lVar4 = *plVar2;
    *plVar2 = *plVar2 + -1;
    UNLOCK();
    if (lVar4 == 1) {
      lVar4 = *(longlong *)(unaff_RBP + 0x7f);
      *(undefined8 *)(unaff_RBP + 0x7f) = 0;
      FUN_144d5e390(lVar4 + -0x18,0);
      if (*(longlong *)(unaff_RBP + 0x7f) != 0) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      *(undefined8 *)(unaff_RBP + 0x7f) = 0;
    }
  }
  if (*(longlong *)(unaff_RBP + -0x39) != 0) {
    FUN_144d88270(unaff_RBP + -0x39);
  }
  return;
}


