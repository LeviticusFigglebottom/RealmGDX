
void FUN_14183aa80(undefined8 param_1,longlong param_2,longlong param_3,longlong param_4,
                  undefined8 param_5,longlong param_6)

{
  longlong lVar1;
  float *pfVar2;
  float fVar3;
  longlong lVar4;
  longlong lVar5;
  longlong lVar6;
  longlong lVar7;
  
  lVar4 = param_6;
  lVar7 = param_3;
  while( true ) {
    lVar5 = lVar7 * 2;
    lVar6 = lVar5 + 2;
    if (param_4 <= lVar6) break;
    fVar3 = *(float *)(param_6 + (lVar6 + param_2) * 8);
    pfVar2 = (float *)(param_6 + -8 + (lVar6 + param_2) * 8);
    if (*pfVar2 <= fVar3 && fVar3 != *pfVar2) {
      lVar6 = lVar5 + 1;
    }
    *(undefined8 *)(param_6 + (param_2 + lVar7) * 8) =
         *(undefined8 *)(param_6 + (lVar6 + param_2) * 8);
    lVar7 = lVar6;
  }
  if (lVar6 == param_4) {
    lVar1 = param_2 + lVar7;
    lVar7 = lVar5 + 1;
    *(undefined8 *)(param_6 + lVar1 * 8) = *(undefined8 *)(param_6 + -8 + (lVar6 + param_2) * 8);
  }
  if (param_3 < lVar7) {
    param_6._0_4_ = (float)param_5;
    while( true ) {
      lVar5 = (lVar7 + -1) / 2;
      if (*(float *)(lVar4 + (lVar5 + param_2) * 8) <= (float)param_6) break;
      *(undefined8 *)(lVar4 + (lVar7 + param_2) * 8) =
           *(undefined8 *)(lVar4 + (lVar5 + param_2) * 8);
      lVar7 = lVar5;
      if (lVar5 <= param_3) {
        *(undefined8 *)(lVar4 + (lVar5 + param_2) * 8) = param_5;
        return;
      }
    }
  }
  *(undefined8 *)(lVar4 + (lVar7 + param_2) * 8) = param_5;
  return;
}


