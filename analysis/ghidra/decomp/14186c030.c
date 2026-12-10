
void FUN_14186c030(void)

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
  longlong lVar10;
  ulonglong unaff_R13;
  longlong unaff_R15;
  uint in_stack_00000040;
  ulonglong in_stack_00000048;
  
  if (in_RAX == 0) {
    iVar5 = FUN_1400db8b0(unaff_R15 + 8,0);
  }
  else {
    uVar8 = *(ulonglong *)(in_RAX + -0x10);
    uVar2 = *(ulonglong *)(in_RAX + -8);
    if (*(longlong *)(in_RAX + -0x18) == 1) {
      if (*(longlong *)(unaff_R15 + 8) == 0) {
        uVar6 = unaff_R13;
      }
      else {
        uVar6 = *(ulonglong *)(*(longlong *)(unaff_R15 + 8) + -0x10);
      }
      if (uVar6 < uVar8) {
        iVar5 = FUN_1401177d0(unaff_R15 + 8,uVar8);
        if (iVar5 != 0) goto LAB_14186c1c7;
      }
      lVar3 = *(longlong *)(unaff_R15 + 8);
      uVar8 = unaff_R13;
      if (lVar3 != 0) {
        uVar8 = *(ulonglong *)(lVar3 + -8);
      }
      if (uVar2 != uVar8) {
        uVar8 = unaff_R13;
        if (lVar3 != 0) {
          uVar8 = *(ulonglong *)(lVar3 + -8);
        }
        lVar3 = lVar3 + uVar2 * 0xc;
        FUN_1458e0bf0(lVar3,lVar3,(uVar8 - uVar2) * 0xc);
        iVar5 = (int)unaff_R13;
        goto LAB_14186c1c7;
      }
    }
    else {
      puVar7 = (undefined8 *)FUN_144d5e2b0((uVar8 + 2) * 0xc,0);
      if (puVar7 == (undefined8 *)0x0) {
        FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
        iVar5 = 6;
        goto LAB_14186c1c7;
      }
      *puVar7 = 1;
      puVar7[2] = unaff_R13;
      puVar7[1] = uVar8;
      puVar1 = puVar7 + 3;
      lVar10 = uVar2 * 0xc;
      FUN_1458e0bf0(puVar1,*(undefined8 *)(unaff_R15 + 8),lVar10);
      lVar3 = *(longlong *)(unaff_R15 + 8);
      uVar8 = unaff_R13;
      if (lVar3 != 0) {
        uVar8 = *(ulonglong *)(lVar3 + -8);
      }
      FUN_1458e0bf0(lVar10 + (longlong)puVar1,lVar3 + lVar10,(uVar8 - uVar2) * 0xc);
      if (*(longlong *)(unaff_R15 + 8) == 0) {
        uVar8 = unaff_R13;
      }
      else {
        uVar8 = *(ulonglong *)(*(longlong *)(unaff_R15 + 8) + -8);
      }
      puVar7[2] = uVar8;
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
    iVar5 = (int)unaff_R13;
  }
LAB_14186c1c7:
  if (iVar5 != 0) {
    FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    (*pcVar4)();
    return;
  }
  FUN_1458e0bf0(*(undefined8 *)(unaff_R15 + 8),in_stack_00000048,(ulonglong)in_stack_00000040 * 0xc)
  ;
  if (in_stack_00000048 != unaff_R13) {
    FUN_144d5e390(in_stack_00000048,0);
  }
  return;
}


