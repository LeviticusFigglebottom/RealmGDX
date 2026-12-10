
void FUN_141828cb0(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
                  undefined8 *param_5,longlong param_6)

{
  code *pcVar1;
  char cVar2;
  undefined8 uVar3;
  longlong lVar4;
  int iVar5;
  undefined4 *puVar6;
  longlong lVar7;
  undefined4 *puVar8;
  undefined4 uVar9;
  undefined1 auStack_38 [32];
  
  if (2 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 2;
    return;
  }
  lVar4 = *(longlong *)(param_6 + 8);
  if (lVar4 == 0) {
    iVar5 = 0;
  }
  else {
    iVar5 = (int)*(undefined8 *)(lVar4 + -8);
  }
  if (iVar5 < (int)(2 - param_4)) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 2;
    return;
  }
  if ((int)param_4 < 1) {
    lVar7 = (longlong)(iVar5 + -2);
    if (iVar5 + -2 < 0) {
      if (lVar4 != 0) {
LAB_141828d94:
        uVar3 = *(undefined8 *)(lVar4 + -8);
        goto LAB_141828d98;
      }
    }
    else if (lVar4 != 0) {
      if (*(longlong *)(lVar4 + -8) <= lVar7) goto LAB_141828d94;
      lVar4 = *(longlong *)(param_6 + 8);
      puVar6 = (undefined4 *)(lVar4 + lVar7 * 0x18);
      goto LAB_141828df9;
    }
    uVar3 = 0;
LAB_141828d98:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar6 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar8 = (undefined4 *)param_3[1];
    goto LAB_141828e77;
  }
LAB_141828df9:
  lVar7 = (longlong)(iVar5 + -1);
  if (iVar5 + -1 < 0) {
LAB_141828e0e:
    if (lVar4 != 0) {
      uVar3 = *(undefined8 *)(lVar4 + -8);
      goto LAB_141828e2b;
    }
  }
  else if (lVar4 != 0) {
    if (lVar7 < *(longlong *)(lVar4 + -8)) {
      puVar8 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar7 * 0x18);
LAB_141828e77:
      *(undefined4 *)param_5 = 0;
      cVar2 = func_0x000144db8840(*puVar8,3);
      if (cVar2 == '\0') {
        *(undefined4 *)param_5 = 2;
        *(undefined4 *)((longlong)param_5 + 4) = 1;
        *(undefined4 *)(param_5 + 1) = 3;
      }
      uVar9 = FUN_144db7460(puVar8);
      cVar2 = func_0x000144db8840(*puVar6,10);
      if (cVar2 == '\0') {
        *param_5 = 2;
        *(undefined4 *)(param_5 + 1) = 10;
      }
      FUN_144db59c0(puVar6,auStack_38);
      (*param_2)(param_1,auStack_38,uVar9);
      return;
    }
    goto LAB_141828e0e;
  }
  uVar3 = 0;
LAB_141828e2b:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar7,uVar3,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


