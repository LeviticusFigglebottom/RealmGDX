
void FUN_141871c58(void)

{
  undefined8 *puVar1;
  ulonglong uVar2;
  longlong lVar3;
  code *pcVar4;
  int iVar5;
  longlong in_RAX;
  ulonglong uVar6;
  undefined8 *puVar7;
  ulonglong uVar8;
  longlong *plVar9;
  int iVar10;
  ulonglong unaff_R12;
  longlong unaff_R14;
  longlong unaff_R15;
  
  iVar10 = (int)unaff_R12;
  if (in_RAX == 0) {
    iVar5 = FUN_140024000(unaff_R15 + 8,0);
  }
  else {
    uVar8 = *(ulonglong *)(in_RAX + -0x10);
    uVar2 = *(ulonglong *)(in_RAX + -8);
    if (*(longlong *)(in_RAX + -0x18) == 1) {
      if (*(longlong *)(unaff_R15 + 8) == 0) {
        uVar6 = unaff_R12 & 0xffffffff;
      }
      else {
        uVar6 = *(ulonglong *)(*(longlong *)(unaff_R15 + 8) + -0x10);
      }
      if (uVar6 < uVar8) {
        iVar5 = FUN_14002bad0(unaff_R15 + 8,uVar8);
        if (iVar5 != 0) goto LAB_141871dc5;
      }
      lVar3 = *(longlong *)(unaff_R15 + 8);
      uVar8 = unaff_R12;
      if (lVar3 != 0) {
        uVar8 = *(ulonglong *)(lVar3 + -8);
      }
      if (uVar2 != uVar8) {
        if (lVar3 != 0) {
          unaff_R12 = *(ulonglong *)(lVar3 + -8);
        }
        FUN_1458e0bf0(lVar3 + uVar2,lVar3 + uVar2,unaff_R12 - uVar2);
        iVar5 = iVar10;
        goto LAB_141871dc5;
      }
    }
    else {
      puVar7 = (undefined8 *)FUN_144d5e2b0(uVar8 + 0x18,0);
      if (puVar7 == (undefined8 *)0x0) {
        FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
        iVar5 = 6;
        goto LAB_141871dc5;
      }
      *puVar7 = 1;
      puVar7[2] = unaff_R12;
      puVar7[1] = uVar8;
      puVar1 = puVar7 + 3;
      FUN_1458e0bf0(puVar1,*(undefined8 *)(unaff_R15 + 8),uVar2);
      lVar3 = *(longlong *)(unaff_R15 + 8);
      uVar8 = unaff_R12;
      if (lVar3 != 0) {
        uVar8 = *(ulonglong *)(lVar3 + -8);
      }
      FUN_1458e0bf0((longlong)puVar1 + uVar2,lVar3 + uVar2,uVar8 - uVar2);
      if (*(longlong *)(unaff_R15 + 8) != 0) {
        unaff_R12 = *(ulonglong *)(*(longlong *)(unaff_R15 + 8) + -8);
      }
      puVar7[2] = unaff_R12;
      lVar3 = *(longlong *)(unaff_R15 + 8);
      *(undefined8 **)(unaff_R15 + 8) = puVar1;
      if (lVar3 != 0) {
        plVar9 = (longlong *)(lVar3 + -0x18);
        LOCK();
        lVar3 = *plVar9;
        *plVar9 = *plVar9 + -1;
        UNLOCK();
        if (lVar3 == 1) {
          FUN_144d5e390(plVar9,0);
        }
      }
    }
    iVar5 = iVar10;
  }
LAB_141871dc5:
  if (iVar5 == 0) {
    FUN_1458e0bf0(*(undefined8 *)(unaff_R15 + 8),*(undefined8 *)(unaff_R14 + 0x168),
                  *(undefined4 *)(unaff_R14 + 0x160));
    return;
  }
  FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
  FUN_144d5cf00();
  pcVar4 = (code *)swi(3);
  (*pcVar4)();
  return;
}


