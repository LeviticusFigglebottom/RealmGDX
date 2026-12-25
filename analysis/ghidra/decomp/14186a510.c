
undefined4 * FUN_14186a510(undefined8 param_1,undefined4 *param_2,int param_3)

{
  longlong lVar1;
  longlong *plVar2;
  longlong lVar3;
  int iVar4;
  undefined8 uVar5;
  longlong lVar6;
  bool bVar7;
  int aiStackX_18 [2];
  longlong lStackX_20;
  longlong lStack_98;
  undefined *puStack_90;
  undefined8 uStack_88;
  undefined4 auStack_80 [2];
  undefined8 uStack_78;
  undefined8 uStack_70;
  undefined4 uStack_68;
  undefined8 uStack_60;
  undefined4 uStack_58;
  undefined1 auStack_50 [56];
  
  if ((param_3 < 0) || (3 < param_3)) {
    lStack_98 = 0;
    lStackX_20 = 0;
    puStack_90 = &UNK_14592c57b;
    uStack_88 = 0;
    FUN_144d66330(&lStackX_20,&puStack_90);
    *param_2 = 0x24;
    *(undefined8 *)(param_2 + 2) = 0;
    *(undefined8 *)(param_2 + 4) = 0;
    param_2[6] = 0;
    *(undefined8 *)(param_2 + 8) = 0;
    if (lStackX_20 != 0) {
      lVar6 = *(longlong *)(lStackX_20 + -0x18);
      do {
        if (lVar6 == 0) goto LAB_14186a671;
        lVar1 = lVar6 + 1;
        LOCK();
        lVar3 = *(longlong *)(lStackX_20 + -0x18);
        bVar7 = lVar6 == lVar3;
        if (bVar7) {
          *(longlong *)(lStackX_20 + -0x18) = lVar1;
        }
        else {
          lVar6 = lVar3;
        }
        UNLOCK();
      } while (!bVar7);
      if (lVar1 == 0) {
LAB_14186a671:
        *(undefined8 *)(param_2 + 8) = 0;
      }
      else {
        *(longlong *)(param_2 + 8) = lStackX_20;
      }
    }
    param_2[10] = 6;
    if (param_2[6] == 0x11) {
      FUN_144d86780(&puStack_90,param_2 + 8,0);
      if (*(undefined **)(param_2 + 4) == puStack_90) {
        if (puStack_90 != (undefined *)0x0) {
          FUN_144d88270(&puStack_90);
        }
      }
      else {
        FUN_144d88270(param_2 + 4);
        *(undefined **)(param_2 + 4) = puStack_90;
      }
    }
    else {
      FUN_144d86e70(param_2 + 4,&lStack_98);
    }
    if (lStackX_20 != 0) {
      LOCK();
      plVar2 = (longlong *)(lStackX_20 + -0x18);
      lVar6 = *plVar2;
      *plVar2 = *plVar2 + -1;
      UNLOCK();
      if (lVar6 == 1) {
        lVar6 = lStackX_20 + -0x18;
        lStackX_20 = 0;
        FUN_144d5e390(lVar6,0);
        if (lStackX_20 != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
        }
      }
      else {
        lStackX_20 = 0;
      }
    }
    if (lStack_98 != 0) {
      FUN_144d88270(&lStack_98);
    }
  }
  else {
    auStack_80[0] = 0;
    uStack_68 = 0;
    uStack_60 = 0;
    aiStackX_18[0] = 0;
    uStack_78 = 0;
    uStack_70 = 0;
    uStack_58 = 6;
    FUN_140f1d140(param_3,aiStackX_18,auStack_80);
    FUN_140f1d140(param_3,aiStackX_18,auStack_80);
    iVar4 = aiStackX_18[0];
    if (param_3 == aiStackX_18[0]) {
      uVar5 = FUN_1401ff6b0(auStack_50);
      FUN_1400cb8c0(auStack_80,uVar5);
      FUN_14009d2c0(auStack_50);
    }
    aiStackX_18[0] = iVar4 + 1;
    FUN_14029da50(param_3,aiStackX_18,auStack_80);
    *param_2 = auStack_80[0];
    *(undefined8 *)(param_2 + 2) = uStack_78;
    *(undefined8 *)(param_2 + 4) = uStack_70;
    param_2[6] = uStack_68;
    *(undefined8 *)(param_2 + 8) = uStack_60;
    param_2[10] = uStack_58;
    uStack_78 = 0;
    uStack_70 = 0;
    uStack_60 = 0;
    FUN_14009d2c0(auStack_80);
  }
  return param_2;
}


