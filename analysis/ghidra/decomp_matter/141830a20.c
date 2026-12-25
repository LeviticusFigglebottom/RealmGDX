
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141830a20(longlong param_1,uint param_2,int param_3,int param_4,int param_5)

{
  byte *pbVar1;
  char cVar2;
  code *pcVar3;
  int iVar4;
  uint uVar5;
  longlong lVar6;
  uint uVar7;
  longlong lVar8;
  longlong lVar9;
  char cVar10;
  byte bVar11;
  ulonglong uVar12;
  uint uVar13;
  longlong lVar14;
  float fVar15;
  ulonglong uStackX_8;
  uint uStackX_10;
  
  uVar12 = (ulonglong)param_2;
  if (*(uint *)(param_1 + 0xd1b8) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,param_2,*(uint *)(param_1 + 0xd1b8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
  cVar10 = '\0';
  lVar14 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar12) * 0xd0;
  cVar2 = *(char *)(lVar14 + 0x180 + param_1);
  if ((cVar2 == '\0') || (cVar2 == '\x01')) {
    uVar7 = *(uint *)(param_1 + 0xd228);
    if (uVar7 <= param_2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,uVar7,&UNK_14592f1f8,&UNK_14592f2a0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    if ((*(longlong *)(param_1 + 0xd1b0) != 0) &&
       (0 < *(longlong *)(*(longlong *)(param_1 + 0xd1b0) + -8))) {
      bVar11 = *(byte *)(uVar12 + *(longlong *)(param_1 + 0xd230)) & 4;
      if (bVar11 == 0) {
        fVar15 = 0.0;
      }
      else {
        fVar15 = _DAT_14619e42c;
      }
      if (*(uint *)(param_1 + 0xd1d8) <= param_2) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd1d8),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if (*(float *)(lVar14 + 0x218 + param_1) - fVar15 <=
          *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar12 * 4)) {
        if (*(uint *)(param_1 + 0xd1d8) <= param_2) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd1d8),
                        &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        lVar9 = 0;
        lVar8 = *(longlong *)(param_1 + 0xd1b0);
        fVar15 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar12 * 4) -
                 *(float *)(lVar14 + 0x218 + param_1);
        lVar14 = lVar9;
        if (lVar8 != 0) {
          lVar14 = *(longlong *)(lVar8 + -8);
        }
        iVar4 = (int)(fVar15 / _DAT_14619e430);
        if (iVar4 < 0) {
          uStackX_8 = 0;
        }
        else {
          uStackX_8 = (longlong)iVar4;
          if ((longlong)(lVar14 - 1U) < (longlong)iVar4) {
            uStackX_8 = lVar14 - 1U;
          }
        }
        uVar7 = (uint)uStackX_8;
        if (bVar11 != 0) {
          uVar13 = 0xffffffff;
          uStackX_10 = 0;
          lVar14 = lVar9;
          while( true ) {
            lVar6 = lVar9;
            if (lVar8 != 0) {
              lVar6 = *(longlong *)(lVar8 + -8);
            }
            if (lVar6 <= lVar14) {
              if ((int)uVar13 < 0) goto LAB_141830e9c;
              iVar4 = -(uVar7 - uVar13);
              if (iVar4 < 0) {
                iVar4 = uVar7 - uVar13;
              }
              if (iVar4 != 1) goto LAB_141830e9c;
              uVar5 = uVar13;
              if ((int)uVar13 < (int)uVar7) {
                uVar5 = uVar7;
              }
              fVar15 = fVar15 - (float)(int)uVar5 * _DAT_14619e430;
              if (fVar15 == 0.0) {
                fVar15 = 0.0;
              }
              else {
                fVar15 = (float)((uint)fVar15 & _DAT_145937090);
              }
              if (_DAT_145eceaac <= fVar15) goto LAB_141830e9c;
              uStackX_8 = (ulonglong)uVar13;
              goto LAB_141830eac;
            }
            if (*(uint *)(param_1 + 0xd1c8) <= param_2) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd1c8),
                            &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              (*pcVar3)();
              return;
            }
            if (lVar14 < 0) break;
            if (lVar8 == 0) goto LAB_141830d87;
            if (*(longlong *)(lVar8 + -8) <= lVar14) goto LAB_141830d83;
            lVar8 = *(longlong *)(param_1 + 0xd1b0);
            if (*(uint *)(lVar8 + lVar14 * 4) ==
                (uint)*(byte *)(uVar12 + *(longlong *)(param_1 + 0xd1d0))) {
              uVar13 = uStackX_10;
            }
            uStackX_10 = uStackX_10 + 1;
            lVar14 = lVar14 + 1;
          }
          if (lVar8 == 0) goto LAB_141830d87;
LAB_141830d83:
          lVar9 = *(longlong *)(lVar8 + -8);
LAB_141830d87:
          FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,lVar14,lVar9,&UNK_14592f1f8,
                        &UNK_14592f1f0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
LAB_141830e9c:
        if ((int)uVar7 < 0) {
          uStackX_8 = (ulonglong)(int)uVar7;
LAB_141830f58:
          if (lVar8 != 0) {
            lVar9 = *(longlong *)(lVar8 + -8);
          }
          FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uStackX_8,lVar9,&UNK_14592f1f8,
                        &UNK_14592f1f0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
LAB_141830eac:
        lVar14 = lVar9;
        if (lVar8 != 0) {
          lVar14 = *(longlong *)(lVar8 + -8);
        }
        uStackX_8 = uStackX_8 & 0xffffffff;
        if (lVar14 <= (longlong)uStackX_8) goto LAB_141830f58;
        cVar10 = *(char *)(*(longlong *)(param_1 + 0xd1b0) + uStackX_8 * 4);
        if (*(uint *)(param_1 + 0xd228) <= param_2) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd228),
                        &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        pbVar1 = (byte *)(*(longlong *)(param_1 + 0xd230) + uVar12);
        *pbVar1 = *pbVar1 | 4;
        goto LAB_1418311da;
      }
    }
    if (uVar7 <= param_2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,uVar7,&UNK_14592f1f8,&UNK_14592f2a0,
                    &UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    if ((*(byte *)(*(longlong *)(param_1 + 0xd230) + uVar12) & 4) == 0) {
      uVar7 = *(uint *)(param_1 + 0xd1c8);
      if (uVar7 <= param_2) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,uVar7,&UNK_14592f1f8,&UNK_14592f2a0,
                      &UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if (*(char *)(uVar12 + *(longlong *)(param_1 + 0xd1d0)) != '\0') {
        if (*(uint *)(param_1 + 0xd238) <= param_2) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd238),
                        &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        if (*(char *)(uVar12 + *(longlong *)(param_1 + 0xd240)) == '\x01') {
          if (uVar7 <= param_2) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,uVar7,&UNK_14592f1f8,
                          &UNK_14592f2a0,&UNK_14592c57b,0,1);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
          cVar10 = *(char *)(*(longlong *)(param_1 + 0xd1d0) + uVar12);
          goto LAB_14183116d;
        }
      }
    }
    lVar8 = *(longlong *)(lVar14 + 0x228 + param_1);
    if ((lVar8 == 0) || (lVar8 = *(longlong *)(lVar8 + -8), lVar8 == 0)) {
      cVar10 = '\0';
    }
    else {
      uVar7 = param_5 * 0x4f9ffb7 ^ param_3 * 0x466f45d ^ param_4 * 0x127409f;
      uVar7 = (uVar7 >> 0xd ^ uVar7) * 0x5bd1e995;
      lVar9 = (longlong)(ulonglong)(uVar7 >> 0xf ^ uVar7) % lVar8;
      if ((lVar9 < 0) || (lVar8 <= lVar9)) {
        FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,lVar9,lVar8,&UNK_14592f1f8,&UNK_14592f1f0,
                      &UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      cVar10 = *(char *)(*(longlong *)(lVar14 + 0x228 + param_1) + lVar9 * 4);
    }
    if (*(uint *)(param_1 + 0xd238) <= param_2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd238),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    if (*(char *)(uVar12 + *(longlong *)(param_1 + 0xd240)) == '\x01') {
      if (*(uint *)(param_1 + 0xd228) <= param_2) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd228),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if ((*(byte *)(uVar12 + *(longlong *)(param_1 + 0xd230)) & 4) == 0) {
        uVar7 = *(uint *)(param_1 + 0xd1c8);
        if (uVar7 <= param_2) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,uVar7,&UNK_14592f1f8,
                        &UNK_14592f2a0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        if (*(char *)(uVar12 + *(longlong *)(param_1 + 0xd1d0)) != '\0') {
          if (uVar7 <= param_2) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,uVar7,&UNK_14592f1f8,
                          &UNK_14592f2a0,&UNK_14592c57b,0,1);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
          cVar10 = *(char *)(uVar12 + *(longlong *)(param_1 + 0xd1d0));
        }
      }
    }
  }
LAB_14183116d:
  if (*(uint *)(param_1 + 0xd228) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd228),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
  pbVar1 = (byte *)(*(longlong *)(param_1 + 0xd230) + uVar12);
  *pbVar1 = *pbVar1 & 0xfb;
LAB_1418311da:
  if (*(uint *)(param_1 + 0xd1c8) <= param_2) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd1c8),
                  &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
  if (cVar10 != *(char *)(uVar12 + *(longlong *)(param_1 + 0xd1d0))) {
    if (*(uint *)(param_1 + 0xd1c8) <= param_2) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar12,*(uint *)(param_1 + 0xd1c8),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    *(char *)(uVar12 + *(longlong *)(param_1 + 0xd1d0)) = cVar10;
    if (*(longlong *)(param_1 + 0xd320) != 0) {
      FUN_1418749e0(*(longlong *)(param_1 + 0xd320),param_3,param_4,param_5,cVar10);
    }
    if (*(longlong *)(param_1 + 0xd340) != 0) {
      *(undefined1 *)
       ((ulonglong)
        (uint)((param_5 / *(int *)(param_1 + 0xd328)) * *(int *)(param_1 + 0xd32c) +
              param_3 / *(int *)(param_1 + 0xd328)) + *(longlong *)(param_1 + 0xd338)) = 1;
    }
  }
  return;
}


