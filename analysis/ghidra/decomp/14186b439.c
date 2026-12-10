
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14186b439(void)

{
  undefined8 *puVar1;
  undefined8 uVar2;
  undefined8 unaff_RSI;
  undefined1 uStack00000000000000a8;
  undefined8 uStack00000000000000c0;
  undefined8 in_stack_000000c8;
  
  FUN_14588fb6c(&DAT_149528628);
  if (_DAT_149528628 == -1) {
    FUN_144d86a00(&DAT_149528620,&UNK_14619f738,1);
    FUN_14588fae8(&UNK_1458ed090);
    FUN_14588fb00(&DAT_149528628);
  }
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x20,0);
  if (puVar1 != (undefined8 *)0x0) {
    *puVar1 = &UNK_14619fb60;
  }
  puVar1[2] = FUN_141865700;
  puVar1[3] = &uStack00000000000000a8;
  puVar1[1] = unaff_RSI;
  uStack00000000000000c0 = 0;
  in_stack_000000c8 = 0;
  uVar2 = FUN_1450655f0();
  FUN_144e6f8b0(&uStack00000000000000c0);
  FUN_14506e060(_DAT_1496d6908,uVar2);
  return;
}


