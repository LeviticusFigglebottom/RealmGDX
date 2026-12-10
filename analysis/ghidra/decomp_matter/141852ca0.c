
void FUN_141852ca0(longlong *param_1,longlong *param_2)

{
  longlong *plVar1;
  char cVar2;
  
  param_2 = (longlong *)*param_2;
  plVar1 = (longlong *)*param_1;
  if (param_2 != plVar1) {
    *param_1 = (longlong)param_2;
    if (param_2 != (longlong *)0x0) {
      cVar2 = FUN_144de8c60();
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
  return;
}


