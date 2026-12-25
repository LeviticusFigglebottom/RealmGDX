
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

int FUN_14184d660(longlong param_1,float param_2)

{
  float fVar1;
  int iVar2;
  float fVar3;
  
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  fVar1 = _DAT_145937014;
  iVar2 = 0;
  fVar3 = _DAT_14593ca6c / *(float *)(param_1 + 0xd368);
  param_2 = param_2 + *(float *)(param_1 + 0xd364);
  if (fVar3 <= param_2) {
    param_2 = fVar3;
  }
  fVar3 = _DAT_145937014 / *(float *)(param_1 + 0xd368);
  *(float *)(param_1 + 0xd364) = param_2;
  if (fVar3 <= param_2) {
    do {
      if (1 < iVar2) {
        return iVar2;
      }
      *(float *)(param_1 + 0xd364) =
           *(float *)(param_1 + 0xd364) - fVar1 / *(float *)(param_1 + 0xd368);
      FUN_141838ea0(param_1);
      iVar2 = iVar2 + 1;
    } while (fVar1 / *(float *)(param_1 + 0xd368) <= *(float *)(param_1 + 0xd364));
  }
  return iVar2;
}


