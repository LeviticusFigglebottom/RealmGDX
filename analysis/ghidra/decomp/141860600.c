
void FUN_141860600(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
                  undefined8 *param_5,longlong param_6)

{
  code *pcVar1;
  char cVar2;
  int iVar3;
  undefined4 uVar4;
  undefined4 uVar5;
  undefined4 uVar6;
  undefined4 uVar7;
  undefined8 uVar8;
  longlong lVar9;
  undefined4 *puVar10;
  int iVar11;
  longlong lVar12;
  undefined4 *puVar13;
  undefined4 *puVar14;
  undefined4 *puVar15;
  int iVar16;
  undefined8 in_stack_ffffffffffffff88;
  undefined4 uVar17;
  
  uVar17 = (undefined4)((ulonglong)in_stack_ffffffffffffff88 >> 0x20);
  if (4 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 4;
    return;
  }
  lVar9 = *(longlong *)(param_6 + 8);
  iVar16 = 4 - param_4;
  if (lVar9 == 0) {
    iVar11 = 0;
  }
  else {
    iVar11 = (int)*(undefined8 *)(lVar9 + -8);
  }
  if (iVar11 < iVar16) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 4;
    return;
  }
  if ((int)param_4 < 1) {
    iVar3 = (iVar11 - param_4) - iVar16;
    lVar12 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar9 == 0) goto LAB_141860793;
    }
    else {
      if (lVar9 == 0) {
LAB_141860793:
        uVar8 = 0;
        goto LAB_141860706;
      }
      if (lVar12 < *(longlong *)(lVar9 + -8)) {
        lVar9 = *(longlong *)(param_6 + 8);
        puVar14 = (undefined4 *)(lVar9 + lVar12 * 0x18);
        goto LAB_141860767;
      }
    }
    uVar8 = *(undefined8 *)(lVar9 + -8);
LAB_141860706:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar12,uVar8,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar14 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar15 = (undefined4 *)param_3[1];
    if (2 < (int)param_4) {
      puVar10 = (undefined4 *)param_3[2];
      if (3 < (int)param_4) {
        puVar13 = (undefined4 *)param_3[3];
        goto LAB_1418608f8;
      }
LAB_141860887:
      iVar16 = ((iVar11 - param_4) - iVar16) + 3;
      lVar12 = (longlong)iVar16;
      if (iVar16 < 0) {
LAB_14186089f:
        if (lVar9 != 0) {
          uVar8 = *(undefined8 *)(lVar9 + -8);
          goto LAB_1418608ac;
        }
      }
      else if (lVar9 != 0) {
        if (lVar12 < *(longlong *)(lVar9 + -8)) {
          puVar13 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar12 * 0x18);
LAB_1418608f8:
          *(undefined4 *)param_5 = 0;
          cVar2 = func_0x000144db8840(*puVar13,2);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 3;
            *(undefined4 *)(param_5 + 1) = 2;
          }
          uVar4 = func_0x000144db73e0(puVar13);
          cVar2 = func_0x000144db8840(*puVar10,2);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 2;
            *(undefined4 *)(param_5 + 1) = 2;
          }
          uVar5 = func_0x000144db73e0(puVar10);
          cVar2 = func_0x000144db8840(*puVar15,2);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 1;
            *(undefined4 *)(param_5 + 1) = 2;
          }
          uVar6 = func_0x000144db73e0(puVar15);
          cVar2 = func_0x000144db8840(*puVar14,2);
          if (cVar2 == '\0') {
            *param_5 = 2;
            *(undefined4 *)(param_5 + 1) = 2;
          }
          uVar7 = func_0x000144db73e0(puVar14);
          (*param_2)(param_1,uVar7,uVar6,uVar5,CONCAT44(uVar17,uVar4));
          return;
        }
        goto LAB_14186089f;
      }
      uVar8 = 0;
LAB_1418608ac:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar12,uVar8,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
LAB_1418607ff:
    iVar3 = ((iVar11 - param_4) - iVar16) + 2;
    lVar12 = (longlong)iVar3;
    if (iVar3 < 0) {
LAB_141860819:
      if (lVar9 != 0) {
        uVar8 = *(undefined8 *)(lVar9 + -8);
        goto LAB_141860826;
      }
    }
    else if (lVar9 != 0) {
      if (lVar12 < *(longlong *)(lVar9 + -8)) {
        lVar9 = *(longlong *)(param_6 + 8);
        puVar10 = (undefined4 *)(lVar9 + lVar12 * 0x18);
        goto LAB_141860887;
      }
      goto LAB_141860819;
    }
    uVar8 = 0;
LAB_141860826:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar12,uVar8,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_141860767:
  iVar3 = ((iVar11 - param_4) - iVar16) + 1;
  lVar12 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_141860781:
    if (lVar9 != 0) {
      uVar8 = *(undefined8 *)(lVar9 + -8);
      goto LAB_14186079e;
    }
  }
  else if (lVar9 != 0) {
    if (lVar12 < *(longlong *)(lVar9 + -8)) {
      lVar9 = *(longlong *)(param_6 + 8);
      puVar15 = (undefined4 *)(lVar9 + lVar12 * 0x18);
      goto LAB_1418607ff;
    }
    goto LAB_141860781;
  }
  uVar8 = 0;
LAB_14186079e:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar12,uVar8,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


