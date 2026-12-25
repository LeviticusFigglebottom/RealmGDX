
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141877cf0(undefined8 param_1,code *param_2,undefined8 *param_3,int *param_4,
                  undefined8 *param_5)

{
  char cVar1;
  longlong lVar2;
  longlong lVar3;
  undefined8 uVar4;
  undefined8 *puVar5;
  undefined1 auStack_a8 [32];
  longlong *plStack_88;
  code *pcStack_80;
  undefined1 auStack_78 [8];
  undefined1 auStack_70 [8];
  int aiStack_68 [2];
  int iStack_60;
  int iStack_5c;
  int iStack_58;
  int iStack_54;
  ulonglong uStack_50;
  
  uStack_50 = _DAT_1492dbf00 ^ (ulonglong)auStack_a8;
  *(undefined4 *)param_5 = 0;
  pcStack_80 = param_2;
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[1],0x22);
  if (cVar1 == '\0') {
    *(undefined4 *)param_5 = 2;
    *(undefined4 *)((longlong)param_5 + 4) = 1;
    *(undefined4 *)(param_5 + 1) = 0x22;
  }
  FUN_144db6640(param_3[1],auStack_78);
  cVar1 = func_0x000144db8840(*(undefined4 *)*param_3,0x18);
  if (cVar1 != '\0') {
    uVar4 = *param_3;
    lVar2 = func_0x000144db7520(uVar4);
    lVar3 = func_0x000144db7520(uVar4);
    if ((lVar3 != 0) || (lVar2 == 0)) goto LAB_141877dc0;
  }
  *param_5 = 2;
  *(undefined4 *)(param_5 + 1) = 0x18;
LAB_141877dc0:
  uVar4 = func_0x000144db7520(*param_3);
  puVar5 = (undefined8 *)(*pcStack_80)(param_1,&plStack_88,uVar4,auStack_78);
  FUN_144db4950(aiStack_68,*puVar5);
  if (param_4 != aiStack_68) {
    if ((&UNK_14592c548)[*param_4] != '\0') {
      FUN_144db7760(param_4);
    }
    *param_4 = aiStack_68[0];
    aiStack_68[0] = 0;
    param_4[2] = iStack_60;
    param_4[3] = iStack_5c;
    param_4[4] = iStack_58;
    param_4[5] = iStack_54;
  }
  if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
    FUN_144db7760(aiStack_68);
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
  FUN_14002dda0(auStack_70);
  FUN_14588fce0(uStack_50 ^ (ulonglong)auStack_a8);
  return;
}


