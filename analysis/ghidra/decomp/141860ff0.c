
void FUN_141860ff0(undefined8 param_1,code *param_2,undefined8 *param_3,undefined4 *param_4)

{
  char cVar1;
  undefined1 uVar2;
  undefined4 uVar3;
  undefined4 *puVar4;
  undefined4 *puVar5;
  undefined4 uVar6;
  undefined4 uVar7;
  undefined1 auStack_88 [12];
  undefined1 auStack_7c [12];
  undefined1 auStack_70 [8];
  undefined1 auStack_68 [48];
  
  *param_4 = 0;
  puVar4 = param_4 + 1;
  puVar5 = param_4 + 2;
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[6],1);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar4 = 6;
    *puVar5 = 1;
  }
  uVar2 = FUN_144e76440(param_3[6]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[5],2);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar4 = 5;
    *puVar5 = 2;
  }
  uVar3 = func_0x000144db73e0(param_3[5]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[4],0x1e);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar4 = 4;
    *puVar5 = 0x1e;
  }
  FUN_144db5cf0(param_3[4],auStack_70);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[3],3);
  if (cVar1 == '\0') {
    *puVar4 = 3;
    *puVar5 = 3;
    *param_4 = 2;
  }
  puVar5 = param_4 + 2;
  puVar4 = param_4 + 1;
  uVar6 = FUN_144db7460(param_3[3]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[2],3);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar4 = 2;
    *puVar5 = 3;
  }
  uVar7 = FUN_144db7460(param_3[2]);
  cVar1 = func_0x000144db8840(*(undefined4 *)param_3[1],9);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar4 = 1;
    *puVar5 = 9;
  }
  FUN_144db58c0(param_3[1],auStack_88);
  cVar1 = func_0x000144db8840(*(undefined4 *)*param_3,9);
  if (cVar1 == '\0') {
    *param_4 = 2;
    *puVar4 = 0;
    *puVar5 = 9;
  }
  FUN_144db58c0(*param_3,auStack_7c);
  (*param_2)(param_1,auStack_7c,auStack_88,uVar7,uVar6,auStack_70,uVar3,uVar2);
  FUN_14002db00(auStack_68);
  return;
}


