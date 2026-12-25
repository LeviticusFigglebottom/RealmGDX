
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8
FUN_14182fdd0(longlong param_1,int param_2,int param_3,int param_4,uint param_5,uint *param_6)

{
  float *pfVar1;
  code *pcVar2;
  bool bVar3;
  uint *puVar4;
  char cVar5;
  char cVar6;
  char cVar7;
  undefined8 uVar8;
  uint uVar9;
  uint uVar10;
  ulonglong uVar11;
  ulonglong uVar12;
  int iVar13;
  int iVar14;
  int iVar15;
  longlong lVar16;
  int iVar17;
  float fVar18;
  float fVar19;
  ulonglong in_stack_fffffffffffffef8;
  undefined4 uVar20;
  float fStack_d0;
  int iStack_cc;
  int iStack_c8;
  int iStack_c4;
  uint uStack_c0;
  longlong lStack_b8;
  ulonglong uStack_b0;
  longlong lStack_a8;
  undefined4 *puStack_a0;
  int *piStack_98;
  longlong lStack_90;
  undefined4 *puStack_88;
  float *pfStack_80;
  longlong lStack_78;
  int iStack_70;
  int iStack_6c;
  int iStack_68;
  longlong lStack_60;
  
  puVar4 = param_6;
  fVar18 = _DAT_145930070;
  if (*(uint *)(param_1 + 0xd1b8) <= param_5) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,param_5,*(uint *)(param_1 + 0xd1b8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar2 = (code *)swi(3);
    uVar8 = (*pcVar2)();
    return uVar8;
  }
  lVar16 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + (ulonglong)param_5) * 0xd0;
  puStack_88 = &param_5;
  lStack_78 = param_1 + 0x178 + lVar16;
  pfStack_80 = &fStack_d0;
  puStack_a0 = &param_5;
  fStack_d0 = *(float *)(lStack_78 + 0xc);
  cVar5 = *(char *)(lStack_78 + 8);
  piStack_98 = &iStack_70;
  uVar20 = (undefined4)(in_stack_fffffffffffffef8 >> 0x20);
  lStack_a8 = param_1;
  lStack_90 = param_1;
  iStack_70 = param_2;
  iStack_6c = param_3;
  iStack_68 = param_4;
  lStack_60 = lStack_78;
  if ((cVar5 == '\x01') || (cVar5 == '\x02')) {
    iVar14 = param_3 + -1;
    uVar12 = CONCAT44(uVar20,0xffffffff);
    cVar5 = FUN_14182bb00(&lStack_90,param_2,iVar14,param_4,uVar12);
    fVar18 = _DAT_145eceaf4;
    uVar9 = *(uint *)(param_1 + 0xd258);
    if (cVar5 != '\0') {
      if (uVar9 <= param_5) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,param_5,uVar9,&UNK_14592f1f8,&UNK_14592f2a0
                      ,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar2 = (code *)swi(3);
        uVar8 = (*pcVar2)();
        return uVar8;
      }
      uVar10 = *(byte *)(*(longlong *)(param_1 + 0xd260) + (ulonglong)param_5) + 1;
      uVar9 = 4;
      if (uVar10 < 4) {
        uVar9 = uVar10;
      }
      if (1 < uVar9) {
        iVar13 = 1;
        do {
          cVar5 = FUN_14182bb00(&lStack_90,param_2,iVar14 + -1,param_4,0xffffffff);
          if (cVar5 == '\0') break;
          iVar14 = iVar14 + -1;
          iVar13 = iVar13 + 1;
        } while (iVar13 < (int)uVar9);
      }
      if (param_5 < *(uint *)(param_1 + 0xd258)) {
        *(char *)((ulonglong)param_5 + *(longlong *)(param_1 + 0xd260)) = (char)uVar9;
        FUN_14182bdd0(&lStack_a8,param_2,iVar14,param_4);
        return 1;
      }
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,param_5,*(uint *)(param_1 + 0xd258),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      uVar8 = (*pcVar2)();
      return uVar8;
    }
    if (uVar9 <= param_5) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,param_5,uVar9,&UNK_14592f1f8,&UNK_14592f2a0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar2 = (code *)swi(3);
      uVar8 = (*pcVar2)();
      return uVar8;
    }
    *(undefined1 *)((ulonglong)param_5 + *(longlong *)(param_1 + 0xd260)) = 0;
    uVar9 = *param_6 << 0xd ^ *param_6;
    uVar9 = uVar9 >> 0x11 ^ uVar9;
    uVar9 = uVar9 << 5 ^ uVar9;
    uStack_b0 = (ulonglong)uVar9;
    *param_6 = uVar9;
    if ((*(char *)(param_1 + 0x180 + lVar16) == '\x02') ||
       (uVar9 = uVar9 << 0xd ^ uVar9, uVar9 = uVar9 >> 0x11 ^ uVar9, uVar9 = uVar9 << 5 ^ uVar9,
       *param_6 = uVar9, (float)(uVar9 & 0xffffff) / fVar18 < *(float *)(param_1 + 0x18c + lVar16)))
    {
      iVar13 = 0;
      do {
        uVar12 = CONCAT44((int)(uVar12 >> 0x20),0xffffffff);
        uVar11 = (ulonglong)(iVar13 + (int)uStack_b0 & 3);
        iVar17 = *(int *)(&UNK_14619ac48 + uVar11 * 8) + param_2;
        iVar15 = *(int *)(&UNK_14619ac4c + uVar11 * 8) + param_4;
        cVar5 = FUN_14182bb00(&lStack_90,iVar17,iVar14,iVar15,uVar12);
        if (cVar5 != '\0') {
          uVar12 = uVar12 & 0xffffffff00000000;
          cVar5 = FUN_14182bb00(&lStack_90,iVar17,param_3,iVar15,uVar12);
          if (cVar5 != '\0') {
            FUN_14182bdd0(&lStack_a8,iVar17,param_3 + -1,iVar15);
            return 1;
          }
        }
        iVar13 = iVar13 + 1;
      } while (iVar13 < 4);
    }
    uVar12 = uStack_b0;
    if ((*(char *)(param_1 + 0x180 + lVar16) == '\x02') &&
       (uVar9 = *param_6 << 0xd ^ *param_6, uVar9 = uVar9 >> 0x11 ^ uVar9,
       uVar9 = uVar9 << 5 ^ uVar9, *param_6 = uVar9,
       *(float *)(param_1 + 0x188 + lVar16) <= (float)(uVar9 & 0xffffff) / fVar18)) {
      lStack_b8 = param_1;
      cVar5 = FUN_14182bf80(&lStack_b8,param_2,param_3 + 1,param_4);
      cVar6 = FUN_14182bf80(&lStack_b8,param_2,param_3 + -1,param_4);
      iStack_c4 = param_3 + -1;
      iVar14 = 1 - (int)((_DAT_145937014 - *(float *)(param_1 + 0x188 + lVar16)) * _DAT_1461064ec);
      iStack_c8 = 0;
      do {
        uStack_c0 = iStack_c8 + (int)uVar12 & 3;
        iStack_cc = 0;
        if (0 < iVar14) {
          uVar12 = (ulonglong)uStack_c0;
          iVar13 = 1;
          while( true ) {
            iVar17 = iVar13;
            iVar13 = iVar17 * *(int *)(&UNK_14619ac4c + uVar12 * 8) + param_4;
            iVar15 = iVar17 * *(int *)(&UNK_14619ac48 + uVar12 * 8) + param_2;
            if (((((iVar15 < 0) || (param_3 < 0)) || (iVar13 < 0)) ||
                ((*(int *)(param_1 + 0x150) <= iVar15 || (*(int *)(param_1 + 0x154) <= param_3))))
               || (*(int *)(param_1 + 0x158) <= iVar13)) break;
            uVar9 = (param_3 * *(int *)(param_1 + 0x158) + iVar13) * *(int *)(param_1 + 0x150) +
                    iVar15;
            uVar11 = (ulonglong)uVar9;
            if (*(uint *)(param_1 + 0xd228) <= uVar9) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar9,*(uint *)(param_1 + 0xd228),
                            &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              uVar8 = (*pcVar2)();
              return uVar8;
            }
            if ((*(byte *)(uVar11 + *(longlong *)(param_1 + 0xd230)) & 2) != 0) break;
            if (*(uint *)(param_1 + 0xd1b8) <= uVar9) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar9,*(uint *)(param_1 + 0xd1b8),
                            &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              uVar8 = (*pcVar2)();
              return uVar8;
            }
            lVar16 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar11) * 0xd0;
            cVar7 = *(char *)(lVar16 + 0x180 + param_1);
            if ((cVar7 == '\0') || (cVar7 == '\x01')) break;
            if (*(uint *)(param_1 + 0xd1b8) <= param_5) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,param_5,*(uint *)(param_1 + 0xd1b8),
                            &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              uVar8 = (*pcVar2)();
              return uVar8;
            }
            if (*(uint *)(param_1 + 0xd1b8) <= uVar9) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar9,*(uint *)(param_1 + 0xd1b8),
                            &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              uVar8 = (*pcVar2)();
              return uVar8;
            }
            if ((*(char *)(uVar11 + *(longlong *)(param_1 + 0xd1c0)) ==
                 *(char *)((ulonglong)param_5 + *(longlong *)(param_1 + 0xd1c0))) ||
               (((*(char *)(lStack_60 + 8) != '\x03' ||
                 (*(char *)(lVar16 + 0x180 + param_1) != '\x03')) &&
                (pfVar1 = (float *)(lVar16 + 0x184 + param_1),
                fStack_d0 < *pfVar1 || fStack_d0 == *pfVar1)))) break;
            iVar13 = iVar17 * *(int *)(&UNK_14619ac4c + uVar12 * 8) + param_4;
            iVar15 = iVar17 * *(int *)(&UNK_14619ac48 + uVar12 * 8) + param_2;
            iStack_cc = iVar17;
            if (((((-1 < iVar15) && (-1 < iStack_c4)) && (-1 < iVar13)) &&
                ((iVar15 < *(int *)(param_1 + 0x150) && (iStack_c4 < *(int *)(param_1 + 0x154)))))
               && (iVar13 < *(int *)(param_1 + 0x158))) {
              uVar9 = (iVar13 + iStack_c4 * *(int *)(param_1 + 0x158)) * *(int *)(param_1 + 0x150) +
                      iVar15;
              uVar11 = (ulonglong)uVar9;
              if (*(uint *)(param_1 + 0xd228) <= uVar9) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar9,*(uint *)(param_1 + 0xd228),
                              &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                uVar8 = (*pcVar2)();
                return uVar8;
              }
              if ((*(byte *)(uVar11 + *(longlong *)(param_1 + 0xd230)) & 2) == 0) {
                if (*(uint *)(param_1 + 0xd1b8) <= uVar9) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar9,*(uint *)(param_1 + 0xd1b8)
                                ,&UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  uVar8 = (*pcVar2)();
                  return uVar8;
                }
                lVar16 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar11) * 0xd0;
                cVar7 = *(char *)(lVar16 + 0x180 + param_1);
                if ((cVar7 != '\0') && (cVar7 != '\x01')) {
                  if (*(uint *)(param_1 + 0xd1b8) <= param_5) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,param_5,
                                  *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,&UNK_14592f2a0,
                                  &UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    uVar8 = (*pcVar2)();
                    return uVar8;
                  }
                  if (*(uint *)(param_1 + 0xd1b8) <= uVar9) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar9,
                                  *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,&UNK_14592f2a0,
                                  &UNK_14592c57b,0,1);
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    uVar8 = (*pcVar2)();
                    return uVar8;
                  }
                  if ((*(char *)(uVar11 + *(longlong *)(param_1 + 0xd1c0)) !=
                       *(char *)((ulonglong)param_5 + *(longlong *)(param_1 + 0xd1c0))) &&
                     (pfVar1 = (float *)(lVar16 + 0x184 + param_1),
                     *pfVar1 <= fStack_d0 && fStack_d0 != *pfVar1)) {
                    bVar3 = true;
                    goto LAB_141830972;
                  }
                }
              }
            }
            iVar13 = iVar17 + 1;
            if (iVar14 < iVar17 + 1) break;
          }
          bVar3 = false;
LAB_141830972:
          if (iStack_cc != 0) {
            iVar13 = iStack_cc * *(int *)(&UNK_14619ac48 + (ulonglong)uStack_c0 * 8) + param_2;
            iVar15 = iStack_cc * *(int *)(&UNK_14619ac4c + (ulonglong)uStack_c0 * 8) + param_4;
            if (((bVar3) || (cVar5 != '\0')) ||
               ((cVar6 != '\0' &&
                (cVar7 = FUN_14182bf80(&lStack_b8,iVar13,param_3 + -1,iVar15), cVar7 == '\0')))) {
              FUN_14182bdd0(&lStack_a8,iVar13,param_3,iVar15);
              return 1;
            }
          }
        }
        iStack_c8 = iStack_c8 + 1;
        if (3 < iStack_c8) {
          return 0;
        }
        uVar12 = uStack_b0;
      } while( true );
    }
  }
  else if (cVar5 == '\x03') {
    uVar9 = *param_6 << 0xd ^ *param_6;
    uVar9 = uVar9 >> 0x11 ^ uVar9;
    uVar9 = uVar9 << 5 ^ uVar9;
    *param_6 = uVar9;
    fVar19 = (float)(uVar9 & 0xffffff) / _DAT_145eceaf4;
    if (fVar19 < fVar18) {
      iVar14 = -1;
      if (fStack_d0 < *(float *)(param_1 + 0x184)) {
        iVar14 = 1;
      }
      iVar13 = param_3 + iVar14;
      uVar8 = CONCAT44(uVar20,iVar14);
      cVar5 = FUN_14182bb00(&lStack_90,param_2,iVar13,param_4,uVar8);
      if (cVar5 != '\0') {
        FUN_14182bdd0(&lStack_a8,param_2,iVar13,param_4);
        return 1;
      }
      uVar9 = *puVar4 << 0xd ^ *puVar4;
      in_stack_fffffffffffffef8 = CONCAT44((int)((ulonglong)uVar8 >> 0x20),iVar14);
      uVar9 = uVar9 >> 0x11 ^ uVar9;
      uVar9 = uVar9 << 5 ^ uVar9;
      *puVar4 = uVar9;
      uVar12 = (ulonglong)(uVar9 & 3);
      cVar5 = FUN_14182bb00(&lStack_90,param_2 + *(int *)(&UNK_14619ac48 + uVar12 * 8),iVar13,
                            param_4 + *(int *)(&UNK_14619ac4c + uVar12 * 8),
                            in_stack_fffffffffffffef8);
      if (cVar5 != '\0') {
        FUN_14182bdd0(&lStack_a8,param_2 + *(int *)(&UNK_14619ac48 + uVar12 * 8),iVar13,
                      param_4 + *(int *)(&UNK_14619ac4c + uVar12 * 8));
        return 1;
      }
    }
    if (*(float *)(param_1 + 0x210 + lVar16) <= 0.0) {
      fVar18 = _DAT_14619e424;
    }
    else {
      fVar18 = _DAT_1461861d4;
    }
    if (fVar18 < fVar19) {
      uVar9 = *puVar4 << 0xd ^ *puVar4;
      uVar9 = uVar9 >> 0x11 ^ uVar9;
      uVar9 = uVar9 << 5 ^ uVar9;
      *puVar4 = uVar9;
      uVar12 = (ulonglong)(uVar9 & 3);
      cVar5 = FUN_14182bb00(&lStack_90,*(int *)(&UNK_14619ac48 + uVar12 * 8) + param_2,param_3,
                            *(int *)(&UNK_14619ac4c + uVar12 * 8) + param_4,
                            in_stack_fffffffffffffef8 & 0xffffffff00000000);
      if (cVar5 != '\0') {
        FUN_14182bdd0(&lStack_a8,param_2 + *(int *)(&UNK_14619ac48 + uVar12 * 8),param_3,
                      *(int *)(&UNK_14619ac4c + uVar12 * 8) + param_4);
        return 1;
      }
    }
  }
  return 0;
}


