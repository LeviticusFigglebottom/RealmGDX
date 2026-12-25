
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141829dd0(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,int *param_5,
                  undefined8 *param_6,longlong param_7)

{
  longlong lVar1;
  code *pcVar2;
  char cVar3;
  int iVar4;
  longlong lVar5;
  undefined4 *puVar6;
  undefined4 uVar7;
  undefined1 auStack_b8 [32];
  undefined8 uStack_98;
  undefined *puStack_90;
  undefined *puStack_88;
  undefined *puStack_80;
  undefined1 uStack_78;
  undefined1 uStack_70;
  undefined1 auStack_68 [16];
  int aiStack_58 [2];
  int iStack_50;
  int iStack_4c;
  int iStack_48;
  int iStack_44;
  ulonglong uStack_40;
  
  uStack_40 = _DAT_1492dbf00 ^ (ulonglong)auStack_b8;
  if (1 < param_4) {
    *(undefined4 *)param_6 = 3;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_141829f9a;
  }
  lVar1 = *(longlong *)(param_7 + 8);
  iVar4 = 0;
  if (lVar1 != 0) {
    iVar4 = (int)*(undefined8 *)(lVar1 + -8);
  }
  if (iVar4 < (int)(1 - param_4)) {
    *(undefined4 *)param_6 = 4;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_141829f9a;
  }
  if (0 < (int)param_4) {
    puVar6 = (undefined4 *)*param_3;
LAB_141829ef5:
    *(undefined4 *)param_6 = 0;
    cVar3 = func_0x000144db8840(*puVar6,10);
    if (cVar3 == '\0') {
      *param_6 = 2;
      *(undefined4 *)(param_6 + 1) = 10;
    }
    FUN_144db59c0(puVar6,auStack_68);
    uVar7 = (*param_2)(param_1,auStack_68);
    func_0x000144db4910(aiStack_58,uVar7);
    if (param_5 != aiStack_58) {
      if ((&UNK_14592c548)[*param_5] != '\0') {
        FUN_144db7760(param_5);
      }
      *param_5 = aiStack_58[0];
      aiStack_58[0] = 0;
      param_5[2] = iStack_50;
      param_5[3] = iStack_4c;
      param_5[4] = iStack_48;
      param_5[5] = iStack_44;
    }
    if ((&UNK_14592c548)[aiStack_58[0]] != '\0') {
      FUN_144db7760(aiStack_58);
    }
FUN_141829f9a:
    FUN_14588fce0(uStack_40 ^ (ulonglong)auStack_b8);
    return;
  }
  iVar4 = (iVar4 - param_4) - (1 - param_4);
  lVar5 = (longlong)iVar4;
  if (iVar4 < 0) {
LAB_141829e86:
    if (lVar1 != 0) {
      uStack_98 = *(undefined8 *)(lVar1 + -8);
      goto LAB_141829e94;
    }
  }
  else if (lVar1 != 0) {
    if (lVar5 < *(longlong *)(lVar1 + -8)) {
      puVar6 = (undefined4 *)(*(longlong *)(param_7 + 8) + lVar5 * 0x18);
      goto LAB_141829ef5;
    }
    goto LAB_141829e86;
  }
  uStack_98 = 0;
LAB_141829e94:
  uStack_70 = 1;
  uStack_78 = 0;
  puStack_80 = &UNK_14592c57b;
  puStack_88 = &UNK_14592f1f0;
  puStack_90 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar5);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  (*pcVar2)();
  return;
}


