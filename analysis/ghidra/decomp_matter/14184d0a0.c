
void FUN_14184d0a0(longlong param_1,longlong *param_2,int param_3)

{
  longlong *plVar1;
  longlong lVar2;
  code *pcVar3;
  char cVar4;
  int iVar5;
  int iVar6;
  uint uVar7;
  uint uVar8;
  longlong lVar9;
  int iVar10;
  int iVar11;
  ulonglong uVar12;
  ulonglong in_stack_ffffffffffffff98;
  undefined8 in_stack_ffffffffffffffa0;
  int iStack_38;
  
  uVar8 = (uint)((ulonglong)in_stack_ffffffffffffffa0 >> 0x20);
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  param_2 = (longlong *)*param_2;
  plVar1 = *(longlong **)(param_1 + 0xd320);
  if (param_2 != plVar1) {
    *(longlong **)(param_1 + 0xd320) = param_2;
    if ((param_2 != (longlong *)0x0) && (cVar4 = FUN_144de8c60(), cVar4 == '\0')) {
      *(undefined8 *)(param_1 + 0xd320) = 0;
    }
    if (((plVar1 != (longlong *)0x0) && (cVar4 = FUN_144de8da0(plVar1), cVar4 != '\0')) &&
       (cVar4 = FUN_144dde600(plVar1), cVar4 != '\0')) {
      (**(code **)(*plVar1 + 0x148))(plVar1,0);
      FUN_144d5e390(plVar1,0);
    }
  }
  iVar6 = 4;
  if (4 < param_3) {
    iVar6 = param_3;
  }
  *(int *)(param_1 + 0xd328) = iVar6;
  iVar5 = (*(int *)(param_1 + 0x150) + -1 + iVar6) / iVar6;
  iVar6 = (*(int *)(param_1 + 0x158) + -1 + iVar6) / iVar6;
  uVar7 = iVar6 * iVar5;
  *(ulonglong *)(param_1 + 0xd32c) = CONCAT44(iVar6,iVar5);
  uVar12 = (ulonglong)uVar7;
  lVar9 = func_0x00014588f8b0(uVar7);
  if (lVar9 == 0) {
    lVar9 = 0;
  }
  else if (uVar12 != 0) {
    FUN_1458e1290(lVar9,0,uVar12);
  }
  lVar2 = *(longlong *)(param_1 + 0xd338);
  *(longlong *)(param_1 + 0xd338) = lVar9;
  if (lVar2 != 0) {
    func_0x00014588f8b8();
  }
  lVar9 = func_0x00014588f8b0(uVar12);
  if (lVar9 == 0) {
    lVar9 = 0;
  }
  else if (uVar12 != 0) {
    FUN_1458e1290(lVar9,0,uVar12);
  }
  lVar2 = *(longlong *)(param_1 + 0xd340);
  *(longlong *)(param_1 + 0xd340) = lVar9;
  if (lVar2 != 0) {
    func_0x00014588f8b8();
  }
  if (uVar7 != 0) {
    lVar9 = 0;
    do {
      LOCK();
      *(undefined1 *)(*(longlong *)(param_1 + 0xd338) + -1 + lVar9 + 1) = 0;
      UNLOCK();
      LOCK();
      *(undefined1 *)(lVar9 + *(longlong *)(param_1 + 0xd340)) = 1;
      UNLOCK();
      uVar12 = uVar12 - 1;
      lVar9 = lVar9 + 1;
    } while (uVar12 != 0);
  }
  lVar9 = *(longlong *)(param_1 + 0xd320);
  if (lVar9 != 0) {
    iStack_38 = (int)*(undefined8 *)(lVar9 + 0x150);
    if (((iStack_38 != *(int *)(param_1 + 0x150)) ||
        ((int)((ulonglong)*(undefined8 *)(lVar9 + 0x150) >> 0x20) != *(int *)(param_1 + 0x154))) ||
       (*(int *)(lVar9 + 0x158) != *(int *)(param_1 + 0x158))) {
      FUN_144d5d2d0(&UNK_14619b2e0,&UNK_14619ae60,0x149,&UNK_14619b2b0,
                    in_stack_ffffffffffffff98 & 0xffffffffffffff00,(ulonglong)uVar8 << 0x20);
      return;
    }
    iVar6 = 0;
    if (0 < *(int *)(param_1 + 0x154)) {
      do {
        iVar5 = 0;
        if (0 < *(int *)(param_1 + 0x158)) {
          do {
            iVar10 = *(int *)(param_1 + 0x150);
            iVar11 = 0;
            if (0 < iVar10) {
              do {
                uVar8 = (iVar6 * *(int *)(param_1 + 0x158) + iVar5) * iVar10 + iVar11;
                if (*(uint *)(param_1 + 0xd1c8) <= uVar8) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar8,*(uint *)(param_1 + 0xd1c8)
                                ,&UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  (*pcVar3)();
                  return;
                }
                FUN_1418749e0(*(undefined8 *)(param_1 + 0xd320),iVar11,iVar6,iVar5,
                              *(undefined1 *)(*(longlong *)(param_1 + 0xd1d0) + (ulonglong)uVar8));
                iVar10 = *(int *)(param_1 + 0x150);
                iVar11 = iVar11 + 1;
              } while (iVar11 < iVar10);
            }
            iVar5 = iVar5 + 1;
          } while (iVar5 < *(int *)(param_1 + 0x158));
        }
        iVar6 = iVar6 + 1;
      } while (iVar6 < *(int *)(param_1 + 0x154));
    }
  }
  return;
}


