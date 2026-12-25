
void FUN_141834432(undefined8 param_1,undefined8 param_2,undefined8 param_3)

{
  code *pcVar1;
  undefined4 unaff_ESI;
  undefined8 uStack0000000000000030;
  undefined8 uStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  
  uStack0000000000000048 = 1;
  uStack0000000000000040 = 0;
  uStack0000000000000030 = param_3;
  uStack0000000000000038 = param_2;
  FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xf2,unaff_ESI);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


