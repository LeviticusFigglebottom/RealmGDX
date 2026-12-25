
void FUN_14184bf60(longlong param_1,longlong param_2,undefined8 *param_3,longlong *param_4)

{
  longlong lVar1;
  longlong *plVar2;
  longlong lVar3;
  longlong lVar4;
  longlong lVar5;
  bool bVar6;
  ulonglong *puVar7;
  undefined8 uVar8;
  longlong *plVar9;
  longlong lVar10;
  longlong lVar11;
  bool bVar12;
  ulonglong uStackX_10;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  lVar11 = 0;
  bVar12 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 != 0) && (*(longlong *)(param_2 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) != '\0')) {
    puVar7 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar12 = true;
    if (*puVar7 == uStackX_10) {
      bVar6 = true;
      goto code_r0x00014184bfdf;
    }
  }
  bVar6 = false;
code_r0x00014184bfdf:
  if ((bVar12) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar6) {
    uVar8 = FUN_1450ecbc0(param_1,auStack_30);
    uStackX_10 = 0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_28);
    uVar8 = FUN_14009abb0(auStack_38,&uStackX_10,uVar8);
    FUN_144d5d230(&UNK_14619dbc0,&UNK_145957d20,0x178,&UNK_145957ca0,uVar8,0,0);
    FUN_14002df10(auStack_38);
    if (uStackX_10 != 0) {
      LOCK();
      plVar9 = (longlong *)(uStackX_10 - 0x18);
      lVar11 = *plVar9;
      *plVar9 = *plVar9 + -1;
      UNLOCK();
      if (lVar11 == 1) {
        lVar11 = uStackX_10 - 0x18;
        uStackX_10 = 0;
        FUN_144d5e390(lVar11,0);
        if (uStackX_10 != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
        }
      }
    }
  }
  else {
    plVar9 = (longlong *)(**(code **)(param_1 + 0x58))(param_2,&uStackX_10,*(undefined4 *)*param_3);
    lVar4 = *param_4;
    lVar5 = *plVar9;
    if (lVar4 != lVar5) {
      if (lVar5 != 0) {
        lVar10 = *(longlong *)(lVar5 + -0x18);
        do {
          if (lVar10 == 0) goto code_r0x00014184c16b;
          lVar1 = lVar10 + 1;
          LOCK();
          lVar3 = *(longlong *)(lVar5 + -0x18);
          bVar12 = lVar10 == lVar3;
          if (bVar12) {
            *(longlong *)(lVar5 + -0x18) = lVar1;
          }
          else {
            lVar10 = lVar3;
          }
          UNLOCK();
        } while (!bVar12);
        if (lVar1 != 0) {
          lVar11 = *plVar9;
        }
      }
code_r0x00014184c16b:
      *param_4 = lVar11;
      if (lVar4 != 0) {
        LOCK();
        plVar2 = (longlong *)(lVar4 + -0x18);
        lVar11 = *plVar2;
        *plVar2 = *plVar2 + -1;
        UNLOCK();
        if (lVar11 == 1) {
          FUN_144d5e390(lVar4 + -0x18,0);
        }
      }
    }
    FUN_14002df10(plVar9);
  }
  return;
}


