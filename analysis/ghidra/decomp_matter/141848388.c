
void FUN_141848388(void)

{
  int iVar1;
  int iVar2;
  int iVar3;
  int *unaff_RBX;
  longlong unaff_RBP;
  longlong unaff_R14;
  undefined1 uStack0000000000000000;
  
  if (*(char *)((longlong)*unaff_RBX + 0x592c548 + unaff_R14) != '\0') {
    FUN_144db7760();
  }
  *unaff_RBX = 0;
  *unaff_RBX = *(int *)(unaff_RBP + 0x98);
  iVar1 = *(int *)(unaff_RBP + 0xa4);
  iVar2 = *(int *)(unaff_RBP + 0xa8);
  iVar3 = *(int *)(unaff_RBP + 0xac);
  unaff_RBX[2] = *(int *)(unaff_RBP + 0xa0);
  unaff_RBX[3] = iVar1;
  unaff_RBX[4] = iVar2;
  unaff_RBX[5] = iVar3;
  *(undefined4 *)(unaff_RBP + 0x98) = 0;
  if (*(char *)((longlong)*(int *)(unaff_RBP + 0x1d0) + 0x592c548 + unaff_R14) != '\0') {
    FUN_144db7760(unaff_RBP + 0x1d0);
  }
  if (*(char *)((longlong)*(int *)(unaff_RBP + 0x98) + 0x592c548 + unaff_R14) != '\0') {
    FUN_144db7760(unaff_RBP + 0x98);
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x1e8) ^ (ulonglong)&uStack0000000000000000);
  return;
}


