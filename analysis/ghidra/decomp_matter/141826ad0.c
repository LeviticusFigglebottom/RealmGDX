
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826ad0(void)

{
  code *pcVar1;
  int iVar2;
  longlong lVar3;
  undefined8 uVar4;
  undefined8 uVar5;
  undefined1 auStackX_8 [8];
  
  if (DAT_149528538 != '\0') {
    return _DAT_149528530;
  }
  iVar2 = func_0x000145890af0(0x149289ac0);
  if (iVar2 != 0) {
    FUN_145890e98(5);
    pcVar1 = (code *)swi(3);
    uVar4 = (*pcVar1)();
    return uVar4;
  }
  if (_DAT_149289b0c == 0x7fffffff) {
    _DAT_149289b0c = 0x7ffffffe;
    FUN_145890e98(6);
    pcVar1 = (code *)swi(3);
    uVar4 = (*pcVar1)();
    return uVar4;
  }
  if (DAT_149528538 == '\0') {
    lVar3 = FUN_144d5e2b0(0x98,0);
    uVar4 = 0;
    if (lVar3 != 0) {
      uVar4 = FUN_144d86a00(auStackX_8,&UNK_14594cf90,0);
      uVar5 = FUN_140033490();
      uVar4 = FUN_144dbee70(lVar3,uVar5,uVar4);
    }
    _DAT_149528530 = uVar4;
    FUN_144dd2850(&DAT_149528530);
    DAT_149528538 = '\x01';
  }
  uVar4 = _DAT_149528530;
  FUN_145890b1c(0x149289ac0);
  return uVar4;
}


