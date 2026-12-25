
void FUN_14182e390(undefined8 param_1,uint param_2,uint *param_3)

{
  code *pcVar1;
  ulonglong uVar2;
  undefined8 uStack_18;
  undefined4 uStack_10;
  
  uVar2 = (ulonglong)param_2;
  if (param_2 < *param_3) {
    uStack_18 = *(undefined8 *)(*(longlong *)(param_3 + 2) + uVar2 * 0xc);
    uStack_10 = *(undefined4 *)(*(longlong *)(param_3 + 2) + 8 + uVar2 * 0xc);
    FUN_141833cb0(param_1,&uStack_18,param_2 * -0x7a143589 + 1 ^ param_3[4]);
    return;
  }
  FUN_144d5d680(&UNK_14619b9b8,&UNK_14592f2a8,0xf2,uVar2,*param_3,&UNK_14592f1f8,&UNK_14592f2a0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


