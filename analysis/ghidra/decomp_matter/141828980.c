
void FUN_141828980(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
                  undefined8 *param_5,longlong param_6)

{
  code *pcVar1;
  char cVar2;
  undefined1 uVar3;
  int iVar4;
  undefined4 uVar5;
  undefined8 uVar6;
  longlong lVar7;
  undefined4 *puVar8;
  int iVar9;
  longlong lVar10;
  undefined4 *puVar11;
  undefined4 *puVar12;
  int iVar13;
  undefined1 auStack_50 [24];
  
  if (3 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 3;
    return;
  }
  lVar7 = *(longlong *)(param_6 + 8);
  iVar13 = 3 - param_4;
  if (lVar7 == 0) {
    iVar9 = 0;
  }
  else {
    iVar9 = (int)*(undefined8 *)(lVar7 + -8);
  }
  if (iVar9 < iVar13) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 3;
    return;
  }
  if ((int)param_4 < 1) {
    iVar4 = (iVar9 - param_4) - iVar13;
    lVar10 = (longlong)iVar4;
    if (iVar4 < 0) {
      if (lVar7 == 0) goto LAB_141828b03;
    }
    else {
      if (lVar7 == 0) {
LAB_141828b03:
        uVar6 = 0;
        goto LAB_141828a76;
      }
      if (lVar10 < *(longlong *)(lVar7 + -8)) {
        lVar7 = *(longlong *)(param_6 + 8);
        puVar12 = (undefined4 *)(lVar7 + lVar10 * 0x18);
        goto LAB_141828ad7;
      }
    }
    uVar6 = *(undefined8 *)(lVar7 + -8);
LAB_141828a76:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar12 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar8 = (undefined4 *)param_3[1];
    if (2 < (int)param_4) {
      puVar11 = (undefined4 *)param_3[2];
      goto LAB_141828be0;
    }
LAB_141828b6f:
    iVar13 = ((iVar9 - param_4) - iVar13) + 2;
    lVar10 = (longlong)iVar13;
    if (iVar13 < 0) {
LAB_141828b87:
      if (lVar7 != 0) {
        uVar6 = *(undefined8 *)(lVar7 + -8);
        goto LAB_141828b94;
      }
    }
    else if (lVar7 != 0) {
      if (lVar10 < *(longlong *)(lVar7 + -8)) {
        puVar11 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar10 * 0x18);
LAB_141828be0:
        *(undefined4 *)param_5 = 0;
        cVar2 = func_0x000144db8840(*puVar11,1);
        if (cVar2 == '\0') {
          *(undefined4 *)param_5 = 2;
          *(undefined4 *)((longlong)param_5 + 4) = 2;
          *(undefined4 *)(param_5 + 1) = 1;
        }
        uVar3 = FUN_144e76440(puVar11);
        cVar2 = func_0x000144db8840(*puVar8,2);
        if (cVar2 == '\0') {
          *(undefined4 *)param_5 = 2;
          *(undefined4 *)((longlong)param_5 + 4) = 1;
          *(undefined4 *)(param_5 + 1) = 2;
        }
        uVar5 = func_0x000144db73e0(puVar8);
        cVar2 = func_0x000144db8840(*puVar12,10);
        if (cVar2 == '\0') {
          *param_5 = 2;
          *(undefined4 *)(param_5 + 1) = 10;
        }
        FUN_144db59c0(puVar12,auStack_50);
        (*param_2)(param_1,auStack_50,uVar5,uVar3);
        return;
      }
      goto LAB_141828b87;
    }
    uVar6 = 0;
LAB_141828b94:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141828ad7:
  iVar4 = ((iVar9 - param_4) - iVar13) + 1;
  lVar10 = (longlong)iVar4;
  if (iVar4 < 0) {
LAB_141828af1:
    if (lVar7 != 0) {
      uVar6 = *(undefined8 *)(lVar7 + -8);
      goto LAB_141828b0e;
    }
  }
  else if (lVar7 != 0) {
    if (lVar10 < *(longlong *)(lVar7 + -8)) {
      lVar7 = *(longlong *)(param_6 + 8);
      puVar8 = (undefined4 *)(lVar7 + lVar10 * 0x18);
      goto LAB_141828b6f;
    }
    goto LAB_141828af1;
  }
  uVar6 = 0;
LAB_141828b0e:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


