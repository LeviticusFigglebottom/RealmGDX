
void FUN_141877ac0(undefined8 param_1,undefined8 param_2,longlong *param_3,uint param_4,
                  undefined8 param_5,undefined4 *param_6,longlong param_7)

{
  code *pcVar1;
  undefined8 uVar2;
  longlong lVar3;
  longlong lVar4;
  int iVar5;
  undefined1 uStackX_20;
  longlong lStack_38;
  longlong lStack_30;
  
  if (2 < param_4) {
    *param_6 = 3;
    param_6[2] = 2;
    return;
  }
  lVar3 = *(longlong *)(param_7 + 8);
  uVar2 = 0;
  iVar5 = 0;
  if (lVar3 != 0) {
    iVar5 = (int)*(undefined8 *)(lVar3 + -8);
  }
  if (iVar5 < (int)(2 - param_4)) {
    *param_6 = 4;
    param_6[2] = 2;
    return;
  }
  if (0 < (int)param_4) {
    lStack_38 = *param_3;
    if (1 < (int)param_4) {
      lStack_30 = param_3[1];
      goto LAB_141877c78;
    }
LAB_141877c09:
    lVar4 = (longlong)(iVar5 + -1);
    if (-1 < iVar5 + -1) {
      if (lVar3 == 0) goto LAB_141877c27;
      if (lVar4 < *(longlong *)(lVar3 + -8)) {
        lStack_30 = *(longlong *)(param_7 + 8) + lVar4 * 0x18;
LAB_141877c78:
        FUN_141877cf0(param_1,param_2,&lStack_38,param_5,param_6,uStackX_20);
        return;
      }
    }
    if (lVar3 != 0) {
      uVar2 = *(undefined8 *)(lVar3 + -8);
    }
LAB_141877c27:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar4,uVar2,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  lVar4 = (longlong)(iVar5 + -2);
  if (iVar5 + -2 < 0) {
    if (lVar3 == 0) goto LAB_141877cde;
  }
  else {
    if (lVar3 == 0) {
LAB_141877cde:
      uVar2 = 0;
      goto LAB_141877bb1;
    }
    if (lVar4 < *(longlong *)(lVar3 + -8)) {
      lVar3 = *(longlong *)(param_7 + 8);
      lStack_38 = lVar3 + lVar4 * 0x18;
      goto LAB_141877c09;
    }
  }
  uVar2 = *(undefined8 *)(lVar3 + -8);
LAB_141877bb1:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar4,uVar2,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


