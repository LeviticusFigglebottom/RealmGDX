
void FUN_141831321(void)

{
  byte *pbVar1;
  longlong lVar2;
  code *pcVar3;
  uint uVar4;
  longlong lVar5;
  longlong unaff_RBX;
  char cVar6;
  longlong unaff_RDI;
  int unaff_R13D;
  longlong unaff_R14;
  int unaff_R15D;
  int in_stack_000000d8;
  
  lVar2 = *(longlong *)(unaff_R14 + 0x228 + unaff_RBX);
  if ((lVar2 == 0) || (lVar2 = *(longlong *)(lVar2 + -8), lVar2 == 0)) {
    cVar6 = '\0';
  }
  else {
    uVar4 = unaff_R15D * 0x4f9ffb7 ^ unaff_R13D * 0x466f45d ^ in_stack_000000d8 * 0x127409f;
    uVar4 = (uVar4 >> 0xd ^ uVar4) * 0x5bd1e995;
    lVar5 = (longlong)(ulonglong)(uVar4 >> 0xf ^ uVar4) % lVar2;
    if ((lVar5 < 0) || (lVar2 <= lVar5)) {
      FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,lVar5,lVar2);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    cVar6 = *(char *)(*(longlong *)(unaff_R14 + 0x228 + unaff_RBX) + lVar5 * 4);
  }
  uVar4 = (uint)unaff_RDI;
  if (*(uint *)(unaff_RBX + 0xd238) <= uVar4) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
  if (*(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd240)) == '\x01') {
    if (*(uint *)(unaff_RBX + 0xd228) <= uVar4) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    if ((*(byte *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd230)) & 4) == 0) {
      if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar4) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if (*(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0)) != '\0') {
        if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar4) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        cVar6 = *(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0));
      }
    }
  }
  if (*(uint *)(unaff_RBX + 0xd228) <= uVar4) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
  pbVar1 = (byte *)(*(longlong *)(unaff_RBX + 0xd230) + unaff_RDI);
  *pbVar1 = *pbVar1 & 0xfb;
  if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar4) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
  if (cVar6 != *(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0))) {
    if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar4) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    *(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0)) = cVar6;
    if (*(longlong *)(unaff_RBX + 0xd320) != 0) {
      FUN_1418749e0(*(longlong *)(unaff_RBX + 0xd320),unaff_R13D,in_stack_000000d8,unaff_R15D,cVar6)
      ;
    }
    if (*(longlong *)(unaff_RBX + 0xd340) != 0) {
      *(undefined1 *)
       ((ulonglong)
        (uint)((unaff_R15D / *(int *)(unaff_RBX + 0xd328)) * *(int *)(unaff_RBX + 0xd32c) +
              unaff_R13D / *(int *)(unaff_RBX + 0xd328)) + *(longlong *)(unaff_RBX + 0xd338)) = 1;
    }
  }
  return;
}


