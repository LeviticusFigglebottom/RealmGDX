
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141862c90(undefined8 param_1,code *param_2,undefined8 *param_3,int *param_4,
                  undefined8 *param_5)

{
  char cVar1;
  undefined8 *puVar2;
  undefined4 uVar3;
  undefined1 auStack_d8 [32];
  undefined4 uStack_b8;
  undefined1 *puStack_b0;
  longlong *plStack_a8;
  undefined1 auStack_a0 [8];
  undefined1 auStack_98 [8];
  undefined1 auStack_90 [16];
  int aiStack_80 [2];
  int iStack_78;
  int iStack_74;
  int iStack_70;
  int iStack_6c;
  ulonglong uStack_68;
  
  uStack_68 = _DAT_1492dbf00 ^ (ulonglong)auStack_d8;
  *(undefined4 *)param_5 = 0;
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[3],9);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 3;
    *(undefined4 *)(param_5 + 1) = 9;
  }
  FUN_144db58c0(param_3[3],auStack_90);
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
  FUN_144db5800(param_3[1],auStack_a0);
  cVar1 = func_0x000144db8840(*(undefined4 *)*param_3,6);
  if (cVar1 == '\0') {
    *param_5 = 2;
    *(undefined4 *)(param_5 + 1) = 6;
  }
  FUN_144db5800(*param_3,auStack_98);
  puStack_b0 = auStack_90;
  uStack_b8 = uVar3;
  puVar2 = (undefined8 *)(*param_2)(param_1,&plStack_a8,auStack_98,auStack_a0);
  FUN_144db4950(aiStack_80,*puVar2);
  if (param_4 != aiStack_80) {
    if ((&UNK_14592c548)[*param_4] != '\0') {
      FUN_144db7760(param_4);
    }
    *param_4 = aiStack_80[0];
    aiStack_80[0] = 0;
    param_4[2] = iStack_78;
    param_4[3] = iStack_74;
    param_4[4] = iStack_70;
    param_4[5] = iStack_6c;
  }
  if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
    FUN_144db7760(aiStack_80);
  }
  if ((((plStack_a8 != (longlong *)0x0) && (cVar1 = FUN_144de8da0(), cVar1 != '\0')) &&
      (plStack_a8 != (longlong *)0x0)) && (cVar1 = FUN_144dde600(plStack_a8), cVar1 != '\0')) {
    (**(code **)(*plStack_a8 + 0x148))(plStack_a8,0);
    FUN_144d5e390(plStack_a8,0);
  }
  FUN_14588fce0(uStack_68 ^ (ulonglong)auStack_d8);
  return;
}


