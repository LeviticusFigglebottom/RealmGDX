
void FUN_14182bdd0(longlong *param_1,int param_2,int param_3,int param_4)

{
  longlong lVar1;
  code *pcVar2;
  uint uVar3;
  ulonglong uVar4;
  undefined1 uVar5;
  int iStack_38;
  int iStack_34;
  int iStack_30;
  
  lVar1 = *param_1;
  uVar3 = (param_3 * *(int *)(lVar1 + 0x158) + param_4) * *(int *)(lVar1 + 0x150) + param_2;
  uVar4 = (ulonglong)uVar3;
  iStack_38 = param_2;
  iStack_34 = param_3;
  iStack_30 = param_4;
  FUN_141838210(lVar1,*(undefined4 *)param_1[1],uVar3,param_1[2],&iStack_38);
  lVar1 = *param_1;
  if (*(uint *)(lVar1 + 0xd238) <= uVar3) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar3,*(uint *)(lVar1 + 0xd238),&UNK_14592f1f8,
                  &UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar2 = (code *)swi(3);
    (*pcVar2)();
    return;
  }
  if (*(char *)(uVar4 + *(longlong *)(lVar1 + 0xd240)) == '\x01') {
    uVar5 = 0xf;
  }
  else {
    if (*(uint *)(lVar1 + 0xd238) <= uVar3) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar3,*(uint *)(lVar1 + 0xd238),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      (*pcVar2)();
      return;
    }
    uVar5 = *(undefined1 *)(uVar4 + *(longlong *)(lVar1 + 0xd240));
  }
  if (uVar3 < *(uint *)(lVar1 + 0xd238)) {
    *(undefined1 *)(uVar4 + *(longlong *)(lVar1 + 0xd240)) = uVar5;
    return;
  }
  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar3,*(uint *)(lVar1 + 0xd238),&UNK_14592f1f8,
                &UNK_14592f2a0,&UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  (*pcVar2)();
  return;
}


