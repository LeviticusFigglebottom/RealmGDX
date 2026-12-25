
void FUN_141850620(longlong param_1,longlong param_2,longlong *param_3,longlong param_4)

{
  longlong lVar1;
  bool bVar2;
  bool bVar3;
  char cVar4;
  longlong *plVar5;
  undefined8 uVar6;
  longlong *plStackX_10;
  undefined8 in_stack_ffffffffffffffa8;
  undefined4 uVar7;
  ulonglong in_stack_ffffffffffffffb0;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  longlong lStack_20;
  
  uVar7 = (undefined4)((ulonglong)in_stack_ffffffffffffffa8 >> 0x20);
  bVar3 = false;
  plStackX_10 = (longlong *)((ulonglong)plStackX_10 & 0xffffffff00000000);
  if (((param_2 != 0) && (*(longlong *)(param_2 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) != '\0')) {
    plVar5 = (longlong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&plStackX_10,param_1 + 0x18);
    bVar3 = true;
    if ((longlong *)*plVar5 == plStackX_10) {
      bVar2 = true;
      goto code_r0x0001418506a1;
    }
  }
  bVar2 = false;
code_r0x0001418506a1:
  if ((bVar3) && (plStackX_10 != (longlong *)0x0)) {
    FUN_144d88270(&plStackX_10);
  }
  if (bVar2) {
    uVar6 = FUN_1450ecbc0(param_1,auStack_30);
    plStackX_10 = (longlong *)0x0;
    lStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&plStackX_10,&puStack_28);
    uVar6 = FUN_14009abb0(auStack_38,&plStackX_10,uVar6);
    in_stack_ffffffffffffffb0 = in_stack_ffffffffffffffb0 & 0xffffffffffffff00;
    FUN_144d5d230(&UNK_14619c880,&UNK_145957d20,0x16d,&UNK_145957ca0,uVar6,in_stack_ffffffffffffffb0
                  ,0);
    FUN_14002df10(auStack_38);
    if (plStackX_10 != (longlong *)0x0) {
      LOCK();
      plVar5 = plStackX_10 + -3;
      lVar1 = *plVar5;
      *plVar5 = *plVar5 + -1;
      UNLOCK();
      if (lVar1 == 1) {
        plVar5 = plStackX_10 + -3;
        plStackX_10 = (longlong *)0x0;
        FUN_144d5e390(plVar5,0);
        if (plStackX_10 != (longlong *)0x0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                        in_stack_ffffffffffffffb0 & 0xffffffffffffff00,0);
        }
      }
    }
  }
  else {
    plVar5 = (longlong *)
             (**(code **)(param_1 + 0x58))
                       (param_2,&plStackX_10,*(undefined4 *)(*param_3 + 8),
                        *(undefined4 *)(param_3[1] + 8),
                        CONCAT44(uVar7,(float)*(double *)(param_3[2] + 8)),param_3[3] + 8);
    lVar1 = *plVar5;
    if (lVar1 == 0) {
      FUN_144dbe970(param_4 + 8);
    }
    else {
      puStack_28 = *(undefined **)(lVar1 + 0x58);
      lStack_20 = lVar1;
      FUN_144dbc160(param_4 + 8,&puStack_28);
    }
    if (plStackX_10 != (longlong *)0x0) {
      cVar4 = FUN_144de8da0();
      plVar5 = plStackX_10;
      if (((cVar4 != '\0') && (plStackX_10 != (longlong *)0x0)) &&
         (cVar4 = FUN_144dde600(plStackX_10), cVar4 != '\0')) {
        (**(code **)(*plVar5 + 0x148))(plVar5,0);
        FUN_144d5e390(plVar5,0);
      }
    }
  }
  return;
}


