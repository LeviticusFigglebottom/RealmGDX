
void FUN_141851ef0(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
                  undefined8 *param_5,longlong param_6)

{
  longlong lVar1;
  code *pcVar2;
  char cVar3;
  int iVar4;
  undefined8 uVar5;
  longlong lVar6;
  undefined4 *puVar7;
  longlong *aplStack_18 [2];
  
  if (1 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 1;
    return;
  }
  lVar1 = *(longlong *)(param_6 + 8);
  if (lVar1 == 0) {
    iVar4 = 0;
  }
  else {
    iVar4 = (int)*(undefined8 *)(lVar1 + -8);
  }
  if (iVar4 < (int)(1 - param_4)) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 1;
    return;
  }
  if (0 < (int)param_4) {
    puVar7 = (undefined4 *)*param_3;
LAB_14185200e:
    *(undefined4 *)param_5 = 0;
    cVar3 = func_0x000144db8840(*puVar7,0x18);
    if (cVar3 == '\0') {
      *param_5 = 2;
      *(undefined4 *)(param_5 + 1) = 0x18;
    }
    FUN_14182b4c0(aplStack_18,puVar7);
    (*param_2)(param_1,aplStack_18);
    if (aplStack_18[0] != (longlong *)0x0) {
      cVar3 = FUN_144de8da0();
      if ((cVar3 != '\0') && (aplStack_18[0] != (longlong *)0x0)) {
        cVar3 = FUN_144dde600(aplStack_18[0]);
        if (cVar3 != '\0') {
          (**(code **)(*aplStack_18[0] + 0x148))(aplStack_18[0],0);
          FUN_144d5e390(aplStack_18[0],0);
        }
      }
    }
    return;
  }
  lVar6 = (longlong)(iVar4 + -1);
  if (iVar4 + -1 < 0) {
LAB_141851fa0:
    if (lVar1 != 0) {
      uVar5 = *(undefined8 *)(lVar1 + -8);
      goto LAB_141851fad;
    }
  }
  else if (lVar1 != 0) {
    if (lVar6 < *(longlong *)(lVar1 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar6 * 0x18);
      goto LAB_14185200e;
    }
    goto LAB_141851fa0;
  }
  uVar5 = 0;
LAB_141851fad:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6,uVar5,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  (*pcVar2)();
  return;
}


