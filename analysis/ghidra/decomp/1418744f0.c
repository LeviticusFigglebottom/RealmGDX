
void FUN_1418744f0(longlong param_1,longlong param_2,undefined8 *param_3,longlong param_4)

{
  longlong *plVar1;
  longlong lVar2;
  longlong lVar3;
  longlong lVar4;
  bool bVar5;
  ulonglong *puVar6;
  undefined8 uVar7;
  longlong lVar8;
  longlong lVar9;
  longlong lVar10;
  bool bVar11;
  ulonglong uStackX_10;
  undefined8 in_stack_ffffffffffffffa8;
  undefined4 uVar12;
  ulonglong in_stack_ffffffffffffffb0;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  uVar12 = (undefined4)((ulonglong)in_stack_ffffffffffffffa8 >> 0x20);
  uVar7 = 0;
  bVar11 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 != 0) && (*(longlong *)(param_2 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) != '\0')) {
    puVar6 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar11 = true;
    if (*puVar6 == uStackX_10) {
      bVar5 = true;
      goto code_r0x00014187456f;
    }
  }
  bVar5 = false;
code_r0x00014187456f:
  if ((bVar11) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar5) {
    uVar7 = FUN_1450ecbc0(param_1,auStack_30);
    uStackX_10 = 0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_28);
    uVar7 = FUN_14009abb0(auStack_38,&uStackX_10,uVar7);
    in_stack_ffffffffffffffb0 = in_stack_ffffffffffffffb0 & 0xffffffffffffff00;
    FUN_144d5d230(&UNK_1461a0920,&UNK_145957d20,0x178,&UNK_145957ca0,uVar7,in_stack_ffffffffffffffb0
                  ,0);
    FUN_14002df10(auStack_38);
    if (uStackX_10 != 0) {
      LOCK();
      plVar1 = (longlong *)(uStackX_10 - 0x18);
      lVar10 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar10 == 1) {
        lVar10 = uStackX_10 - 0x18;
        uStackX_10 = 0;
        FUN_144d5e390(lVar10,0);
        if (uStackX_10 != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                        in_stack_ffffffffffffffb0 & 0xffffffffffffff00,0);
        }
      }
    }
  }
  else {
    lVar8 = (**(code **)(param_1 + 0x58))
                      (param_2,&puStack_28,*param_3,param_3[1],
                       CONCAT44(uVar12,(float)*(double *)param_3[2]),param_3[3]);
    lVar10 = *(longlong *)(lVar8 + 8);
    lVar4 = *(longlong *)(param_4 + 8);
    if (lVar4 != lVar10) {
      if (lVar10 != 0) {
        lVar9 = *(longlong *)(lVar10 + -0x18);
        do {
          if (lVar9 == 0) goto code_r0x00014187471b;
          lVar2 = lVar9 + 1;
          LOCK();
          lVar3 = *(longlong *)(lVar10 + -0x18);
          bVar11 = lVar9 == lVar3;
          if (bVar11) {
            *(longlong *)(lVar10 + -0x18) = lVar2;
          }
          else {
            lVar9 = lVar3;
          }
          UNLOCK();
        } while (!bVar11);
        if (lVar2 != 0) {
          uVar7 = *(undefined8 *)(lVar8 + 8);
        }
      }
code_r0x00014187471b:
      *(undefined8 *)(param_4 + 8) = uVar7;
      if (lVar4 != 0) {
        LOCK();
        plVar1 = (longlong *)(lVar4 + -0x18);
        lVar10 = *plVar1;
        *plVar1 = *plVar1 + -1;
        UNLOCK();
        if (lVar10 == 1) {
          FUN_144d5e390(lVar4 + -0x18,0);
        }
      }
    }
    FUN_14013b000((undefined8 *)(lVar8 + 8));
  }
  return;
}


