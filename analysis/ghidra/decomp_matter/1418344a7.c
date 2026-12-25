
void FUN_1418344a7(void)

{
  char cVar1;
  code *pcVar2;
  char cVar3;
  longlong unaff_RBX;
  uint unaff_ESI;
  ulonglong unaff_RDI;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  
  if (*(uint *)(unaff_RBX + 0xd300) <= unaff_ESI) {
    uStack0000000000000048 = 1;
    uStack0000000000000040 = 0;
    puStack0000000000000038 = &UNK_14592c57b;
    puStack0000000000000030 = &UNK_14592f2a0;
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RDI & 0xffffffff,
                  *(uint *)(unaff_RBX + 0xd300));
    FUN_144d5cf00();
    pcVar2 = (code *)swi(3);
    (*pcVar2)();
    return;
  }
  *(undefined1 *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd308)) = 0;
  cVar1 = *(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd2f8));
  cVar3 = cVar1 + -1;
  if (cVar1 == '\0') {
    cVar3 = '\0';
  }
  *(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd2f8)) = cVar3;
  return;
}


