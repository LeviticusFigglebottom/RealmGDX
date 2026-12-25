
void FUN_141851960(longlong param_1,longlong param_2,longlong *param_3,longlong param_4)

{
  longlong *plVar1;
  ulonglong uVar2;
  bool bVar3;
  bool bVar4;
  ulonglong *puVar5;
  undefined8 uVar6;
  longlong lVar7;
  ulonglong uStackX_10;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  bVar4 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 == 0) || (*(longlong *)(param_2 + 8) == 0)) ||
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) == '\0')) {
code_r0x0001418519df:
    bVar3 = false;
  }
  else {
    puVar5 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar4 = true;
    if (*puVar5 != uStackX_10) goto code_r0x0001418519df;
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
    FUN_144d5d230(&UNK_14619dc00,&UNK_145957d20,0x16d,&UNK_145957ca0,uVar6,0,0);
    FUN_14002df10(auStack_38);
    if (uStackX_10 == 0) {
      return;
    }
    LOCK();
    plVar1 = (longlong *)(uStackX_10 - 0x18);
    lVar7 = *plVar1;
    *plVar1 = *plVar1 + -1;
    UNLOCK();
    if (lVar7 != 1) {
      return;
    }
    lVar7 = uStackX_10 - 0x18;
    uStackX_10 = 0;
    FUN_144d5e390(lVar7,0);
    uVar2 = uStackX_10;
code_r0x000141851b44:
    if (uVar2 != 0) {
      FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
    }
  }
  else {
    puVar5 = (ulonglong *)
             (**(code **)(param_1 + 0x58))(param_2,&uStackX_10,*(undefined4 *)(*param_3 + 8));
    uVar2 = *puVar5;
    if (*(ulonglong *)(param_4 + 8) == uVar2) {
      if (uVar2 == 0) {
        return;
      }
      LOCK();
      plVar1 = (longlong *)(uVar2 - 0x18);
      lVar7 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar7 == 1) {
        uVar2 = *puVar5;
        *puVar5 = 0;
        FUN_144d5e390(uVar2 - 0x18,0);
        uVar2 = *puVar5;
        goto code_r0x000141851b44;
      }
    }
    else {
      FUN_14002df10(param_4 + 8);
      *(ulonglong *)(param_4 + 8) = *puVar5;
    }
    *puVar5 = 0;
  }
  return;
}


