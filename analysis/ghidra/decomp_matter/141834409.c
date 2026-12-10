
void FUN_141834409(undefined8 param_1,undefined8 param_2,undefined8 param_3)

{
  undefined4 *puVar1;
  char cVar2;
  longlong lVar3;
  code *pcVar4;
  char cVar5;
  longlong unaff_RBX;
  longlong unaff_RBP;
  uint unaff_ESI;
  ulonglong uVar6;
  undefined4 unaff_XMM6_Da;
  undefined4 unaff_XMM6_Db;
  undefined4 unaff_XMM6_Dc;
  undefined4 unaff_XMM6_Dd;
  undefined4 unaff_XMM7_Da;
  undefined4 unaff_XMM7_Db;
  undefined4 unaff_XMM7_Dc;
  undefined4 unaff_XMM7_Dd;
  undefined *puStack0000000000000028;
  undefined *puStack0000000000000030;
  undefined *puStack0000000000000038;
  undefined1 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  
  if (*(uint *)(unaff_RBX + 0xd2e8) <= unaff_ESI) {
    uStack0000000000000048 = 1;
    uStack0000000000000040 = 0;
    puStack0000000000000028 = &UNK_14592f1f8;
    puStack0000000000000030 = (undefined *)param_3;
    puStack0000000000000038 = (undefined *)param_2;
    FUN_144d5d680(&UNK_14619baa0,&UNK_14592f2a8,0xf2,unaff_ESI,*(uint *)(unaff_RBX + 0xd2e8));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  lVar3 = *(longlong *)(unaff_RBX + 54000);
  cVar2 = *(char *)(unaff_RBP + 0xa0);
  uVar6 = (ulonglong)unaff_ESI;
  puVar1 = (undefined4 *)(lVar3 + (ulonglong)unaff_ESI * 0x20);
  *puVar1 = unaff_XMM6_Da;
  puVar1[1] = unaff_XMM6_Db;
  puVar1[2] = unaff_XMM6_Dc;
  puVar1[3] = unaff_XMM6_Dd;
  puVar1 = (undefined4 *)(lVar3 + 0x10 + (ulonglong)unaff_ESI * 0x20);
  *puVar1 = unaff_XMM7_Da;
  puVar1[1] = unaff_XMM7_Db;
  puVar1[2] = unaff_XMM7_Dc;
  puVar1[3] = unaff_XMM7_Dd;
  if (cVar2 != '\0') {
    *(undefined1 *)(uVar6 + *(longlong *)(unaff_RBX + 0xd2f8)) = 0x28;
    return;
  }
  if (*(uint *)(unaff_RBX + 0xd300) <= unaff_ESI) {
    uStack0000000000000048 = 1;
    uStack0000000000000040 = 0;
    puStack0000000000000038 = &UNK_14592c57b;
    puStack0000000000000030 = &UNK_14592f2a0;
    puStack0000000000000028 = &UNK_14592f1f8;
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_ESI,*(uint *)(unaff_RBX + 0xd300));
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  *(undefined1 *)(uVar6 + *(longlong *)(unaff_RBX + 0xd308)) = 0;
  cVar2 = *(char *)(uVar6 + *(longlong *)(unaff_RBX + 0xd2f8));
  cVar5 = cVar2 + -1;
  if (cVar2 == '\0') {
    cVar5 = '\0';
  }
  *(char *)(uVar6 + *(longlong *)(unaff_RBX + 0xd2f8)) = cVar5;
  return;
}


