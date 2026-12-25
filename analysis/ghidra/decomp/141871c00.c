
longlong FUN_141871c00(longlong param_1,longlong param_2)

{
  undefined8 *puVar1;
  ulonglong uVar2;
  longlong lVar3;
  code *pcVar4;
  int iVar5;
  ulonglong uVar6;
  undefined8 *puVar7;
  undefined8 uVar8;
  longlong lVar9;
  longlong lVar10;
  longlong *plVar11;
  
  *(undefined8 *)(param_2 + 8) = 0;
  FUN_140020610(param_2 + 8,*(undefined4 *)(param_1 + 0x160));
  if (*(int *)(param_1 + 0x160) == 0) {
    return param_2;
  }
  if ((*(longlong *)(param_2 + 8) == 0) || (*(longlong *)(*(longlong *)(param_2 + 8) + -0x18) == 1))
  goto LAB_141871e03;
  lVar9 = *(longlong *)(param_2 + 8);
  if (lVar9 == 0) {
    iVar5 = FUN_140024000(param_2 + 8,0);
  }
  else {
    uVar2 = *(ulonglong *)(lVar9 + -0x10);
    lVar3 = *(longlong *)(lVar9 + -8);
    if (*(longlong *)(lVar9 + -0x18) == 1) {
      if (*(longlong *)(param_2 + 8) == 0) {
        uVar6 = 0;
      }
      else {
        uVar6 = *(ulonglong *)(*(longlong *)(param_2 + 8) + -0x10);
      }
      if ((uVar2 <= uVar6) || (iVar5 = FUN_14002bad0(param_2 + 8,uVar2), iVar5 == 0)) {
        lVar9 = *(longlong *)(param_2 + 8);
        lVar10 = 0;
        if (lVar9 != 0) {
          lVar10 = *(longlong *)(lVar9 + -8);
        }
        if (lVar3 == lVar10) goto LAB_141871db5;
        lVar10 = 0;
        if (lVar9 != 0) {
          lVar10 = *(longlong *)(lVar9 + -8);
        }
        FUN_1458e0bf0(lVar9 + lVar3,lVar9 + lVar3,lVar10 - lVar3);
        iVar5 = 0;
      }
    }
    else {
      puVar7 = (undefined8 *)FUN_144d5e2b0(uVar2 + 0x18,0);
      if (puVar7 == (undefined8 *)0x0) {
        FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,0,0);
        iVar5 = 6;
      }
      else {
        *puVar7 = 1;
        puVar7[2] = 0;
        puVar7[1] = uVar2;
        puVar1 = puVar7 + 3;
        FUN_1458e0bf0(puVar1,*(undefined8 *)(param_2 + 8),lVar3);
        lVar9 = *(longlong *)(param_2 + 8);
        lVar10 = 0;
        if (lVar9 != 0) {
          lVar10 = *(longlong *)(lVar9 + -8);
        }
        FUN_1458e0bf0((longlong)puVar1 + lVar3,lVar9 + lVar3,lVar10 - lVar3);
        if (*(longlong *)(param_2 + 8) == 0) {
          uVar8 = 0;
        }
        else {
          uVar8 = *(undefined8 *)(*(longlong *)(param_2 + 8) + -8);
        }
        puVar7[2] = uVar8;
        lVar9 = *(longlong *)(param_2 + 8);
        *(undefined8 **)(param_2 + 8) = puVar1;
        if (lVar9 != 0) {
          plVar11 = (longlong *)(lVar9 + -0x18);
          LOCK();
          lVar9 = *plVar11;
          *plVar11 = *plVar11 + -1;
          UNLOCK();
          if (lVar9 == 1) {
            FUN_144d5e390(plVar11,0);
          }
        }
LAB_141871db5:
        iVar5 = 0;
      }
    }
  }
  if (iVar5 != 0) {
    FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440,0,0);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    lVar9 = (*pcVar4)();
    return lVar9;
  }
LAB_141871e03:
  FUN_1458e0bf0(*(undefined8 *)(param_2 + 8),*(undefined8 *)(param_1 + 0x168),
                *(undefined4 *)(param_1 + 0x160));
  return param_2;
}


