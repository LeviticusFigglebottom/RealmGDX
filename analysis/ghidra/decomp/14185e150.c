
void FUN_14185e150(longlong param_1,undefined8 param_2,undefined8 *param_3,undefined8 param_4)

{
  longlong *plVar1;
  char cVar2;
  longlong *plVar3;
  undefined1 auStackX_8 [8];
  
  plVar3 = (longlong *)
           (**(code **)(param_1 + 0x58))
                     (auStackX_8,*param_3,param_3[1],(float)*(double *)param_3[2],param_3[3],
                      *(undefined4 *)param_3[4]);
  FUN_140523af0(param_4,plVar3);
  if (*plVar3 != 0) {
    cVar2 = FUN_144de8da0();
    if ((cVar2 != '\0') && (plVar1 = (longlong *)*plVar3, plVar1 != (longlong *)0x0)) {
      cVar2 = FUN_144dde600(plVar1);
      if (cVar2 != '\0') {
        (**(code **)(*plVar1 + 0x148))(plVar1,0);
        FUN_144d5e390(plVar1,0);
      }
    }
    *plVar3 = 0;
  }
  return;
}


