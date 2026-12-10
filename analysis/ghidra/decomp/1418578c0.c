
void FUN_1418578c0(longlong param_1,longlong *param_2)

{
  longlong *plVar1;
  code *pcVar2;
  char cVar3;
  longlong *plVar4;
  longlong lVar5;
  longlong lVar6;
  int iVar7;
  int iVar8;
  uint uVar9;
  ulonglong uVar10;
  int iVar11;
  int iVar12;
  undefined4 uVar13;
  longlong *plStackX_10;
  ulonglong in_stack_ffffffffffffff88;
  ulonglong in_stack_ffffffffffffff90;
  int iStack_48;
  int iStack_44;
  int iStack_40;
  
  plStackX_10 = param_2;
  if (*param_2 == 0) {
    FUN_144d5d2d0(&UNK_14619e4d8,&UNK_14619e480,0x13,&UNK_14619e450,
                  in_stack_ffffffffffffff88 & 0xffffffffffffff00,
                  in_stack_ffffffffffffff90 & 0xffffffff00000000);
    return;
  }
  *(undefined4 *)(param_1 + 0x15c) = 8;
  lVar5 = *param_2;
  *(undefined8 *)(param_1 + 0x150) = *(undefined8 *)(lVar5 + 0x1d70);
  iVar8 = *(int *)(lVar5 + 0x1d78);
  *(int *)(param_1 + 0x158) = iVar8;
  iVar8 = iVar8 * *(int *)(param_1 + 0x154) * *(int *)(param_1 + 0x150);
  FUN_140518df0(param_1 + 0x160,iVar8);
  FUN_140518df0(param_1 + 0x170,iVar8);
  FUN_140518df0(param_1 + 0x180,iVar8);
  iVar8 = 0;
  if (0 < *(int *)(param_1 + 0x158)) {
    do {
      iVar12 = 0;
      if (0 < *(int *)(param_1 + 0x154)) {
        do {
          iVar7 = *(int *)(param_1 + 0x150);
          iVar11 = 0;
          if (0 < iVar7) {
            do {
              uVar9 = (iVar8 * *(int *)(param_1 + 0x154) + iVar12) * iVar7 + iVar11;
              uVar10 = (ulonglong)uVar9;
              if (*(uint *)(param_1 + 0x160) <= uVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,*(uint *)(param_1 + 0x160),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              *(undefined4 *)(*(longlong *)(param_1 + 0x168) + uVar10 * 4) = 0;
              if (*(uint *)(param_1 + 0x180) <= uVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,*(uint *)(param_1 + 0x180),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              *(undefined4 *)(*(longlong *)(param_1 + 0x188) + uVar10 * 4) = 0;
              iStack_48 = iVar11;
              iStack_44 = iVar12;
              iStack_40 = iVar8;
              uVar13 = FUN_141871e30(*plStackX_10,&iStack_48);
              if (*(uint *)(param_1 + 0x170) <= uVar9) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar10,*(uint *)(param_1 + 0x170),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              iVar11 = iVar11 + 1;
              *(undefined4 *)(*(longlong *)(param_1 + 0x178) + uVar10 * 4) = uVar13;
              iVar7 = *(int *)(param_1 + 0x150);
            } while (iVar11 < iVar7);
          }
          iVar12 = iVar12 + 1;
        } while (iVar12 < *(int *)(param_1 + 0x154));
      }
      iVar8 = iVar8 + 1;
    } while (iVar8 < *(int *)(param_1 + 0x158));
  }
  FUN_14014a330(param_1 + 0x1b0);
  uVar13 = (undefined4)(in_stack_ffffffffffffff88 >> 0x20);
  iVar8 = 0;
  if (0 < *(int *)(param_1 + 0x158)) {
    do {
      in_stack_ffffffffffffff88 = CONCAT44((int)(in_stack_ffffffffffffff88 >> 0x20),2);
      plVar4 = (longlong *)
               FUN_144f59880(&plStackX_10,*(undefined4 *)(param_1 + 0x150),
                             *(undefined4 *)(param_1 + 0x154),0,in_stack_ffffffffffffff88);
      FUN_1401b2380(param_1 + 0x1b0,plVar4);
      if (*plVar4 != 0) {
        cVar3 = FUN_144de8da0();
        if (((cVar3 != '\0') && (plVar1 = (longlong *)*plVar4, plVar1 != (longlong *)0x0)) &&
           (cVar3 = FUN_144dde600(plVar1), cVar3 != '\0')) {
          (**(code **)(*plVar1 + 0x148))(plVar1,0);
          FUN_144d5e390(plVar1,0);
        }
        *plVar4 = 0;
      }
      uVar13 = (undefined4)(in_stack_ffffffffffffff88 >> 0x20);
      iVar8 = iVar8 + 1;
    } while (iVar8 < *(int *)(param_1 + 0x158));
  }
  lVar5 = FUN_144d5e2b0(0x220,0);
  if (lVar5 != 0) {
    lVar6 = FUN_142b3d1f0(lVar5);
    lVar5 = 0;
    if ((lVar6 == 0) || (cVar3 = FUN_144de8880(lVar6), lVar5 = lVar6, cVar3 != '\0'))
    goto LAB_141857cb5;
  }
  lVar5 = 0;
LAB_141857cb5:
  FUN_144dde580(lVar5);
  plVar4 = *(longlong **)(param_1 + 400);
  *(longlong *)(param_1 + 400) = lVar5;
  if (((plVar4 != (longlong *)0x0) && (cVar3 = FUN_144de8da0(plVar4), cVar3 != '\0')) &&
     (cVar3 = FUN_144dde600(plVar4), cVar3 != '\0')) {
    (**(code **)(*plVar4 + 0x148))(plVar4,0);
    FUN_144d5e390(plVar4,0);
  }
  FUN_142b436b0(*(undefined8 *)(param_1 + 400),2,*(undefined4 *)(param_1 + 0x150),
                *(undefined4 *)(param_1 + 0x154),CONCAT44(uVar13,*(undefined4 *)(param_1 + 0x158)),
                in_stack_ffffffffffffff90 & 0xffffffffffffff00,param_1 + 0x1a8);
  return;
}


