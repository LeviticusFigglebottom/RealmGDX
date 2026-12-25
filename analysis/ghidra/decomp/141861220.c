
void FUN_141861220(undefined8 param_1,code *param_2,undefined8 *param_3,undefined4 *param_4)

{
  char cVar1;
  undefined1 uVar2;
  undefined4 uVar3;
  undefined4 *puVar4;
  undefined4 *puVar5;
  undefined4 uVar6;
  undefined4 uVar7;
  undefined4 uVar8;
  undefined4 uVar9;
  undefined1 auStack_98 [16];
  undefined1 auStack_88 [8];
  undefined1 auStack_80 [72];
  
  puVar4 = param_4 + 1;
  *param_4 = 0;
  puVar5 = param_4 + 2;
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[7],1);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar4 = 7;
    *puVar5 = 1;
  }
  uVar2 = FUN_144e76440(param_3[7]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[6],2);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar4 = 6;
    *puVar5 = 2;
  }
  uVar3 = func_0x000144db73e0(param_3[6]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[5],3);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar4 = 5;
    *puVar5 = 3;
  }
  uVar6 = FUN_144db7460(param_3[5]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[4],0x1e);
  if (cVar1 == '\0') {
    *puVar4 = 4;
    *puVar5 = 0x1e;
    *param_4 = 2;
  }
  puVar5 = param_4 + 1;
  puVar4 = param_4 + 2;
  FUN_144db5cf0(param_3[4],auStack_88);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[3],3);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar5 = 3;
    *puVar4 = 3;
  }
  uVar7 = FUN_144db7460(param_3[3]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[2],3);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar5 = 2;
    *puVar4 = 3;
  }
  uVar8 = FUN_144db7460(param_3[2]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[1],3);
  if (cVar1 == '\0') {
    *puVar5 = 1;
    *puVar4 = 3;
    *param_4 = 2;
  }
  uVar9 = FUN_144db7460(param_3[1]);
  cVar1 = func_0x000144db8840(*(undefined4 *)*param_3,9);
  if (cVar1 == '\0') {
    *param_4 = 2;
    param_4[1] = 0;
    param_4[2] = 9;
  }
  FUN_144db58c0(*param_3,auStack_98);
  (*param_2)(param_1,auStack_98,uVar9,uVar8,uVar7,auStack_88,uVar6,uVar3,uVar2);
  FUN_14002db00(auStack_80);
  return;
}


