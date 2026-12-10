
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141844370(longlong param_1,undefined8 param_2)

{
  code *pcVar1;
  int *piVar2;
  int iVar3;
  uint uVar4;
  int iVar5;
  int iVar6;
  int iVar7;
  undefined1 auStack_f8 [32];
  ulonglong uStack_d8;
  undefined *puStack_d0;
  undefined *puStack_c8;
  undefined *puStack_c0;
  undefined1 uStack_b8;
  undefined1 uStack_b0;
  undefined1 auStack_a8 [8];
  int iStack_a0;
  int iStack_9c;
  int iStack_98;
  undefined8 uStack_90;
  int aiStack_88 [6];
  int aiStack_70 [2];
  int iStack_68;
  int iStack_64;
  int iStack_60;
  int iStack_5c;
  int aiStack_58 [2];
  int iStack_50;
  int iStack_4c;
  int iStack_48;
  int iStack_44;
  ulonglong uStack_40;
  
  uStack_40 = _DAT_1492dbf00 ^ (ulonglong)auStack_f8;
  uStack_90 = param_2;
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  FUN_144e664a0(param_2);
  iVar6 = 0;
  if (0 < *(int *)(param_1 + 0x160)) {
    do {
      iVar5 = 0;
      if (0 < *(int *)(param_1 + 0x164)) {
        do {
          iVar3 = *(int *)(param_1 + 0x15c);
          iVar7 = 0;
          if (0 < iVar3) {
            do {
              uVar4 = (iVar6 * *(int *)(param_1 + 0x164) + iVar5) * iVar3 + iVar7;
              if ((uVar4 < *(uint *)(param_1 + 0xd300)) &&
                 (*(char *)((ulonglong)uVar4 + *(longlong *)(param_1 + 0xd308)) != '\0')) {
                FUN_144d88c40(auStack_a8);
                iStack_a0 = iVar7;
                iStack_9c = iVar6;
                iStack_98 = iVar5;
                func_0x000144db3130(aiStack_70,&iStack_a0);
                FUN_144db4a10(aiStack_88,&UNK_14619b554);
                piVar2 = (int *)FUN_144d89320(auStack_a8,aiStack_88);
                if (piVar2 != aiStack_70) {
                  if ((&UNK_14592c548)[*piVar2] != '\0') {
                    FUN_144db7760();
                  }
                  *piVar2 = 0;
                  *piVar2 = aiStack_70[0];
                  piVar2[2] = iStack_68;
                  piVar2[3] = iStack_64;
                  piVar2[4] = iStack_60;
                  piVar2[5] = iStack_5c;
                  aiStack_70[0] = 0;
                }
                if ((&UNK_14592c548)[aiStack_88[0]] != '\0') {
                  FUN_144db7760(aiStack_88);
                }
                if ((&UNK_14592c548)[aiStack_70[0]] != '\0') {
                  FUN_144db7760(aiStack_70);
                }
                uStack_d8 = (ulonglong)*(uint *)(param_1 + 0xd300);
                if (*(uint *)(param_1 + 0xd300) <= uVar4) {
                  uStack_b0 = 1;
                  uStack_b8 = 0;
                  puStack_c0 = &UNK_14592c57b;
                  puStack_c8 = &UNK_14592f2a0;
                  puStack_d0 = &UNK_14592f1f8;
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar4);
                  FUN_144d5cf00();
                  pcVar1 = (code *)swi(3);
                  (*pcVar1)();
                  return;
                }
                func_0x000144db48d0(aiStack_58,
                                    *(byte *)((ulonglong)uVar4 + *(longlong *)(param_1 + 0xd308)) -
                                    1);
                FUN_144db4a10(aiStack_88,&UNK_145d9eb20);
                piVar2 = (int *)FUN_144d89320(auStack_a8,aiStack_88);
                if (piVar2 != aiStack_58) {
                  if ((&UNK_14592c548)[*piVar2] != '\0') {
                    FUN_144db7760(piVar2);
                  }
                  *piVar2 = 0;
                  *piVar2 = aiStack_58[0];
                  piVar2[2] = iStack_50;
                  piVar2[3] = iStack_4c;
                  piVar2[4] = iStack_48;
                  piVar2[5] = iStack_44;
                  aiStack_58[0] = 0;
                }
                if ((&UNK_14592c548)[aiStack_88[0]] != '\0') {
                  FUN_144db7760(aiStack_88);
                }
                if ((&UNK_14592c548)[aiStack_58[0]] != '\0') {
                  FUN_144db7760(aiStack_58);
                }
                FUN_144db46d0(aiStack_88,auStack_a8);
                FUN_144e6c7a0(uStack_90,aiStack_88);
                if ((&UNK_14592c548)[aiStack_88[0]] != '\0') {
                  FUN_144db7760(aiStack_88);
                }
                func_0x000144d88d50(auStack_a8);
              }
              iVar3 = *(int *)(param_1 + 0x15c);
              iVar7 = iVar7 + 1;
            } while (iVar7 < iVar3);
          }
          iVar5 = iVar5 + 1;
        } while (iVar5 < *(int *)(param_1 + 0x164));
      }
      iVar6 = iVar6 + 1;
    } while (iVar6 < *(int *)(param_1 + 0x160));
  }
  FUN_14588fce0(uStack_40 ^ (ulonglong)auStack_f8);
  return;
}


