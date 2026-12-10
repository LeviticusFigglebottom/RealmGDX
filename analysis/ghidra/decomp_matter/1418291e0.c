
void FUN_1418291e0(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
                  undefined8 *param_5,longlong param_6)

{
  code *pcVar1;
  char cVar2;
  undefined4 uVar3;
  undefined8 uVar4;
  longlong lVar5;
  int iVar6;
  undefined4 *puVar7;
  longlong lVar8;
  undefined4 *puVar9;
  longlong *aplStack_28 [2];
  
  if (2 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 2;
    return;
  }
  lVar5 = *(longlong *)(param_6 + 8);
  if (lVar5 == 0) {
    iVar6 = 0;
  }
  else {
    iVar6 = (int)*(undefined8 *)(lVar5 + -8);
  }
  if (iVar6 < (int)(2 - param_4)) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 2;
    return;
  }
  if ((int)param_4 < 1) {
    lVar8 = (longlong)(iVar6 + -2);
    if (iVar6 + -2 < 0) {
      if (lVar5 != 0) {
LAB_1418292bf:
        uVar4 = *(undefined8 *)(lVar5 + -8);
        goto LAB_1418292c3;
      }
    }
    else if (lVar5 != 0) {
      if (*(longlong *)(lVar5 + -8) <= lVar8) goto LAB_1418292bf;
      lVar5 = *(longlong *)(param_6 + 8);
      puVar7 = (undefined4 *)(lVar5 + lVar8 * 0x18);
      goto LAB_141829324;
    }
    uVar4 = 0;
LAB_1418292c3:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar7 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar9 = (undefined4 *)param_3[1];
    goto LAB_1418293a2;
  }
LAB_141829324:
  lVar8 = (longlong)(iVar6 + -1);
  if (iVar6 + -1 < 0) {
LAB_141829339:
    if (lVar5 != 0) {
      uVar4 = *(undefined8 *)(lVar5 + -8);
      goto LAB_141829356;
    }
  }
  else if (lVar5 != 0) {
    if (lVar8 < *(longlong *)(lVar5 + -8)) {
      puVar9 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar8 * 0x18);
LAB_1418293a2:
      *(undefined4 *)param_5 = 0;
      cVar2 = func_0x000144db8840(*puVar9,2);
      if (cVar2 == '\0') {
        *(undefined4 *)param_5 = 2;
        *(undefined4 *)((longlong)param_5 + 4) = 1;
        *(undefined4 *)(param_5 + 1) = 2;
      }
      uVar3 = func_0x000144db73e0(puVar9);
      cVar2 = func_0x000144db8840(*puVar7,0x18);
      if (cVar2 == '\0') {
        *param_5 = 2;
        *(undefined4 *)(param_5 + 1) = 0x18;
      }
      FUN_14182b4c0(aplStack_28,puVar7);
      (*param_2)(param_1,aplStack_28,uVar3);
      if ((((aplStack_28[0] != (longlong *)0x0) && (cVar2 = FUN_144de8da0(), cVar2 != '\0')) &&
          (aplStack_28[0] != (longlong *)0x0)) &&
         (cVar2 = FUN_144dde600(aplStack_28[0]), cVar2 != '\0')) {
        (**(code **)(*aplStack_28[0] + 0x148))(aplStack_28[0],0);
        FUN_144d5e390(aplStack_28[0],0);
      }
      return;
    }
    goto LAB_141829339;
  }
  uVar4 = 0;
LAB_141829356:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


