
void FUN_141863f00(uint *param_1)

{
  uint uVar1;
  ulonglong uVar2;
  
  if (*(longlong *)(param_1 + 2) != 0) {
    uVar2 = 0;
    if (*param_1 != 0) {
      do {
        FUN_141863f70(uVar2 * 0x60 + *(longlong *)(param_1 + 2));
        uVar1 = (int)uVar2 + 1;
        uVar2 = (ulonglong)uVar1;
      } while (uVar1 < *param_1);
    }
    *param_1 = 0;
    if (*(longlong *)(param_1 + 2) != 0) {
      FUN_144d5e390(*(longlong *)(param_1 + 2),0);
      param_1[2] = 0;
      param_1[3] = 0;
      param_1[1] = 0;
    }
  }
  return;
}


