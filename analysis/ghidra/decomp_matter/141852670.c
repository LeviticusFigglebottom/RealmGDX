
void FUN_141852670(undefined8 param_1,code *param_2,longlong *param_3,uint param_4,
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
  undefined4 *puVar11;
  int iVar12;
  undefined4 uVar13;
  undefined4 uVar14;
  undefined4 uVar15;
  undefined4 uVar16;
  undefined8 in_stack_ffffffffffffff58;
  undefined4 uVar17;
  
  uVar17 = (undefined4)((ulonglong)in_stack_ffffffffffffff58 >> 0x20);
  if (4 < param_4) {
    *(undefined4 *)param_5 = 3;
    *(undefined4 *)(param_5 + 1) = 4;
    return;
  }
  lVar5 = *(longlong *)(param_6 + 8);
  iVar12 = 4 - param_4;
  if (lVar5 == 0) {
    iVar7 = 0;
  }
  else {
    iVar7 = (int)*(undefined8 *)(lVar5 + -8);
  }
  if (iVar7 < iVar12) {
    *(undefined4 *)param_5 = 4;
    *(undefined4 *)(param_5 + 1) = 4;
    return;
  }
  if ((int)param_4 < 1) {
    iVar3 = (iVar7 - param_4) - iVar12;
    lVar8 = (longlong)iVar3;
    if (iVar3 < 0) {
      if (lVar5 == 0) goto LAB_141852822;
    }
    else {
      if (lVar5 == 0) {
LAB_141852822:
        uVar4 = 0;
        goto LAB_141852795;
      }
      if (lVar8 < *(longlong *)(lVar5 + -8)) {
        lVar5 = *(longlong *)(param_6 + 8);
        puVar10 = (undefined4 *)(lVar5 + lVar8 * 0x18);
        goto LAB_1418527f6;
      }
    }
    uVar4 = *(undefined8 *)(lVar5 + -8);
LAB_141852795:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar10 = (undefined4 *)*param_3;
  if (1 < (int)param_4) {
    puVar11 = (undefined4 *)param_3[1];
    if (2 < (int)param_4) {
      puVar6 = (undefined4 *)param_3[2];
      if (3 < (int)param_4) {
        puVar9 = (undefined4 *)param_3[3];
        goto LAB_141852987;
      }
LAB_141852916:
      iVar12 = ((iVar7 - param_4) - iVar12) + 3;
      lVar8 = (longlong)iVar12;
      if (iVar12 < 0) {
LAB_14185292e:
        if (lVar5 != 0) {
          uVar4 = *(undefined8 *)(lVar5 + -8);
          goto LAB_14185293b;
        }
      }
      else if (lVar5 != 0) {
        if (lVar8 < *(longlong *)(lVar5 + -8)) {
          puVar9 = (undefined4 *)(*(longlong *)(param_6 + 8) + lVar8 * 0x18);
LAB_141852987:
          *(undefined4 *)param_5 = 0;
          cVar2 = func_0x000144db8840(*puVar9,3);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 3;
            *(undefined4 *)(param_5 + 1) = 3;
          }
          uVar13 = FUN_144db7460(puVar9);
          cVar2 = func_0x000144db8840(*puVar6,3);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 2;
            *(undefined4 *)(param_5 + 1) = 3;
          }
          uVar14 = FUN_144db7460(puVar6);
          cVar2 = func_0x000144db8840(*puVar11,3);
          if (cVar2 == '\0') {
            *(undefined4 *)param_5 = 2;
            *(undefined4 *)((longlong)param_5 + 4) = 1;
            *(undefined4 *)(param_5 + 1) = 3;
          }
          uVar15 = FUN_144db7460(puVar11);
          cVar2 = func_0x000144db8840(*puVar10,3);
          if (cVar2 == '\0') {
            *param_5 = 2;
            *(undefined4 *)(param_5 + 1) = 3;
          }
          uVar16 = FUN_144db7460(puVar10);
          (*param_2)(param_1,uVar16,uVar15,uVar14,CONCAT44(uVar17,uVar13));
          return;
        }
        goto LAB_14185292e;
      }
      uVar4 = 0;
LAB_14185293b:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
LAB_14185288e:
    iVar3 = ((iVar7 - param_4) - iVar12) + 2;
    lVar8 = (longlong)iVar3;
    if (iVar3 < 0) {
LAB_1418528a8:
      if (lVar5 != 0) {
        uVar4 = *(undefined8 *)(lVar5 + -8);
        goto LAB_1418528b5;
      }
    }
    else if (lVar5 != 0) {
      if (lVar8 < *(longlong *)(lVar5 + -8)) {
        lVar5 = *(longlong *)(param_6 + 8);
        puVar6 = (undefined4 *)(lVar5 + lVar8 * 0x18);
        goto LAB_141852916;
      }
      goto LAB_1418528a8;
    }
    uVar4 = 0;
LAB_1418528b5:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_1418527f6:
  iVar3 = ((iVar7 - param_4) - iVar12) + 1;
  lVar8 = (longlong)iVar3;
  if (iVar3 < 0) {
LAB_141852810:
    if (lVar5 != 0) {
      uVar4 = *(undefined8 *)(lVar5 + -8);
      goto LAB_14185282d;
    }
  }
  else if (lVar5 != 0) {
    if (lVar8 < *(longlong *)(lVar5 + -8)) {
      lVar5 = *(longlong *)(param_6 + 8);
      puVar11 = (undefined4 *)(lVar5 + lVar8 * 0x18);
      goto LAB_14185288e;
    }
    goto LAB_141852810;
  }
  uVar4 = 0;
LAB_14185282d:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar4,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


