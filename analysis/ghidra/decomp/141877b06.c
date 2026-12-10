
void FUN_141877b06(undefined8 param_1,longlong param_2,undefined8 param_3,int param_4)

{
  code *pcVar1;
  int in_EAX;
  int iVar2;
  int iVar3;
  undefined8 uVar4;
  longlong unaff_RBP;
  undefined4 *in_stack_000000b8;
  
  uVar4 = 0;
  iVar3 = 0;
  if (param_2 != 0) {
    iVar3 = (int)*(undefined8 *)(param_2 + -8);
  }
  if (iVar3 < in_EAX - param_4) {
    *in_stack_000000b8 = 4;
    in_stack_000000b8[2] = 2;
    return;
  }
  if (0 < param_4) {
    if (1 < param_4) goto LAB_141877c78;
LAB_141877c09:
    iVar3 = iVar3 + -1;
    if (-1 < iVar3) {
      if (param_2 == 0) goto LAB_141877c27;
      if ((longlong)iVar3 < *(longlong *)(param_2 + -8)) {
LAB_141877c78:
        FUN_141877cf0();
        return;
      }
    }
    if (param_2 != 0) {
      uVar4 = *(undefined8 *)(param_2 + -8);
    }
LAB_141877c27:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar3,uVar4);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  iVar2 = iVar3 + -2;
  if (iVar2 < 0) {
    if (param_2 == 0) goto LAB_141877cde;
  }
  else {
    if (param_2 == 0) {
LAB_141877cde:
      uVar4 = 0;
      goto LAB_141877bb1;
    }
    if ((longlong)iVar2 < *(longlong *)(param_2 + -8)) {
      param_2 = *(longlong *)(unaff_RBP + 8);
      goto LAB_141877c09;
    }
  }
  uVar4 = *(undefined8 *)(param_2 + -8);
LAB_141877bb1:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,(longlong)iVar2,uVar4);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


