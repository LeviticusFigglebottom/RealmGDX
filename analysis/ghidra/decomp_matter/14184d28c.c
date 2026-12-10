
void FUN_14184d28c(void)

{
  code *pcVar1;
  uint uVar2;
  int iVar3;
  longlong unaff_RBX;
  int iVar4;
  int iVar5;
  int iVar6;
  
  iVar6 = 0;
  if (0 < *(int *)(unaff_RBX + 0x154)) {
    do {
      iVar4 = 0;
      if (0 < *(int *)(unaff_RBX + 0x158)) {
        do {
          iVar3 = *(int *)(unaff_RBX + 0x150);
          iVar5 = 0;
          if (0 < iVar3) {
            do {
              uVar2 = (iVar6 * *(int *)(unaff_RBX + 0x158) + iVar4) * iVar3 + iVar5;
              if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar2) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar2,*(uint *)(unaff_RBX + 0xd1c8)
                             );
                FUN_144d5cf00();
                pcVar1 = (code *)swi(3);
                (*pcVar1)();
                return;
              }
              FUN_1418749e0(*(undefined8 *)(unaff_RBX + 0xd320),iVar5,iVar6,iVar4,
                            *(undefined1 *)(*(longlong *)(unaff_RBX + 0xd1d0) + (ulonglong)uVar2));
              iVar3 = *(int *)(unaff_RBX + 0x150);
              iVar5 = iVar5 + 1;
            } while (iVar5 < iVar3);
          }
          iVar4 = iVar4 + 1;
        } while (iVar4 < *(int *)(unaff_RBX + 0x158));
      }
      iVar6 = iVar6 + 1;
    } while (iVar6 < *(int *)(unaff_RBX + 0x154));
  }
  return;
}


