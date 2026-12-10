
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826c10(void)

{
  undefined8 uVar1;
  undefined8 uVar2;
  
  FUN_140039c20();
  uVar1 = FUN_140033490();
  uVar2 = FUN_1418267d0();
  func_0x000144dca030(uVar2,uVar1);
  uVar1 = FUN_1418267d0();
  FUN_144dc2290(uVar1);
  FUN_14182c920();
  DAT_149528509 = 1;
  _DAT_14928997c = _DAT_14928997c + -1;
  if (_DAT_14928997c == 0) {
    uRam0000000149289978 = 0xffffffff;
    ReleaseSRWLockExclusive(0x149289940);
  }
  return 0;
}


