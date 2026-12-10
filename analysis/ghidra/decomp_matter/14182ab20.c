
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14182ab20(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,int *param_5,
                  undefined8 *param_6,longlong param_7)

{
  longlong lVar1;
  code *pcVar2;
  char cVar3;
  undefined8 uVar4;
  int iVar5;
  longlong lVar6;
  undefined4 *puVar7;
  undefined1 auStack_c8 [32];
  undefined8 uStack_a8;
  undefined *puStack_a0;
  undefined *puStack_98;
  undefined *puStack_90;
  undefined1 uStack_88;
  undefined1 uStack_80;
  undefined1 auStack_78 [8];
  undefined1 auStack_70 [16];
  int aiStack_60 [2];
  int iStack_58;
  int iStack_54;
  int iStack_50;
  int iStack_4c;
  ulonglong uStack_48;
  
  uStack_48 = _DAT_1492dbf00 ^ (ulonglong)auStack_c8;
  if (1 < param_4) {
    *(undefined4 *)param_6 = 3;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_14182acfc;
  }
  lVar1 = *(longlong *)(param_7 + 8);
  iVar5 = 0;
  if (lVar1 != 0) {
    iVar5 = (int)*(undefined8 *)(lVar1 + -8);
  }
  if (iVar5 < (int)(1 - param_4)) {
    *(undefined4 *)param_6 = 4;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_14182acfc;
  }
  if (0 < (int)param_4) {
    puVar7 = (undefined4 *)*param_3;
LAB_14182ac48:
    *(undefined4 *)param_6 = 0;
    cVar3 = func_0x000144db8840(*puVar7,10);
    if (cVar3 == '\0') {
      *param_6 = 2;
      *(undefined4 *)(param_6 + 1) = 10;
    }
    FUN_144db59c0(puVar7,auStack_70);
    uVar4 = (*param_2)(param_1,auStack_78,auStack_70);
    FUN_144db46d0(aiStack_60,uVar4);
    if (param_5 != aiStack_60) {
      if ((&UNK_14592c548)[*param_5] != '\0') {
        FUN_144db7760(param_5);
      }
      *param_5 = aiStack_60[0];
      aiStack_60[0] = 0;
      param_5[2] = iStack_58;
      param_5[3] = iStack_54;
      param_5[4] = iStack_50;
      param_5[5] = iStack_4c;
    }
    if ((&UNK_14592c548)[aiStack_60[0]] != '\0') {
      FUN_144db7760(aiStack_60);
    }
    func_0x000144d88d50(auStack_78);
FUN_14182acfc:
    FUN_14588fce0(uStack_48 ^ (ulonglong)auStack_c8);
    return;
  }
  iVar5 = (iVar5 - param_4) - (1 - param_4);
  lVar6 = (longlong)iVar5;
  if (iVar5 < 0) {
LAB_14182abd9:
    if (lVar1 != 0) {
      uStack_a8 = *(undefined8 *)(lVar1 + -8);
      goto LAB_14182abe7;
    }
  }
  else if (lVar1 != 0) {
    if (lVar6 < *(longlong *)(lVar1 + -8)) {
      puVar7 = (undefined4 *)(*(longlong *)(param_7 + 8) + lVar6 * 0x18);
      goto LAB_14182ac48;
    }
    goto LAB_14182abd9;
  }
  uStack_a8 = 0;
LAB_14182abe7:
  uStack_80 = 1;
  uStack_88 = 0;
  puStack_90 = &UNK_14592c57b;
  puStack_98 = &UNK_14592f1f0;
  puStack_a0 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar6);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  (*pcVar2)();
  return;
}


