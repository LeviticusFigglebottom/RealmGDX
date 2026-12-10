
void FUN_1418259e0(longlong param_1,undefined8 param_2,longlong *param_3)

{
  undefined1 uVar1;
  undefined4 uVar2;
  code *pcVar3;
  longlong *plVar4;
  char cVar5;
  longlong *plStackX_8;
  
  pcVar3 = *(code **)(param_1 + 0x58);
  uVar2 = *(undefined4 *)(param_3[3] + 8);
  uVar1 = *(undefined1 *)(param_3[2] + 8);
  plStackX_8 = (longlong *)0x0;
  if (*(longlong **)(param_3[1] + 0x10) != (longlong *)0x0) {
    plStackX_8 = *(longlong **)(param_3[1] + 0x10);
    cVar5 = FUN_144de8880();
    if (cVar5 == '\0') {
      plStackX_8 = (longlong *)0x0;
    }
  }
  (*pcVar3)(*param_3 + 8,&plStackX_8,uVar1,uVar2);
  if (plStackX_8 != (longlong *)0x0) {
    cVar5 = FUN_144de8da0();
    plVar4 = plStackX_8;
    if ((cVar5 != '\0') && (plStackX_8 != (longlong *)0x0)) {
      cVar5 = FUN_144dde600(plStackX_8);
      if (cVar5 != '\0') {
        (**(code **)(*plVar4 + 0x148))(plVar4,0);
        FUN_144d5e390(plVar4,0);
      }
    }
  }
  return;
}


