
void FUN_1418603b0(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
                  undefined8 *param_5,longlong param_6)

{
  code *pcVar1;
  char cVar2;
  undefined4 uVar3;
  undefined4 uVar4;
  undefined8 uVar5;
  longlong lVar6;
  int iVar7;
  undefined4 *puVar8;
  longlong lVar9;
  undefined4 *puVar10;
  
  if (2 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 2;
    return;
  }
  lVar6 = *(longlong *)(param_6 + 8);
  if (lVar6 == 0) {
    iVar7 = 0;
  }
  else {
    iVar7 = (int)*(undefined8 *)(lVar6 + -8);
  }
  if (iVar7 < (int)(2 - param_4)) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 2;
    return;
  }
  if ((int)param_4 < 1) {
    lVar9 = (longlong)(iVar7 + -2);
    if (iVar7 + -2 < 0) {
      if (lVar6 != 0) {
LAB_141860489:
        uVar5 = *(undefined8 *)(lVar6 + -8);
        goto LAB_14186048d;
      }
    }
    else if (lVar6 != 0) {
      if (*(longlong *)(lVar6 + -8) <= lVar9) goto LAB_141860489;
      lVar6 = *(longlong *)(param_6 + 8);
      puVar8 = (undefined4 *)(lVar6 + lVar9 * 0x18);
      goto LAB_1418604ee;
    }
    uVar5 = 0;
LAB_14186048d:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9,uVar5,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar8 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar10 = (undefined4 *)param_3[1];
    goto LAB_14186056c;
  }
LAB_1418604ee:
  lVar9 = (longlong)(iVar7 + -1);
  if (iVar7 + -1 < 0) {
LAB_141860503:
    if (lVar6 != 0) {
      uVar5 = *(undefined8 *)(lVar6 + -8);
      goto LAB_141860520;
    }
  }
  else if (lVar6 != 0) {
    if (lVar9 < *(longlong *)(lVar6 + -8)) {
      puVar10 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar9 * 0x18);
LAB_14186056c:
      *(undefined4 *)param_5 = 0;
      cVar2 = func_0x000144db8840(*puVar10,2);
      if (cVar2 == '\0') {
        *(undefined4 *)param_5 = 2;
        *(undefined4 *)((longlong)param_5 + 4) = 1;
        *(undefined4 *)(param_5 + 1) = 2;
      }
      uVar3 = func_0x000144db73e0(puVar10);
      cVar2 = func_0x000144db8840(*puVar8,2);
      if (cVar2 == '\0') {
        *param_5 = 2;
        *(undefined4 *)(param_5 + 1) = 2;
      }
      uVar4 = func_0x000144db73e0(puVar8);
      (*param_2)(param_1,uVar4,uVar3);
      return;
    }
    goto LAB_141860503;
  }
  uVar5 = 0;
LAB_141860520:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar9,uVar5,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


