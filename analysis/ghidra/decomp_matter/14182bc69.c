
undefined8 FUN_14182bc69(void)

{
  float *pfVar1;
  float fVar2;
  uint uVar3;
  longlong lVar4;
  code *pcVar5;
  uint *in_RAX;
  undefined8 uVar6;
  longlong *unaff_RBX;
  longlong unaff_RSI;
  longlong unaff_RDI;
  longlong unaff_R13;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  int in_stack_000000a0;
  
  lVar4 = *unaff_RBX;
  uVar3 = *in_RAX;
  if (*(uint *)(lVar4 + 0xd1b8) <= uVar3) {
    uStack0000000000000048 = 1;
    uStack0000000000000040 = 0;
    puStack0000000000000030 = &UNK_14592f2a0;
    puStack0000000000000028 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar3,*(uint *)(lVar4 + 0xd1b8));
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    uVar6 = (*pcVar5)();
    return uVar6;
  }
  if (*(uint *)(lVar4 + 0xd1b8) <= (uint)unaff_R13) {
    uStack0000000000000048 = 1;
    uStack0000000000000040 = 0;
    puStack0000000000000030 = &UNK_14592f2a0;
    puStack0000000000000028 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    uVar6 = (*pcVar5)();
    return uVar6;
  }
  if (*(char *)(*(longlong *)(lVar4 + 0xd1c0) + unaff_R13) ==
      *(char *)((ulonglong)uVar3 + *(longlong *)(lVar4 + 0xd1c0))) {
    return 0;
  }
  if (-1 < in_stack_000000a0) {
    if (0 < in_stack_000000a0) {
      pfVar1 = (float *)unaff_RBX[2];
      fVar2 = *(float *)(unaff_RSI + 0x184 + unaff_RDI);
      return CONCAT71((int7)((ulonglong)pfVar1 >> 8),*pfVar1 <= fVar2 && fVar2 != *pfVar1);
    }
    if ((*(char *)(unaff_RBX[3] + 8) == '\x03') &&
       (*(char *)(unaff_RSI + 0x180 + unaff_RDI) == '\x03')) {
      return CONCAT71((int7)((ulonglong)unaff_RBX[3] >> 8),1);
    }
  }
  fVar2 = *(float *)unaff_RBX[2];
  pfVar1 = (float *)(unaff_RSI + 0x184 + unaff_RDI);
  return CONCAT71((int7)((ulonglong)unaff_RBX[2] >> 8),*pfVar1 <= fVar2 && fVar2 != *pfVar1);
}


