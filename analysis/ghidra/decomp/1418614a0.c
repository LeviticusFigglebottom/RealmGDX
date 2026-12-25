
void FUN_1418614a0(undefined8 param_1,code *param_2,undefined8 *param_3,undefined4 *param_4)

{
  undefined4 *puVar1;
  undefined4 *puVar2;
  char cVar3;
  undefined4 uVar4;
  undefined4 uVar5;
  undefined4 uVar6;
  undefined4 uVar7;
  undefined4 uVar8;
  
  *param_4 = 0;
  puVar1 = param_4 + 1;
  puVar2 = param_4 + 2;
  cVar3 = func_0x000144db8840(*(undefined4 *)param_3[4],2);
  if (cVar3 == '\0') {
    *param_4 = 2;
    *puVar1 = 4;
    *puVar2 = 2;
  }
  uVar4 = func_0x000144db73e0(param_3[4]);
  cVar3 = func_0x000144db8840(*(undefined4 *)param_3[3],2);
  if (cVar3 == '\0') {
    *param_4 = 2;
    *puVar1 = 3;
    *puVar2 = 2;
  }
  uVar5 = func_0x000144db73e0(param_3[3]);
  cVar3 = func_0x000144db8840(*(undefined4 *)param_3[2],2);
  if (cVar3 == '\0') {
    *param_4 = 2;
    *puVar1 = 2;
    *puVar2 = 2;
  }
  uVar6 = func_0x000144db73e0(param_3[2]);
  cVar3 = func_0x000144db8840(*(undefined4 *)param_3[1],2);
  if (cVar3 == '\0') {
    *puVar1 = 1;
    *puVar2 = 2;
    *param_4 = 2;
  }
  uVar7 = func_0x000144db73e0(param_3[1]);
  cVar3 = func_0x000144db8840(*(undefined4 *)*param_3,2);
  if (cVar3 == '\0') {
    *param_4 = 2;
    param_4[1] = 0;
    param_4[2] = 2;
  }
  uVar8 = func_0x000144db73e0(*param_3);
  (*param_2)(param_1,uVar8,uVar7,uVar6,uVar5,uVar4);
  return;
}


