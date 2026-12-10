
void FUN_141873c20(longlong param_1,longlong param_2,undefined8 param_3,undefined8 *param_4)

{
  longlong *plVar1;
  bool bVar2;
  bool bVar3;
  ulonglong *puVar4;
  undefined8 uVar5;
  undefined8 *puVar6;
  longlong lVar7;
  ulonglong uStackX_10;
  undefined1 auStack_48 [8];
  undefined1 auStack_40 [16];
  undefined *puStack_30;
  undefined8 uStack_28;
  
  bVar3 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 != 0) && (*(longlong *)(param_2 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) != '\0')) {
    puVar4 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar3 = true;
    if (*puVar4 == uStackX_10) {
      bVar2 = true;
      goto code_r0x000141873c98;
    }
  }
  bVar2 = false;
code_r0x000141873c98:
  if ((bVar3) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar2) {
    uVar5 = FUN_1450ecbc0(param_1,auStack_40);
    uStackX_10 = 0;
    uStack_28 = 0x35;
    puStack_30 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_30);
    uVar5 = FUN_14009abb0(auStack_48,&uStackX_10,uVar5);
    FUN_144d5d230(&UNK_1461a17b0,&UNK_145957d20,0x178,&UNK_145957ca0,uVar5,0,0);
    FUN_14002df10(auStack_48);
    if (uStackX_10 != 0) {
      LOCK();
      plVar1 = (longlong *)(uStackX_10 - 0x18);
      lVar7 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar7 == 1) {
        lVar7 = uStackX_10 - 0x18;
        uStackX_10 = 0;
        FUN_144d5e390(lVar7,0);
        if (uStackX_10 != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
        }
      }
    }
  }
  else {
    puVar6 = (undefined8 *)(**(code **)(param_1 + 0x58))(param_2,auStack_40);
    *param_4 = *puVar6;
    *(undefined4 *)(param_4 + 1) = *(undefined4 *)(puVar6 + 1);
  }
  return;
}


