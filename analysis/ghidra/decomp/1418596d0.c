
void FUN_1418596d0(undefined8 param_1,longlong *param_2,uint param_3,undefined8 param_4,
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
  
  if (5 < param_3) {
    *param_5 = 3;
    param_5[2] = 5;
    return;
  }
  lVar4 = *(longlong *)(param_6 + 8);
  uVar3 = 0;
  iVar6 = 0;
  iVar7 = 5 - param_3;
  if (lVar4 != 0) {
    iVar6 = (int)*(undefined8 *)(lVar4 + -8);
  }
  if (iVar6 < iVar7) {
    *param_5 = 4;
    param_5[2] = 5;
    return;
  }
  uStack_48 = param_4;
  if ((int)param_3 < 1) {
    iVar2 = (iVar6 - param_3) - iVar7;
    lVar5 = (longlong)iVar2;
    if (iVar2 < 0) {
      if (lVar4 == 0) goto code_r0x000141859898;
    }
    else {
      if (lVar4 == 0) {
code_r0x000141859898:
        uVar3 = 0;
        goto code_r0x000141859805;
      }
      if (lVar5 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_70 = lVar4 + lVar5 * 0x18;
        goto code_r0x00014185986b;
      }
    }
    uVar3 = *(undefined8 *)(lVar4 + -8);
code_r0x000141859805:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  lStack_70 = *param_2;
  if (1 < (int)param_3) {
    lStack_68 = param_2[1];
    if (2 < (int)param_3) {
      lStack_60 = param_2[2];
      if (3 < (int)param_3) {
        lStack_58 = param_2[3];
        if (4 < (int)param_3) {
          lStack_50 = param_2[4];
          goto code_r0x000141859aa0;
        }
code_r0x000141859a2e:
        iVar6 = ((iVar6 - param_3) - iVar7) + 4;
        lVar5 = (longlong)iVar6;
        if (-1 < iVar6) {
          if (lVar4 == 0) goto code_r0x000141859a4f;
          if (lVar5 < *(longlong *)(lVar4 + -8)) {
            lStack_50 = *(longlong *)(param_6 + 8) + lVar5 * 0x18;
code_r0x000141859aa0:
            FUN_141859490(param_1,&lStack_70,param_4,param_5,uStack_78);
            return;
          }
        }
        if (lVar4 != 0) {
          uVar3 = *(undefined8 *)(lVar4 + -8);
        }
code_r0x000141859a4f:
        FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                      &UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
code_r0x000141859998:
      iVar2 = ((iVar6 - param_3) - iVar7) + 3;
      lVar5 = (longlong)iVar2;
      if (iVar2 < 0) {
code_r0x0001418599b2:
        if (lVar4 != 0) {
          uVar3 = *(undefined8 *)(lVar4 + -8);
          goto code_r0x0001418599c0;
        }
      }
      else if (lVar4 != 0) {
        if (lVar5 < *(longlong *)(lVar4 + -8)) {
          lVar4 = *(longlong *)(param_6 + 8);
          lStack_58 = lVar4 + lVar5 * 0x18;
          goto code_r0x000141859a2e;
        }
        goto code_r0x0001418599b2;
      }
      uVar3 = 0;
code_r0x0001418599c0:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
code_r0x00014185990a:
    iVar2 = ((iVar6 - param_3) - iVar7) + 2;
    lVar5 = (longlong)iVar2;
    if (iVar2 < 0) {
code_r0x000141859924:
      if (lVar4 != 0) {
        uVar3 = *(undefined8 *)(lVar4 + -8);
        goto code_r0x000141859932;
      }
    }
    else if (lVar4 != 0) {
      if (lVar5 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_60 = lVar4 + lVar5 * 0x18;
        goto code_r0x000141859998;
      }
      goto code_r0x000141859924;
    }
    uVar3 = 0;
code_r0x000141859932:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
code_r0x00014185986b:
  iVar2 = ((iVar6 - param_3) - iVar7) + 1;
  lVar5 = (longlong)iVar2;
  if (iVar2 < 0) {
code_r0x000141859885:
    if (lVar4 != 0) {
      uVar3 = *(undefined8 *)(lVar4 + -8);
      goto code_r0x0001418598a4;
    }
  }
  else if (lVar4 != 0) {
    if (lVar5 < *(longlong *)(lVar4 + -8)) {
      lVar4 = *(longlong *)(param_6 + 8);
      lStack_68 = lVar4 + lVar5 * 0x18;
      goto code_r0x00014185990a;
    }
    goto code_r0x000141859885;
  }
  uVar3 = 0;
code_r0x0001418598a4:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


