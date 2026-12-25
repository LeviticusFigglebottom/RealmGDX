
void FUN_14184dd40(longlong param_1,longlong param_2)

{
  longlong *plVar1;
  bool bVar2;
  bool bVar3;
  ulonglong *puVar4;
  undefined8 uVar5;
  longlong lVar6;
  ulonglong uStackX_10;
  undefined1 auStack_28 [8];
  undefined1 auStack_20 [8];
  undefined *puStack_18;
  undefined8 uStack_10;
  
  bVar3 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 != 0) && (*(longlong *)(param_2 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) != '\0')) {
    puVar4 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar3 = true;
    if (*puVar4 == uStackX_10) {
      bVar2 = true;
      goto code_r0x00014184dda9;
    }
  }
  bVar2 = false;
code_r0x00014184dda9:
  if ((bVar3) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar2) {
    uVar5 = FUN_1450ecbc0(param_1,auStack_20);
    uStackX_10 = 0;
    uStack_10 = 0x35;
    puStack_18 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_18);
    uVar5 = FUN_14009abb0(auStack_28,&uStackX_10,uVar5);
    FUN_144d5d230(&UNK_14619dd80,&UNK_145957d20,0x5c,&UNK_145957ca0,uVar5,0,0);
    FUN_14002df10(auStack_28);
    if (uStackX_10 != 0) {
      LOCK();
      plVar1 = (longlong *)(uStackX_10 - 0x18);
      lVar6 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar6 == 1) {
        lVar6 = uStackX_10 - 0x18;
        uStackX_10 = 0;
        FUN_144d5e390(lVar6,0);
        if (uStackX_10 != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
        }
      }
    }
  }
  else {
    (**(code **)(param_1 + 0x58))(param_2);
  }
  return;
}


