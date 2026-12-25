
void FUN_141877cd5(undefined8 param_1)

{
  code *pcVar1;
  undefined8 uStack0000000000000028;
  undefined1 uStack0000000000000048;
  
  uStack0000000000000048 = 1;
  uStack0000000000000028 = param_1;
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


