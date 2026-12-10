
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141859490(code *param_1,undefined8 *param_2,int *param_3,undefined8 *param_4)

{
  char cVar1;
  undefined4 uVar2;
  undefined8 *puVar3;
  undefined4 uVar4;
  undefined1 auStack_c8 [32];
  undefined1 *puStack_a8;
  undefined4 uStack_a0;
  longlong *plStack_98;
  undefined1 auStack_90 [8];
  undefined1 auStack_88 [8];
  undefined1 auStack_80 [8];
  undefined1 auStack_78 [16];
  int aiStack_68 [2];
  int iStack_60;
  int iStack_5c;
  int iStack_58;
  int iStack_54;
  ulonglong uStack_50;
  
  uStack_50 = _DAT_1492dbf00 ^ (ulonglong)auStack_c8;
  *(undefined4 *)param_4 = 0;
  cVar1 = func_0x000144db8840(*(undefined4 *)param_2[4],2);
  if (cVar1 == '\0') {
    *(undefined4 *)param_4 = 2;
    *(undefined4 *)((longlong)param_4 + 4) = 4;
    *(undefined4 *)(param_4 + 1) = 2;
  }
  uVar2 = func_0x000144db73e0(param_2[4]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_2[3],9);
  if (cVar1 == '\0') {
    *(undefined4 *)param_4 = 2;
    *(undefined4 *)((longlong)param_4 + 4) = 3;
    *(undefined4 *)(param_4 + 1) = 9;
  }
  FUN_144db58c0(param_2[3],auStack_78);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_2[2],3);
  if (cVar1 == '\0') {
    *(undefined4 *)param_4 = 2;
    *(undefined4 *)((longlong)param_4 + 4) = 2;
    *(undefined4 *)(param_4 + 1) = 3;
  }
  uVar4 = FUN_144db7460(param_2[2]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_2[1],6);
  if (cVar1 == '\0') {
    *(undefined4 *)param_4 = 2;
    *(undefined4 *)((longlong)param_4 + 4) = 1;
    *(undefined4 *)(param_4 + 1) = 6;
  }
  FUN_144db5800(param_2[1],auStack_90);
  cVar1 = func_0x000144db8840(*(undefined4 *)*param_2,0x20);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *(undefined4 *)(param_4 + 1) = 0x20;
  }
  FUN_144db5d70(*param_2,auStack_88);
  puStack_a8 = auStack_78;
  uStack_a0 = uVar2;
  puVar3 = (undefined8 *)(*param_1)(&plStack_98,auStack_88,auStack_90,uVar4);
  FUN_144db4950(aiStack_68,*puVar3);
  if (param_3 != aiStack_68) {
    if ((&UNK_14592c548)[*param_3] != '\0') {
      FUN_144db7760(param_3);
    }
    *param_3 = aiStack_68[0];
    aiStack_68[0] = 0;
    param_3[2] = iStack_60;
    param_3[3] = iStack_5c;
    param_3[4] = iStack_58;
    param_3[5] = iStack_54;
  }
  if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
    FUN_144db7760(aiStack_68);
  }
  if (plStack_98 != (longlong *)0x0) {
    cVar1 = FUN_144de8da0();
    if (((cVar1 != '\0') && (plStack_98 != (longlong *)0x0)) &&
       (cVar1 = FUN_144dde600(plStack_98), cVar1 != '\0')) {
      (**(code **)(*plStack_98 + 0x148))(plStack_98,0);
      FUN_144d5e390(plStack_98,0);
    }
    plStack_98 = (longlong *)0x0;
  }
  FUN_1401ac580(auStack_80);
  FUN_14588fce0(uStack_50 ^ (ulonglong)auStack_c8);
  return;
}


