
undefined8 FUN_14182bd63(void)

{
  float *pfVar1;
  float fVar2;
  longlong unaff_RBX;
  longlong unaff_RSI;
  longlong unaff_RDI;
  int in_stack_000000a0;
  
  if (-1 < in_stack_000000a0) {
    if (0 < in_stack_000000a0) {
      pfVar1 = *(float **)(unaff_RBX + 0x10);
      fVar2 = *(float *)(unaff_RSI + 0x184 + unaff_RDI);
      return CONCAT71((int7)((ulonglong)pfVar1 >> 8),*pfVar1 <= fVar2 && fVar2 != *pfVar1);
    }
    if ((*(char *)(*(longlong *)(unaff_RBX + 0x18) + 8) == '\x03') &&
       (*(char *)(unaff_RSI + 0x180 + unaff_RDI) == '\x03')) {
      return CONCAT71((int7)((ulonglong)*(longlong *)(unaff_RBX + 0x18) >> 8),1);
    }
  }
  fVar2 = **(float **)(unaff_RBX + 0x10);
  pfVar1 = (float *)(unaff_RSI + 0x184 + unaff_RDI);
  return CONCAT71((int7)((ulonglong)*(float **)(unaff_RBX + 0x10) >> 8),
                  *pfVar1 <= fVar2 && fVar2 != *pfVar1);
}


