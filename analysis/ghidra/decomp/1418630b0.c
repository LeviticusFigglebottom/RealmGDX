
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418630b0(undefined8 param_1,code *param_2,undefined8 *param_3,int *param_4,
                  undefined8 *param_5)

{
  char cVar1;
  undefined8 uVar2;
  undefined4 uVar3;
  undefined1 auStack_d8 [32];
  undefined4 uStack_b8;
  undefined1 *puStack_b0;
  undefined1 auStack_a8 [8];
  undefined1 auStack_a0 [8];
  undefined1 auStack_98 [16];
  undefined1 auStack_88 [8];
  undefined1 auStack_80 [8];
  int aiStack_78 [2];
  int iStack_70;
  int iStack_6c;
  int iStack_68;
  int iStack_64;
  ulonglong uStack_60;
  
  uStack_60 = _DAT_1492dbf00 ^ (ulonglong)auStack_d8;
  *(undefined4 *)param_5 = 0;
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[3],9);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 3;
    *(undefined4 *)(param_5 + 1) = 9;
  }
  FUN_144db58c0(param_3[3],auStack_98);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[2],3);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 2;
    *(undefined4 *)(param_5 + 1) = 3;
  }
  uVar3 = FUN_144db7460(param_3[2]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[1],6);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 1;
    *(undefined4 *)(param_5 + 1) = 6;
  }
  FUN_144db5800(param_3[1],auStack_a8);
  cVar1 = func_0x000144db8840(*(undefined4 *)*param_3,6);
  if (cVar1 == '\0') {
    *param_5 = 2;
    *(undefined4 *)(param_5 + 1) = 6;
  }
  FUN_144db5800(*param_3,auStack_a0);
  puStack_b0 = auStack_98;
  uStack_b8 = uVar3;
  uVar2 = (*param_2)(param_1,auStack_88,auStack_a0,auStack_a8);
  FUN_144db3bd0(aiStack_78,uVar2);
  if (param_4 != aiStack_78) {
    if ((&UNK_14592c548)[*param_4] != '\0') {
      FUN_144db7760(param_4);
    }
    *param_4 = aiStack_78[0];
    aiStack_78[0] = 0;
    param_4[2] = iStack_70;
    param_4[3] = iStack_6c;
    param_4[4] = iStack_68;
    param_4[5] = iStack_64;
  }
  if ((&UNK_14592c548)[aiStack_78[0]] != '\0') {
    FUN_144db7760(aiStack_78);
  }
  FUN_14013b000(auStack_80);
  FUN_14588fce0(uStack_60 ^ (ulonglong)auStack_d8);
  return;
}


