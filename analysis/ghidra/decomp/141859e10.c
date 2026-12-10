
undefined4 * FUN_141859e10(undefined8 param_1,undefined4 *param_2,int param_3)

{
  longlong *plVar1;
  undefined8 uVar2;
  longlong lVar3;
  int aiStackX_18 [2];
  longlong lStackX_20;
  longlong lStack_88;
  undefined4 auStack_80 [2];
  undefined8 uStack_78;
  undefined8 uStack_70;
  undefined4 uStack_68;
  undefined8 uStack_60;
  undefined4 uStack_58;
  undefined1 auStack_50 [56];
  
  if ((param_3 < 0) || (4 < param_3)) {
    lStackX_20 = 0;
    lVar3 = FUN_140552c80();
    if (*(longlong *)(lVar3 + 0x18) == 0) {
      lVar3 = 0x149551cc8;
    }
    else {
      lVar3 = *(longlong *)(lVar3 + 0x18) + 8;
    }
    lStack_88 = 0;
    FUN_14009c250(param_2,0x18,&lStack_88,0x11,lVar3,6,&lStackX_20);
    if (lStack_88 != 0) {
      plVar1 = (longlong *)(lStack_88 + -0x18);
      LOCK();
      lVar3 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar3 == 1) {
        FUN_144d5e390(plVar1,0);
      }
    }
    if (lStackX_20 != 0) {
      FUN_144d88270(&lStackX_20);
    }
  }
  else {
    uStack_58 = 6;
    auStack_80[0] = 0;
    uStack_68 = 0;
    uStack_60 = 0;
    aiStackX_18[0] = 0;
    uStack_78 = 0;
    uStack_70 = 0;
    FUN_140296ab0(param_3,aiStackX_18,auStack_80);
    FUN_140f1d140(param_3,aiStackX_18,auStack_80);
    FUN_14020d890(param_3,aiStackX_18,auStack_80);
    FUN_14029da50(param_3,aiStackX_18,auStack_80);
    if (param_3 == aiStackX_18[0]) {
      uVar2 = FUN_1401dca10(auStack_50);
      FUN_1400cb8c0(auStack_80,uVar2);
      FUN_14009d2c0(auStack_50);
    }
    *param_2 = auStack_80[0];
    *(undefined8 *)(param_2 + 2) = uStack_78;
    *(undefined8 *)(param_2 + 4) = uStack_70;
    param_2[6] = uStack_68;
    *(undefined8 *)(param_2 + 8) = uStack_60;
    param_2[10] = uStack_58;
    uStack_78 = 0;
    uStack_70 = 0;
    uStack_60 = 0;
    FUN_14009d2c0(auStack_80);
  }
  return param_2;
}


