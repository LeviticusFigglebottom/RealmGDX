
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14182af10(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,int *param_5,
                  undefined8 *param_6,longlong param_7)

{
  longlong lVar1;
  code *pcVar2;
  char cVar3;
  undefined4 uVar4;
  undefined8 uVar5;
  int iVar6;
  longlong lVar7;
  undefined4 *puVar8;
  undefined1 auStack_b8 [32];
  undefined8 uStack_98;
  undefined *puStack_90;
  undefined *puStack_88;
  undefined *puStack_80;
  undefined1 uStack_78;
  undefined1 uStack_70;
  undefined1 auStack_68 [8];
  int aiStack_60 [2];
  int iStack_58;
  int iStack_54;
  int iStack_50;
  int iStack_4c;
  ulonglong uStack_48;
  
  uStack_48 = _DAT_1492dbf00 ^ (ulonglong)auStack_b8;
  if (1 < param_4) {
    *(undefined4 *)param_6 = 3;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_14182b0e2;
  }
  lVar1 = *(longlong *)(param_7 + 8);
  iVar6 = 0;
  if (lVar1 != 0) {
    iVar6 = (int)*(undefined8 *)(lVar1 + -8);
  }
  if (iVar6 < (int)(1 - param_4)) {
    *(undefined4 *)param_6 = 4;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_14182b0e2;
  }
  if (0 < (int)param_4) {
    puVar8 = (undefined4 *)*param_3;
LAB_14182b035:
    *(undefined4 *)param_6 = 0;
    cVar3 = func_0x000144db8840(*puVar8,2);
    if (cVar3 == '\0') {
      *param_6 = 2;
      *(undefined4 *)(param_6 + 1) = 2;
    }
    uVar4 = func_0x000144db73e0(puVar8);
    uVar5 = (*param_2)(param_1,auStack_68,uVar4);
    func_0x000144db47c0(aiStack_60,uVar5);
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
    FUN_14002df10(auStack_68);
FUN_14182b0e2:
    FUN_14588fce0(uStack_48 ^ (ulonglong)auStack_b8);
    return;
  }
  iVar6 = (iVar6 - param_4) - (1 - param_4);
  lVar7 = (longlong)iVar6;
  if (iVar6 < 0) {
LAB_14182afc6:
    if (lVar1 != 0) {
      uStack_98 = *(undefined8 *)(lVar1 + -8);
      goto LAB_14182afd4;
    }
  }
  else if (lVar1 != 0) {
    if (lVar7 < *(longlong *)(lVar1 + -8)) {
      puVar8 = (undefined4 *)(*(longlong *)(param_7 + 8) + lVar7 * 0x18);
      goto LAB_14182b035;
    }
    goto LAB_14182afc6;
  }
  uStack_98 = 0;
LAB_14182afd4:
  uStack_70 = 1;
  uStack_78 = 0;
  puStack_80 = &UNK_14592c57b;
  puStack_88 = &UNK_14592f1f0;
  puStack_90 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  (*pcVar2)();
  return;
}


