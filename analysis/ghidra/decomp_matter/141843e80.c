
void FUN_141843e80(void)

{
  undefined8 *puVar1;
  ulonglong uVar2;
  longlong lVar3;
  code *pcVar4;
  int iVar5;
  longlong in_RAX;
  ulonglong uVar6;
  ulonglong uVar7;
  undefined8 *puVar8;
  longlong *plVar9;
  longlong unaff_RSI;
  longlong lVar10;
  int iVar11;
  ulonglong unaff_R13;
  longlong unaff_R15;
  
  iVar11 = (int)unaff_R13;
  if (in_RAX == 0) {
    iVar5 = FUN_1400db8b0(unaff_R15 + 8,0);
  }
  else {
    uVar7 = *(ulonglong *)(in_RAX + -0x10);
    uVar2 = *(ulonglong *)(in_RAX + -8);
    if (*(longlong *)(in_RAX + -0x18) == 1) {
      if (*(longlong *)(unaff_R15 + 8) == 0) {
        uVar6 = unaff_R13 & 0xffffffff;
      }
      else {
        uVar6 = *(ulonglong *)(*(longlong *)(unaff_R15 + 8) + -0x10);
      }
      if (uVar6 < uVar7) {
        iVar5 = FUN_1401177d0(unaff_R15 + 8,uVar7);
        if (iVar5 != 0) goto LAB_14184401b;
      }
      lVar3 = *(longlong *)(unaff_R15 + 8);
      uVar7 = unaff_R13;
      if (lVar3 != 0) {
        uVar7 = *(ulonglong *)(lVar3 + -8);
      }
      if (uVar2 != uVar7) {
        if (lVar3 != 0) {
          unaff_R13 = *(ulonglong *)(lVar3 + -8);
        }
        lVar3 = lVar3 + uVar2 * 0xc;
        FUN_1458e0bf0(lVar3,lVar3,(unaff_R13 - uVar2) * 0xc);
        iVar5 = iVar11;
        goto LAB_14184401b;
      }
    }
    else {
      puVar8 = (undefined8 *)FUN_144d5e2b0((uVar7 + 2) * 0xc,0);
      if (puVar8 == (undefined8 *)0x0) {
        FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
        iVar5 = 6;
        goto LAB_14184401b;
      }
      *puVar8 = 1;
      puVar8[2] = unaff_R13;
      puVar1 = puVar8 + 3;
      puVar8[1] = uVar7;
      lVar10 = uVar2 * 0xc;
      FUN_1458e0bf0(puVar1,*(undefined8 *)(unaff_R15 + 8),lVar10);
      lVar3 = *(longlong *)(unaff_R15 + 8);
      uVar7 = unaff_R13;
      if (lVar3 != 0) {
        uVar7 = *(ulonglong *)(lVar3 + -8);
      }
      FUN_1458e0bf0(lVar10 + (longlong)puVar1,lVar3 + lVar10,(uVar7 - uVar2) * 0xc);
      if (*(longlong *)(unaff_R15 + 8) != 0) {
        unaff_R13 = *(ulonglong *)(*(longlong *)(unaff_R15 + 8) + -8);
      }
      puVar8[2] = unaff_R13;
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
    iVar5 = iVar11;
  }
LAB_14184401b:
  if (iVar5 == 0) {
    FUN_1458e0bf0(*(undefined8 *)(unaff_R15 + 8),*(undefined8 *)(unaff_RSI + 0xd388),
                  (ulonglong)*(uint *)(unaff_RSI + 0xd380) * 0xc);
    return;
  }
  FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
  FUN_144d5cf00();
  pcVar4 = (code *)swi(3);
  (*pcVar4)();
  return;
}


