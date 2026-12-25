
longlong * FUN_14182b4c0(longlong *param_1,undefined8 param_2)

{
  longlong *plVar1;
  char cVar2;
  longlong *plVar3;
  
  *param_1 = 0;
  plVar3 = (longlong *)FUN_144dba1e0(param_2);
  if (plVar3 == (longlong *)*param_1) {
    return param_1;
  }
  if (plVar3 != (longlong *)0x0) {
    cVar2 = (**(code **)(*plVar3 + 0x68))(plVar3,0x14952852c);
    if (cVar2 != '\0') goto LAB_14182b508;
  }
  plVar3 = (longlong *)0x0;
LAB_14182b508:
  plVar1 = (longlong *)*param_1;
  if (plVar3 != plVar1) {
    *param_1 = (longlong)plVar3;
    if (plVar3 != (longlong *)0x0) {
      cVar2 = FUN_144de8c60(plVar3);
      if (cVar2 == '\0') {
        *param_1 = 0;
      }
    }
    if (plVar1 != (longlong *)0x0) {
      cVar2 = FUN_144de8da0(plVar1);
      if (cVar2 != '\0') {
        cVar2 = FUN_144dde600(plVar1);
        if (cVar2 != '\0') {
          (**(code **)(*plVar1 + 0x148))(plVar1,0);
          FUN_144d5e390(plVar1,0);
        }
      }
    }
  }
  return param_1;
}


