
void FUN_141828560(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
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
  undefined4 *puVar14;
  undefined1 auStack_58 [12];
  undefined1 auStack_4c [20];
  
  if (4 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 4;
    return;
  }
  lVar7 = *(longlong *)(param_6 + 8);
  iVar13 = 4 - param_4;
  if (lVar7 == 0) {
    iVar9 = 0;
  }
  else {
    iVar9 = (int)*(undefined8 *)(lVar7 + -8);
  }
  if (iVar9 < iVar13) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 4;
    return;
  }
  if ((int)param_4 < 1) {
    iVar4 = (iVar9 - param_4) - iVar13;
    lVar10 = (longlong)iVar4;
    if (iVar4 < 0) {
      if (lVar7 == 0) goto LAB_1418286ff;
    }
    else {
      if (lVar7 == 0) {
LAB_1418286ff:
        uVar6 = 0;
        goto LAB_141828672;
      }
      if (lVar10 < *(longlong *)(lVar7 + -8)) {
        lVar7 = *(longlong *)(param_6 + 8);
        puVar12 = (undefined4 *)(lVar7 + lVar10 * 0x18);
        goto LAB_1418286d3;
      }
    }
    uVar6 = *(undefined8 *)(lVar7 + -8);
LAB_141828672:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar12 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar14 = (undefined4 *)param_3[1];
    if (2 < (int)param_4) {
      puVar8 = (undefined4 *)param_3[2];
      if (3 < (int)param_4) {
        puVar11 = (undefined4 *)param_3[3];
        goto LAB_141828864;
      }
LAB_1418287f3:
      iVar13 = ((iVar9 - param_4) - iVar13) + 3;
      lVar10 = (longlong)iVar13;
      if (iVar13 < 0) {
LAB_14182880b:
        if (lVar7 != 0) {
          uVar6 = *(undefined8 *)(lVar7 + -8);
          goto LAB_141828818;
        }
      }
      else if (lVar7 != 0) {
        if (lVar10 < *(longlong *)(lVar7 + -8)) {
          puVar11 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar10 * 0x18);
LAB_141828864:
          *(undefined4 *)param_5 = 0;
          cVar2 = func_0x000144db8840(*puVar11,1);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 3;
            *(undefined4 *)(param_5 + 1) = 1;
          }
          uVar3 = FUN_144e76440(puVar11);
          cVar2 = func_0x000144db8840(*puVar8,2);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 2;
            *(undefined4 *)(param_5 + 1) = 2;
          }
          uVar5 = func_0x000144db73e0(puVar8);
          cVar2 = func_0x000144db8840(*puVar14,10);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 1;
            *(undefined4 *)(param_5 + 1) = 10;
          }
          FUN_144db59c0(puVar14,auStack_58);
          cVar2 = func_0x000144db8840(*puVar12,10);
          if (cVar2 == '\0') {
            *param_5 = 2;
            *(undefined4 *)(param_5 + 1) = 10;
          }
          FUN_144db59c0(puVar12,auStack_4c);
          (*param_2)(param_1,auStack_4c,auStack_58,uVar5,uVar3);
          return;
        }
        goto LAB_14182880b;
      }
      uVar6 = 0;
LAB_141828818:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
LAB_14182876b:
    iVar4 = ((iVar9 - param_4) - iVar13) + 2;
    lVar10 = (longlong)iVar4;
    if (iVar4 < 0) {
LAB_141828785:
      if (lVar7 != 0) {
        uVar6 = *(undefined8 *)(lVar7 + -8);
        goto LAB_141828792;
      }
    }
    else if (lVar7 != 0) {
      if (lVar10 < *(longlong *)(lVar7 + -8)) {
        lVar7 = *(longlong *)(param_6 + 8);
        puVar8 = (undefined4 *)(lVar7 + lVar10 * 0x18);
        goto LAB_1418287f3;
      }
      goto LAB_141828785;
    }
    uVar6 = 0;
LAB_141828792:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_1418286d3:
  iVar4 = ((iVar9 - param_4) - iVar13) + 1;
  lVar10 = (longlong)iVar4;
  if (iVar4 < 0) {
LAB_1418286ed:
    if (lVar7 != 0) {
      uVar6 = *(undefined8 *)(lVar7 + -8);
      goto LAB_14182870a;
    }
  }
  else if (lVar7 != 0) {
    if (lVar10 < *(longlong *)(lVar7 + -8)) {
      lVar7 = *(longlong *)(param_6 + 8);
      puVar14 = (undefined4 *)(lVar7 + lVar10 * 0x18);
      goto LAB_14182876b;
    }
    goto LAB_1418286ed;
  }
  uVar6 = 0;
LAB_14182870a:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


