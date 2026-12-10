
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_141826918(void)

{
  char in_AL;
  longlong lVar1;
  undefined8 uVar2;
  undefined8 uVar3;
  undefined1 uStack0000000000000030;
  
  if (in_AL == '\0') {
    lVar1 = FUN_144d5e2b0(0x98,0);
    uVar2 = 0;
    if (lVar1 != 0) {
      uVar2 = FUN_144d86a00(&uStack0000000000000030,&UNK_14619a938,0);
      uVar3 = FUN_140033490();
      uVar2 = FUN_144dbee70(lVar1,uVar3,uVar2);
    }
    _DAT_149528510 = uVar2;
    FUN_144dd2850(&DAT_149528510);
    DAT_149528518 = 1;
  }
  uVar2 = _DAT_149528510;
  FUN_145890b1c(0x149289980);
  return uVar2;
}


