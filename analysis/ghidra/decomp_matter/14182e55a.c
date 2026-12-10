
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

float FUN_14182e55a(void)

{
  code *pcVar1;
  uint in_EAX;
  longlong unaff_RBX;
  longlong unaff_RSI;
  float fVar2;
  float unaff_XMM6_Da;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  
  if (in_EAX <= (uint)unaff_RSI) {
    uStack0000000000000048 = 1;
    uStack0000000000000040 = 0;
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    fVar2 = (float)(*pcVar1)();
    return fVar2;
  }
  if (*(uint *)(unaff_RBX + 0xd1f8) <= (uint)unaff_RSI) {
    uStack0000000000000048 = 1;
    uStack0000000000000040 = 0;
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    fVar2 = (float)(*pcVar1)();
    return fVar2;
  }
  fVar2 = ((float)*(byte *)(unaff_RSI + *(longlong *)(unaff_RBX + 0xd1f0)) / _DAT_14593704c) *
          *(float *)((ulonglong)*(byte *)(*(longlong *)(unaff_RBX + 0xd200) + unaff_RSI) * 0xd0 +
                     0x1e0 + unaff_RBX);
  if (unaff_XMM6_Da <= fVar2) {
    unaff_XMM6_Da = fVar2;
  }
  return unaff_XMM6_Da;
}


