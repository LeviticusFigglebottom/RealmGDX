
void FUN_1418482e9(void)

{
  code *pcVar1;
  undefined4 unaff_EDI;
  undefined *puStack0000000000000028;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  
  uStack0000000000000048 = 1;
  uStack0000000000000040 = 0;
  puStack0000000000000028 = &UNK_14592f1f8;
  FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xee,unaff_EDI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


