
undefined4 * FUN_14182ea70(undefined8 param_1,undefined4 *param_2,int param_3)

{
  undefined8 uVar1;
  int aiStackX_18 [4];
  undefined1 auStack_38 [48];
  
  param_2[10] = 6;
  *param_2 = 0;
  *(undefined8 *)(param_2 + 2) = 0;
  *(undefined8 *)(param_2 + 4) = 0;
  param_2[6] = 0;
  *(undefined8 *)(param_2 + 8) = 0;
  aiStackX_18[0] = 0;
  FUN_14029da50(param_3,aiStackX_18,param_2);
  if (param_3 == aiStackX_18[0]) {
    uVar1 = FUN_1401ff6b0(auStack_38);
    FUN_1400cb8c0(param_2,uVar1);
    FUN_14009d2c0(auStack_38);
  }
  return param_2;
}


