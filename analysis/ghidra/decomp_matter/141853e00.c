
undefined8 FUN_141853e00(undefined8 param_1,undefined8 param_2)

{
  longlong *plVar1;
  longlong lVar2;
  longlong lStackX_20;
  longlong alStack_18 [2];
  
  lStackX_20 = 0;
  lVar2 = FUN_141855de0();
  if (*(longlong *)(lVar2 + 0x18) == 0) {
    lVar2 = 0x149551cc8;
  }
  else {
    lVar2 = *(longlong *)(lVar2 + 0x18) + 8;
  }
  alStack_18[0] = 0;
  FUN_14009c250(param_2,0x18,alStack_18,0x11,lVar2,6,&lStackX_20);
  if (alStack_18[0] != 0) {
    plVar1 = (longlong *)(alStack_18[0] + -0x18);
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
  return param_2;
}


