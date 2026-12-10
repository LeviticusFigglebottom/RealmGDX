
void FUN_141863b90(undefined8 param_1,longlong *param_2,uint param_3,undefined8 param_4,
                  undefined4 *param_5,longlong param_6)

{
  code *pcVar1;
  int iVar2;
  undefined8 uVar3;
  longlong lVar4;
  int iVar5;
  longlong lVar6;
  int iVar7;
  undefined1 uStack_68;
  longlong lStack_60;
  longlong lStack_58;
  longlong lStack_50;
  longlong lStack_48;
  undefined8 uStack_40;
  
  if (4 < param_3) {
    *param_5 = 3;
    param_5[2] = 4;
    return;
  }
  lVar4 = *(longlong *)(param_6 + 8);
  iVar7 = 4 - param_3;
  uVar3 = 0;
  iVar5 = 0;
  if (lVar4 != 0) {
    iVar5 = (int)*(undefined8 *)(lVar4 + -8);
  }
  if (iVar5 < iVar7) {
    *param_5 = 4;
    param_5[2] = 4;
    return;
  }
  uStack_40 = param_4;
  if ((int)param_3 < 1) {
    iVar2 = (iVar5 - param_3) - iVar7;
    lVar6 = (longlong)iVar2;
    if (iVar2 < 0) {
      if (lVar4 == 0) goto code_r0x000141863d3c;
    }
    else {
      if (lVar4 == 0) {
code_r0x000141863d3c:
        uVar3 = 0;
        goto code_r0x000141863caa;
      }
      if (lVar6 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_60 = lVar4 + lVar6 * 0x18;
        goto code_r0x000141863d10;
      }
    }
    uVar3 = *(undefined8 *)(lVar4 + -8);
code_r0x000141863caa:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  lStack_60 = *param_2;
  if (1 < (int)param_3) {
    lStack_58 = param_2[1];
    if (2 < (int)param_3) {
      lStack_50 = param_2[2];
      if (3 < (int)param_3) {
        lStack_48 = param_2[3];
        goto code_r0x000141863eb1;
      }
code_r0x000141863e40:
      iVar5 = ((iVar5 - param_3) - iVar7) + 3;
      lVar6 = (longlong)iVar5;
      if (-1 < iVar5) {
        if (lVar4 == 0) goto code_r0x000141863e60;
        if (lVar6 < *(longlong *)(lVar4 + -8)) {
          lStack_48 = *(longlong *)(param_6 + 8) + lVar6 * 0x18;
code_r0x000141863eb1:
          FUN_141863280(param_1,&lStack_60,param_4,param_5,uStack_68);
          return;
        }
      }
      if (lVar4 != 0) {
        uVar3 = *(undefined8 *)(lVar4 + -8);
      }
code_r0x000141863e60:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
code_r0x000141863dae:
    iVar2 = ((iVar5 - param_3) - iVar7) + 2;
    lVar6 = (longlong)iVar2;
    if (iVar2 < 0) {
code_r0x000141863dc7:
      if (lVar4 != 0) {
        uVar3 = *(undefined8 *)(lVar4 + -8);
        goto code_r0x000141863dd5;
      }
    }
    else if (lVar4 != 0) {
      if (lVar6 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_50 = lVar4 + lVar6 * 0x18;
        goto code_r0x000141863e40;
      }
      goto code_r0x000141863dc7;
    }
    uVar3 = 0;
code_r0x000141863dd5:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
code_r0x000141863d10:
  iVar2 = ((iVar5 - param_3) - iVar7) + 1;
  lVar6 = (longlong)iVar2;
  if (iVar2 < 0) {
code_r0x000141863d29:
    if (lVar4 != 0) {
      uVar3 = *(undefined8 *)(lVar4 + -8);
      goto code_r0x000141863d48;
    }
  }
  else if (lVar4 != 0) {
    if (lVar6 < *(longlong *)(lVar4 + -8)) {
      lVar4 = *(longlong *)(param_6 + 8);
      lStack_58 = lVar4 + lVar6 * 0x18;
      goto code_r0x000141863dae;
    }
    goto code_r0x000141863d29;
  }
  uVar3 = 0;
code_r0x000141863d48:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


