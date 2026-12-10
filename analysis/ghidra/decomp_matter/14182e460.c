
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

ulonglong FUN_14182e460(longlong param_1,uint param_2)

{
  code *pcVar1;
  ulonglong uVar2;
  float fVar3;
  float fVar4;
  
  uVar2 = (ulonglong)param_2;
  if (*(uint *)(param_1 + 0xd1b8) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar2,*(uint *)(param_1 + 0xd1b8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    uVar2 = (*pcVar1)();
    return uVar2;
  }
  fVar4 = *(float *)((ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar2) * 0xd0 + 0x1e0 +
                    param_1);
  if (*(uint *)(param_1 + 0xd1e8) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar2,*(uint *)(param_1 + 0xd1e8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    uVar2 = (*pcVar1)();
    return uVar2;
  }
  if (*(char *)(uVar2 + *(longlong *)(param_1 + 0xd1f0)) != '\0') {
    if (*(uint *)(param_1 + 0xd1e8) <= param_2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar2,*(uint *)(param_1 + 0xd1e8),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      uVar2 = (*pcVar1)();
      return uVar2;
    }
    if (*(uint *)(param_1 + 0xd1f8) <= param_2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar2,*(uint *)(param_1 + 0xd1f8),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      uVar2 = (*pcVar1)();
      return uVar2;
    }
    fVar3 = ((float)*(byte *)(uVar2 + *(longlong *)(param_1 + 0xd1f0)) / _DAT_14593704c) *
            *(float *)((ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd200) + uVar2) * 0xd0 + 0x1e0
                      + param_1);
    if (fVar4 <= fVar3) {
      fVar4 = fVar3;
    }
  }
  return (ulonglong)(uint)fVar4;
}


