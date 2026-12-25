
undefined4 * FUN_14182f5a0(undefined8 param_1,undefined4 *param_2,int param_3)

{
  undefined8 uVar1;
  undefined4 auStackX_18 [2];
  undefined4 auStack_68 [2];
  undefined8 uStack_60;
  undefined8 uStack_58;
  undefined4 uStack_50;
  undefined8 uStack_48;
  undefined4 uStack_40;
  undefined1 auStack_38 [48];
  
  if ((param_3 < 0) || (3 < param_3)) {
    FUN_1405520c0(param_2);
    return param_2;
  }
  uStack_40 = 6;
  auStack_68[0] = 0;
  uStack_50 = 0;
  uStack_48 = 0;
  uStack_60 = 0;
  uStack_58 = 0;
  if ((param_3 == 0) || (param_3 == 1)) {
    uVar1 = FUN_1401dca10(auStack_38);
  }
  else {
    if (param_3 != 2) goto LAB_14182f627;
    uVar1 = FUN_1401ff6b0(auStack_38);
  }
  FUN_1400cb8c0(auStack_68,uVar1);
  FUN_14009d2c0(auStack_38);
LAB_14182f627:
  auStackX_18[0] = 3;
  FUN_14029da50(param_3,auStackX_18,auStack_68);
  *param_2 = auStack_68[0];
  *(undefined8 *)(param_2 + 2) = uStack_60;
  *(undefined8 *)(param_2 + 4) = uStack_58;
  param_2[6] = uStack_50;
  *(undefined8 *)(param_2 + 8) = uStack_48;
  param_2[10] = uStack_40;
  uStack_60 = 0;
  uStack_58 = 0;
  uStack_48 = 0;
  FUN_14009d2c0(auStack_68);
  return param_2;
}


