
void FUN_14184ac80(longlong param_1,longlong param_2,undefined8 *param_3,undefined8 param_4)

{
  longlong *plVar1;
  bool bVar2;
  bool bVar3;
  char cVar4;
  ulonglong *puVar5;
  undefined8 uVar6;
  longlong *plVar7;
  longlong lVar8;
  ulonglong uStackX_10;
  undefined8 in_stack_ffffffffffffffa8;
  undefined4 uVar9;
  ulonglong in_stack_ffffffffffffffb0;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  uVar9 = (undefined4)((ulonglong)in_stack_ffffffffffffffa8 >> 0x20);
  bVar3 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 != 0) && (*(longlong *)(param_2 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) != '\0')) {
    puVar5 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar3 = true;
    if (*puVar5 == uStackX_10) {
      bVar2 = true;
      goto code_r0x00014184ad01;
    }
  }
  bVar2 = false;
code_r0x00014184ad01:
  if ((bVar3) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar2) {
    uVar6 = FUN_1450ecbc0(param_1,auStack_30);
    uStackX_10 = 0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_28);
    uVar6 = FUN_14009abb0(auStack_38,&uStackX_10,uVar6);
    in_stack_ffffffffffffffb0 = in_stack_ffffffffffffffb0 & 0xffffffffffffff00;
    FUN_144d5d230(&UNK_14619c810,&UNK_145957d20,0x178,&UNK_145957ca0,uVar6,in_stack_ffffffffffffffb0
                  ,0);
    FUN_14002df10(auStack_38);
    if (uStackX_10 != 0) {
      LOCK();
      plVar7 = (longlong *)(uStackX_10 - 0x18);
      lVar8 = *plVar7;
      *plVar7 = *plVar7 + -1;
      UNLOCK();
      if (lVar8 == 1) {
        lVar8 = uStackX_10 - 0x18;
        uStackX_10 = 0;
        FUN_144d5e390(lVar8,0);
        if (uStackX_10 != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                        in_stack_ffffffffffffffb0 & 0xffffffffffffff00,0);
        }
      }
    }
  }
  else {
    plVar7 = (longlong *)
             (**(code **)(param_1 + 0x58))
                       (param_2,&uStackX_10,*(undefined4 *)*param_3,*(undefined4 *)param_3[1],
                        CONCAT44(uVar9,(float)*(double *)param_3[2]),param_3[3]);
    FUN_140523af0(param_4,plVar7);
    if (*plVar7 != 0) {
      cVar4 = FUN_144de8da0();
      if (((cVar4 != '\0') && (plVar1 = (longlong *)*plVar7, plVar1 != (longlong *)0x0)) &&
         (cVar4 = FUN_144dde600(plVar1), cVar4 != '\0')) {
        (**(code **)(*plVar1 + 0x148))(plVar1,0);
        FUN_144d5e390(plVar1,0);
      }
      *plVar7 = 0;
    }
  }
  return;
}


