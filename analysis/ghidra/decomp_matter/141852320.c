
void FUN_141852320(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
                  undefined8 *param_5,longlong param_6)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined8 uVar4;
  longlong lVar5;
  undefined4 *puVar6;
  int iVar7;
  longlong lVar8;
  undefined4 *puVar9;
  int iVar10;
  undefined4 *puVar11;
  undefined4 uVar12;
  undefined4 uVar13;
  undefined4 uVar14;
  
  if (3 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 3;
    return;
  }
  lVar5 = *(longlong *)(param_6 + 8);
  iVar10 = 3 - param_4;
  if (lVar5 == 0) {
    iVar7 = 0;
  }
  else {
    iVar7 = (int)*(undefined8 *)(lVar5 + -8);
  }
  if (iVar7 < iVar10) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 3;
    return;
  }
  if ((int)param_4 < 1) {
    iVar3 = (iVar7 - param_4) - iVar10;
    lVar8 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar5 == 0) goto LAB_1418524b3;
    }
    else {
      if (lVar5 == 0) {
LAB_1418524b3:
        uVar4 = 0;
        goto LAB_141852426;
      }
      if (lVar8 < *(longlong *)(lVar5 + -8)) {
        lVar5 = *(longlong *)(param_6 + 8);
        puVar11 = (undefined4 *)(lVar5 + lVar8 * 0x18);
        goto LAB_141852487;
      }
    }
    uVar4 = *(undefined8 *)(lVar5 + -8);
LAB_141852426:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar11 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar6 = (undefined4 *)param_3[1];
    if (2 < (int)param_4) {
      puVar9 = (undefined4 *)param_3[2];
      goto LAB_141852590;
    }
LAB_14185251f:
    iVar10 = ((iVar7 - param_4) - iVar10) + 2;
    lVar8 = (longlong)iVar10;
    if (iVar10 < 0) {
LAB_141852537:
      if (lVar5 != 0) {
        uVar4 = *(undefined8 *)(lVar5 + -8);
        goto LAB_141852544;
      }
    }
    else if (lVar5 != 0) {
      if (lVar8 < *(longlong *)(lVar5 + -8)) {
        puVar9 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar8 * 0x18);
LAB_141852590:
        *(undefined4 *)param_5 = 0;
        cVar2 = func_0x000144db8840(*puVar9,3);
        if (cVar2 == '\0') {
          *(undefined4 *)param_5 = 2;
          *(undefined4 *)((longlong)param_5 + 4) = 2;
          *(undefined4 *)(param_5 + 1) = 3;
        }
        uVar12 = FUN_144db7460(puVar9);
        cVar2 = func_0x000144db8840(*puVar6,3);
        if (cVar2 == '\0') {
          *(undefined4 *)param_5 = 2;
          *(undefined4 *)((longlong)param_5 + 4) = 1;
          *(undefined4 *)(param_5 + 1) = 3;
        }
        uVar13 = FUN_144db7460(puVar6);
        cVar2 = func_0x000144db8840(*puVar11,3);
        if (cVar2 == '\0') {
          *param_5 = 2;
          *(undefined4 *)(param_5 + 1) = 3;
        }
        uVar14 = FUN_144db7460(puVar11);
        (*param_2)(param_1,uVar14,uVar13,uVar12);
        return;
      }
      goto LAB_141852537;
    }
    uVar4 = 0;
LAB_141852544:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141852487:
  iVar3 = ((iVar7 - param_4) - iVar10) + 1;
  lVar8 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_1418524a1:
    if (lVar5 != 0) {
      uVar4 = *(undefined8 *)(lVar5 + -8);
      goto LAB_1418524be;
    }
  }
  else if (lVar5 != 0) {
    if (lVar8 < *(longlong *)(lVar5 + -8)) {
      lVar5 = *(longlong *)(param_6 + 8);
      puVar6 = (undefined4 *)(lVar5 + lVar8 * 0x18);
      goto LAB_14185251f;
    }
    goto LAB_1418524a1;
  }
  uVar4 = 0;
LAB_1418524be:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


