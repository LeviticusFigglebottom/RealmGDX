
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141859bf0(void)

{
  undefined8 *puVar1;
  undefined1 auStack_d8 [32];
  undefined ***pppuStack_b8;
  undefined4 uStack_b0;
  longlong lStack_a8;
  undefined **appuStack_a0 [2];
  undefined1 auStack_90 [24];
  undefined *puStack_78;
  undefined *puStack_70;
  undefined *puStack_68;
  undefined *puStack_60;
  undefined *puStack_58;
  undefined8 uStack_50;
  undefined **ppuStack_48;
  undefined **ppuStack_40;
  undefined **ppuStack_38;
  undefined **ppuStack_30;
  undefined **ppuStack_28;
  ulonglong uStack_18;
  
  uStack_18 = _DAT_1492dbf00 ^ (ulonglong)auStack_d8;
  uStack_50 = 0;
  puStack_78 = &UNK_14619e554;
  puStack_70 = &UNK_14593f3cc;
  puStack_68 = &UNK_145dad674;
  puStack_60 = &UNK_145dacda8;
  puStack_58 = &UNK_14619f258;
  ppuStack_48 = &puStack_78;
  ppuStack_40 = &puStack_70;
  ppuStack_38 = &puStack_68;
  ppuStack_30 = &puStack_60;
  ppuStack_28 = &puStack_58;
  FUN_14508cdd0(auStack_90,&UNK_14619f260,&ppuStack_48,5);
  FUN_144d86a00(&lStack_a8,&UNK_14594cf28,0);
  func_0x000144db48d0(&puStack_78,8);
  puStack_60 = (undefined *)((ulonglong)puStack_60 & 0xffffffff00000000);
  appuStack_a0[0] = &puStack_78;
  puStack_58 = (undefined *)0x0;
  uStack_50 = 0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619f278;
    puVar1[0xb] = FUN_141859fa0;
    FUN_1450ec0d0(puVar1,5);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 5;
    func_0x0001450ec1c0(puVar1,1);
    func_0x0001450ec1b0(puVar1,1);
  }
  FUN_144d86e70(puVar1 + 3,&lStack_a8);
  pppuStack_b8 = appuStack_a0;
  uStack_b0 = 1;
  FUN_145093cf0(1,puVar1,0,auStack_90);
  if ((&UNK_14592c548)[(int)puStack_60] != '\0') {
    FUN_144db7760(&puStack_60);
  }
  if ((&UNK_14592c548)[(int)puStack_78] != '\0') {
    FUN_144db7760(&puStack_78);
  }
  FUN_1400cb770(auStack_90);
  if (lStack_a8 != 0) {
    FUN_144d88270(&lStack_a8);
  }
  FUN_14588fce0(uStack_18 ^ (ulonglong)auStack_d8);
  return;
}


