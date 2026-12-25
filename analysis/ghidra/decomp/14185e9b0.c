
void FUN_14185e9b0(undefined8 param_1,undefined8 param_2,longlong *param_3,uint param_4,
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
  longlong lStack_48;
  undefined8 uStack_40;
  
  if (6 < param_4) {
    *param_5 = 3;
    param_5[2] = 6;
    return;
  }
  lVar4 = *(longlong *)(param_6 + 8);
  uVar3 = 0;
  iVar6 = 0;
  iVar7 = 6 - param_4;
  if (lVar4 != 0) {
    iVar6 = (int)*(undefined8 *)(lVar4 + -8);
  }
  if (iVar6 < iVar7) {
    *param_5 = 4;
    param_5[2] = 6;
    return;
  }
  uStack_40 = param_2;
  if ((int)param_4 < 1) {
    iVar2 = (iVar6 - param_4) - iVar7;
    lVar5 = (longlong)iVar2;
    if (iVar2 < 0) {
      if (lVar4 == 0) goto LAB_14185eb8d;
    }
    else {
      if (lVar4 == 0) {
LAB_14185eb8d:
        uVar3 = 0;
        goto LAB_14185eafa;
      }
      if (lVar5 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_70 = lVar4 + lVar5 * 0x18;
        goto LAB_14185eb60;
      }
    }
    uVar3 = *(undefined8 *)(lVar4 + -8);
LAB_14185eafa:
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
          if (5 < (int)param_4) {
            lStack_48 = param_3[5];
            goto LAB_14185ee1e;
          }
LAB_14185eda9:
          iVar6 = ((iVar6 - param_4) - iVar7) + 5;
          lVar5 = (longlong)iVar6;
          if (-1 < iVar6) {
            if (lVar4 == 0) goto LAB_14185edca;
            if (lVar5 < *(longlong *)(lVar4 + -8)) {
              lStack_48 = *(longlong *)(param_6 + 8) + lVar5 * 0x18;
LAB_14185ee1e:
              FUN_141860e10(param_1,param_2,&lStack_70,param_5,uStack_78);
              return;
            }
          }
          if (lVar4 != 0) {
            uVar3 = *(undefined8 *)(lVar4 + -8);
          }
LAB_14185edca:
          FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0
                        ,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar1 = (code *)swi(3);
          (*pcVar1)();
          return;
        }
LAB_14185ed1b:
        iVar2 = ((iVar6 - param_4) - iVar7) + 4;
        lVar5 = (longlong)iVar2;
        if (iVar2 < 0) {
LAB_14185ed35:
          if (lVar4 != 0) {
            uVar3 = *(undefined8 *)(lVar4 + -8);
            goto LAB_14185ed43;
          }
        }
        else if (lVar4 != 0) {
          if (lVar5 < *(longlong *)(lVar4 + -8)) {
            lVar4 = *(longlong *)(param_6 + 8);
            lStack_50 = lVar4 + lVar5 * 0x18;
            goto LAB_14185eda9;
          }
          goto LAB_14185ed35;
        }
        uVar3 = 0;
LAB_14185ed43:
        FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                      &UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
LAB_14185ec8d:
      iVar2 = ((iVar6 - param_4) - iVar7) + 3;
      lVar5 = (longlong)iVar2;
      if (iVar2 < 0) {
LAB_14185eca7:
        if (lVar4 != 0) {
          uVar3 = *(undefined8 *)(lVar4 + -8);
          goto LAB_14185ecb5;
        }
      }
      else if (lVar4 != 0) {
        if (lVar5 < *(longlong *)(lVar4 + -8)) {
          lVar4 = *(longlong *)(param_6 + 8);
          lStack_58 = lVar4 + lVar5 * 0x18;
          goto LAB_14185ed1b;
        }
        goto LAB_14185eca7;
      }
      uVar3 = 0;
LAB_14185ecb5:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
LAB_14185ebff:
    iVar2 = ((iVar6 - param_4) - iVar7) + 2;
    lVar5 = (longlong)iVar2;
    if (iVar2 < 0) {
LAB_14185ec19:
      if (lVar4 != 0) {
        uVar3 = *(undefined8 *)(lVar4 + -8);
        goto LAB_14185ec27;
      }
    }
    else if (lVar4 != 0) {
      if (lVar5 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_60 = lVar4 + lVar5 * 0x18;
        goto LAB_14185ec8d;
      }
      goto LAB_14185ec19;
    }
    uVar3 = 0;
LAB_14185ec27:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_14185eb60:
  iVar2 = ((iVar6 - param_4) - iVar7) + 1;
  lVar5 = (longlong)iVar2;
  if (iVar2 < 0) {
LAB_14185eb7a:
    if (lVar4 != 0) {
      uVar3 = *(undefined8 *)(lVar4 + -8);
      goto LAB_14185eb99;
    }
  }
  else if (lVar4 != 0) {
    if (lVar5 < *(longlong *)(lVar4 + -8)) {
      lVar4 = *(longlong *)(param_6 + 8);
      lStack_68 = lVar4 + lVar5 * 0x18;
      goto LAB_14185ebff;
    }
    goto LAB_14185eb7a;
  }
  uVar3 = 0;
LAB_14185eb99:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


