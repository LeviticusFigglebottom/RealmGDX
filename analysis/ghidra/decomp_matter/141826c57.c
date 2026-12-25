
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826c57(void)

{
  FUN_14182c920();
  DAT_149528509 = 1;
  _DAT_14928997c = _DAT_14928997c + -1;
  if (_DAT_14928997c == 0) {
    uRam0000000149289978 = 0xffffffff;
    ReleaseSRWLockExclusive(0x149289940);
  }
  return 0;
}


