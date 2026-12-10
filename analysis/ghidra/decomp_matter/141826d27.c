
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826d27(void)

{
  FUN_141852f50();
  DAT_149528519 = 1;
  _DAT_149289a1c = _DAT_149289a1c + -1;
  if (_DAT_149289a1c == 0) {
    uRam0000000149289a18 = 0xffffffff;
    ReleaseSRWLockExclusive(0x1492899e0);
  }
  return 0;
}


