
undefined4 *
FUN_14186dae0(longlong param_1,undefined4 *param_2,longlong param_3,undefined8 param_4,
             undefined4 param_5,undefined8 param_6)

{
  longlong *plVar1;
  bool bVar2;
  bool bVar3;
  ulonglong *puVar4;
  undefined8 uVar5;
  longlong lVar6;
  ulonglong uStackX_18;
  ulonglong in_stack_ffffffffffffffb0;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  bVar3 = false;
  uStackX_18 = uStackX_18 & 0xffffffff00000000;
  if (((param_3 != 0) && (*(longlong *)(param_3 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_3 + 8) + 0x2e) != '\0')) {
    puVar4 = (ulonglong *)FUN_144ddb150(param_3);
    FUN_144d866f0(&uStackX_18,param_1 + 0x18);
    bVar3 = true;
    if (*puVar4 == uStackX_18) {
      bVar2 = true;
      goto code_r0x00014186db61;
    }
  }
  bVar2 = false;
code_r0x00014186db61:
  if ((bVar3) && (uStackX_18 != 0)) {
    FUN_144d88270(&uStackX_18);
  }
  if (bVar2) {
    uVar5 = FUN_1450ecbc0(param_1,auStack_30);
    uStackX_18 = 0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&uStackX_18,&puStack_28);
    uVar5 = FUN_14009abb0(auStack_38,&uStackX_18,uVar5);
    in_stack_ffffffffffffffb0 = in_stack_ffffffffffffffb0 & 0xffffffffffffff00;
    FUN_144d5d230(&UNK_1461a1340,&UNK_145957d20,0x50,&UNK_145958300,uVar5,in_stack_ffffffffffffffb0,
                  0);
    FUN_14002df10(auStack_38);
    if (uStackX_18 != 0) {
      LOCK();
      plVar1 = (longlong *)(uStackX_18 - 0x18);
      lVar6 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar6 == 1) {
        lVar6 = uStackX_18 - 0x18;
        uStackX_18 = 0;
        FUN_144d5e390(lVar6,0);
        if (uStackX_18 != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                        in_stack_ffffffffffffffb0 & 0xffffffffffffff00,0);
        }
      }
    }
  }
  else {
    FUN_14185ff90(param_3,*(undefined8 *)(param_1 + 0x58),param_4,param_5,param_6,param_1 + 0x20);
  }
  *param_2 = 0;
  *(undefined8 *)(param_2 + 2) = 0;
  *(undefined8 *)(param_2 + 4) = 0;
  return param_2;
}


