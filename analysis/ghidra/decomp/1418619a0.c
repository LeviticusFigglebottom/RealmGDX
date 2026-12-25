
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418619a0(undefined8 param_1,code *param_2,undefined8 *param_3,int *param_4,
                  undefined8 *param_5)

{
  char cVar1;
  undefined1 uVar2;
  undefined4 uVar3;
  undefined8 uVar4;
  undefined4 uVar5;
  undefined1 auStack_c8 [32];
  undefined1 *puStack_a8;
  undefined1 uStack_a0;
  code *pcStack_98;
  undefined1 auStack_90 [8];
  undefined1 auStack_88 [16];
  int aiStack_78 [2];
  int iStack_70;
  int iStack_6c;
  int iStack_68;
  int iStack_64;
  ulonglong uStack_60;
  
  uStack_60 = _DAT_1492dbf00 ^ (ulonglong)auStack_c8;
  *(undefined4 *)param_5 = 0;
  pcStack_98 = param_2;
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[3],1);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 3;
    *(undefined4 *)(param_5 + 1) = 1;
  }
  uVar2 = FUN_144e76440(param_3[3]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[2],9);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 2;
    *(undefined4 *)(param_5 + 1) = 9;
  }
  FUN_144db58c0(param_3[2],auStack_88);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[1],3);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 1;
    *(undefined4 *)(param_5 + 1) = 3;
  }
  uVar5 = FUN_144db7460(param_3[1]);
  cVar1 = func_0x000144db8840(*(undefined4 *)*param_3,2);
  if (cVar1 == '\0') {
    *param_5 = 2;
    *(undefined4 *)(param_5 + 1) = 2;
  }
  uVar3 = func_0x000144db73e0(*param_3);
  puStack_a8 = auStack_88;
  uStack_a0 = uVar2;
  uVar4 = (*pcStack_98)(param_1,auStack_90,uVar3,uVar5);
  FUN_144db4670(aiStack_78,uVar4);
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
  func_0x000144e66510(auStack_90);
  FUN_14588fce0(uStack_60 ^ (ulonglong)auStack_c8);
  return;
}


