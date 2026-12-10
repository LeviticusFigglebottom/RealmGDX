
/* WARNING: Removing unreachable block (ram,0x000141855740) */
/* WARNING: Removing unreachable block (ram,0x000141855750) */

undefined4 *
FUN_141855540(longlong param_1,undefined4 *param_2,longlong param_3,undefined8 param_4,
             undefined4 param_5,undefined8 param_6)

{
  longlong *plVar1;
  bool bVar2;
  bool bVar3;
  ulonglong *puVar4;
  undefined8 uVar5;
  longlong lVar6;
  ulonglong uStackX_10;
  undefined1 auStackX_18 [8];
  ulonglong in_stack_ffffffffffffffa0;
  undefined8 in_stack_ffffffffffffffa8;
  uint uVar8;
  ulonglong uVar7;
  undefined1 auStack_48 [8];
  undefined *puStack_40;
  undefined8 uStack_38;
  
  uVar8 = (uint)((ulonglong)in_stack_ffffffffffffffa8 >> 0x20);
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  *param_2 = 0;
  bVar2 = false;
  *(undefined8 *)(param_2 + 2) = 0;
  *(undefined8 *)(param_2 + 4) = 0;
  if (((param_3 != 0) && (*(longlong *)(param_3 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_3 + 8) + 0x2e) != '\0')) {
    puVar4 = (ulonglong *)FUN_144ddb150(param_3);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar2 = true;
    if (*puVar4 == uStackX_10) {
      bVar3 = true;
      goto code_r0x0001418555ca;
    }
  }
  bVar3 = false;
code_r0x0001418555ca:
  if ((bVar2) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar3) {
    uVar5 = FUN_1450ecbc0(param_1,auStack_48);
    uStackX_10 = 0;
    uStack_38 = 0x35;
    puStack_40 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_40);
    uVar5 = FUN_14009abb0(auStackX_18,&uStackX_10,uVar5);
    uVar7 = (ulonglong)uVar8 << 0x20;
    in_stack_ffffffffffffffa0 = in_stack_ffffffffffffffa0 & 0xffffffffffffff00;
    FUN_144d5d230(&UNK_14619ec00,&UNK_145957d20,0x161,&UNK_145957de0,uVar5,in_stack_ffffffffffffffa0
                  ,uVar7);
    FUN_14002df10(auStackX_18);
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
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                        in_stack_ffffffffffffffa0 & 0xffffffffffffff00,uVar7 & 0xffffffff00000000);
        }
      }
    }
  }
  else {
    FUN_141852ab0(param_3,*(undefined8 *)(param_1 + 0x58),param_4,param_5,param_2,param_6,
                  param_1 + 0x20);
  }
  return param_2;
}


