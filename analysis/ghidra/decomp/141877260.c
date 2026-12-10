
void FUN_141877260(longlong param_1,undefined8 param_2,longlong *param_3,longlong param_4)

{
  float fVar1;
  
  fVar1 = (float)(**(code **)(param_1 + 0x58))
                           (*(undefined4 *)(*param_3 + 8),*(undefined4 *)(param_3[1] + 8),
                            *(undefined4 *)(param_3[2] + 8));
  *(double *)(param_4 + 8) = (double)fVar1;
  return;
}


