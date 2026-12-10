
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14186ad40(longlong param_1,undefined8 *param_2,undefined8 *param_3)

{
  int iVar1;
  char cVar2;
  code *pcVar3;
  int iVar4;
  int iVar5;
  int iVar6;
  int iVar7;
  int iVar8;
  int iVar9;
  int iVar10;
  int iVar11;
  int iVar12;
  undefined8 *puVar13;
  undefined8 uVar14;
  int iVar15;
  int iVar16;
  int iVar17;
  char *pcVar18;
  int iVar19;
  ulonglong uVar20;
  uint uVar21;
  longlong lVar22;
  int iVar23;
  int iVar24;
  int iVar25;
  int iVar26;
  int iVar27;
  int iVar28;
  int iVar29;
  int iVar30;
  longlong unaff_GS_OFFSET;
  uint uStackX_8;
  ulonglong in_stack_ffffffffffffff20;
  undefined4 uVar31;
  ulonglong in_stack_ffffffffffffff28;
  undefined4 uVar32;
  undefined8 in_stack_ffffffffffffff38;
  uint7 uVar33;
  longlong lStack_b8;
  int iStack_70;
  int iStack_60;
  int iStack_5c;
  int iStack_58;
  int iStack_54;
  int iStack_50;
  int iStack_4c;
  undefined8 uStack_48;
  undefined8 uStack_40;
  
  uVar32 = (undefined4)(in_stack_ffffffffffffff28 >> 0x20);
  if (*(int *)(param_1 + 0x160) == 0) {
    FUN_144d5cf20(&UNK_14619f798,&UNK_14619f470,0xe5,&UNK_14619f770,&UNK_14619f748,
                  in_stack_ffffffffffffff20 & 0xffffffffffffff00,
                  in_stack_ffffffffffffff28 & 0xffffffff00000000);
    return;
  }
  iVar4 = *(int *)(param_1 + 0x158) + 7;
  iVar5 = *(int *)(param_1 + 0x154) + 7;
  iVar28 = (int)((iVar4 >> 0x1f & 7U) + iVar4) >> 3;
  iVar4 = *(int *)(param_1 + 0x150) + 7;
  iVar5 = (int)((iVar5 >> 0x1f & 7U) + iVar5) >> 3;
  iVar4 = (int)(iVar4 + (iVar4 >> 0x1f & 7U)) >> 3;
  if (((iVar4 != *(int *)(param_1 + 0x1d70)) || (iVar5 != *(int *)(param_1 + 0x1d74))) ||
     (iVar28 != *(int *)(param_1 + 0x1d78))) {
    *(int *)(param_1 + 0x1d70) = iVar4;
    *(int *)(param_1 + 0x1d74) = iVar5;
    *(int *)(param_1 + 0x1d78) = iVar28;
    FUN_140518db0(param_1 + 0x1d80,iVar4 * iVar5 * iVar28);
    FUN_140518db0(param_1 + 0x1d90,*(undefined4 *)(param_1 + 0x1d80));
    FUN_1458e1290(*(undefined8 *)(param_1 + 0x1d98),0xff,*(undefined4 *)(param_1 + 0x1d90));
  }
  uVar31 = (undefined4)(in_stack_ffffffffffffff20 >> 0x20);
  iVar19 = *(int *)(param_2 + 1);
  iVar7 = *(int *)(param_3 + 1);
  lStack_b8 = *param_3;
  iStack_70 = (int)*param_2;
  if ((((int)lStack_b8 <= iStack_70) ||
      (iVar6 = (int)((ulonglong)*param_2 >> 0x20), (int)((ulonglong)lStack_b8 >> 0x20) <= iVar6)) ||
     (iVar7 <= iVar19)) {
    lStack_b8 = *(undefined8 *)(param_1 + 0x150);
    iStack_70 = 0;
    iVar7 = *(int *)(param_1 + 0x158);
    iVar6 = 0;
    iVar19 = 0;
  }
  iVar24 = (int)((iVar19 >> 0x1f & 7U) + iVar19) >> 3;
  iVar15 = (int)((iVar6 >> 0x1f & 7U) + iVar6) >> 3;
  iVar6 = (int)(iStack_70 + (iStack_70 >> 0x1f & 7U)) >> 3;
  iVar19 = 0;
  if (0 < iVar24) {
    iVar19 = iVar24;
  }
  iVar24 = 0;
  if (0 < iVar15) {
    iVar24 = iVar15;
  }
  iVar15 = 0;
  if (0 < iVar6) {
    iVar15 = iVar6;
  }
  iVar25 = (int)((iVar7 + 7 >> 0x1f & 7U) + iVar7 + 7) >> 3;
  iVar7 = (int)((ulonglong)lStack_b8 >> 0x20) + 7;
  iVar16 = (int)((iVar7 >> 0x1f & 7U) + iVar7) >> 3;
  iVar6 = (int)((int)lStack_b8 + 7 + ((int)lStack_b8 + 7 >> 0x1f & 7U)) >> 3;
  iVar7 = iVar28;
  if (iVar25 < iVar28) {
    iVar7 = iVar25;
  }
  iStack_50 = iVar5;
  if (iVar16 < iVar5) {
    iStack_50 = iVar16;
  }
  iVar5 = iVar24;
  uVar14 = _DAT_1496d6908;
  iVar16 = iVar4;
  if (iVar6 < iVar4) {
    iVar16 = iVar6;
  }
  do {
    iVar6 = iVar19;
    _DAT_1496d6908 = uVar14;
    if (iStack_50 <= iVar5) {
      iStack_58 = 0;
      if (0 < iVar19 + -0x18) {
        iStack_58 = iVar19 + -0x18;
      }
      iStack_5c = 0;
      if (0 < iVar24 + -0x18) {
        iStack_5c = iVar24 + -0x18;
      }
      iStack_60 = 0;
      if (0 < iVar15 + -0x18) {
        iStack_60 = iVar15 + -0x18;
      }
      iStack_4c = iVar28;
      if (iVar7 + 0x18 < iVar28) {
        iStack_4c = iVar7 + 0x18;
      }
      iStack_54 = iVar4;
      if (iVar16 + 0x18 < iVar4) {
        iStack_54 = iVar16 + 0x18;
      }
      iVar28 = iStack_4c - iStack_58;
      iVar4 = iStack_54 - iStack_60;
      iVar5 = iStack_50 - iStack_5c;
      if ((*(int *)(*(longlong *)
                     (*(longlong *)(unaff_GS_OFFSET + 0x58) + (ulonglong)__tls_index * 8) + 0x1018)
           < _DAT_149528628) && (FUN_14588fb6c(&DAT_149528628), _DAT_149528628 == -1)) {
        FUN_144d86a00(&DAT_149528620,&UNK_14619f738,1);
        FUN_14588fae8(&UNK_1458ed090);
        FUN_14588fb00(&DAT_149528628);
      }
      lVar22 = _DAT_149528620 + 8;
      if (_DAT_149528620 == 0) {
        lVar22 = 0x149551cc8;
      }
      puVar13 = (undefined8 *)FUN_144d5e2b0(0x20,0);
      if (puVar13 != (undefined8 *)0x0) {
        *puVar13 = &UNK_14619fb60;
      }
      puVar13[2] = FUN_141865700;
      puVar13[3] = &iStack_60;
      puVar13[1] = param_1;
      uStack_48 = 0;
      uStack_40 = 0;
      uVar14 = FUN_1450655f0(uVar14,&uStack_48,0,0,puVar13,CONCAT44(uVar31,iVar5 * iVar4 * iVar28),
                             CONCAT44(uVar32,0xffffffff),1,lVar22);
      FUN_144e6f8b0(&uStack_48);
      FUN_14506e060(_DAT_1496d6908,uVar14);
      return;
    }
    for (; iVar6 < iVar7; iVar6 = iVar6 + 1) {
      if (iVar15 < iVar16) {
        iVar1 = iVar5 * 8;
        iVar25 = iVar1 + 8;
        lStack_b8 = (longlong)iVar15 * 8;
        iVar29 = (iVar28 * iVar5 + iVar6) * iVar4;
        uStackX_8 = iVar29 + iVar15;
        iVar29 = -iVar29;
        do {
          iVar26 = 0;
          iVar8 = *(int *)(param_1 + 0x154);
          if (iVar25 < *(int *)(param_1 + 0x154)) {
            iVar8 = iVar25;
          }
          uVar33 = (uint7)((ulonglong)in_stack_ffffffffffffff38 >> 8);
          if (iVar1 < iVar8) {
            iVar9 = iVar6 * 8;
            iVar8 = iVar9 + 8;
            iVar27 = iVar1;
            do {
              iVar17 = *(int *)(param_1 + 0x158);
              iVar10 = iVar17;
              if (iVar8 < iVar17) {
                iVar10 = iVar8;
              }
              if (iVar9 < iVar10) {
                iVar11 = iVar29 + uStackX_8;
                iVar10 = iVar11 * 8;
                iVar30 = iVar10 + 8;
                iVar23 = iVar9;
                do {
                  uVar21 = (iVar27 * iVar17 + iVar23) * *(int *)(param_1 + 0x150);
                  if (*(uint *)(param_1 + 0x160) <= uVar21) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar21,
                                  *(uint *)(param_1 + 0x160),&UNK_14592f1f8,&UNK_14592f2a0,
                                  &UNK_14592c57b,(ulonglong)uVar33 << 8,1);
                    FUN_144d5cf00();
                    pcVar3 = (code *)swi(3);
                    (*pcVar3)();
                    return;
                  }
                  iVar17 = *(int *)(param_1 + 0x150);
                  if (iVar30 < *(int *)(param_1 + 0x150)) {
                    iVar17 = iVar30;
                  }
                  if (iVar10 < iVar17) {
                    pcVar18 = (char *)(*(longlong *)(param_1 + 0x168) + (ulonglong)uVar21 +
                                      lStack_b8);
                    uVar20 = (ulonglong)(uint)(iVar17 + iVar11 * -8);
                    do {
                      cVar2 = *pcVar18;
                      pcVar18 = pcVar18 + 1;
                      iVar26 = iVar26 + (uint)(cVar2 != '\0');
                      uVar20 = uVar20 - 1;
                    } while (uVar20 != 0);
                  }
                  iVar17 = *(int *)(param_1 + 0x158);
                  iVar23 = iVar23 + 1;
                  iVar12 = iVar17;
                  if (iVar8 < iVar17) {
                    iVar12 = iVar8;
                  }
                } while (iVar23 < iVar12);
              }
              iVar27 = iVar27 + 1;
              iVar17 = *(int *)(param_1 + 0x154);
              if (iVar25 < *(int *)(param_1 + 0x154)) {
                iVar17 = iVar25;
              }
            } while (iVar27 < iVar17);
          }
          uVar20 = (ulonglong)uStackX_8;
          if (*(uint *)(param_1 + 0x1d80) <= uStackX_8) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20,*(uint *)(param_1 + 0x1d80),
                          &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,(ulonglong)uVar33 << 8,1);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
          uStackX_8 = uStackX_8 + 1;
          lStack_b8 = lStack_b8 + 8;
          *(char *)(uVar20 + *(longlong *)(param_1 + 0x1d88)) =
               (char)((int)(iVar26 * 0xff + (iVar26 * 0xff >> 0x1f & 0x1ffU)) >> 9);
        } while ((int)(iVar29 + uStackX_8) < iVar16);
      }
    }
    iVar5 = iVar5 + 1;
    uVar14 = _DAT_1496d6908;
  } while( true );
}


