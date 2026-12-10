
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826ce0(void)

{
  undefined8 uVar1;
  undefined8 uVar2;
  
  FUN_140039c20();
  uVar1 = FUN_140033490();
  uVar2 = FUN_1418268d0();
  func_0x000144dca030(uVar2,uVar1);
  uVar1 = FUN_1418268d0();
  FUN_144dc2290(uVar1);
  FUN_141852f50();
  DAT_149528519 = 1;
  _DAT_149289a1c = _DAT_149289a1c + -1;
  if (_DAT_149289a1c == 0) {
    uRam0000000149289a18 = 0xffffffff;
    ReleaseSRWLockExclusive(0x1492899e0);
  }
  return 0;
}


