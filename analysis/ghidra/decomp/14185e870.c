
void FUN_14185e870(uint *param_1,uint param_2)

{
  code *pcVar1;
  longlong lVar2;
  undefined8 *puVar3;
  ulonglong uVar4;
  uint uVar5;
  
  uVar5 = param_2;
  if (param_2 < *param_1) {
    do {
      FUN_141863f70((ulonglong)uVar5 * 0x60 + *(longlong *)(param_1 + 2));
      uVar5 = uVar5 + 1;
    } while (uVar5 < *param_1);
    *param_1 = param_2;
    return;
  }
  if (*param_1 < param_2) {
    uVar5 = param_1[1];
    if (uVar5 < param_2) {
      uVar5 = uVar5 + (uVar5 + 1 >> 1);
      if (uVar5 < 2) {
        uVar5 = 2;
      }
      param_1[1] = uVar5;
      if (uVar5 < param_2) {
        param_1[1] = param_2;
        uVar5 = param_2;
      }
      lVar2 = FUN_144d5e4c0(*(undefined8 *)(param_1 + 2),(ulonglong)uVar5 * 0x60,0);
      *(longlong *)(param_1 + 2) = lVar2;
      if (lVar2 == 0) {
        FUN_144d5cf20(&UNK_1461a19a0,&UNK_14592f2a8,0xd7,&UNK_14592f858,&UNK_14592f848,0,0);
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
    }
    uVar4 = (ulonglong)(param_2 - *param_1);
    if (uVar4 != 0) {
      puVar3 = (undefined8 *)((ulonglong)*param_1 * 0x60 + 8 + *(longlong *)(param_1 + 2));
      do {
        puVar3[-1] = 0;
        *puVar3 = 0;
        puVar3[1] = 0;
        puVar3[2] = 0;
        puVar3[3] = 0;
        puVar3[4] = 0;
        puVar3[5] = 0;
        puVar3[6] = 0;
        puVar3[7] = 0;
        puVar3[8] = 0;
        puVar3[9] = 0;
        puVar3[10] = 0;
        puVar3 = puVar3 + 0xc;
        uVar4 = uVar4 - 1;
      } while (uVar4 != 0);
    }
    *param_1 = param_2;
  }
  return;
}


