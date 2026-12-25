
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141827750(undefined8 param_1,undefined8 param_2)

{
  undefined8 *puVar1;
  longlong lVar2;
  undefined1 auStack_58 [32];
  undefined8 uStack_38;
  undefined4 uStack_30;
  int aiStack_28 [2];
  undefined8 uStack_20;
  undefined8 uStack_18;
  ulonglong uStack_10;
  
  uStack_10 = _DAT_1492dbf00 ^ (ulonglong)auStack_58;
  aiStack_28[0] = 0;
  uStack_20 = 0;
  uStack_18 = 0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    puVar1[0xb] = param_2;
    *puVar1 = &UNK_14619c3e0;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,3);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 3;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_30 = 0;
  uStack_38 = 0;
  FUN_145093cf0(1,puVar1,0,param_1);
  if ((&UNK_14592c548)[aiStack_28[0]] != '\0') {
    FUN_144db7760(aiStack_28);
  }
  FUN_1400cb770(param_1);
  FUN_14588fce0(uStack_10 ^ (ulonglong)auStack_58);
  return;
}


