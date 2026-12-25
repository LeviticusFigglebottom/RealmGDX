
void FUN_14184dc70(undefined8 param_1,longlong param_2,undefined8 param_3,longlong param_4)

{
  float *pfVar1;
  longlong lVar2;
  longlong lVar3;
  float fStackX_18;
  
  fStackX_18 = (float)param_3;
  pfVar1 = (float *)(param_4 + (param_2 + -1) * 8);
  if (fStackX_18 < *pfVar1 || fStackX_18 == *pfVar1) {
    *(undefined8 *)(param_4 + param_2 * 8) = param_3;
    return;
  }
  lVar2 = param_2 + -1;
  do {
    lVar3 = lVar2;
    if (lVar3 == 0) {
      FUN_144d5d2d0(&UNK_14619e330,&UNK_145d94648,0xfc,&UNK_145d94618,0,0);
      *(undefined8 *)(param_4 + param_2 * 8) = param_3;
      return;
    }
    *(undefined8 *)(param_2 * 8 + param_4) = *(undefined8 *)(param_4 + lVar3 * 8);
    pfVar1 = (float *)(param_4 + (lVar3 + -1) * 8);
    lVar2 = lVar3 + -1;
    param_2 = lVar3;
  } while (*pfVar1 <= fStackX_18 && fStackX_18 != *pfVar1);
  *(undefined8 *)(param_4 + lVar3 * 8) = param_3;
  return;
}


