
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418268a4(void)

{
  code *pcVar1;
  
  _DAT_14928992c = 0x7ffffffe;
  FUN_145890e98(6);
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


