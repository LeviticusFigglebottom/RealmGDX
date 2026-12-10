
undefined4 * FUN_14182f7b0(undefined8 param_1,undefined4 *param_2)

{
  longlong lVar1;
  longlong *plVar2;
  longlong lVar3;
  longlong lVar4;
  bool bVar5;
  longlong lStackX_20;
  undefined *puStack_28;
  undefined8 uStack_20;
  longlong alStack_18 [2];
  
  alStack_18[0] = 0;
  lStackX_20 = 0;
  puStack_28 = &UNK_14592c57b;
  uStack_20 = 0;
  FUN_144d66330(&lStackX_20,&puStack_28);
  *param_2 = 0x24;
  *(undefined8 *)(param_2 + 2) = 0;
  *(undefined8 *)(param_2 + 4) = 0;
  param_2[6] = 0;
  *(undefined8 *)(param_2 + 8) = 0;
  if (lStackX_20 != 0) {
    lVar4 = *(longlong *)(lStackX_20 + -0x18);
    do {
      if (lVar4 == 0) goto code_r0x00014182f831;
      lVar1 = lVar4 + 1;
      LOCK();
      lVar3 = *(longlong *)(lStackX_20 + -0x18);
      bVar5 = lVar4 == lVar3;
      if (bVar5) {
        *(longlong *)(lStackX_20 + -0x18) = lVar1;
      }
      else {
        lVar4 = lVar3;
      }
      UNLOCK();
    } while (!bVar5);
    if (lVar1 == 0) {
code_r0x00014182f831:
      *(undefined8 *)(param_2 + 8) = 0;
    }
    else {
      *(longlong *)(param_2 + 8) = lStackX_20;
    }
  }
  param_2[10] = 6;
  if (param_2[6] == 0x11) {
    FUN_144d86780(&puStack_28,param_2 + 8,0);
    if (*(undefined **)(param_2 + 4) == puStack_28) {
      if (puStack_28 != (undefined *)0x0) {
        FUN_144d88270(&puStack_28);
      }
    }
    else {
      FUN_144d88270(param_2 + 4);
      *(undefined **)(param_2 + 4) = puStack_28;
    }
  }
  else {
    FUN_144d86e70(param_2 + 4,alStack_18);
  }
  if (lStackX_20 != 0) {
    LOCK();
    plVar2 = (longlong *)(lStackX_20 + -0x18);
    lVar4 = *plVar2;
    *plVar2 = *plVar2 + -1;
    UNLOCK();
    if (lVar4 == 1) {
      lVar4 = lStackX_20 + -0x18;
      lStackX_20 = 0;
      FUN_144d5e390(lVar4,0);
      if (lStackX_20 != 0) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
      }
    }
    else {
      lStackX_20 = 0;
    }
  }
  if (alStack_18[0] != 0) {
    FUN_144d88270(alStack_18);
  }
  return param_2;
}


