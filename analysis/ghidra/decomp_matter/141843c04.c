
void FUN_141843c04(void)

{
  code *pcVar1;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  
  uStack0000000000000048 = 1;
  uStack0000000000000040 = 0;
  puStack0000000000000038 = &UNK_14592c57b;
  puStack0000000000000030 = &UNK_14592f2a0;
  puStack0000000000000028 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xf2);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


