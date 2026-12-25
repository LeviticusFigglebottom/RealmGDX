
undefined4 * FUN_141853950(undefined8 param_1,undefined4 *param_2,int param_3)

{
  longlong *plVar1;
  longlong lVar2;
  longlong alStackX_10 [2];
  longlong lStackX_20;
  undefined1 auStack_38 [48];
  
  param_2[10] = 6;
  *param_2 = 0;
  *(undefined8 *)(param_2 + 2) = 0;
  *(undefined8 *)(param_2 + 4) = 0;
  param_2[6] = 0;
  *(undefined8 *)(param_2 + 8) = 0;
  if (param_3 == 0) {
    alStackX_10[0] = 0;
    lVar2 = FUN_141826ad0();
    if (*(longlong *)(lVar2 + 0x18) == 0) {
      lVar2 = 0x149551cc8;
    }
    else {
      lVar2 = *(longlong *)(lVar2 + 0x18) + 8;
    }
    lStackX_20 = 0;
    FUN_14009c250(auStack_38,0x18,&lStackX_20,0x11,lVar2,6,alStackX_10);
    if (lStackX_20 != 0) {
      plVar1 = (longlong *)(lStackX_20 + -0x18);
      LOCK();
      lVar2 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar2 == 1) {
        FUN_144d5e390(plVar1,0);
      }
    }
    if (alStackX_10[0] != 0) {
      FUN_144d88270(alStackX_10);
    }
    FUN_1400cb8c0(param_2,auStack_38);
    FUN_14009d2c0(auStack_38);
  }
  return param_2;
}


