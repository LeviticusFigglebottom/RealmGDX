
longlong FUN_14182bfd1(int param_1,int param_2,undefined8 param_3,int param_4)

{
  code *pcVar1;
  int in_EAX;
  uint uVar2;
  longlong lVar3;
  uint7 uVar4;
  longlong unaff_RBX;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  
  uVar2 = (in_EAX + param_4) * param_1 + param_2;
  if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar2) {
    uStack0000000000000048 = 1;
    uStack0000000000000040 = 0;
    puStack0000000000000038 = &UNK_14592c57b;
    puStack0000000000000030 = &UNK_14592f2a0;
    puStack0000000000000028 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar2,*(uint *)(unaff_RBX + 0xd1b8));
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    lVar3 = (*pcVar1)();
    return lVar3;
  }
  lVar3 = (ulonglong)*(byte *)(*(longlong *)(unaff_RBX + 0xd1c0) + (ulonglong)uVar2) * 0xd0;
  uVar4 = (uint7)((ulonglong)lVar3 >> 8);
  if (*(char *)(lVar3 + 0x180 + unaff_RBX) == '\x02') {
    return CONCAT71(uVar4,1);
  }
  return (ulonglong)uVar4 << 8;
}


