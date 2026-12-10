
int * FUN_141846940(int *param_1,int *param_2,int *param_3)

{
  int iVar1;
  int iVar2;
  int iVar3;
  int iVar4;
  
  iVar2 = param_3[2];
  iVar4 = param_3[1];
  iVar3 = *param_3;
  if (*param_1 < *param_3) {
    iVar3 = *param_1;
  }
  iVar1 = param_1[1];
  *param_2 = iVar3;
  if (iVar1 < iVar4) {
    iVar4 = param_1[1];
  }
  iVar3 = param_1[2];
  param_2[1] = iVar4;
  if (iVar3 < iVar2) {
    iVar2 = param_1[2];
  }
  param_2[2] = iVar2;
  return param_2;
}


