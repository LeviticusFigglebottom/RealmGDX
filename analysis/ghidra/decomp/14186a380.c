
undefined4 * FUN_14186a380(undefined8 param_1,undefined4 *param_2,int param_3)

{
  longlong *plVar1;
  longlong lVar2;
  undefined4 auStackX_18 [2];
  longlong lStackX_20;
  longlong lStack_58;
  undefined4 auStack_50 [2];
  undefined8 uStack_48;
  undefined8 uStack_40;
  undefined4 uStack_38;
  undefined8 uStack_30;
  undefined4 uStack_28;
  
  if ((param_3 < 0) || (3 < param_3)) {
    lStackX_20 = 0;
    lVar2 = FUN_140062d70();
    if (*(longlong *)(lVar2 + 0x18) == 0) {
      lVar2 = 0x149551cc8;
    }
    else {
      lVar2 = *(longlong *)(lVar2 + 0x18) + 8;
    }
    lStack_58 = 0;
    FUN_14009c250(param_2,0x18,&lStack_58,0x11,lVar2,6,&lStackX_20);
    if (lStack_58 != 0) {
      plVar1 = (longlong *)(lStack_58 + -0x18);
      LOCK();
      lVar2 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar2 == 1) {
        FUN_144d5e390(plVar1,0);
      }
    }
    if (lStackX_20 != 0) {
      FUN_144d88270(&lStackX_20);
    }
  }
  else {
    uStack_28 = 6;
    auStack_50[0] = 0;
    uStack_38 = 0;
    uStack_30 = 0;
    auStackX_18[0] = 0;
    uStack_48 = 0;
    uStack_40 = 0;
    FUN_140f1d140(param_3,auStackX_18,auStack_50);
    FUN_140f1d140(param_3,auStackX_18,auStack_50);
    FUN_140296ab0(param_3,auStackX_18,auStack_50);
    FUN_140f1d140(param_3,auStackX_18,auStack_50);
    *param_2 = auStack_50[0];
    *(undefined8 *)(param_2 + 2) = uStack_48;
    *(undefined8 *)(param_2 + 4) = uStack_40;
    param_2[6] = uStack_38;
    *(undefined8 *)(param_2 + 8) = uStack_30;
    param_2[10] = uStack_28;
    uStack_48 = 0;
    uStack_40 = 0;
    uStack_30 = 0;
    FUN_14009d2c0(auStack_50);
  }
  return param_2;
}


