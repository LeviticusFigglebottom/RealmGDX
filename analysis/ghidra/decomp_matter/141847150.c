
void FUN_141847150(undefined8 param_1,longlong param_2,longlong param_3,longlong param_4,
                  longlong param_5)

{
  float *pfVar1;
  float fVar2;
  undefined8 uVar3;
  longlong lVar4;
  longlong lVar5;
  longlong lVar6;
  longlong lVar7;
  undefined8 *puVar8;
  longlong lVar9;
  longlong lVar10;
  longlong lVar11;
  float fStackX_10;
  
  lVar7 = param_4 - param_2;
  lVar4 = param_4;
  if (lVar7 < 2) {
joined_r0x000141847270:
    for (; lVar4 < param_3; lVar4 = lVar4 + 1) {
      fVar2 = *(float *)(param_5 + lVar4 * 8);
      pfVar1 = (float *)(param_5 + param_2 * 8);
      if (*pfVar1 <= fVar2 && fVar2 != *pfVar1) {
        uVar3 = *(undefined8 *)(param_5 + lVar4 * 8);
        *(undefined8 *)(param_5 + lVar4 * 8) = *(undefined8 *)(param_5 + param_2 * 8);
        FUN_14183aa80(param_1,param_2,0,lVar7,uVar3,param_5);
      }
    }
    while (1 < lVar7) {
      uVar3 = *(undefined8 *)(param_5 + -8 + param_4 * 8);
      *(undefined8 *)(param_5 + -8 + param_4 * 8) = *(undefined8 *)(param_5 + param_2 * 8);
      FUN_14183aa80(param_1,param_2,0,(param_4 - param_2) + -1,uVar3,param_5);
      lVar7 = (param_4 + -1) - param_2;
      param_4 = param_4 + -1;
    }
    return;
  }
  lVar5 = (lVar7 + -2) / 2;
  puVar8 = (undefined8 *)(param_5 + (lVar5 + param_2) * 8);
  lVar11 = lVar5 * 2 + 2;
  do {
    uVar3 = *puVar8;
    lVar9 = lVar5;
    lVar6 = lVar11;
    while (lVar6 < lVar7) {
      fVar2 = *(float *)(param_5 + (lVar6 + param_2) * 8);
      pfVar1 = (float *)(param_5 + -8 + (lVar6 + param_2) * 8);
      lVar10 = lVar6;
      if (*pfVar1 <= fVar2 && fVar2 != *pfVar1) {
        lVar10 = lVar6 + -1;
      }
      *(undefined8 *)(param_5 + (lVar9 + param_2) * 8) =
           *(undefined8 *)(param_5 + (lVar10 + param_2) * 8);
      lVar9 = lVar10;
      lVar6 = lVar10 * 2 + 2;
    }
    if (lVar6 == lVar7) {
      lVar10 = lVar9 + param_2;
      lVar9 = lVar6 + -1;
      *(undefined8 *)(param_5 + lVar10 * 8) = *(undefined8 *)(param_5 + -8 + (lVar6 + param_2) * 8);
    }
    if (lVar5 < lVar9) {
      fStackX_10 = (float)uVar3;
      do {
        lVar6 = (lVar9 + -1) / 2;
        if (*(float *)(param_5 + (lVar6 + param_2) * 8) <= fStackX_10) break;
        *(undefined8 *)(param_5 + (lVar9 + param_2) * 8) =
             *(undefined8 *)(param_5 + (lVar6 + param_2) * 8);
        lVar9 = lVar6;
      } while (lVar5 < lVar6);
    }
    *(undefined8 *)(param_5 + (lVar9 + param_2) * 8) = uVar3;
    if (lVar5 == 0) goto joined_r0x000141847270;
    lVar5 = lVar5 + -1;
    puVar8 = puVar8 + -1;
    lVar11 = lVar11 + -2;
  } while( true );
}


