
void FUN_14185e6c0(longlong param_1,undefined8 param_2,longlong *param_3,longlong param_4)

{
  longlong lVar1;
  char cVar2;
  longlong *plVar3;
  longlong *plStackX_8;
  undefined8 uStack_18;
  longlong lStack_10;
  
  plVar3 = (longlong *)
           (**(code **)(param_1 + 0x58))
                     (&plStackX_8,*(longlong *)(*param_3 + 8) + 0x10,param_3[1] + 8,
                      (float)*(double *)(param_3[2] + 8),param_3[3] + 8,
                      *(undefined4 *)(param_3[4] + 8));
  lVar1 = *plVar3;
  if (lVar1 == 0) {
    FUN_144dbe970(param_4 + 8);
  }
  else {
    uStack_18 = *(undefined8 *)(lVar1 + 0x58);
    lStack_10 = lVar1;
    FUN_144dbc160(param_4 + 8,&uStack_18);
  }
  if (plStackX_8 != (longlong *)0x0) {
    cVar2 = FUN_144de8da0();
    if ((cVar2 != '\0') && (plStackX_8 != (longlong *)0x0)) {
      cVar2 = FUN_144dde600(plStackX_8);
      if (cVar2 != '\0') {
        (**(code **)(*plStackX_8 + 0x148))(plStackX_8,0);
        FUN_144d5e390(plStackX_8,0);
      }
    }
  }
  return;
}


