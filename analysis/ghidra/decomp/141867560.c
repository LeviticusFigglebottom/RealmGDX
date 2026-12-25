
void FUN_141867560(uint *param_1)

{
  uint uVar1;
  undefined4 *puVar2;
  
  uVar1 = 0;
  if (*param_1 == 0) {
    *param_1 = 0;
    return;
  }
  do {
    puVar2 = (undefined4 *)((ulonglong)uVar1 * 0x10 + *(longlong *)(param_1 + 2));
    if (*(longlong *)(puVar2 + 2) != 0) {
      *puVar2 = 0;
      FUN_144d5e390(*(longlong *)(puVar2 + 2),0);
      *(undefined8 *)(puVar2 + 2) = 0;
      puVar2[1] = 0;
    }
    uVar1 = uVar1 + 1;
  } while (uVar1 < *param_1);
  *param_1 = 0;
  return;
}


