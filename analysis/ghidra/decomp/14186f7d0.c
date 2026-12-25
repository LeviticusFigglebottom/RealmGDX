
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14186f7d0(float param_1,float param_2,undefined8 param_3,int param_4)

{
  int iVar1;
  float fVar2;
  
  iVar1 = 0;
  fVar2 = _DAT_145937014;
  if (3 < param_4) {
    do {
      roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_2)),1);
      roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_1)),1);
      fVar2 = fVar2 * _DAT_14593ca6c;
      roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_2)),1);
      roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_1)),1);
      fVar2 = fVar2 * _DAT_14593ca6c;
      roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_2)),1);
      roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_1)),1);
      fVar2 = fVar2 * _DAT_14593ca6c;
      roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_2)),1);
      roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_1)),1);
      fVar2 = fVar2 * _DAT_14593ca6c;
      iVar1 = iVar1 + 4;
    } while (iVar1 < param_4 + -3);
  }
  for (; iVar1 < param_4; iVar1 = iVar1 + 1) {
    roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_1)),1);
    roundss(ZEXT816(0),ZEXT416((uint)(fVar2 * param_2)),1);
    fVar2 = fVar2 * _DAT_14593ca6c;
  }
  return;
}


