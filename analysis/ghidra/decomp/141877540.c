
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141877540(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,int *param_5,
                  undefined8 *param_6,longlong param_7)

{
  longlong lVar1;
  code *pcVar2;
  char cVar3;
  undefined8 *puVar4;
  int iVar5;
  longlong lVar6;
  undefined4 *puVar7;
  undefined1 auStack_a8 [32];
  undefined8 uStack_88;
  undefined *puStack_80;
  undefined *puStack_78;
  undefined *puStack_70;
  undefined1 uStack_68;
  undefined1 uStack_60;
  longlong *plStack_58;
  undefined1 auStack_50 [8];
  int aiStack_48 [2];
  int iStack_40;
  int iStack_3c;
  int iStack_38;
  int iStack_34;
  ulonglong uStack_30;
  
  uStack_30 = _DAT_1492dbf00 ^ (ulonglong)auStack_a8;
  if (1 < param_4) {
    *(undefined4 *)param_6 = 3;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_141877754;
  }
  lVar1 = *(longlong *)(param_7 + 8);
  if (lVar1 == 0) {
    iVar5 = 0;
  }
  else {
    iVar5 = (int)*(undefined8 *)(lVar1 + -8);
  }
  if (iVar5 < (int)(1 - param_4)) {
    *(undefined4 *)param_6 = 4;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_141877754;
  }
  if (0 < (int)param_4) {
    puVar7 = (undefined4 *)*param_3;
LAB_14187765b:
    *(undefined4 *)param_6 = 0;
    cVar3 = func_0x000144db8840(*puVar7,4);
    if (cVar3 == '\0') {
      *param_6 = 2;
      *(undefined4 *)(param_6 + 1) = 4;
    }
    FUN_144db7260(puVar7,auStack_50);
    puVar4 = (undefined8 *)(*param_2)(param_1,&plStack_58,auStack_50);
    FUN_144db4950(aiStack_48,*puVar4);
    if (param_5 != aiStack_48) {
      if ((&UNK_14592c548)[*param_5] != '\0') {
        FUN_144db7760(param_5);
      }
      *param_5 = aiStack_48[0];
      aiStack_48[0] = 0;
      param_5[2] = iStack_40;
      param_5[3] = iStack_3c;
      param_5[4] = iStack_38;
      param_5[5] = iStack_34;
    }
    if ((&UNK_14592c548)[aiStack_48[0]] != '\0') {
      FUN_144db7760(aiStack_48);
    }
    if (plStack_58 != (longlong *)0x0) {
      cVar3 = FUN_144de8da0();
      if (((cVar3 != '\0') && (plStack_58 != (longlong *)0x0)) &&
         (cVar3 = FUN_144dde600(plStack_58), cVar3 != '\0')) {
        (**(code **)(*plStack_58 + 0x148))(plStack_58,0);
        FUN_144d5e390(plStack_58,0);
      }
      plStack_58 = (longlong *)0x0;
    }
    FUN_14002df10(auStack_50);
FUN_141877754:
    FUN_14588fce0(uStack_30 ^ (ulonglong)auStack_a8);
    return;
  }
  iVar5 = (iVar5 - param_4) - (1 - param_4);
  lVar6 = (longlong)iVar5;
  if (iVar5 < 0) {
LAB_1418775ed:
    if (lVar1 != 0) {
      uStack_88 = *(undefined8 *)(lVar1 + -8);
      goto LAB_1418775fa;
    }
  }
  else if (lVar1 != 0) {
    if (lVar6 < *(longlong *)(lVar1 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(param_7 + 8) + lVar6 * 0x18);
      goto LAB_14187765b;
    }
    goto LAB_1418775ed;
  }
  uStack_88 = 0;
LAB_1418775fa:
  uStack_60 = 1;
  uStack_68 = 0;
  puStack_70 = &UNK_14592c57b;
  puStack_78 = &UNK_14592f1f0;
  puStack_80 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  (*pcVar2)();
  return;
}


