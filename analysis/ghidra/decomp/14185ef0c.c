
void FUN_14185ef0c(undefined8 param_1,longlong param_2)

{
  code *pcVar1;
  undefined8 unaff_RBP;
  int unaff_ESI;
  int iVar2;
  int unaff_EDI;
  longlong unaff_R13;
  int unaff_R15D;
  
  if (unaff_EDI < 1) {
    iVar2 = (unaff_ESI - unaff_EDI) - unaff_R15D;
    if (iVar2 < 0) {
      if (param_2 == 0) goto LAB_14185efcf;
    }
    else {
      if (param_2 == 0) goto LAB_14185efcf;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f035;
      }
    }
    unaff_RBP = *(undefined8 *)(param_2 + -8);
LAB_14185efcf:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 2) {
LAB_14185f035:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R15D) + 1;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f06e;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f0d4;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f06e:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 3) {
LAB_14185f0d4:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R15D) + 2;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f0fc;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f162;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f0fc:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 4) {
LAB_14185f162:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R15D) + 3;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f18a;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f1f0;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f18a:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 5) {
LAB_14185f1f0:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R15D) + 4;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f218;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f27e;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f218:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (unaff_EDI < 6) {
LAB_14185f27e:
    iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R15D) + 5;
    if (-1 < iVar2) {
      if (param_2 == 0) goto LAB_14185f2a6;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_R13 + 8);
        goto LAB_14185f30f;
      }
    }
    if (param_2 != 0) {
      unaff_RBP = *(undefined8 *)(param_2 + -8);
    }
LAB_14185f2a6:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (6 < unaff_EDI) goto LAB_14185f384;
LAB_14185f30f:
  iVar2 = ((unaff_ESI - unaff_EDI) - unaff_R15D) + 6;
  if (-1 < iVar2) {
    if (param_2 == 0) goto LAB_14185f330;
    if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
LAB_14185f384:
      FUN_141860ff0();
      return;
    }
  }
  if (param_2 != 0) {
    unaff_RBP = *(undefined8 *)(param_2 + -8);
  }
LAB_14185f330:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RBP);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


