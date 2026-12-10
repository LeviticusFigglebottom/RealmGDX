
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

ulonglong FUN_141826d70(void)

{
  code *pcVar1;
  int iVar2;
  undefined8 uVar3;
  undefined8 uVar4;
  ulonglong uVar5;
  
  if (DAT_149528529 != 0) {
    return (ulonglong)DAT_149528529;
  }
  iVar2 = func_0x000145890af0(0x149289a70);
  if (iVar2 != 0) {
    FUN_145890e98(5);
    pcVar1 = (code *)swi(3);
    uVar5 = (*pcVar1)();
    return uVar5;
  }
  if (_DAT_149289abc == 0x7fffffff) {
    _DAT_149289abc = 0x7ffffffe;
    FUN_145890e98(6);
    pcVar1 = (code *)swi(3);
    uVar5 = (*pcVar1)();
    return uVar5;
  }
  if (DAT_149528529 == 0) {
    FUN_140039c20();
    uVar3 = FUN_140033490();
    uVar4 = FUN_1418269d0();
    func_0x000144dca030(uVar4,uVar3);
    uVar3 = FUN_1418269d0();
    FUN_144dc2290(uVar3);
    FUN_141859bf0();
    DAT_149528529 = 1;
  }
  _DAT_149289abc = _DAT_149289abc + -1;
  if (_DAT_149289abc == 0) {
    uRam0000000149289ab8 = 0xffffffff;
    ReleaseSRWLockExclusive(0x149289a80);
  }
  return 0;
}


