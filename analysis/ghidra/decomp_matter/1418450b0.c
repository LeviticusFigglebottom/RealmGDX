
undefined8 FUN_1418450b0(longlong param_1,undefined8 param_2,uint param_3)

{
  code *pcVar1;
  undefined8 uVar2;
  
  if (((int)param_3 < 0) || (*(int *)(param_1 + 0xd178) <= (int)param_3)) {
    FUN_144d5d680(&UNK_14619b1f0,&UNK_14619ae60,0x118,(longlong)(int)param_3,
                  (longlong)*(int *)(param_1 + 0xd178),&UNK_145fa30b4,&UNK_14619b1c0,&UNK_14592c57b,
                  0,0);
    FUN_144d88c40(param_2);
    return param_2;
  }
  if (param_3 < *(uint *)(param_1 + 0xd278)) {
    FUN_144d88920(param_2,*(longlong *)(param_1 + 0xd280) + (ulonglong)param_3 * 8);
    return param_2;
  }
  FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xee,param_3,*(uint *)(param_1 + 0xd278),
                &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  uVar2 = (*pcVar1)();
  return uVar2;
}


