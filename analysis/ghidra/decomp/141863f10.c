
void FUN_141863f10(int *param_1)

{
  uint *unaff_RBX;
  uint uVar1;
  ulonglong uVar2;
  
  uVar2 = 0;
  if (*param_1 != 0) {
    do {
      FUN_141863f70(uVar2 * 0x60 + *(longlong *)(unaff_RBX + 2));
      uVar1 = (int)uVar2 + 1;
      uVar2 = (ulonglong)uVar1;
    } while (uVar1 < *unaff_RBX);
  }
  *unaff_RBX = 0;
  if (*(longlong *)(unaff_RBX + 2) != 0) {
    FUN_144d5e390(*(longlong *)(unaff_RBX + 2),0);
    unaff_RBX[2] = 0;
    unaff_RBX[3] = 0;
    unaff_RBX[1] = 0;
  }
  return;
}


