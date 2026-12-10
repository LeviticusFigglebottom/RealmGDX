
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

ulonglong FUN_141826ca0(void)

{
  code *pcVar1;
  int iVar2;
  undefined8 uVar3;
  undefined8 uVar4;
  ulonglong uVar5;
  
  if (DAT_149528519 != 0) {
    return (ulonglong)DAT_149528519;
  }
  iVar2 = func_0x000145890af0(0x1492899d0);
  if (iVar2 != 0) {
    FUN_145890e98(5);
    pcVar1 = (code *)swi(3);
    uVar5 = (*pcVar1)();
    return uVar5;
  }
  if (_DAT_149289a1c == 0x7fffffff) {
    _DAT_149289a1c = 0x7ffffffe;
    FUN_145890e98(6);
    pcVar1 = (code *)swi(3);
    uVar5 = (*pcVar1)();
    return uVar5;
  }
  if (DAT_149528519 == 0) {
    FUN_140039c20();
    uVar3 = FUN_140033490();
    uVar4 = FUN_1418268d0();
    func_0x000144dca030(uVar4,uVar3);
    uVar3 = FUN_1418268d0();
    FUN_144dc2290(uVar3);
    FUN_141852f50();
    DAT_149528519 = 1;
  }
  _DAT_149289a1c = _DAT_149289a1c + -1;
  if (_DAT_149289a1c == 0) {
    uRam0000000149289a18 = 0xffffffff;
    ReleaseSRWLockExclusive(0x1492899e0);
  }
  return 0;
}


