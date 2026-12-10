
/* WARNING: Removing unreachable block (ram,0x000141855bb2) */
/* WARNING: Removing unreachable block (ram,0x000141855cb5) */
/* WARNING: Removing unreachable block (ram,0x000141855cbd) */
/* WARNING: Removing unreachable block (ram,0x000141855cbf) */
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141855a10(longlong param_1,int *param_2,longlong param_3,undefined8 param_4,int param_5,
                  undefined4 *param_6)

{
  longlong lVar1;
  code *pcVar2;
  bool bVar3;
  bool bVar4;
  char cVar5;
  longlong *plVar6;
  undefined8 uVar7;
  undefined8 *puVar8;
  int iVar9;
  undefined1 auStack_c8 [32];
  undefined *puStack_a8;
  undefined1 uStack_a0;
  undefined4 uStack_98;
  longlong *plStack_88;
  longlong lStack_80;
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
  plStack_88 = (longlong *)((ulonglong)plStack_88 & 0xffffffff00000000);
  *param_2 = 0;
  bVar3 = false;
  param_2[2] = 0;
  param_2[3] = 0;
  param_2[4] = 0;
  param_2[5] = 0;
  lStack_80 = param_3;
  if (((param_3 != 0) && (*(longlong *)(param_3 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_3 + 8) + 0x2e) != '\0')) {
    plVar6 = (longlong *)FUN_144ddb150(param_3);
    FUN_144d866f0(&plStack_88,param_1 + 0x18);
    bVar3 = true;
    if ((longlong *)*plVar6 == plStack_88) {
      bVar4 = true;
      goto code_r0x000141855a99;
    }
  }
  bVar4 = false;
code_r0x000141855a99:
  if ((bVar3) && (plStack_88 != (longlong *)0x0)) {
    FUN_144d88270(&plStack_88);
  }
  if (bVar4) {
    uVar7 = FUN_1450ecbc0(param_1,auStack_68);
    plStack_88 = (longlong *)0x0;
    uStack_70 = 0x35;
    puStack_78 = &UNK_145957c68;
    FUN_144d66330(&plStack_88,&puStack_78);
    puStack_a8 = (undefined *)FUN_14009abb0(&lStack_80,&plStack_88,uVar7);
    uStack_98 = 0;
    uStack_a0 = 0;
    FUN_144d5d230(&UNK_14619e980,&UNK_145957d20,0x161,&UNK_145957de0);
    FUN_14002df10(&lStack_80);
    if (plStack_88 != (longlong *)0x0) {
      LOCK();
      plVar6 = plStack_88 + -3;
      lVar1 = *plVar6;
      *plVar6 = *plVar6 + -1;
      UNLOCK();
      if (lVar1 == 1) {
        plVar6 = plStack_88 + -3;
        plStack_88 = (longlong *)0x0;
        FUN_144d5e390(plVar6,0);
        if (plStack_88 != (longlong *)0x0) {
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
        iVar9 = 0;
      }
      else {
        iVar9 = (int)*(undefined8 *)(*(longlong *)(param_1 + 0x28) + -8);
      }
      if (iVar9 < 0) {
        *param_6 = 4;
        param_6[2] = 0;
      }
      else {
        *param_6 = 0;
        puVar8 = (undefined8 *)(*pcVar2)(lStack_80,&plStack_88);
        FUN_144db4950(aiStack_60,*puVar8);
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
        if (((plStack_88 != (longlong *)0x0) &&
            (cVar5 = FUN_144de8da0(), plVar6 = plStack_88, cVar5 != '\0')) &&
           ((plStack_88 != (longlong *)0x0 && (cVar5 = FUN_144dde600(plStack_88), cVar5 != '\0'))))
        {
          (**(code **)(*plVar6 + 0x148))(plVar6,0);
          FUN_144d5e390(plVar6,0);
        }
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


