
void FUN_14184d590(longlong param_1,undefined4 param_2)

{
  undefined4 auStackX_8 [2];
  
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  if (*(int *)(param_1 + 0x168) == 0) {
    FUN_144d5d2d0(&UNK_14619b318,&UNK_14619ae60,0x1ff,&UNK_14619b2f8,0,0);
    return;
  }
  *(undefined4 *)(param_1 + 0xd3bc) = param_2;
  *(undefined4 *)(param_1 + 0xd3c0) = 0;
  *(undefined1 *)(param_1 + 0xd3b8) = 1;
  auStackX_8[0] = 1;
  FUN_144dc2e90(param_1 + 0xd3a0,FUN_1418381e0,param_1,auStackX_8);
  return;
}


