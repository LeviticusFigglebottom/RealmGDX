
void FUN_141877b44(undefined8 param_1,longlong param_2,undefined8 param_3,int param_4)

{
  code *pcVar1;
  int iVar2;
  longlong unaff_RBP;
  undefined8 unaff_RSI;
  int unaff_EDI;
  
  if (param_4 < 1) {
    iVar2 = unaff_EDI + -2;
    if (iVar2 < 0) {
      if (param_2 == 0) goto LAB_141877bb1;
    }
    else {
      if (param_2 == 0) goto LAB_141877bb1;
      if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
        param_2 = *(longlong *)(unaff_RBP + 8);
        goto LAB_141877c09;
      }
    }
    unaff_RSI = *(undefined8 *)(param_2 + -8);
LAB_141877bb1:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RSI);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  if (1 < param_4) goto LAB_141877c78;
LAB_141877c09:
  iVar2 = unaff_EDI + -1;
  if (-1 < iVar2) {
    if (param_2 == 0) goto LAB_141877c27;
    if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
LAB_141877c78:
      FUN_141877cf0();
      return;
    }
  }
  if (param_2 != 0) {
    unaff_RSI = *(undefined8 *)(param_2 + -8);
  }
LAB_141877c27:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,unaff_RSI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


