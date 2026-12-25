
/* WARNING: Removing unreachable block (ram,0x00014184145e) */
/* WARNING: Removing unreachable block (ram,0x000141841521) */
/* WARNING: Removing unreachable block (ram,0x000141841528) */
/* WARNING: Removing unreachable block (ram,0x00014184152a) */
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418412c0(longlong param_1,int *param_2,longlong param_3,undefined8 param_4,int param_5,
                  undefined4 *param_6)

{
  longlong *plVar1;
  code *pcVar2;
  bool bVar3;
  bool bVar4;
  ulonglong *puVar5;
  undefined8 uVar6;
  int iVar7;
  longlong lVar8;
  undefined1 auStack_c8 [32];
  undefined *puStack_a8;
  undefined1 uStack_a0;
  undefined4 uStack_98;
  ulonglong uStack_88;
  undefined1 auStack_80 [8];
  undefined *puStack_78;
  undefined8 uStack_70;
  undefined1 auStack_68 [8];
  int aiStack_60 [2];
  int iStack_58;
  int iStack_54;
  int iStack_50;
  int iStack_4c;
  ulonglong uStack_48;
  
  uStack_48 = _DAT_1492dbf00 ^ (ulonglong)auStack_c8;
  uStack_88 = uStack_88 & 0xffffffff00000000;
  *param_2 = 0;
  bVar3 = false;
  param_2[2] = 0;
  param_2[3] = 0;
  param_2[4] = 0;
  param_2[5] = 0;
  if (((param_3 != 0) && (*(longlong *)(param_3 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_3 + 8) + 0x2e) != '\0')) {
    puVar5 = (ulonglong *)FUN_144ddb150(param_3);
    FUN_144d866f0(&uStack_88,param_1 + 0x18);
    bVar3 = true;
    if (*puVar5 == uStack_88) {
      bVar4 = true;
      goto code_r0x00014184134d;
    }
  }
  bVar4 = false;
code_r0x00014184134d:
  if ((bVar3) && (uStack_88 != 0)) {
    FUN_144d88270(&uStack_88);
  }
  if (bVar4) {
    uVar6 = FUN_1450ecbc0(param_1,auStack_68);
    uStack_88 = 0;
    uStack_70 = 0x35;
    puStack_78 = &UNK_145957c68;
    FUN_144d66330(&uStack_88,&puStack_78);
    puStack_a8 = (undefined *)FUN_14009abb0(auStack_80,&uStack_88,uVar6);
    uStack_98 = 0;
    uStack_a0 = 0;
    FUN_144d5d230(&UNK_14619cd50,&UNK_145957d20,0x161,&UNK_145957de0);
    FUN_14002df10(auStack_80);
    if (uStack_88 != 0) {
      LOCK();
      plVar1 = (longlong *)(uStack_88 - 0x18);
      lVar8 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar8 == 1) {
        lVar8 = uStack_88 - 0x18;
        uStack_88 = 0;
        FUN_144d5e390(lVar8,0);
        if (uStack_88 != 0) {
          uStack_98 = 0;
          uStack_a0 = 0;
          puStack_a8 = &UNK_14592f530;
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578);
        }
      }
    }
  }
  else {
    pcVar2 = *(code **)(param_1 + 0x58);
    if (param_5 == 0) {
      if (*(longlong *)(param_1 + 0x28) == 0) {
        iVar7 = 0;
      }
      else {
        iVar7 = (int)*(undefined8 *)(*(longlong *)(param_1 + 0x28) + -8);
      }
      if (iVar7 < 0) {
        *param_6 = 4;
        param_6[2] = 0;
      }
      else {
        *param_6 = 0;
        uVar6 = (*pcVar2)(param_3,auStack_80);
        FUN_144db46d0(aiStack_60,uVar6);
        if (param_2 != aiStack_60) {
          if ((&UNK_14592c548)[*param_2] != '\0') {
            FUN_144db7760(param_2);
          }
          *param_2 = aiStack_60[0];
          aiStack_60[0] = 0;
          param_2[2] = iStack_58;
          param_2[3] = iStack_54;
          param_2[4] = iStack_50;
          param_2[5] = iStack_4c;
        }
        if ((&UNK_14592c548)[aiStack_60[0]] != '\0') {
          FUN_144db7760(aiStack_60);
        }
        func_0x000144d88d50(auStack_80);
      }
    }
    else {
      *param_6 = 3;
      param_6[2] = 0;
    }
  }
  FUN_14588fce0(uStack_48 ^ (ulonglong)auStack_c8);
  return;
}


