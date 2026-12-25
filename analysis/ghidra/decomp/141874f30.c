
void FUN_141874f30(longlong param_1,longlong param_2,longlong *param_3)

{
  longlong *plVar1;
  bool bVar2;
  bool bVar3;
  ulonglong *puVar4;
  undefined8 uVar5;
  longlong lVar6;
  ulonglong uStackX_10;
  undefined8 in_stack_ffffffffffffff98;
  undefined4 uVar7;
  ulonglong in_stack_ffffffffffffffa0;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  uVar7 = (undefined4)((ulonglong)in_stack_ffffffffffffff98 >> 0x20);
  bVar3 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 != 0) && (*(longlong *)(param_2 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) != '\0')) {
    puVar4 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar3 = true;
    if (*puVar4 == uStackX_10) {
      bVar2 = true;
      goto code_r0x000141874fa8;
    }
  }
  bVar2 = false;
code_r0x000141874fa8:
  if ((bVar3) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar2) {
    uVar5 = FUN_1450ecbc0(param_1,auStack_30);
    uStackX_10 = 0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_28);
    uVar5 = FUN_14009abb0(auStack_38,&uStackX_10,uVar5);
    in_stack_ffffffffffffffa0 = in_stack_ffffffffffffffa0 & 0xffffffffffffff00;
    FUN_144d5d230(&UNK_1461a03b0,&UNK_145957d20,0x5c,&UNK_145957ca0,uVar5,in_stack_ffffffffffffffa0,
                  0);
    FUN_14002df10(auStack_38);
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
                        in_stack_ffffffffffffffa0 & 0xffffffffffffff00,0);
        }
      }
    }
  }
  else {
    (**(code **)(param_1 + 0x58))
              (param_2,*param_3 + 8,(float)*(double *)(param_3[1] + 8),
               (float)*(double *)(param_3[2] + 8),CONCAT44(uVar7,(float)*(double *)(param_3[3] + 8))
               ,*(longlong *)(param_3[4] + 8) + 0x10,(float)*(double *)(param_3[5] + 8),
               *(undefined4 *)(param_3[6] + 8),*(undefined1 *)(param_3[7] + 8));
  }
  return;
}


