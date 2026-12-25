
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418461d0(longlong param_1)

{
  longlong lVar1;
  code *pcVar2;
  bool bVar3;
  bool bVar4;
  bool bVar5;
  char cVar6;
  undefined4 uVar7;
  int iVar8;
  undefined8 uVar9;
  int iVar10;
  undefined4 *puVar11;
  uint uVar12;
  ulonglong uVar13;
  undefined1 auStack_d8 [32];
  ulonglong uStack_b8;
  undefined *puStack_b0;
  undefined *puStack_a8;
  undefined *puStack_a0;
  undefined1 uStack_98;
  undefined1 uStack_90;
  undefined4 uStack_88;
  int aiStack_80 [2];
  undefined8 uStack_78;
  undefined8 uStack_70;
  int aiStack_68 [6];
  int aiStack_50 [6];
  ulonglong uStack_38;
  
  uStack_38 = _DAT_1492dbf00 ^ (ulonglong)auStack_d8;
  bVar5 = false;
  bVar4 = false;
  bVar3 = false;
  uStack_88 = 0;
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  uVar13 = 0;
  if (0 < *(int *)(param_1 + 0xd178)) {
    puVar11 = (undefined4 *)(param_1 + 0x1ac);
    do {
      uStack_b8 = (ulonglong)*(uint *)(param_1 + 0xd278);
      if (*(uint *)(param_1 + 0xd278) <= (uint)uVar13) {
        uStack_90 = 1;
        uStack_98 = 0;
        puStack_a0 = &UNK_14592c57b;
        puStack_a8 = &UNK_14592f2a0;
        puStack_b0 = &UNK_14592f1f8;
        FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xf2,uVar13);
        FUN_144d5cf00();
        pcVar2 = (code *)swi(3);
        (*pcVar2)();
        return;
      }
      aiStack_80[0] = 0;
      uStack_78 = 0;
      uStack_70 = 0;
      lVar1 = *(longlong *)(param_1 + 0xd280) + uVar13 * 8;
      FUN_144db4a10(aiStack_68,&UNK_14619b118);
      uVar9 = FUN_144d8d890(lVar1,aiStack_50,aiStack_68,aiStack_80);
      uVar7 = FUN_141831590(param_1,uVar9);
      puVar11[-2] = uVar7;
      if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
        FUN_144db7760(aiStack_50);
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      aiStack_80[0] = 0;
      uStack_78 = 0;
      uStack_70 = 0;
      FUN_144db4a10(aiStack_68,&UNK_14619b128);
      uVar9 = FUN_144d8d890(lVar1,aiStack_50,aiStack_68,aiStack_80);
      uVar7 = FUN_141831590(param_1,uVar9);
      *puVar11 = uVar7;
      if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
        FUN_144db7760(aiStack_50);
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      aiStack_80[0] = 0;
      uStack_78 = 0;
      uStack_70 = 0;
      FUN_144db4a10(aiStack_68,&UNK_14619b138);
      uVar9 = FUN_144d8d890(lVar1,aiStack_50,aiStack_68,aiStack_80);
      uVar7 = FUN_141831590(param_1,uVar9);
      puVar11[2] = uVar7;
      if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
        FUN_144db7760(aiStack_50);
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      aiStack_80[0] = 0;
      uStack_78 = 0;
      uStack_70 = 0;
      FUN_144db4a10(aiStack_68,&UNK_14619b148);
      uVar9 = FUN_144d8d890(lVar1,aiStack_50,aiStack_68,aiStack_80);
      uVar7 = FUN_141831590(param_1,uVar9);
      puVar11[4] = uVar7;
      if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
        FUN_144db7760(aiStack_50);
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      FUN_144db4a10(aiStack_80,&UNK_14619b158);
      cVar6 = FUN_144d8e330(lVar1,aiStack_80);
      if (cVar6 == '\0') {
        iVar10 = 0;
      }
      else {
        FUN_144db4a10(aiStack_68,&UNK_14619b158);
        bVar3 = true;
        uVar9 = FUN_144d8a7f0(lVar1,aiStack_68);
        iVar8 = FUN_141831590(param_1,uVar9);
        iVar10 = 0;
        if (0 < iVar8) {
          iVar10 = iVar8;
        }
      }
      puVar11[8] = iVar10;
      if ((bVar3) && (bVar3 = false, (&UNK_14592c548)[aiStack_68[0]] != '\0')) {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      aiStack_80[0] = 0;
      uStack_78 = 0;
      uStack_70 = 0;
      FUN_144db4a10(aiStack_68,&UNK_14619b164);
      uVar9 = FUN_144d8d890(lVar1,aiStack_50,aiStack_68,aiStack_80);
      uVar7 = FUN_141831590(param_1,uVar9);
      puVar11[9] = uVar7;
      if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
        FUN_144db7760(aiStack_50);
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      aiStack_80[0] = 0;
      uStack_78 = 0;
      uStack_70 = 0;
      FUN_144db4a10(aiStack_68,&UNK_14619b16c);
      uVar9 = FUN_144d8d890(lVar1,aiStack_50,aiStack_68,aiStack_80);
      uVar7 = FUN_141831590(param_1,uVar9);
      puVar11[10] = uVar7;
      if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
        FUN_144db7760(aiStack_50);
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      FUN_144db4a10(aiStack_80,&UNK_14619b178);
      cVar6 = FUN_144d8e330(lVar1,aiStack_80);
      if (cVar6 == '\0') {
        iVar10 = 0;
      }
      else {
        FUN_144db4a10(aiStack_68,&UNK_14619b178);
        bVar4 = true;
        uVar9 = FUN_144d8a7f0(lVar1,aiStack_68);
        iVar8 = FUN_141831590(param_1,uVar9);
        iVar10 = 0;
        if (0 < iVar8) {
          iVar10 = iVar8;
        }
      }
      puVar11[0x11] = iVar10;
      if ((bVar4) && (bVar4 = false, (&UNK_14592c548)[aiStack_68[0]] != '\0')) {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      aiStack_80[0] = 0;
      uStack_78 = 0;
      uStack_70 = 0;
      FUN_144db4a10(aiStack_68,&UNK_14619b188);
      uVar9 = FUN_144d8d890(lVar1,aiStack_50,aiStack_68,aiStack_80);
      uVar7 = FUN_141831590(param_1,uVar9);
      puVar11[0x12] = uVar7;
      if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
        FUN_144db7760(aiStack_50);
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      aiStack_80[0] = 0;
      uStack_78 = 0;
      uStack_70 = 0;
      FUN_144db4a10(aiStack_68,&UNK_14619b194);
      uVar9 = FUN_144d8d890(lVar1,aiStack_50,aiStack_68,aiStack_80);
      uVar7 = FUN_141831590(param_1,uVar9);
      puVar11[0x13] = uVar7;
      if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
        FUN_144db7760(aiStack_50);
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      FUN_144db4a10(aiStack_80,&UNK_14619b1a0);
      cVar6 = FUN_144d8e330(lVar1,aiStack_80);
      if (cVar6 == '\0') {
        iVar10 = 0;
      }
      else {
        FUN_144db4a10(aiStack_68,&UNK_14619b1a0);
        bVar5 = true;
        uVar9 = FUN_144d8a7f0(lVar1,aiStack_68);
        iVar8 = FUN_141831590(param_1,uVar9);
        iVar10 = 0;
        if (0 < iVar8) {
          iVar10 = iVar8;
        }
      }
      puVar11[0x1a] = iVar10;
      if ((bVar5) && (bVar5 = false, (&UNK_14592c548)[aiStack_68[0]] != '\0')) {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      aiStack_80[0] = 0;
      uStack_78 = 0;
      uStack_70 = 0;
      FUN_144db4a10(aiStack_68,&UNK_14619b1b0);
      uVar9 = FUN_144d8d890(lVar1,aiStack_50,aiStack_68,aiStack_80);
      uVar7 = FUN_141831590(param_1,uVar9);
      puVar11[0x17] = uVar7;
      if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
        FUN_144db7760(aiStack_50);
      }
      if ((&UNK_14592c548)[aiStack_68[0]] != '\0') {
        FUN_144db7760(aiStack_68);
      }
      if ((&UNK_14592c548)[aiStack_80[0]] != '\0') {
        FUN_144db7760(aiStack_80);
      }
      uVar12 = (uint)uVar13 + 1;
      uVar13 = (ulonglong)uVar12;
      puVar11 = puVar11 + 0x34;
    } while ((int)uVar12 < *(int *)(param_1 + 0xd178));
  }
  FUN_14588fce0(uStack_38 ^ (ulonglong)auStack_d8);
  return;
}


