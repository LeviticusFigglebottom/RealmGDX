
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14186b387(void)

{
  undefined8 *in_RAX;
  undefined8 uVar1;
  undefined8 unaff_RSI;
  undefined4 uStack0000000000000030;
  undefined1 uStack0000000000000038;
  undefined1 uStack00000000000000a8;
  undefined1 uStack00000000000000c0;
  undefined8 uStack00000000000000c8;
  
  *in_RAX = &UNK_14619fb60;
  in_RAX[2] = FUN_141865700;
  uStack0000000000000038 = 1;
  in_RAX[3] = &uStack00000000000000a8;
  uStack0000000000000030 = 0xffffffff;
  in_RAX[1] = unaff_RSI;
  _uStack00000000000000c0 = 0;
  uStack00000000000000c8 = 0;
  uVar1 = FUN_1450655f0();
  FUN_144e6f8b0(&uStack00000000000000c0);
  FUN_14506e060(_DAT_1496d6908,uVar1);
  return;
}


