
void FUN_14185f47c(undefined8 param_1,longlong param_2)

{
  code *pcVar1;
  undefined8 unaff_RBP;
  int unaff_ESI;
  int iVar2;
  int unaff_EDI;
  longlong unaff_R13;
  int unaff_R14D;
  
  if (unaff_EDI < 1) {
    iVar2 = (unaff_ESI - unaff_EDI) - unaff_R14D;
    if (iVar2 < 0) {
      if (param_2 == 0) goto LAB_14185f55b;
    }
    else {
      if (param_2 == 0) goto LAB_14185f55b;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f5c1;
      }
    }
    unaff_RBP = *(undefined8 *)(param_2 + -8);
LAB_14185f55b:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 2) {
LAB_14185f5c1:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R14D) + 1;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f5fa;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f660;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f5fa:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 3) {
LAB_14185f660:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R14D) + 2;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f688;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f6ee;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f688:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 4) {
LAB_14185f6ee:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R14D) + 3;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f716;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f77c;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f716:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 5) {
LAB_14185f77c:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R14D) + 4;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f7a4;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f80d;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f7a4:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 6) {
LAB_14185f80d:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R14D) + 5;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f835;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f89e;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f835:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 7) {
LAB_14185f89e:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R14D) + 6;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f8c6;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f92f;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f8c6:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (7 < unaff_EDI) goto LAB_14185f9a4;
LAB_14185f92f:
  iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R14D) + 7;
  if (-1 < iVar2) {
    if (param_2 == 0) goto LAB_14185f950;
    if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
LAB_14185f9a4:
      FUN_141861220();
      return;
    }
  }
  if (param_2 != 0) {
    unaff_RBP = *(undefined8 *)(param_2 + -8);
  }
LAB_14185f950:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


