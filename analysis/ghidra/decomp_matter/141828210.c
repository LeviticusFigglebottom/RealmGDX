
void FUN_141828210(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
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
  undefined4 *puVar10;
  int iVar11;
  undefined4 uVar12;
  undefined4 uVar13;
  undefined1 auStack_70 [56];
  
  if (3 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 3;
    return;
  }
  lVar5 = *(longlong *)(param_6 + 8);
  iVar11 = 3 - param_4;
  if (lVar5 == 0) {
    iVar7 = 0;
  }
  else {
    iVar7 = (int)*(undefined8 *)(lVar5 + -8);
  }
  if (iVar7 < iVar11) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 3;
    return;
  }
  if ((int)param_4 < 1) {
    iVar3 = (iVar7 - param_4) - iVar11;
    lVar8 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar5 == 0) goto LAB_1418283a6;
    }
    else {
      if (lVar5 == 0) {
LAB_1418283a6:
        uVar4 = 0;
        goto LAB_141828319;
      }
      if (lVar8 < *(longlong *)(lVar5 + -8)) {
        lVar5 = *(longlong *)(param_6 + 8);
        puVar10 = (undefined4 *)(lVar5 + lVar8 * 0x18);
        goto LAB_14182837a;
      }
    }
    uVar4 = *(undefined8 *)(lVar5 + -8);
LAB_141828319:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar10 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar6 = (undefined4 *)param_3[1];
    if (2 < (int)param_4) {
      puVar9 = (undefined4 *)param_3[2];
      goto LAB_141828483;
    }
LAB_141828412:
    iVar11 = ((iVar7 - param_4) - iVar11) + 2;
    lVar8 = (longlong)iVar11;
    if (iVar11 < 0) {
LAB_14182842a:
      if (lVar5 != 0) {
        uVar4 = *(undefined8 *)(lVar5 + -8);
        goto LAB_141828437;
      }
    }
    else if (lVar5 != 0) {
      if (lVar8 < *(longlong *)(lVar5 + -8)) {
        puVar9 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar8 * 0x18);
LAB_141828483:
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
        cVar2 = func_0x000144db8840(*puVar10,9);
        if (cVar2 == '\0') {
          *param_5 = 2;
          *(undefined4 *)(param_5 + 1) = 9;
        }
        FUN_144db58c0(puVar10,auStack_70);
        (*param_2)(param_1,auStack_70,uVar13,uVar12);
        return;
      }
      goto LAB_14182842a;
    }
    uVar4 = 0;
LAB_141828437:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_14182837a:
  iVar3 = ((iVar7 - param_4) - iVar11) + 1;
  lVar8 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_141828394:
    if (lVar5 != 0) {
      uVar4 = *(undefined8 *)(lVar5 + -8);
      goto LAB_1418283b1;
    }
  }
  else if (lVar5 != 0) {
    if (lVar8 < *(longlong *)(lVar5 + -8)) {
      lVar5 = *(longlong *)(param_6 + 8);
      puVar6 = (undefined4 *)(lVar5 + lVar8 * 0x18);
      goto LAB_141828412;
    }
    goto LAB_141828394;
  }
  uVar4 = 0;
LAB_1418283b1:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


