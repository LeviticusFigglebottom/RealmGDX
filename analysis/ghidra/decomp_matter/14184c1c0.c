
void FUN_14184c1c0(uint *param_1,uint param_2)

{
  code *pcVar1;
  char cVar2;
  longlong lVar3;
  uint uVar4;
  ulonglong in_stack_ffffffffffffffd8;
  uint in_stack_ffffffffffffffe0;
  
  uVar4 = param_1[1];
  if (uVar4 < param_2) {
    uVar4 = uVar4 + (uVar4 + 1 >> 1);
    if (uVar4 < 2) {
      uVar4 = 2;
    }
    param_1[1] = uVar4;
    if (uVar4 < param_2) {
      param_1[1] = param_2;
      uVar4 = param_2;
    }
    lVar3 = FUN_144d5e4c0(*(undefined8 *)(param_1 + 2),(ulonglong)uVar4 * 0x14,0);
    *(longlong *)(param_1 + 2) = lVar3;
    if (lVar3 == 0) {
      FUN_144d5cf20(&UNK_14619c620,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848,
                    in_stack_ffffffffffffffe0 & 0xffffff00,0);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
  }
  else if (param_2 < *param_1) {
    cVar2 = FUN_144d5ff70();
    if (cVar2 != '\0') {
      FUN_144d5d2d0(&UNK_14619c620,&UNK_14592f2a8,0xd9,&UNK_14592f100,
                    in_stack_ffffffffffffffd8 & 0xffffffffffffff00,1);
    }
  }
  return;
}


