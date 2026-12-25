
void FUN_1418609f0(undefined8 param_1,undefined8 param_2,longlong *param_3,uint param_4,
                  undefined4 *param_5,longlong param_6)

{
  code *pcVar1;
  int iVar2;
  undefined8 uVar3;
  longlong lVar4;
  longlong lVar5;
  int iVar6;
  int iVar7;
  undefined1 uStack_78;
  longlong lStack_70;
  longlong lStack_68;
  longlong lStack_60;
  longlong lStack_58;
  longlong lStack_50;
  undefined8 uStack_48;
  
  if (5 < param_4) {
    *param_5 = 3;
    param_5[2] = 5;
    return;
  }
  lVar4 = *(longlong *)(param_6 + 8);
  uVar3 = 0;
  iVar6 = 0;
  iVar7 = 5 - param_4;
  if (lVar4 != 0) {
    iVar6 = (int)*(undefined8 *)(lVar4 + -8);
  }
  if (iVar6 < iVar7) {
    *param_5 = 4;
    param_5[2] = 5;
    return;
  }
  uStack_48 = param_2;
  if ((int)param_4 < 1) {
    iVar2 = (iVar6 - param_4) - iVar7;
    lVar5 = (longlong)iVar2;
    if (iVar2 < 0) {
      if (lVar4 == 0) goto code_r0x000141860bb5;
    }
    else {
      if (lVar4 == 0) {
code_r0x000141860bb5:
        uVar3 = 0;
        goto code_r0x000141860b22;
      }
      if (lVar5 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_70 = lVar4 + lVar5 * 0x18;
        goto code_r0x000141860b88;
      }
    }
    uVar3 = *(undefined8 *)(lVar4 + -8);
code_r0x000141860b22:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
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
        if (4 < (int)param_4) {
          lStack_50 = param_3[4];
          goto code_r0x000141860dbd;
        }
code_r0x000141860d4b:
        iVar6 = ((iVar6 - param_4) - iVar7) + 4;
        lVar5 = (longlong)iVar6;
        if (-1 < iVar6) {
          if (lVar4 == 0) goto code_r0x000141860d6c;
          if (lVar5 < *(longlong *)(lVar4 + -8)) {
            lStack_50 = *(longlong *)(param_6 + 8) + lVar5 * 0x18;
code_r0x000141860dbd:
            FUN_1418614a0(param_1,param_2,&lStack_70,param_5,uStack_78);
            return;
          }
        }
        if (lVar4 != 0) {
          uVar3 = *(undefined8 *)(lVar4 + -8);
        }
code_r0x000141860d6c:
        FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                      &UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
code_r0x000141860cb5:
      iVar2 = ((iVar6 - param_4) - iVar7) + 3;
      lVar5 = (longlong)iVar2;
      if (iVar2 < 0) {
code_r0x000141860ccf:
        if (lVar4 != 0) {
          uVar3 = *(undefined8 *)(lVar4 + -8);
          goto code_r0x000141860cdd;
        }
      }
      else if (lVar4 != 0) {
        if (lVar5 < *(longlong *)(lVar4 + -8)) {
          lVar4 = *(longlong *)(param_6 + 8);
          lStack_58 = lVar4 + lVar5 * 0x18;
          goto code_r0x000141860d4b;
        }
        goto code_r0x000141860ccf;
      }
      uVar3 = 0;
code_r0x000141860cdd:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
code_r0x000141860c27:
    iVar2 = ((iVar6 - param_4) - iVar7) + 2;
    lVar5 = (longlong)iVar2;
    if (iVar2 < 0) {
code_r0x000141860c41:
      if (lVar4 != 0) {
        uVar3 = *(undefined8 *)(lVar4 + -8);
        goto code_r0x000141860c4f;
      }
    }
    else if (lVar4 != 0) {
      if (lVar5 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_60 = lVar4 + lVar5 * 0x18;
        goto code_r0x000141860cb5;
      }
      goto code_r0x000141860c41;
    }
    uVar3 = 0;
code_r0x000141860c4f:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
code_r0x000141860b88:
  iVar2 = ((iVar6 - param_4) - iVar7) + 1;
  lVar5 = (longlong)iVar2;
  if (iVar2 < 0) {
code_r0x000141860ba2:
    if (lVar4 != 0) {
      uVar3 = *(undefined8 *)(lVar4 + -8);
      goto code_r0x000141860bc1;
    }
  }
  else if (lVar4 != 0) {
    if (lVar5 < *(longlong *)(lVar4 + -8)) {
      lVar4 = *(longlong *)(param_6 + 8);
      lStack_68 = lVar4 + lVar5 * 0x18;
      goto code_r0x000141860c27;
    }
    goto code_r0x000141860ba2;
  }
  uVar3 = 0;
code_r0x000141860bc1:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


