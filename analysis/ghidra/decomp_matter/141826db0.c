
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826db0(void)

{
  undefined8 uVar1;
  undefined8 uVar2;
  
  FUN_140039c20();
  uVar1 = FUN_140033490();
  uVar2 = FUN_1418269d0();
  func_0x000144dca030(uVar2,uVar1);
  uVar1 = FUN_1418269d0();
  FUN_144dc2290(uVar1);
  FUN_141859bf0();
  DAT_149528529 = 1;
  _DAT_149289abc = _DAT_149289abc + -1;
  if (_DAT_149289abc == 0) {
    uRam0000000149289ab8 = 0xffffffff;
    ReleaseSRWLockExclusive(0x149289a80);
  }
  return 0;
}


