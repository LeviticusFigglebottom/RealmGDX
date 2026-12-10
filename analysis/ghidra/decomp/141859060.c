
void FUN_141859060(longlong param_1,longlong param_2,undefined8 param_3,longlong param_4)

{
  longlong *plVar1;
  undefined4 uVar2;
  bool bVar3;
  bool bVar4;
  ulonglong *puVar5;
  undefined8 uVar6;
  undefined8 *puVar7;
  longlong lVar8;
  ulonglong uStackX_10;
  undefined1 auStack_48 [8];
  undefined1 auStack_40 [16];
  undefined *puStack_30;
  undefined8 uStack_28;
  
  bVar4 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 != 0) && (*(longlong *)(param_2 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) != '\0')) {
    puVar5 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar4 = true;
    if (*puVar5 == uStackX_10) {
      bVar3 = true;
      goto code_r0x0001418590d8;
    }
  }
  bVar3 = false;
code_r0x0001418590d8:
  if ((bVar4) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar3) {
    uVar6 = FUN_1450ecbc0(param_1,auStack_40);
    uStackX_10 = 0;
    uStack_28 = 0x35;
    puStack_30 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_30);
    uVar6 = FUN_14009abb0(auStack_48,&uStackX_10,uVar6);
    FUN_144d5d230(&UNK_14619eac0,&UNK_145957d20,0x16d,&UNK_145957ca0,uVar6,0,0);
    FUN_14002df10(auStack_48);
    if (uStackX_10 != 0) {
      LOCK();
      plVar1 = (longlong *)(uStackX_10 - 0x18);
      lVar8 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar8 == 1) {
        lVar8 = uStackX_10 - 0x18;
        uStackX_10 = 0;
        FUN_144d5e390(lVar8,0);
        if (uStackX_10 != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
        }
      }
    }
  }
  else {
    puVar7 = (undefined8 *)(**(code **)(param_1 + 0x58))(param_2,auStack_40);
    uVar2 = *(undefined4 *)(puVar7 + 1);
    *(undefined8 *)(param_4 + 8) = *puVar7;
    *(undefined4 *)(param_4 + 0x10) = uVar2;
  }
  return;
}


