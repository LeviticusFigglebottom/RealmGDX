
void FUN_141876da0(longlong param_1,longlong param_2,undefined8 param_3,longlong param_4)

{
  longlong *plVar1;
  longlong lVar2;
  bool bVar3;
  bool bVar4;
  ulonglong *puVar5;
  undefined8 uVar6;
  longlong lVar7;
  longlong lVar8;
  undefined *puVar9;
  ulonglong uStackX_10;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  bVar4 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 == 0) || (*(longlong *)(param_2 + 8) == 0)) ||
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) == '\0')) {
code_r0x000141876e16:
    bVar3 = false;
  }
  else {
    puVar5 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar4 = true;
    if (*puVar5 != uStackX_10) goto code_r0x000141876e16;
    bVar3 = true;
  }
  if ((bVar4) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar3) {
    uVar6 = FUN_1450ecbc0(param_1,auStack_30);
    uStackX_10 = 0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_28);
    uVar6 = FUN_14009abb0(auStack_38,&uStackX_10,uVar6);
    FUN_144d5d230(&UNK_1461a0d80,&UNK_145957d20,0x16d,&UNK_145957ca0,uVar6,0,0);
    FUN_14002df10(auStack_38);
    if (uStackX_10 == 0) {
      return;
    }
    LOCK();
    plVar1 = (longlong *)(uStackX_10 - 0x18);
    lVar8 = *plVar1;
    *plVar1 = *plVar1 + -1;
    UNLOCK();
    if (lVar8 != 1) {
      return;
    }
    lVar8 = uStackX_10 - 0x18;
    uStackX_10 = 0;
    FUN_144d5e390(lVar8,0);
    if (uStackX_10 == 0) {
      return;
    }
    puVar9 = &UNK_14592f5c0;
code_r0x000141876f91:
    FUN_144d5cf20(puVar9,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
  }
  else {
    lVar7 = (**(code **)(param_1 + 0x58))(param_2,&puStack_28);
    lVar8 = *(longlong *)(param_4 + 8);
    lVar2 = *(longlong *)(lVar7 + 8);
    if (*(longlong *)(lVar8 + 0x18) == lVar2) {
      if (lVar2 == 0) {
        return;
      }
      LOCK();
      plVar1 = (longlong *)(lVar2 + -0x18);
      lVar8 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar8 == 1) {
        lVar8 = *(longlong *)(lVar7 + 8);
        *(undefined8 *)(lVar7 + 8) = 0;
        FUN_144d5e390(lVar8 + -0x18,0);
        if (*(longlong *)(lVar7 + 8) == 0) {
          return;
        }
        puVar9 = &UNK_14592f5a0;
        goto code_r0x000141876f91;
      }
    }
    else {
      FUN_14002da70(lVar8 + 0x18);
      *(undefined8 *)(lVar8 + 0x18) = *(undefined8 *)(lVar7 + 8);
    }
    *(undefined8 *)(lVar7 + 8) = 0;
  }
  return;
}


