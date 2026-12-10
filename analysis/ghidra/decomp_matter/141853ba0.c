
undefined4 * FUN_141853ba0(undefined8 param_1,undefined4 *param_2,int param_3)

{
  undefined4 auStackX_18 [4];
  undefined4 auStack_38 [2];
  undefined8 uStack_30;
  undefined8 uStack_28;
  undefined4 uStack_20;
  undefined8 uStack_18;
  undefined4 uStack_10;
  
  if ((param_3 < 0) || (0 < param_3)) {
    FUN_1401ff6b0(param_2);
    return param_2;
  }
  uStack_10 = 6;
  auStack_38[0] = 0;
  uStack_20 = 0;
  uStack_18 = 0;
  auStackX_18[0] = 0;
  uStack_30 = 0;
  uStack_28 = 0;
  FUN_14029da50(param_3,auStackX_18,auStack_38);
  *param_2 = auStack_38[0];
  *(undefined8 *)(param_2 + 2) = uStack_30;
  *(undefined8 *)(param_2 + 4) = uStack_28;
  param_2[6] = uStack_20;
  *(undefined8 *)(param_2 + 8) = uStack_18;
  param_2[10] = uStack_10;
  uStack_30 = 0;
  uStack_28 = 0;
  uStack_18 = 0;
  FUN_14009d2c0(auStack_38);
  return param_2;
}


