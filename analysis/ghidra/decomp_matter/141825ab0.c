
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141825ab0(undefined8 param_1)

{
  undefined8 uVar1;
  ulonglong uVar2;
  longlong lVar3;
  longlong lVar4;
  undefined8 *puVar5;
  undefined1 auStackX_22 [6];
  undefined8 uStack_10;
  
  uStack_10 = &UNK_141825ac5;
  lVar3 = FUN_14588fc80();
  lVar3 = -lVar3;
  *(ulonglong *)((longlong)register0x00000020 + lVar3 + 0x1018) =
       _DAT_1492dbf00 ^ (ulonglong)(auStackX_22 + lVar3 + -0x2a);
  puVar5 = (undefined8 *)0x1492898c0;
  do {
    uVar1 = *puVar5;
    *(undefined **)(auStackX_22 + lVar3 + -0x32) = &UNK_141825b08;
    wsprintfW(auStackX_22 + lVar3 + -10,&UNK_14619a668,param_1,uVar1);
    *(undefined **)(auStackX_22 + lVar3 + -0x32) = &UNK_141825b1b;
    lVar4 = LoadLibraryExW(auStackX_22 + lVar3 + -10,0,8);
    if (lVar4 == 0) break;
    puVar5 = puVar5 + 1;
  } while (puVar5 != (undefined8 *)0x1492898e0);
  uVar2 = *(ulonglong *)((longlong)register0x00000020 + lVar3 + 0x1018);
  *(undefined **)(auStackX_22 + lVar3 + -0x32) = &UNK_141825b3b;
  FUN_14588fce0(uVar2 ^ (ulonglong)(auStackX_22 + lVar3 + -0x2a));
  return;
}


