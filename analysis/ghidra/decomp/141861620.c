
void FUN_141861620(undefined8 param_1,undefined8 param_2,longlong *param_3,uint param_4,
                  undefined8 param_5,undefined4 *param_6,longlong param_7)

{
  code *pcVar1;
  int iVar2;
  undefined8 uVar3;
  longlong lVar4;
  int iVar5;
  longlong lVar6;
  int iVar7;
  undefined1 uStack_78;
  longlong lStack_70;
  longlong lStack_68;
  longlong lStack_60;
  longlong lStack_58;
  undefined8 uStack_50;
  undefined8 uStack_48;
  
  uStack_48 = param_5;
  if (4 < param_4) {
    *param_6 = 3;
    param_6[2] = 4;
    return;
  }
  lVar4 = *(longlong *)(param_7 + 8);
  iVar7 = 4 - param_4;
  uVar3 = 0;
  iVar5 = 0;
  if (lVar4 != 0) {
    iVar5 = (int)*(undefined8 *)(lVar4 + -8);
  }
  if (iVar5 < iVar7) {
    *param_6 = 4;
    param_6[2] = 4;
    return;
  }
  uStack_50 = param_2;
  if ((int)param_4 < 1) {
    iVar2 = (iVar5 - param_4) - iVar7;
    lVar6 = (longlong)iVar2;
    if (iVar2 < 0) {
      if (lVar4 == 0) goto code_r0x0001418617dc;
    }
    else {
      if (lVar4 == 0) {
code_r0x0001418617dc:
        uVar3 = 0;
        goto code_r0x000141861749;
      }
      if (lVar6 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_7 + 8);
        lStack_70 = lVar4 + lVar6 * 0x18;
        goto code_r0x0001418617af;
      }
    }
    uVar3 = *(undefined8 *)(lVar4 + -8);
code_r0x000141861749:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  lStack_70 = *param_3;
  if (1 < (int)param_4) {
    lStack_68 = param_3[1];
    if (2 < (int)param_4) {
      lStack_60 = param_3[2];
      if (3 < (int)param_4) {
        lStack_58 = param_3[3];
        goto code_r0x000141861953;
      }
code_r0x0001418618e1:
      iVar5 = ((iVar5 - param_4) - iVar7) + 3;
      lVar6 = (longlong)iVar5;
      if (-1 < iVar5) {
        if (lVar4 == 0) goto code_r0x000141861902;
        if (lVar6 < *(longlong *)(lVar4 + -8)) {
          lStack_58 = *(longlong *)(param_7 + 8) + lVar6 * 0x18;
code_r0x000141861953:
          FUN_1418619a0(param_1,param_2,&lStack_70,param_5,param_6,uStack_78);
          return;
        }
      }
      if (lVar4 != 0) {
        uVar3 = *(undefined8 *)(lVar4 + -8);
      }
code_r0x000141861902:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
code_r0x00014186184e:
    iVar2 = ((iVar5 - param_4) - iVar7) + 2;
    lVar6 = (longlong)iVar2;
    if (iVar2 < 0) {
code_r0x000141861868:
      if (lVar4 != 0) {
        uVar3 = *(undefined8 *)(lVar4 + -8);
        goto code_r0x000141861876;
      }
    }
    else if (lVar4 != 0) {
      if (lVar6 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_7 + 8);
        lStack_60 = lVar4 + lVar6 * 0x18;
        goto code_r0x0001418618e1;
      }
      goto code_r0x000141861868;
    }
    uVar3 = 0;
code_r0x000141861876:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
code_r0x0001418617af:
  iVar2 = ((iVar5 - param_4) - iVar7) + 1;
  lVar6 = (longlong)iVar2;
  if (iVar2 < 0) {
code_r0x0001418617c9:
    if (lVar4 != 0) {
      uVar3 = *(undefined8 *)(lVar4 + -8);
      goto code_r0x0001418617e8;
    }
  }
  else if (lVar4 != 0) {
    if (lVar6 < *(longlong *)(lVar4 + -8)) {
      lVar4 = *(longlong *)(param_7 + 8);
      lStack_68 = lVar4 + lVar6 * 0x18;
      goto code_r0x00014186184e;
    }
    goto code_r0x0001418617c9;
  }
  uVar3 = 0;
code_r0x0001418617e8:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


