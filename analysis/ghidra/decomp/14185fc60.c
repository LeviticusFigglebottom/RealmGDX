
void FUN_14185fc60(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
                  undefined8 *param_5,longlong param_6)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined4 uVar4;
  undefined8 uVar5;
  longlong lVar6;
  undefined4 *puVar7;
  int iVar8;
  longlong lVar9;
  undefined4 *puVar10;
  undefined4 *puVar11;
  int iVar12;
  undefined1 auStack_50 [12];
  undefined1 auStack_44 [12];
  
  if (3 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 3;
    return;
  }
  lVar6 = *(longlong *)(param_6 + 8);
  iVar12 = 3 - param_4;
  if (lVar6 == 0) {
    iVar8 = 0;
  }
  else {
    iVar8 = (int)*(undefined8 *)(lVar6 + -8);
  }
  if (iVar8 < iVar12) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 3;
    return;
  }
  if ((int)param_4 < 1) {
    iVar3 = (iVar8 - param_4) - iVar12;
    lVar9 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar6 == 0) goto LAB_14185fde3;
    }
    else {
      if (lVar6 == 0) {
LAB_14185fde3:
        uVar5 = 0;
        goto LAB_14185fd56;
      }
      if (lVar9 < *(longlong *)(lVar6 + -8)) {
        lVar6 = *(longlong *)(param_6 + 8);
        puVar11 = (undefined4 *)(lVar6 + lVar9 * 0x18);
        goto LAB_14185fdb7;
      }
    }
    uVar5 = *(undefined8 *)(lVar6 + -8);
LAB_14185fd56:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9,uVar5,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar11 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar7 = (undefined4 *)param_3[1];
    if (2 < (int)param_4) {
      puVar10 = (undefined4 *)param_3[2];
      goto LAB_14185fec0;
    }
LAB_14185fe4f:
    iVar12 = ((iVar8 - param_4) - iVar12) + 2;
    lVar9 = (longlong)iVar12;
    if (iVar12 < 0) {
LAB_14185fe67:
      if (lVar6 != 0) {
        uVar5 = *(undefined8 *)(lVar6 + -8);
        goto LAB_14185fe74;
      }
    }
    else if (lVar6 != 0) {
      if (lVar9 < *(longlong *)(lVar6 + -8)) {
        puVar10 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar9 * 0x18);
LAB_14185fec0:
        *(undefined4 *)param_5 = 0;
        cVar2 = func_0x000144db8840(*puVar10,2);
        if (cVar2 == '\0') {
          *(undefined4 *)param_5 = 2;
          *(undefined4 *)((longlong)param_5 + 4) = 2;
          *(undefined4 *)(param_5 + 1) = 2;
        }
        uVar4 = func_0x000144db73e0(puVar10);
        cVar2 = func_0x000144db8840(*puVar7,10);
        if (cVar2 == '\0') {
          *(undefined4 *)param_5 = 2;
          *(undefined4 *)((longlong)param_5 + 4) = 1;
          *(undefined4 *)(param_5 + 1) = 10;
        }
        FUN_144db59c0(puVar7,auStack_50);
        cVar2 = func_0x000144db8840(*puVar11,10);
        if (cVar2 == '\0') {
          *param_5 = 2;
          *(undefined4 *)(param_5 + 1) = 10;
        }
        FUN_144db59c0(puVar11,auStack_44);
        (*param_2)(param_1,auStack_44,auStack_50,uVar4);
        return;
      }
      goto LAB_14185fe67;
    }
    uVar5 = 0;
LAB_14185fe74:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9,uVar5,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_14185fdb7:
  iVar3 = ((iVar8 - param_4) - iVar12) + 1;
  lVar9 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_14185fdd1:
    if (lVar6 != 0) {
      uVar5 = *(undefined8 *)(lVar6 + -8);
      goto LAB_14185fdee;
    }
  }
  else if (lVar6 != 0) {
    if (lVar9 < *(longlong *)(lVar6 + -8)) {
      lVar6 = *(longlong *)(param_6 + 8);
      puVar7 = (undefined4 *)(lVar6 + lVar9 * 0x18);
      goto LAB_14185fe4f;
    }
    goto LAB_14185fdd1;
  }
  uVar5 = 0;
LAB_14185fdee:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9,uVar5,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


