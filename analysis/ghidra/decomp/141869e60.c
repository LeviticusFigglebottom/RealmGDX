
undefined4 * FUN_141869e60(undefined8 param_1,undefined4 *param_2,int param_3)

{
  undefined8 uVar1;
  undefined1 auStack_38 [48];
  
  param_2[10] = 6;
  *param_2 = 0;
  *(undefined8 *)(param_2 + 2) = 0;
  *(undefined8 *)(param_2 + 4) = 0;
  param_2[6] = 0;
  *(undefined8 *)(param_2 + 8) = 0;
  if ((((param_3 == 0) || (param_3 == 1)) || (param_3 == 2)) || ((param_3 == 3 || (param_3 == 4))))
  {
    uVar1 = FUN_1401dca10(auStack_38);
    FUN_1400cb8c0(param_2,uVar1);
    FUN_14009d2c0(auStack_38);
  }
  return param_2;
}


