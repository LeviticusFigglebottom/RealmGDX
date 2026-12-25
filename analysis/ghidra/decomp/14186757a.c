
void FUN_14186757a(void)

{
  uint unaff_EBX;
  uint uVar1;
  undefined8 unaff_RBP;
  uint *unaff_RSI;
  uint *puVar2;
  
  do {
    puVar2 = (uint *)((ulonglong)unaff_EBX * 0x10 + *(longlong *)(unaff_RSI + 2));
    uVar1 = (uint)unaff_RBP;
    if (*(longlong *)(puVar2 + 2) != 0) {
      *puVar2 = uVar1;
      FUN_144d5e390(*(longlong *)(puVar2 + 2),0);
      *(undefined8 *)(puVar2 + 2) = unaff_RBP;
      puVar2[1] = uVar1;
    }
    unaff_EBX = unaff_EBX + 1;
  } while (unaff_EBX < *unaff_RSI);
  *unaff_RSI = uVar1;
  return;
}


