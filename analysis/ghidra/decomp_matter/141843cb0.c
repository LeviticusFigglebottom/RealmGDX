
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141843cb0(longlong param_1,undefined4 *param_2,float param_3,undefined4 param_4)

{
  undefined8 *puVar1;
  uint uVar2;
  longlong lVar3;
  undefined8 uVar4;
  uint *puVar5;
  undefined1 auVar6 [16];
  undefined4 uStack_48;
  undefined4 uStack_44;
  undefined4 uStack_40;
  undefined8 uStack_3c;
  undefined4 uStack_34;
  float fStack_30;
  undefined4 uStack_2c;
  
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  auVar6 = roundss(ZEXT816(0),param_2[2],1);
  uStack_40 = auVar6._0_4_;
  auVar6 = roundss(ZEXT816(0),param_2[1],1);
  uStack_44 = auVar6._0_4_;
  auVar6 = roundss(ZEXT816(0),*param_2,1);
  uStack_48 = auVar6._0_4_;
  puVar5 = (uint *)(param_1 + 0xd390);
  func_0x0001450ee7d0(&uStack_48,&uStack_3c);
  fStack_30 = _DAT_145937014;
  if ((_DAT_145937014 <= param_3) && (fStack_30 = _DAT_14593704c, param_3 <= _DAT_14593704c)) {
    fStack_30 = param_3;
  }
  uVar2 = *puVar5;
  if (uVar2 == *(uint *)(param_1 + 0xd394)) {
    uVar4 = CONCAT44(fStack_30,uStack_34);
    uStack_2c = param_4;
    FUN_14184c1c0(puVar5,uVar2 + 1);
    uVar2 = *puVar5;
    lVar3 = *(longlong *)(param_1 + 0xd398);
    *puVar5 = uVar2 + 1;
    puVar1 = (undefined8 *)(lVar3 + (ulonglong)uVar2 * 0x14);
    *puVar1 = uStack_3c;
    puVar1[1] = uVar4;
    *(undefined4 *)(lVar3 + 0x10 + (ulonglong)uVar2 * 0x14) = param_4;
  }
  else {
    lVar3 = *(longlong *)(param_1 + 0xd398);
    *puVar5 = uVar2 + 1;
    puVar1 = (undefined8 *)(lVar3 + (ulonglong)uVar2 * 0x14);
    *puVar1 = uStack_3c;
    puVar1[1] = CONCAT44(fStack_30,uStack_34);
    *(undefined4 *)(lVar3 + 0x10 + (ulonglong)uVar2 * 0x14) = param_4;
  }
  return;
}


