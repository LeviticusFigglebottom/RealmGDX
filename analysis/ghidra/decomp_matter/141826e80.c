
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826e80(void)

{
  undefined8 uVar1;
  undefined8 uVar2;
  
  FUN_140039c20();
  uVar1 = FUN_140033490();
  uVar2 = FUN_141826ad0();
  func_0x000144dca030(uVar2,uVar1);
  uVar1 = FUN_141826ad0();
  FUN_144dc2290(uVar1);
  FUN_141865a90();
  DAT_149528539 = 1;
  _DAT_149289b5c = _DAT_149289b5c + -1;
  if (_DAT_149289b5c == 0) {
    uRam0000000149289b58 = 0xffffffff;
    ReleaseSRWLockExclusive(0x149289b20);
  }
  return 0;
}


