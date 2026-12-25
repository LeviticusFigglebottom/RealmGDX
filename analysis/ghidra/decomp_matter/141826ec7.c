
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826ec7(void)

{
  FUN_141865a90();
  DAT_149528539 = 1;
  _DAT_149289b5c = _DAT_149289b5c + -1;
  if (_DAT_149289b5c == 0) {
    uRam0000000149289b58 = 0xffffffff;
    ReleaseSRWLockExclusive(0x149289b20);
  }
  return 0;
}


