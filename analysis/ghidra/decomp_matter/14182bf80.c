
ulonglong FUN_14182bf80(longlong *param_1,int param_2,int param_3,int param_4)

{
  longlong lVar1;
  code *pcVar2;
  uint uVar3;
  ulonglong in_RAX;
  ulonglong uVar4;
  
  lVar1 = *param_1;
  if ((((-1 < param_2) && (-1 < param_3)) && (-1 < param_4)) &&
     ((param_2 < *(int *)(lVar1 + 0x150) && (param_3 < *(int *)(lVar1 + 0x154))))) {
    uVar3 = *(uint *)(lVar1 + 0x158);
    in_RAX = (ulonglong)uVar3;
    if (param_4 < (int)uVar3) {
      uVar3 = (uVar3 * param_3 + param_4) * *(int *)(lVar1 + 0x150) + param_2;
      if (*(uint *)(lVar1 + 0xd1b8) <= uVar3) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar3,*(uint *)(lVar1 + 0xd1b8),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar2 = (code *)swi(3);
        uVar4 = (*pcVar2)();
        return uVar4;
      }
      in_RAX = (ulonglong)*(byte *)(*(longlong *)(lVar1 + 0xd1c0) + (ulonglong)uVar3) * 0xd0;
      if (*(char *)(in_RAX + 0x180 + lVar1) == '\x02') {
        return CONCAT71((int7)(in_RAX >> 8),1);
      }
    }
  }
  return in_RAX & 0xffffffffffffff00;
}


