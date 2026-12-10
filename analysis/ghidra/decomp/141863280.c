
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141863280(code *param_1,undefined8 *param_2,int *param_3,undefined8 *param_4)

{
  char cVar1;
  undefined4 uVar2;
  undefined4 uVar3;
  undefined4 uVar4;
  undefined4 uVar5;
  undefined1 auStack_a8 [32];
  code *pcStack_88;
  int aiStack_80 [2];
  int iStack_78;
  int iStack_74;
  int iStack_70;
  int iStack_6c;
  ulonglong uStack_68;
  
  uStack_68 = _DAT_1492dbf00 ^ (ulonglong)auStack_a8;
  *(undefined4 *)param_4 = 0;
  pcStack_88 = param_1;
  cVar1 = func_0x000144db8840(*(undefined4 *)param_2[3],2);
  if (cVar1 == '\0') {
    *(undefined4 *)param_4 = 2;
    *(undefined4 *)((longlong)param_4 + 4) = 3;
    *(undefined4 *)(param_4 + 1) = 2;
  }
  uVar2 = func_0x000144db73e0(param_2[3]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_2[2],2);
  if (cVar1 == '\0') {
    *(undefined4 *)param_4 = 2;
    *(undefined4 *)((longlong)param_4 + 4) = 2;
    *(undefined4 *)(param_4 + 1) = 2;
  }
  uVar3 = func_0x000144db73e0(param_2[2]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_2[1],3);
  if (cVar1 == '\0') {
    *(undefined4 *)param_4 = 2;
    *(undefined4 *)((longlong)param_4 + 4) = 1;
    *(undefined4 *)(param_4 + 1) = 3;
  }
  uVar4 = FUN_144db7460(param_2[1]);
  cVar1 = func_0x000144db8840(*(undefined4 *)*param_2,3);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *(undefined4 *)(param_4 + 1) = 3;
  }
  uVar5 = FUN_144db7460(*param_2);
  uVar2 = (*pcStack_88)(uVar5,uVar4,uVar3,uVar2);
  func_0x000144db4910(aiStack_80,uVar2);
  if (param_3 != aiStack_80) {
    if ((&UNK_14592c548)[*param_3] != '\0') {
      FUN_144db7760(param_3);
    }
    *param_3 = aiStack_80[0];
    aiStack_80[0] = 0;
    param_3[2] = iStack_78;
    param_3[3] = iStack_74;
    param_3[4] = iStack_70;
    param_3[5] = iStack_6c;
  }
  if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
    FUN_144db7760(aiStack_80);
  }
  FUN_14588fce0(uStack_68 ^ (ulonglong)auStack_a8);
  return;
}


