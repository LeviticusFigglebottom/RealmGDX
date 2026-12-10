
void FUN_141877d0a(undefined8 param_1,code *param_2,undefined8 *param_3,int *param_4,
                  undefined8 param_5,undefined1 param_6,undefined1 param_7,int param_8,
                  undefined8 param_9,undefined8 param_10,ulonglong param_11)

{
  undefined4 *puVar1;
  char cVar2;
  longlong lVar3;
  longlong lVar4;
  undefined8 uVar5;
  undefined8 *puVar6;
  undefined8 unaff_RBP;
  undefined8 unaff_RSI;
  undefined8 unaff_RDI;
  longlong in_R11;
  undefined8 unaff_R13;
  undefined8 unaff_R14;
  undefined8 unaff_R15;
  undefined1 uStack0000000000000000;
  longlong *plStackX_20;
  undefined8 *in_stack_000000d0;
  
  *(undefined8 *)(in_R11 + -0x10) = unaff_RBP;
  *(undefined8 *)(in_R11 + -0x18) = unaff_RSI;
  *(undefined8 *)(in_R11 + -0x20) = unaff_RDI;
  *(undefined8 *)(in_R11 + -0x30) = unaff_R13;
  *(undefined4 *)in_stack_000000d0 = 0;
  puVar1 = (undefined4 *)param_3[1];
  *(undefined8 *)(in_R11 + -0x38) = unaff_R14;
  *(undefined8 *)(in_R11 + -0x40) = unaff_R15;
  param_5 = param_2;
  cVar2 = func_0x000144db8840(*puVar1,0x22);
  if (cVar2 == '\0') {
    *(undefined4 *)in_stack_000000d0 = 2;
    *(undefined4 *)((longlong)in_stack_000000d0 + 4) = 1;
    *(undefined4 *)(in_stack_000000d0 + 1) = 0x22;
  }
  FUN_144db6640(param_3[1],&param_6);
  cVar2 = func_0x000144db8840(*(undefined4 *)*param_3,0x18);
  if (cVar2 != '\0') {
    uVar5 = *param_3;
    lVar3 = func_0x000144db7520(uVar5);
    lVar4 = func_0x000144db7520(uVar5);
    if ((lVar4 != 0) || (lVar3 == 0)) goto LAB_141877dc0;
  }
  *in_stack_000000d0 = 2;
  *(undefined4 *)(in_stack_000000d0 + 1) = 0x18;
LAB_141877dc0:
  uVar5 = func_0x000144db7520(*param_3);
  puVar6 = (undefined8 *)(*param_5)(param_1,&plStackX_20,uVar5,&param_6);
  FUN_144db4950(&param_8,*puVar6);
  if (param_4 != &param_8) {
    if ((&UNK_14592c548)[*param_4] != '\0') {
      FUN_144db7760(param_4);
    }
    *param_4 = param_8;
    param_8 = 0;
    param_4[2] = (int)param_9;
    param_4[3] = param_9._4_4_;
    param_4[4] = (int)param_10;
    param_4[5] = param_10._4_4_;
  }
  if ((&UNK_14592c548)[param_8] != '\0') {
    FUN_144db7760(&param_8);
  }
  if (plStackX_20 != (longlong *)0x0) {
    cVar2 = FUN_144de8da0();
    if (((cVar2 != '\0') && (plStackX_20 != (longlong *)0x0)) &&
       (cVar2 = FUN_144dde600(plStackX_20), cVar2 != '\0')) {
      (**(code **)(*plStackX_20 + 0x148))(plStackX_20,0);
      FUN_144d5e390(plStackX_20,0);
    }
    plStackX_20 = (longlong *)0x0;
  }
  FUN_14002dda0(&param_7);
  FUN_14588fce0(param_11 ^ (ulonglong)&uStack0000000000000000);
  return;
}


