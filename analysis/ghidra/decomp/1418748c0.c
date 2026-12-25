
void FUN_1418748c0(longlong param_1,uint param_2,undefined8 *param_3,undefined4 param_4,
                  undefined1 param_5)

{
  undefined8 *puVar1;
  undefined8 uVar2;
  undefined8 uVar3;
  longlong lVar4;
  
  if (param_2 < 0x100) {
    uVar2 = *param_3;
    uVar3 = param_3[1];
    lVar4 = (longlong)(int)param_2 * 0x1c;
    *(undefined4 *)(lVar4 + 0x180 + param_1) = param_4;
    puVar1 = (undefined8 *)(lVar4 + 0x170 + param_1);
    *puVar1 = uVar2;
    puVar1[1] = uVar3;
    *(undefined1 *)(lVar4 + 0x184 + param_1) = param_5;
    return;
  }
  FUN_144d5d680(&UNK_14619f5d0,&UNK_14619f470,0x79,(longlong)(int)param_2,0x100,&UNK_145fa30b4,
                &UNK_14619f5c0,&UNK_14592c57b,0,0);
  return;
}


