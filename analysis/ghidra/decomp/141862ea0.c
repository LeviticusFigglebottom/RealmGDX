
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141862ea0(undefined8 param_1,code *param_2,undefined8 *param_3,int *param_4,
                  undefined8 *param_5)

{
  char cVar1;
  undefined8 *puVar2;
  undefined1 auStack_b8 [32];
  undefined1 *puStack_98;
  undefined1 *puStack_90;
  longlong *plStack_88;
  undefined1 auStack_80 [8];
  undefined1 auStack_78 [8];
  undefined1 auStack_70 [8];
  undefined1 auStack_68 [8];
  undefined1 auStack_60 [8];
  int aiStack_58 [2];
  int iStack_50;
  int iStack_4c;
  int iStack_48;
  int iStack_44;
  ulonglong uStack_40;
  
  uStack_40 = _DAT_1492dbf00 ^ (ulonglong)auStack_b8;
  *(undefined4 *)param_5 = 0;
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[3],6);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 3;
    *(undefined4 *)(param_5 + 1) = 6;
  }
  FUN_144db5800(param_3[3],auStack_80);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[2],0x20);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 2;
    *(undefined4 *)(param_5 + 1) = 0x20;
  }
  FUN_144db5d70(param_3[2],auStack_68);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[1],6);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 1;
    *(undefined4 *)(param_5 + 1) = 6;
  }
  FUN_144db5800(param_3[1],auStack_78);
  cVar1 = func_0x000144db8840(*(undefined4 *)*param_3,6);
  if (cVar1 == '\0') {
    *param_5 = 2;
    *(undefined4 *)(param_5 + 1) = 6;
  }
  FUN_144db5800(*param_3,auStack_70);
  puStack_90 = auStack_80;
  puStack_98 = auStack_68;
  puVar2 = (undefined8 *)(*param_2)(param_1,&plStack_88,auStack_70,auStack_78);
  FUN_144db4950(aiStack_58,*puVar2);
  if (param_4 != aiStack_58) {
    if ((&UNK_14592c548)[*param_4] != '\0') {
      FUN_144db7760(param_4);
    }
    *param_4 = aiStack_58[0];
    aiStack_58[0] = 0;
    param_4[2] = iStack_50;
    param_4[3] = iStack_4c;
    param_4[4] = iStack_48;
    param_4[5] = iStack_44;
  }
  if ((&UNK_14592c548)[aiStack_58[0]] != '\0') {
    FUN_144db7760(aiStack_58);
  }
  if (plStack_88 != (longlong *)0x0) {
    cVar1 = FUN_144de8da0();
    if (((cVar1 != '\0') && (plStack_88 != (longlong *)0x0)) &&
       (cVar1 = FUN_144dde600(plStack_88), cVar1 != '\0')) {
      (**(code **)(*plStack_88 + 0x148))(plStack_88,0);
      FUN_144d5e390(plStack_88,0);
    }
    plStack_88 = (longlong *)0x0;
  }
  FUN_1401ac580(auStack_60);
  FUN_14588fce0(uStack_40 ^ (ulonglong)auStack_b8);
  return;
}


