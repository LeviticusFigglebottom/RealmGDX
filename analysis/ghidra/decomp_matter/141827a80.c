
void FUN_141827a80(int param_1,int *param_2,undefined8 param_3)

{
  longlong *plVar1;
  longlong lVar2;
  longlong alStackX_10 [2];
  longlong lStackX_20;
  undefined1 auStack_38 [48];
  
  if (param_1 != *param_2) {
    *param_2 = *param_2 + 1;
    return;
  }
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
  FUN_1400cb8c0(param_3,auStack_38);
  FUN_14009d2c0(auStack_38);
  *param_2 = *param_2 + 1;
  return;
}


