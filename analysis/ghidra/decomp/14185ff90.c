
void FUN_14185ff90(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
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
  undefined4 *puVar13;
  int iVar14;
  undefined4 uVar15;
  undefined1 auStack_58 [32];
  
  if (4 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 4;
    return;
  }
  lVar7 = *(longlong *)(param_6 + 8);
  iVar14 = 4 - param_4;
  if (lVar7 == 0) {
    iVar9 = 0;
  }
  else {
    iVar9 = (int)*(undefined8 *)(lVar7 + -8);
  }
  if (iVar9 < iVar14) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 4;
    return;
  }
  if ((int)param_4 < 1) {
    iVar4 = (iVar9 - param_4) - iVar14;
    lVar10 = (longlong)iVar4;
    if (iVar4 < 0) {
      if (lVar7 == 0) goto LAB_141860134;
    }
    else {
      if (lVar7 == 0) {
LAB_141860134:
        uVar6 = 0;
        goto LAB_1418600a7;
      }
      if (lVar10 < *(longlong *)(lVar7 + -8)) {
        lVar7 = *(longlong *)(param_6 + 8);
        puVar12 = (undefined4 *)(lVar7 + lVar10 * 0x18);
        goto LAB_141860108;
      }
    }
    uVar6 = *(undefined8 *)(lVar7 + -8);
LAB_1418600a7:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar12 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar13 = (undefined4 *)param_3[1];
    if (2 < (int)param_4) {
      puVar8 = (undefined4 *)param_3[2];
      if (3 < (int)param_4) {
        puVar11 = (undefined4 *)param_3[3];
        goto LAB_141860299;
      }
LAB_141860228:
      iVar14 = ((iVar9 - param_4) - iVar14) + 3;
      lVar10 = (longlong)iVar14;
      if (iVar14 < 0) {
LAB_141860240:
        if (lVar7 != 0) {
          uVar6 = *(undefined8 *)(lVar7 + -8);
          goto LAB_14186024d;
        }
      }
      else if (lVar7 != 0) {
        if (lVar10 < *(longlong *)(lVar7 + -8)) {
          puVar11 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar10 * 0x18);
LAB_141860299:
          *(undefined4 *)param_5 = 0;
          cVar2 = func_0x000144db8840(*puVar11,1);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 3;
            *(undefined4 *)(param_5 + 1) = 1;
          }
          uVar3 = FUN_144e76440(puVar11);
          cVar2 = func_0x000144db8840(*puVar8,3);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 2;
            *(undefined4 *)(param_5 + 1) = 3;
          }
          uVar15 = FUN_144db7460(puVar8);
          cVar2 = func_0x000144db8840(*puVar13,0x14);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 1;
            *(undefined4 *)(param_5 + 1) = 0x14;
          }
          FUN_144db51d0(puVar13,auStack_58);
          cVar2 = func_0x000144db8840(*puVar12,2);
          if (cVar2 == '\0') {
            *param_5 = 2;
            *(undefined4 *)(param_5 + 1) = 2;
          }
          uVar5 = func_0x000144db73e0(puVar12);
          (*param_2)(param_1,uVar5,auStack_58,uVar15,uVar3);
          return;
        }
        goto LAB_141860240;
      }
      uVar6 = 0;
LAB_14186024d:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
LAB_1418601a0:
    iVar4 = ((iVar9 - param_4) - iVar14) + 2;
    lVar10 = (longlong)iVar4;
    if (iVar4 < 0) {
LAB_1418601ba:
      if (lVar7 != 0) {
        uVar6 = *(undefined8 *)(lVar7 + -8);
        goto LAB_1418601c7;
      }
    }
    else if (lVar7 != 0) {
      if (lVar10 < *(longlong *)(lVar7 + -8)) {
        lVar7 = *(longlong *)(param_6 + 8);
        puVar8 = (undefined4 *)(lVar7 + lVar10 * 0x18);
        goto LAB_141860228;
      }
      goto LAB_1418601ba;
    }
    uVar6 = 0;
LAB_1418601c7:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141860108:
  iVar4 = ((iVar9 - param_4) - iVar14) + 1;
  lVar10 = (longlong)iVar4;
  if (iVar4 < 0) {
LAB_141860122:
    if (lVar7 != 0) {
      uVar6 = *(undefined8 *)(lVar7 + -8);
      goto LAB_14186013f;
    }
  }
  else if (lVar7 != 0) {
    if (lVar10 < *(longlong *)(lVar7 + -8)) {
      lVar7 = *(longlong *)(param_6 + 8);
      puVar13 = (undefined4 *)(lVar7 + lVar10 * 0x18);
      goto LAB_1418601a0;
    }
    goto LAB_141860122;
  }
  uVar6 = 0;
LAB_14186013f:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar10,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


