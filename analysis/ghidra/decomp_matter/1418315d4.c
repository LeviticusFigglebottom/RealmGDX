
undefined4 FUN_1418315d4(undefined8 param_1,undefined8 param_2,undefined8 param_3)

{
  longlong lVar1;
  longlong *plVar2;
  longlong lVar3;
  longlong lVar4;
  char cVar5;
  int iVar6;
  longlong lVar7;
  undefined8 uVar8;
  undefined4 *puVar9;
  undefined4 uVar10;
  longlong unaff_RBP;
  longlong unaff_RDI;
  bool bVar11;
  
  FUN_144db7260(param_3);
  lVar4 = *(longlong *)(unaff_RBP + 0x30);
  iVar6 = 0;
  if (lVar4 != 0) {
    iVar6 = (int)*(undefined8 *)(lVar4 + -8);
  }
  uVar10 = 0xffffffff;
  if (iVar6 != 0) {
    if (lVar4 == 0) {
      iVar6 = 0;
    }
    else {
      iVar6 = (int)*(undefined8 *)(lVar4 + -8);
    }
    if ((iVar6 != 1) && (cVar5 = FUN_144d62fe0(unaff_RBP + 0x30,&UNK_145da1354), cVar5 == '\0')) {
      *(undefined4 *)(unaff_RBP + 0x28) = 0;
      if ((*(longlong *)(unaff_RDI + 0xd180) != 0) && (*(int *)(unaff_RDI + 0xd1a4) != 0)) {
        iVar6 = func_0x000144d6d2f0(unaff_RBP + 0x30);
        if (iVar6 == 0) {
          iVar6 = 1;
        }
        cVar5 = FUN_14002b480(unaff_RDI + 0xd180,unaff_RBP + 0x30,iVar6,unaff_RBP + 0x28);
        if ((cVar5 != '\0') &&
           (puVar9 = (undefined4 *)
                     (*(longlong *)
                       (*(longlong *)(unaff_RDI + 0xd180) +
                       (ulonglong)*(uint *)(unaff_RBP + 0x28) * 8) + 0x18),
           puVar9 != (undefined4 *)0x0)) {
          uVar10 = *puVar9;
          goto LAB_14183179e;
        }
      }
      lVar4 = *(longlong *)(unaff_RBP + 0x30);
      *(undefined8 *)(unaff_RBP + 0x38) = 0;
      if (lVar4 != 0) {
        lVar7 = *(longlong *)(lVar4 + -0x18);
        do {
          if (lVar7 == 0) goto LAB_1418316c5;
          lVar1 = lVar7 + 1;
          LOCK();
          lVar3 = *(longlong *)(lVar4 + -0x18);
          bVar11 = lVar7 == lVar3;
          if (bVar11) {
            *(longlong *)(lVar4 + -0x18) = lVar1;
          }
          else {
            lVar7 = lVar3;
          }
          UNLOCK();
        } while (!bVar11);
        if (lVar1 == 0) {
LAB_1418316c5:
          *(undefined8 *)(unaff_RBP + 0x38) = 0;
        }
        else {
          *(undefined8 *)(unaff_RBP + 0x38) = *(undefined8 *)(unaff_RBP + 0x30);
        }
      }
      *(undefined8 *)(unaff_RBP + 0x28) = 0;
      *(undefined **)(unaff_RBP + -0x18) = &UNK_14619aec8;
      *(undefined8 *)(unaff_RBP + -0x10) = 0x21;
      FUN_144d66330(unaff_RBP + 0x28,unaff_RBP + -0x18);
      uVar8 = FUN_1400208e0(unaff_RBP + -0x20,unaff_RBP + 0x28,unaff_RBP + 0x38);
      FUN_144d5d230(&UNK_14619af08,&UNK_14619ae60,0xb9,&UNK_14619aef0,uVar8);
      FUN_14002df10(unaff_RBP + -0x20);
      if (*(longlong *)(unaff_RBP + 0x28) != 0) {
        LOCK();
        plVar2 = (longlong *)(*(longlong *)(unaff_RBP + 0x28) + -0x18);
        lVar4 = *plVar2;
        *plVar2 = *plVar2 + -1;
        UNLOCK();
        if (lVar4 == 1) {
          lVar4 = *(longlong *)(unaff_RBP + 0x28);
          *(undefined8 *)(unaff_RBP + 0x28) = 0;
          FUN_144d5e390(lVar4 + -0x18,0);
          if (*(longlong *)(unaff_RBP + 0x28) != 0) {
            FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
          }
        }
      }
    }
  }
LAB_14183179e:
  FUN_14002df10(unaff_RBP + 0x30);
  return uVar10;
}


