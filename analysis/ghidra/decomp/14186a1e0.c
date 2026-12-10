
undefined4 * FUN_14186a1e0(undefined8 param_1,undefined4 *param_2,int param_3)

{
  longlong *plVar1;
  int iVar2;
  undefined8 uVar3;
  longlong lVar4;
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
  
  if ((param_3 < 0) || (3 < param_3)) {
    lStackX_20 = 0;
    lVar4 = FUN_140552c80();
    if (*(longlong *)(lVar4 + 0x18) == 0) {
      lVar4 = 0x149551cc8;
    }
    else {
      lVar4 = *(longlong *)(lVar4 + 0x18) + 8;
    }
    lStack_88 = 0;
    FUN_14009c250(param_2,0x18,&lStack_88,0x11,lVar4,6,&lStackX_20);
    if (lStack_88 != 0) {
      plVar1 = (longlong *)(lStack_88 + -0x18);
      LOCK();
      lVar4 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar4 == 1) {
        FUN_144d5e390(plVar1,0);
      }
    }
    if (lStackX_20 != 0) {
      FUN_144d88270(&lStackX_20);
    }
  }
  else {
    auStack_80[0] = 0;
    uStack_68 = 0;
    uStack_60 = 0;
    aiStackX_18[0] = 0;
    uStack_78 = 0;
    uStack_70 = 0;
    uStack_58 = 6;
    FUN_140f1d140(param_3,aiStackX_18,auStack_80);
    FUN_140f1d140(param_3,aiStackX_18,auStack_80);
    iVar2 = aiStackX_18[0];
    if (param_3 == aiStackX_18[0]) {
      uVar3 = FUN_1401ff6b0(auStack_50);
      FUN_1400cb8c0(auStack_80,uVar3);
      FUN_14009d2c0(auStack_50);
    }
    aiStackX_18[0] = iVar2 + 1;
    FUN_14029da50(param_3,aiStackX_18,auStack_80);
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


