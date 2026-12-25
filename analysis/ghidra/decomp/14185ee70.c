
void FUN_14185ee70(undefined8 param_1,undefined8 param_2,longlong *param_3,uint param_4,
                  undefined4 *param_5,longlong param_6)

{
  code *pcVar1;
  int iVar2;
  undefined8 uVar3;
  longlong lVar4;
  longlong lVar5;
  int iVar6;
  int iVar7;
  undefined1 uStack_88;
  longlong lStack_80;
  longlong lStack_78;
  longlong lStack_70;
  longlong lStack_68;
  longlong lStack_60;
  longlong lStack_58;
  longlong lStack_50;
  undefined8 uStack_48;
  
  if (7 < param_4) {
    *param_5 = 3;
    param_5[2] = 7;
    return;
  }
  lVar4 = *(longlong *)(param_6 + 8);
  uVar3 = 0;
  iVar6 = 0;
  iVar7 = 7 - param_4;
  if (lVar4 != 0) {
    iVar6 = (int)*(undefined8 *)(lVar4 + -8);
  }
  if (iVar6 < iVar7) {
    *param_5 = 4;
    param_5[2] = 7;
    return;
  }
  uStack_48 = param_2;
  if ((int)param_4 < 1) {
    iVar2 = (iVar6 - param_4) - iVar7;
    lVar5 = (longlong)iVar2;
    if (iVar2 < 0) {
      if (lVar4 == 0) goto LAB_14185f062;
    }
    else {
      if (lVar4 == 0) {
LAB_14185f062:
        uVar3 = 0;
        goto LAB_14185efcf;
      }
      if (lVar5 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_80 = lVar4 + lVar5 * 0x18;
        goto LAB_14185f035;
      }
    }
    uVar3 = *(undefined8 *)(lVar4 + -8);
LAB_14185efcf:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  lStack_80 = *param_3;
  if (1 < (int)param_4) {
    lStack_78 = param_3[1];
    if (2 < (int)param_4) {
      lStack_70 = param_3[2];
      if (3 < (int)param_4) {
        lStack_68 = param_3[3];
        if (4 < (int)param_4) {
          lStack_60 = param_3[4];
          if (5 < (int)param_4) {
            lStack_58 = param_3[5];
            if (6 < (int)param_4) {
              lStack_50 = param_3[6];
              goto LAB_14185f384;
            }
LAB_14185f30f:
            iVar6 = ((iVar6 - param_4) - iVar7) + 6;
            lVar5 = (longlong)iVar6;
            if (-1 < iVar6) {
              if (lVar4 == 0) goto LAB_14185f330;
              if (lVar5 < *(longlong *)(lVar4 + -8)) {
                lStack_50 = *(longlong *)(param_6 + 8) + lVar5 * 0x18;
LAB_14185f384:
                FUN_141860ff0(param_1,param_2,&lStack_80,param_5,uStack_88);
                return;
              }
            }
            if (lVar4 != 0) {
              uVar3 = *(undefined8 *)(lVar4 + -8);
            }
LAB_14185f330:
            FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,
                          &UNK_14592f1f0,&UNK_14592c57b,0,1);
            FUN_144d5cf00();
            pcVar1 = (code *)swi(3);
            (*pcVar1)();
            return;
          }
LAB_14185f27e:
          iVar2 = ((iVar6 - param_4) - iVar7) + 5;
          lVar5 = (longlong)iVar2;
          if (iVar2 < 0) {
LAB_14185f298:
            if (lVar4 != 0) {
              uVar3 = *(undefined8 *)(lVar4 + -8);
              goto LAB_14185f2a6;
            }
          }
          else if (lVar4 != 0) {
            if (lVar5 < *(longlong *)(lVar4 + -8)) {
              lVar4 = *(longlong *)(param_6 + 8);
              lStack_58 = lVar4 + lVar5 * 0x18;
              goto LAB_14185f30f;
            }
            goto LAB_14185f298;
          }
          uVar3 = 0;
LAB_14185f2a6:
          FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0
                        ,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar1 = (code *)swi(3);
          (*pcVar1)();
          return;
        }
LAB_14185f1f0:
        iVar2 = ((iVar6 - param_4) - iVar7) + 4;
        lVar5 = (longlong)iVar2;
        if (iVar2 < 0) {
LAB_14185f20a:
          if (lVar4 != 0) {
            uVar3 = *(undefined8 *)(lVar4 + -8);
            goto LAB_14185f218;
          }
        }
        else if (lVar4 != 0) {
          if (lVar5 < *(longlong *)(lVar4 + -8)) {
            lVar4 = *(longlong *)(param_6 + 8);
            lStack_60 = lVar4 + lVar5 * 0x18;
            goto LAB_14185f27e;
          }
          goto LAB_14185f20a;
        }
        uVar3 = 0;
LAB_14185f218:
        FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                      &UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
LAB_14185f162:
      iVar2 = ((iVar6 - param_4) - iVar7) + 3;
      lVar5 = (longlong)iVar2;
      if (iVar2 < 0) {
LAB_14185f17c:
        if (lVar4 != 0) {
          uVar3 = *(undefined8 *)(lVar4 + -8);
          goto LAB_14185f18a;
        }
      }
      else if (lVar4 != 0) {
        if (lVar5 < *(longlong *)(lVar4 + -8)) {
          lVar4 = *(longlong *)(param_6 + 8);
          lStack_68 = lVar4 + lVar5 * 0x18;
          goto LAB_14185f1f0;
        }
        goto LAB_14185f17c;
      }
      uVar3 = 0;
LAB_14185f18a:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
LAB_14185f0d4:
    iVar2 = ((iVar6 - param_4) - iVar7) + 2;
    lVar5 = (longlong)iVar2;
    if (iVar2 < 0) {
LAB_14185f0ee:
      if (lVar4 != 0) {
        uVar3 = *(undefined8 *)(lVar4 + -8);
        goto LAB_14185f0fc;
      }
    }
    else if (lVar4 != 0) {
      if (lVar5 < *(longlong *)(lVar4 + -8)) {
        lVar4 = *(longlong *)(param_6 + 8);
        lStack_70 = lVar4 + lVar5 * 0x18;
        goto LAB_14185f162;
      }
      goto LAB_14185f0ee;
    }
    uVar3 = 0;
LAB_14185f0fc:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_14185f035:
  iVar2 = ((iVar6 - param_4) - iVar7) + 1;
  lVar5 = (longlong)iVar2;
  if (iVar2 < 0) {
LAB_14185f04f:
    if (lVar4 != 0) {
      uVar3 = *(undefined8 *)(lVar4 + -8);
      goto LAB_14185f06e;
    }
  }
  else if (lVar4 != 0) {
    if (lVar5 < *(longlong *)(lVar4 + -8)) {
      lVar4 = *(longlong *)(param_6 + 8);
      lStack_78 = lVar4 + lVar5 * 0x18;
      goto LAB_14185f0d4;
    }
    goto LAB_14185f04f;
  }
  uVar3 = 0;
LAB_14185f06e:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


