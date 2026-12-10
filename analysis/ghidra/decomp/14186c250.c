
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 *
FUN_14186c250(undefined8 param_1,undefined8 *param_2,int *param_3,int *param_4,longlong param_5,
             int *param_6)

{
  float fVar1;
  int iVar2;
  int iVar3;
  longlong lVar4;
  ulonglong uVar5;
  longlong lVar6;
  code *pcVar7;
  undefined4 uVar8;
  undefined8 *puVar9;
  int iVar10;
  int iVar11;
  ulonglong uVar12;
  longlong lVar13;
  undefined8 uVar14;
  undefined8 *puVar15;
  longlong *plVar16;
  int iVar17;
  int iVar18;
  int iVar19;
  float fVar20;
  undefined4 uVar21;
  longlong lStackX_20;
  ulonglong in_stack_ffffffffffffff48;
  ulonglong in_stack_ffffffffffffff50;
  undefined1 *puVar22;
  undefined1 auStack_80 [8];
  undefined8 *apuStack_78 [7];
  
  if ((*param_4 < 1) || (param_4[1] < 1)) {
    FUN_144d5d2d0(&UNK_14619f5a0,&UNK_14619f470,0x5e,&UNK_14619f550,
                  in_stack_ffffffffffffff48 & 0xffffffffffffff00,
                  in_stack_ffffffffffffff50 & 0xffffffff00000000);
    *param_2 = 0;
    return param_2;
  }
  lVar4 = *(longlong *)(param_5 + 8);
  if (lVar4 == 0) {
    lStackX_20 = 0;
  }
  else {
    lStackX_20 = *(longlong *)(lVar4 + -8);
  }
  apuStack_78[0] = (undefined8 *)0x0;
  iVar2 = param_6[1];
  iVar3 = *param_6;
  FUN_140020610(apuStack_78,(longlong)(*param_4 * param_4[1] * 2) << 2);
  if ((apuStack_78[0] == (undefined8 *)0x0) || (apuStack_78[0][-3] == 1)) goto LAB_14186c4bc;
  if (apuStack_78[0] == (undefined8 *)0x0) {
    iVar10 = FUN_140024000(apuStack_78,0);
  }
  else {
    uVar5 = apuStack_78[0][-2];
    lVar6 = apuStack_78[0][-1];
    if (apuStack_78[0][-3] == 1) {
      if (apuStack_78[0] == (undefined8 *)0x0) {
        uVar12 = 0;
      }
      else {
        uVar12 = apuStack_78[0][-2];
      }
      if ((uVar12 < uVar5) && (iVar10 = FUN_14002bad0(apuStack_78,uVar5), iVar10 != 0))
      goto LAB_14186c488;
      if (apuStack_78[0] == (undefined8 *)0x0) {
        lVar13 = 0;
      }
      else {
        lVar13 = apuStack_78[0][-1];
      }
      puVar9 = apuStack_78[0];
      if (lVar6 != lVar13) {
        if (apuStack_78[0] == (undefined8 *)0x0) {
          lVar13 = 0;
        }
        else {
          lVar13 = apuStack_78[0][-1];
        }
        FUN_1458e0bf0((longlong)apuStack_78[0] + lVar6,(longlong)apuStack_78[0] + lVar6,
                      lVar13 - lVar6);
        puVar9 = apuStack_78[0];
      }
    }
    else {
      puVar15 = (undefined8 *)FUN_144d5e2b0(uVar5 + 0x18,0);
      if (puVar15 == (undefined8 *)0x0) {
        in_stack_ffffffffffffff50 = in_stack_ffffffffffffff50 & 0xffffffff00000000;
        in_stack_ffffffffffffff48 = in_stack_ffffffffffffff48 & 0xffffffffffffff00;
        FUN_144d5d2d0(&UNK_14592fe38,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_ffffffffffffff48,
                      in_stack_ffffffffffffff50);
        iVar10 = 6;
        goto LAB_14186c484;
      }
      puVar9 = puVar15 + 3;
      *puVar15 = 1;
      puVar15[2] = 0;
      puVar15[1] = uVar5;
      FUN_1458e0bf0(puVar9,apuStack_78[0],lVar6);
      lVar13 = 0;
      if (apuStack_78[0] != (undefined8 *)0x0) {
        lVar13 = apuStack_78[0][-1];
      }
      FUN_1458e0bf0((longlong)puVar9 + lVar6,(longlong)apuStack_78[0] + lVar6,lVar13 - lVar6);
      if (apuStack_78[0] == (undefined8 *)0x0) {
        uVar14 = 0;
      }
      else {
        uVar14 = apuStack_78[0][-1];
      }
      puVar15[2] = uVar14;
      if (apuStack_78[0] != (undefined8 *)0x0) {
        plVar16 = apuStack_78[0] + -3;
        LOCK();
        lVar6 = *plVar16;
        *plVar16 = *plVar16 + -1;
        UNLOCK();
        if (lVar6 == 1) {
          apuStack_78[0] = puVar9;
          FUN_144d5e390(plVar16,0);
          puVar9 = apuStack_78[0];
        }
      }
    }
    apuStack_78[0] = puVar9;
    iVar10 = 0;
  }
LAB_14186c484:
  if (iVar10 != 0) {
LAB_14186c488:
    FUN_144d5d2d0(&UNK_14592fbe0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                  in_stack_ffffffffffffff48 & 0xffffffffffffff00,
                  in_stack_ffffffffffffff50 & 0xffffffff00000000);
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    puVar15 = (undefined8 *)(*pcVar7)();
    return puVar15;
  }
LAB_14186c4bc:
  puVar15 = apuStack_78[0];
  uVar8 = _DAT_145937014;
  uVar21 = (undefined4)(in_stack_ffffffffffffff48 >> 0x20);
  iVar19 = 0;
  iVar10 = param_4[1];
  if (0 < iVar10) {
    do {
      iVar10 = 0;
      if (0 < *param_4) {
        do {
          iVar17 = *param_3 + iVar10;
          iVar18 = param_3[1] + iVar19;
          iVar11 = FUN_141871ae0(param_1,iVar17,iVar18);
          uVar21 = 0;
          fVar20 = (float)(iVar11 + 1);
          if ((((iVar2 * iVar3 <= lStackX_20) && (-1 < iVar17)) && (-1 < iVar18)) &&
             (((iVar17 < *param_6 && (iVar18 < param_6[1])) &&
              ((fVar1 = *(float *)(lVar4 + (longlong)(*param_6 * iVar18 + iVar17) * 4), 0.0 <= fVar1
               && (fVar20 < fVar1)))))) {
            uVar21 = uVar8;
            fVar20 = fVar1;
          }
          *(float *)((longlong)puVar15 + (longlong)((iVar19 * *param_4 + iVar10) * 2) * 4) = fVar20;
          iVar11 = iVar19 * *param_4 + iVar10;
          iVar10 = iVar10 + 1;
          *(undefined4 *)((longlong)puVar15 + (longlong)(iVar11 * 2) * 4 + 4) = uVar21;
        } while (iVar10 < *param_4);
      }
      uVar21 = (undefined4)(in_stack_ffffffffffffff48 >> 0x20);
      iVar10 = param_4[1];
      iVar19 = iVar19 + 1;
    } while (iVar19 < iVar10);
  }
  puVar22 = auStack_80;
  FUN_144f59990(param_2,*param_4,iVar10,0,CONCAT44(uVar21,9),puVar22);
  if (apuStack_78[0] != (undefined8 *)0x0) {
    LOCK();
    plVar16 = apuStack_78[0] + -3;
    lVar4 = *plVar16;
    *plVar16 = *plVar16 + -1;
    UNLOCK();
    if (lVar4 == 1) {
      puVar15 = apuStack_78[0] + -3;
      apuStack_78[0] = (undefined8 *)0x0;
      FUN_144d5e390(puVar15,0);
      if (apuStack_78[0] != (undefined8 *)0x0) {
        FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                      (ulonglong)puVar22 & 0xffffffffffffff00,0);
      }
    }
  }
  return param_2;
}


