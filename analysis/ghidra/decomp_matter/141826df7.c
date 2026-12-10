
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826df7(void)

{
  FUN_141859bf0();
  DAT_149528529 = 1;
  _DAT_149289abc = _DAT_149289abc + -1;
  if (_DAT_149289abc == 0) {
    uRam0000000149289ab8 = 0xffffffff;
    ReleaseSRWLockExclusive(0x149289a80);
  }
  return 0;
}


