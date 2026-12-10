
void FUN_1418450dc(undefined8 param_1,undefined8 param_2,uint param_3)

{
  code *pcVar1;
  uint in_EAX;
  
  if (param_3 < in_EAX) {
    FUN_144d88920();
    return;
  }
  FUN_144d5d680(&UNK_14619bae8,&UNK_14592f2a8,0xee,param_3);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


