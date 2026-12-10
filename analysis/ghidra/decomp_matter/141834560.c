
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141834560(longlong param_1,int param_2,int param_3,int param_4,uint *param_5,char *param_6)

{
  float *pfVar1;
  short *psVar2;
  byte *pbVar3;
  undefined4 uVar4;
  code *pcVar5;
  uint *puVar6;
  char cVar7;
  short sVar8;
  longlong lVar9;
  longlong lVar10;
  uint uVar11;
  byte bVar12;
  uint uVar13;
  ulonglong uVar14;
  uint uVar15;
  ulonglong uVar16;
  int *piVar17;
  undefined1 uVar18;
  uint uVar19;
  longlong lVar20;
  int iVar21;
  undefined8 uVar22;
  int iVar23;
  char *pcVar24;
  int iVar25;
  int iVar26;
  int *piVar27;
  float fVar28;
  float fVar29;
  float fVar30;
  float fVar31;
  float fVar32;
  float fVar33;
  float fVar34;
  float fVar35;
  undefined1 auStack_198 [32];
  ulonglong uStack_178;
  uint *puStack_170;
  undefined *puStack_168;
  undefined *puStack_160;
  undefined1 uStack_158;
  undefined1 uStack_150;
  char cStack_148;
  int iStack_144;
  int iStack_140;
  int iStack_13c;
  longlong lStack_138;
  char *pcStack_130;
  uint *puStack_128;
  uint uStack_120;
  longlong lStack_118;
  int iStack_110;
  int aiStack_108 [6];
  ulonglong uStack_f0;
  
  fVar28 = _DAT_14619e410;
  fVar33 = _DAT_14593ca68;
  uVar19 = _DAT_145937090;
  uStack_f0 = _DAT_1492dbf00 ^ (ulonglong)auStack_198;
  puStack_128 = param_5;
  pcStack_130 = param_6;
  uVar15 = (param_3 * *(int *)(param_1 + 0x158) + param_4) * *(int *)(param_1 + 0x150) + param_2;
  uVar16 = (ulonglong)uVar15;
  lStack_118 = CONCAT44(lStack_118._4_4_,
                        (uint)(byte)((char)(*(uint *)(param_1 + 0xd360) % 0xff) + 1));
  iStack_144 = param_2;
  iStack_140 = param_3;
  iStack_13c = param_4;
  uStack_120 = uVar15;
  if (*(uint *)(param_1 + 0xd1b8) <= uVar15) {
    uStack_150 = 1;
    uStack_158 = 0;
    puStack_160 = &UNK_14592c57b;
    puStack_168 = &UNK_14592f2a0;
    puStack_170 = (uint *)&UNK_14592f1f8;
    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar15);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  lStack_138 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar16) * 0xd0;
  if (*(uint *)(param_1 + 0xd1b8) <= uVar15) {
    uStack_150 = 1;
    uStack_158 = 0;
    puStack_160 = &UNK_14592c57b;
    puStack_168 = &UNK_14592f2a0;
    puStack_170 = (uint *)&UNK_14592f1f8;
    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  piVar27 = (int *)&UNK_14619ac04;
  fVar35 = 0.0;
  fVar29 = 0.0;
  cStack_148 = *(char *)(uVar16 + *(longlong *)(param_1 + 0xd1c0));
  do {
    iStack_110 = piVar27[-1] + param_2;
    iVar25 = iStack_13c + piVar27[1];
    iVar23 = *piVar27 + param_3;
    if ((((-1 < iStack_110) && (-1 < iVar23)) && (-1 < iVar25)) &&
       ((iStack_110 < *(int *)(param_1 + 0x150) && (iVar23 < *(int *)(param_1 + 0x154))))) {
      if (iVar25 < *(int *)(param_1 + 0x158)) {
        uVar13 = (*(int *)(param_1 + 0x158) * iVar23 + iVar25) * *(int *)(param_1 + 0x150) +
                 iStack_110;
        uVar14 = (ulonglong)uVar13;
        if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
          uStack_150 = 1;
          uStack_158 = 0;
          puStack_160 = &UNK_14592c57b;
          puStack_168 = &UNK_14592f2a0;
          puStack_170 = (uint *)&UNK_14592f1f8;
          uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
          FUN_144d5cf00();
          pcVar5 = (code *)swi(3);
          (*pcVar5)();
          return;
        }
        if (*(uint *)(param_1 + 0xd1d8) <= uVar13) {
          uStack_150 = 1;
          uStack_158 = 0;
          puStack_160 = &UNK_14592c57b;
          puStack_168 = &UNK_14592f2a0;
          puStack_170 = (uint *)&UNK_14592f1f8;
          uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar14);
          FUN_144d5cf00();
          pcVar5 = (code *)swi(3);
          (*pcVar5)();
          return;
        }
        fVar34 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar14 * 4) -
                 *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4);
        if (fVar34 == 0.0) {
          fVar32 = 0.0;
        }
        else {
          fVar32 = (float)((uint)fVar34 & uVar19);
        }
        if (_DAT_145e77318 <= fVar32) {
          if (*(uint *)(param_1 + 0xd1b8) <= uVar13) {
            uStack_150 = 1;
            uStack_158 = 0;
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = (uint *)&UNK_14592f1f8;
            uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar13);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            (*pcVar5)();
            return;
          }
          fVar32 = *(float *)(lStack_138 + 0x194 + param_1);
          lVar9 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar14) * 0xd0;
          fVar31 = *(float *)(lVar9 + 0x194 + param_1);
          if (fVar31 <= fVar32) {
            fVar32 = fVar31;
          }
          if (0.0 < fVar32 * fVar28) {
            fVar31 = *(float *)(lVar9 + 400 + param_1);
            fVar30 = *(float *)(lStack_138 + 400 + param_1);
            fVar32 = ((fVar31 * fVar30) / (fVar31 + fVar30)) * fVar32 * fVar28 * fVar34;
            if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
              uStack_150 = 1;
              uStack_158 = 0;
              puStack_160 = &UNK_14592c57b;
              puStack_168 = &UNK_14592f2a0;
              puStack_170 = (uint *)&UNK_14592f1f8;
              uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              (*pcVar5)();
              return;
            }
            *(float *)(*(longlong *)(param_1 + 0xd1e0) + (ulonglong)uVar15 * 4) =
                 fVar32 / fVar30 +
                 *(float *)(*(longlong *)(param_1 + 0xd1e0) + (ulonglong)uVar15 * 4);
            if (*(uint *)(param_1 + 0xd1d8) <= uVar13) {
              uStack_150 = 1;
              uStack_158 = 0;
              puStack_160 = &UNK_14592c57b;
              puStack_168 = &UNK_14592f2a0;
              puStack_170 = (uint *)&UNK_14592f1f8;
              uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar13);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              (*pcVar5)();
              return;
            }
            *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar14 * 4) =
                 *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar14 * 4) - fVar32 / fVar31;
            if (fVar34 == 0.0) {
              fVar34 = 0.0;
            }
            else {
              fVar34 = (float)((uint)fVar34 & uVar19);
            }
            if (fVar35 <= fVar34) {
              fVar35 = fVar34;
            }
            if (fVar32 / fVar31 == 0.0) {
              fVar34 = 0.0;
            }
            else {
              fVar34 = (float)((uint)(fVar32 / fVar31) & uVar19);
            }
            if (_DAT_145e72bbc < fVar34) {
              uStack_178 = CONCAT71(uStack_178._1_7_,0x28);
              FUN_141839410(param_1,iStack_110,iVar23,iVar25);
            }
            if (fVar32 / fVar30 == 0.0) {
              fVar34 = 0.0;
            }
            else {
              fVar34 = (float)((uint)(fVar32 / fVar30) & uVar19);
            }
            param_3 = iStack_140;
            param_2 = iStack_144;
            if (fVar33 < fVar34) {
              *pcStack_130 = '\x01';
            }
            goto LAB_141834b40;
          }
        }
        param_3 = iStack_140;
      }
      param_2 = iStack_144;
    }
LAB_141834b40:
    pcVar24 = pcStack_130;
    lVar9 = lStack_138;
    fVar34 = _DAT_145d9473c;
    piVar27 = piVar27 + 6;
  } while ((longlong)piVar27 < 0x14619ac4c);
  if (cStack_148 != '\0') {
    if (*(uint *)(param_1 + 0xd268) <= uVar15) {
      uStack_150 = 1;
      uStack_158 = 0;
      puStack_160 = &UNK_14592c57b;
      puStack_168 = &UNK_14592f2a0;
      puStack_170 = (uint *)&UNK_14592f1f8;
      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd268);
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    if ((*(char *)(uVar16 + *(longlong *)(param_1 + 0xd270)) == (char)lStack_118) &&
       (1 < *(uint *)(param_1 + 0xd360))) {
LAB_14183803f:
      *pcStack_130 = '\x01';
      goto LAB_141838162;
    }
    sVar8 = func_0x0001458bb210(*(undefined4 *)(param_1 + 0x19c + lStack_138));
    fVar33 = _DAT_145dd1948;
    if (sVar8 != 2) {
      if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
        uStack_150 = 1;
        uStack_158 = 0;
        puStack_160 = &UNK_14592c57b;
        puStack_168 = &UNK_14592f2a0;
        puStack_170 = (uint *)&UNK_14592f1f8;
        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
        uStack_150 = 1;
        uStack_158 = 0;
        puStack_160 = &UNK_14592c57b;
        puStack_168 = &UNK_14592f2a0;
        puStack_170 = (uint *)&UNK_14592f1f8;
        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) =
           (*(float *)(param_1 + 0x19c + lVar9) -
           *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4)) * _DAT_145dd1948 +
           *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4);
      *pcVar24 = '\x01';
    }
    fVar28 = _DAT_145eceaf4;
    if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
      uStack_150 = 1;
      uStack_158 = 0;
      puStack_160 = &UNK_14592c57b;
      puStack_168 = &UNK_14592f2a0;
      puStack_170 = (uint *)&UNK_14592f1f8;
      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd1f0)) != '\0') {
      if (*(uint *)(param_1 + 0xd1f8) <= uVar15) {
        uStack_150 = 1;
        uStack_158 = 0;
        puStack_160 = &UNK_14592c57b;
        puStack_168 = &UNK_14592f2a0;
        puStack_170 = (uint *)&UNK_14592f1f8;
        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      lVar20 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd200) + uVar16) * 0xd0 + param_1;
      if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
        uStack_150 = 1;
        uStack_158 = 0;
        puStack_160 = &UNK_14592c57b;
        puStack_168 = &UNK_14592f2a0;
        puStack_170 = (uint *)&UNK_14592f1f8;
        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      fVar34 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4);
      if (*(float *)(lVar20 + 0x1b0) <= fVar34 && fVar34 != *(float *)(lVar20 + 0x1b0)) {
        if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
          uStack_150 = 1;
          uStack_158 = 0;
          puStack_160 = &UNK_14592c57b;
          puStack_168 = &UNK_14592f2a0;
          puStack_170 = (uint *)&UNK_14592f1f8;
          uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
          FUN_144d5cf00();
          pcVar5 = (code *)swi(3);
          (*pcVar5)();
          return;
        }
        iVar23 = *(byte *)(*(longlong *)(param_1 + 0xd1f0) + uVar16) - 0xc;
        uVar18 = 0;
        if (0 < iVar23) {
          uVar18 = (char)iVar23;
        }
        if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
          uStack_150 = 1;
          uStack_158 = 0;
          puStack_160 = &UNK_14592c57b;
          puStack_168 = &UNK_14592f2a0;
          puStack_170 = (uint *)&UNK_14592f1f8;
          uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
          FUN_144d5cf00();
          pcVar5 = (code *)swi(3);
          (*pcVar5)();
          return;
        }
        *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd1f0)) = uVar18;
        if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
          uStack_150 = 1;
          uStack_158 = 0;
          puStack_160 = &UNK_14592c57b;
          puStack_168 = &UNK_14592f2a0;
          puStack_170 = (uint *)&UNK_14592f1f8;
          uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
          FUN_144d5cf00();
          pcVar5 = (code *)swi(3);
          (*pcVar5)();
          return;
        }
        *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) =
             *(undefined4 *)(lVar20 + 0x1b0);
        *pcVar24 = '\x01';
        if (-1 < *(int *)(lVar20 + 0x1b4)) {
          uVar13 = *puStack_128 << 0xd ^ *puStack_128;
          uVar13 = uVar13 >> 0x11 ^ uVar13;
          uVar13 = uVar13 << 5 ^ uVar13;
          *puStack_128 = uVar13;
          if ((float)(uVar13 & 0xffffff) / fVar28 < fVar33) {
            uVar13 = uVar13 << 0xd ^ uVar13;
            uVar13 = uVar13 >> 0x11 ^ uVar13;
            uVar13 = uVar13 << 5 ^ uVar13;
            *puStack_128 = uVar13;
            lVar10 = (longlong)(int)(uVar13 % 6);
            iVar23 = iStack_140 + *(int *)(&UNK_14619ac04 + lVar10 * 0xc);
            iVar25 = iStack_13c + *(int *)(&UNK_14619ac08 + lVar10 * 0xc);
            iVar26 = *(int *)(&UNK_14619ac00 + lVar10 * 0xc) + iStack_144;
            if (((-1 < iVar26) && (-1 < iVar23)) && (-1 < iVar25)) {
              if ((iVar26 < *(int *)(param_1 + 0x150)) && (iVar23 < *(int *)(param_1 + 0x154))) {
                if (iVar25 < *(int *)(param_1 + 0x158)) {
                  uVar13 = (*(int *)(param_1 + 0x158) * iVar23 + iVar25) * *(int *)(param_1 + 0x150)
                           + iVar26;
                  if (*(uint *)(param_1 + 0xd1b8) <= uVar13) {
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,(ulonglong)uVar13);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if (*(char *)((ulonglong)uVar13 + *(longlong *)(param_1 + 0xd1c0)) == '\0') {
                    uStack_178 = CONCAT71(uStack_178._1_7_,1);
                    FUN_1418317e0(param_1,(iVar23 * *(int *)(param_1 + 0x158) + iVar25) *
                                          *(int *)(param_1 + 0x150) + iVar26,
                                  *(undefined4 *)(lVar20 + 0x1b4),5);
                    uVar13 = (iVar25 + iVar23 * *(int *)(param_1 + 0x158)) *
                             *(int *)(param_1 + 0x150) + iVar26;
                    if (*(uint *)(param_1 + 0xd1d8) <= uVar13) {
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar13);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    *(float *)(*(longlong *)(param_1 + 0xd1e0) + (ulonglong)uVar13 * 4) =
                         *(float *)(lVar20 + 0x1b0) + _DAT_145db6278;
                  }
                  pcVar24 = pcStack_130;
                }
              }
            }
          }
        }
        if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
          uStack_150 = 1;
          uStack_158 = 0;
          puStack_160 = &UNK_14592c57b;
          puStack_168 = &UNK_14592f2a0;
          puStack_170 = (uint *)&UNK_14592f1f8;
          uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
          FUN_144d5cf00();
          pcVar5 = (code *)swi(3);
          (*pcVar5)();
          return;
        }
        if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd1f0)) == '\0') {
          if (*(uint *)(param_1 + 0xd1f8) <= uVar15) {
            uStack_150 = 1;
            uStack_158 = 0;
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = (uint *)&UNK_14592f1f8;
            uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            (*pcVar5)();
            return;
          }
          *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd200)) = 0;
          if (*(uint *)(param_1 + 0xd238) <= uVar15) {
            uStack_150 = 1;
            uStack_158 = 0;
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = (uint *)&UNK_14592f1f8;
            uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd238);
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            (*pcVar5)();
            return;
          }
          *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd240)) = 0xc;
        }
      }
    }
    uVar13 = uStack_120;
    puVar6 = puStack_128;
    fVar33 = _DAT_145fb90c4;
    if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
      uStack_150 = 1;
      uStack_158 = 0;
      puStack_160 = &UNK_14592c57b;
      puStack_168 = &UNK_14592f2a0;
      puStack_170 = (uint *)&UNK_14592f1f8;
      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    if ((*(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) <
         *(float *)(param_1 + 0x1a0 + lVar9)) ||
       (iVar23 = *(int *)(param_1 + 0x1a4 + lVar9), iVar23 < 0)) {
      if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
        uStack_150 = 1;
        uStack_158 = 0;
        puStack_160 = &UNK_14592c57b;
        puStack_168 = &UNK_14592f2a0;
        puStack_170 = (uint *)&UNK_14592f1f8;
        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      if (((*(float *)(param_1 + 0x1a8 + lVar9) <
            *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4)) ||
          (*(int *)(param_1 + 0x1ac + lVar9) < 0)) ||
         (uVar11 = *puStack_128 << 0xd ^ *puStack_128, uVar11 = uVar11 >> 0x11 ^ uVar11,
         uVar11 = uVar11 << 5 ^ uVar11, *puStack_128 = uVar11,
         fVar33 <= (float)(uVar11 & 0xffffff) / fVar28)) {
        fVar32 = _DAT_146008c34;
        fVar34 = _DAT_145937014;
        if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
          uStack_150 = 1;
          uStack_158 = 0;
          puStack_160 = &UNK_14592c57b;
          puStack_168 = &UNK_14592f2a0;
          puStack_170 = (uint *)&UNK_14592f1f8;
          uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
          FUN_144d5cf00();
          pcVar5 = (code *)swi(3);
          (*pcVar5)();
          return;
        }
        if ((*(float *)(param_1 + 0x1b0 + lVar9) <=
             *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4)) &&
           (-1 < *(int *)(param_1 + 0x1b4 + lVar9))) {
          if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
            uStack_150 = 1;
            uStack_158 = 0;
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = (uint *)&UNK_14592f1f8;
            uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            (*pcVar5)();
            return;
          }
          fVar30 = (*(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) -
                   *(float *)(param_1 + 0x1b0 + lVar9)) / _DAT_145d9e3a8;
          fVar31 = _DAT_145db6254;
          if ((_DAT_145db6254 <= fVar30) && (fVar31 = _DAT_145937014, fVar30 <= _DAT_145937014)) {
            fVar31 = fVar30;
          }
          uVar11 = *puStack_128 << 0xd ^ *puStack_128;
          uVar11 = uVar11 >> 0x11 ^ uVar11;
          uVar11 = uVar11 << 5 ^ uVar11;
          *puStack_128 = uVar11;
          if ((float)(uVar11 & 0xffffff) / fVar28 < fVar31) {
            iVar23 = *(int *)(param_1 + 0x1b4 + lVar9);
            uVar22 = 5;
            goto LAB_141835785;
          }
          if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
            uStack_150 = 1;
            uStack_158 = 0;
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = (uint *)&UNK_14592f1f8;
            uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            (*pcVar5)();
            return;
          }
          if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
            uStack_150 = 1;
            uStack_158 = 0;
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = (uint *)&UNK_14592f1f8;
            uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            (*pcVar5)();
            return;
          }
          *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) =
               (*(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) -
               *(float *)(param_1 + 0x1b0 + lVar9)) * fVar32 + *(float *)(param_1 + 0x1b0 + lVar9);
          *pcVar24 = '\x01';
        }
        fVar31 = _DAT_145e77318;
        if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
          uStack_150 = 1;
          uStack_158 = 0;
          puStack_160 = &UNK_14592c57b;
          puStack_168 = &UNK_14592f2a0;
          puStack_170 = (uint *)&UNK_14592f1f8;
          uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
          FUN_144d5cf00();
          pcVar5 = (code *)swi(3);
          (*pcVar5)();
          return;
        }
        if (((*(float *)(param_1 + 0x1b8 + lVar9) <
              *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4)) ||
            (*(int *)(param_1 + 0x1bc + lVar9) < 0)) ||
           (uVar11 = *puStack_128 << 0xd ^ *puStack_128, uVar11 = uVar11 >> 0x11 ^ uVar11,
           uVar11 = uVar11 << 5 ^ uVar11, *puStack_128 = uVar11,
           fVar31 <= (float)(uVar11 & 0xffffff) / fVar28)) {
          fVar31 = _DAT_14593ca68;
          if (((*(float *)(param_1 + 0x204 + lVar9) <= 0.0) ||
              (fVar35 <= (fVar34 - *(float *)(param_1 + 0x204 + lVar9)) * _DAT_145dcb69c)) ||
             ((*(int *)(param_1 + 0x208 + lVar9) < 0 ||
              (uVar11 = *puStack_128 << 0xd ^ *puStack_128, uVar11 = uVar11 >> 0x11 ^ uVar11,
              uVar11 = uVar11 << 5 ^ uVar11, *puStack_128 = uVar11,
              fVar31 <= (float)(uVar11 & 0xffffff) / fVar28)))) {
            if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
              uStack_150 = 1;
              uStack_158 = 0;
              puStack_160 = &UNK_14592c57b;
              puStack_168 = &UNK_14592f2a0;
              puStack_170 = (uint *)&UNK_14592f1f8;
              uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              (*pcVar5)();
              return;
            }
            if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd1f0)) == '\0') {
              lStack_118 = 0;
LAB_141835ca8:
              cStack_148 = '\0';
              fVar35 = *(float *)(lStack_138 + 0x1c0 + param_1);
            }
            else {
              if (*(uint *)(param_1 + 0xd1f8) <= uVar15) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              lStack_118 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd200) + uVar16) * 0xd0 +
                           0x178 + param_1;
              if ((lStack_118 == 0) || (*(float *)(lStack_118 + 0x4c) <= 0.0)) goto LAB_141835ca8;
              cStack_148 = '\x01';
              fVar35 = *(float *)(lStack_138 + 0x1c0 + param_1);
              if (*(float *)(lStack_118 + 0x48) <= fVar35) {
                fVar35 = *(float *)(lStack_118 + 0x48);
              }
            }
            if ((0.0 < *(float *)(lStack_138 + 0x1c4 + param_1)) || (cStack_148 != '\0')) {
              piVar27 = aiStack_108;
              piVar17 = (int *)&UNK_14619ac04;
              uVar15 = 0;
              iVar23 = 0;
              do {
                iVar25 = *piVar17 + iStack_140;
                iVar26 = iStack_13c + piVar17[1];
                iVar21 = piVar17[-1] + iStack_144;
                if (((((-1 < iVar21) && (-1 < iVar25)) && (-1 < iVar26)) &&
                    ((iVar21 < *(int *)(param_1 + 0x150) && (iVar25 < *(int *)(param_1 + 0x154)))))
                   && (iVar26 < *(int *)(param_1 + 0x158))) {
                  uVar11 = (iVar26 + *(int *)(param_1 + 0x158) * iVar25) * *(int *)(param_1 + 0x150)
                           + iVar21;
                  uVar16 = (ulonglong)uVar11;
                  if (*(uint *)(param_1 + 0xd1b8) <= uVar11) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar11);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if (0.0 < *(float *)((ulonglong)
                                       *(byte *)(uVar16 + *(longlong *)(param_1 + 0xd1c0)) * 0xd0 +
                                       0x1dc + param_1)) {
                    if (*(uint *)(param_1 + 0xd1b8) <= uVar11) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    if (*(char *)((ulonglong)*(byte *)(uVar16 + *(longlong *)(param_1 + 0xd1c0)) *
                                  0xd0 + 0x180 + param_1) == '\x03') {
                      uVar15 = uVar15 + 1;
                      *piVar27 = iVar23;
                      piVar27 = piVar27 + 1;
                    }
                  }
                }
                iVar23 = iVar23 + 1;
                piVar17 = piVar17 + 3;
              } while (iVar23 < 6);
              uVar16 = (ulonglong)uStack_120;
              if (*(uint *)(param_1 + 0xd228) <= uStack_120) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd228);
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uStack_120);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              if ((*(byte *)(uVar16 + *(longlong *)(param_1 + 0xd230)) & 1) == 0) {
                if (*(uint *)(param_1 + 0xd1d8) <= uStack_120) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if ((fVar35 <= *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4)) &&
                   (0 < (int)uVar15)) {
                  if (*(uint *)(param_1 + 0xd228) <= uStack_120) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd228);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  pbVar3 = (byte *)(uVar16 + *(longlong *)(param_1 + 0xd230));
                  *pbVar3 = *pbVar3 | 1;
                  if (*(uint *)(param_1 + 0xd238) <= uStack_120) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd238);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd240)) = 0x10;
                  if (cStack_148 == '\0') {
                    fVar35 = 0.0;
                  }
                  else {
                    fVar35 = _DAT_14593ca6c;
                  }
                  fVar31 = *(float *)(lStack_138 + 0x1c4 + param_1);
                  if (fVar31 <= fVar35) {
                    fVar31 = fVar35;
                  }
                  uVar15 = *puStack_128 << 0xd ^ *puStack_128;
                  uVar15 = uVar15 >> 0x11 ^ uVar15;
                  fVar31 = fVar31 * _DAT_145dd42f0;
                  uVar15 = uVar15 << 5 ^ uVar15;
                  *puStack_128 = uVar15;
                  fVar35 = (((float)(uVar15 & 0xffffff) / fVar28) * fVar32 + _DAT_145e776b0) *
                           fVar31 + fVar34;
                  if (_DAT_145e72bdc <= fVar35) {
                    fVar35 = _DAT_145e72bdc;
                  }
                  if (*(uint *)(param_1 + 0xd218) <= uStack_120) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd218);
                    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  *(short *)(*(longlong *)(param_1 + 0xd220) + uVar16 * 2) = (short)(int)fVar35;
                  *pcStack_130 = '\x01';
                }
              }
              else if (uVar15 == 0) {
                if (*(uint *)(param_1 + 0xd228) <= uStack_120) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd228);
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                pbVar3 = (byte *)(uVar16 + *(longlong *)(param_1 + 0xd230));
                *pbVar3 = *pbVar3 & 0xfe;
                if (*(uint *)(param_1 + 0xd238) <= uStack_120) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd238);
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd240)) = 8;
                *pcStack_130 = '\x01';
              }
              else {
                if (cStack_148 == '\0') {
                  fVar35 = 0.0;
                }
                else {
                  fVar35 = *(float *)(lStack_118 + 0x50);
                }
                fVar30 = *(float *)(lStack_138 + 0x1c8 + param_1);
                if (fVar30 <= fVar35) {
                  fVar30 = fVar35;
                }
                if (*(uint *)(param_1 + 0xd1d8) <= uStack_120) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                fVar35 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4);
                if (fVar35 <= fVar30) {
                  fVar35 = fVar30;
                }
                if (*(uint *)(param_1 + 0xd1d8) <= uStack_120) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) = fVar35;
                *pcStack_130 = '\x01';
                if ((cStack_148 != '\0') &&
                   (uVar11 = *puStack_128 << 0xd ^ *puStack_128, uVar11 = uVar11 >> 0x11 ^ uVar11,
                   uVar11 = uVar11 << 5 ^ uVar11, *puStack_128 = uVar11,
                   (float)(uVar11 & 0xffffff) / fVar28 < fVar31)) {
                  if (*(uint *)(param_1 + 0xd1e8) <= uStack_120) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  iVar23 = *(byte *)(*(longlong *)(param_1 + 0xd1f0) + uVar16) - 8;
                  uVar18 = 0;
                  if (0 < iVar23) {
                    uVar18 = (char)iVar23;
                  }
                  if (*(uint *)(param_1 + 0xd1e8) <= uStack_120) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd1f0)) = uVar18;
                }
                fVar35 = _DAT_145e72bbc;
                iVar23 = *(int *)(lStack_138 + 0x1d0 + param_1);
                if (iVar23 < 0) {
                  if (cStack_148 == '\0') {
                    iVar23 = -1;
                  }
                  else {
                    iVar23 = *(int *)(lStack_118 + 0x58);
                  }
                }
                iVar25 = *(int *)(lStack_138 + 0x1d4 + param_1);
                if (iVar25 < 0) {
                  if (cStack_148 == '\0') {
                    iVar25 = -1;
                  }
                  else {
                    iVar25 = *(int *)(lStack_118 + 0x5c);
                  }
                }
                uVar11 = *puStack_128 << 0xd ^ *puStack_128;
                uVar11 = uVar11 >> 0x11 ^ uVar11;
                uVar11 = uVar11 << 5 ^ uVar11;
                *puStack_128 = uVar11;
                if ((float)(uVar11 & 0xffffff) / fVar28 < fVar35) {
                  uVar11 = uVar11 << 0xd ^ uVar11;
                  uVar11 = uVar11 >> 0x11 ^ uVar11;
                  uVar11 = uVar11 << 5 ^ uVar11;
                  *puStack_128 = uVar11;
                  lVar9 = (longlong)aiStack_108[(ulonglong)uVar11 % (ulonglong)uVar15];
                  uVar15 = ((*(int *)(&UNK_14619ac04 + lVar9 * 0xc) + iStack_140) *
                            *(int *)(param_1 + 0x158) + *(int *)(&UNK_14619ac08 + lVar9 * 0xc) +
                           iStack_13c) * *(int *)(param_1 + 0x150) +
                           *(int *)(&UNK_14619ac00 + lVar9 * 0xc) + iStack_144;
                  uVar14 = (ulonglong)uVar15;
                  if (*(uint *)(param_1 + 0xd1b8) <= uVar15) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if (*(char *)(uVar14 + *(longlong *)(param_1 + 0xd1c0)) == '\0') {
                    if ((iVar25 < 0) ||
                       ((-1 < iVar23 &&
                        (uVar11 = *puStack_128 << 0xd ^ *puStack_128,
                        uVar11 = uVar11 >> 0x11 ^ uVar11, uVar11 = uVar11 << 5 ^ uVar11,
                        *puStack_128 = uVar11,
                        *(float *)(lStack_138 + 0x1d8 + param_1) <=
                        (float)(uVar11 & 0xffffff) / fVar28)))) {
                      if (iVar23 < 0) goto LAB_141836a96;
                      uStack_178 = CONCAT71(uStack_178._1_7_,1);
                      FUN_1418317e0(param_1,uVar15,iVar23,&UNK_14619ac07);
                    }
                    else {
                      uStack_178 = CONCAT71(uStack_178._1_7_,1);
                      FUN_1418317e0(param_1,uVar15,iVar25,&UNK_14619ac07);
                      fVar30 = fVar30 * _DAT_145d9473c;
                    }
                    if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
                      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    fVar35 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar14 * 4);
                    if (fVar35 <= fVar30) {
                      fVar35 = fVar30;
                    }
                    if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
                      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar14 * 4) = fVar35;
                  }
                }
LAB_141836a96:
                uVar15 = *(uint *)(param_1 + 0xd218);
                if (uVar15 <= uVar13) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)uVar15;
                  FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if (*(short *)(*(longlong *)(param_1 + 0xd220) + uVar16 * 2) != 0) {
                  if (uVar15 <= uVar13) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)uVar15;
                    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  psVar2 = (short *)(*(longlong *)(param_1 + 0xd220) + uVar16 * 2);
                  *psVar2 = *psVar2 + -1;
                }
                if (*(uint *)(param_1 + 0xd218) <= uVar13) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd218);
                  FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if (*(short *)(*(longlong *)(param_1 + 0xd220) + uVar16 * 2) == 0) {
                  if (*(uint *)(param_1 + 0xd228) <= uVar13) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd228);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  pbVar3 = (byte *)(*(longlong *)(param_1 + 0xd230) + uVar16);
                  *pbVar3 = *pbVar3 & 0xfe;
                  if (*(float *)(lStack_138 + 0x1c4 + param_1) <= 0.0) {
                    if (*(uint *)(param_1 + 0xd1e8) <= uVar13) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd1f0)) = 0;
                    if (*(uint *)(param_1 + 0xd1f8) <= uVar13) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd200)) = 0;
                    if (*(uint *)(param_1 + 0xd238) <= uVar13) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd238);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd240)) = 7;
                  }
                  else {
                    uStack_178 = CONCAT71(uStack_178._1_7_,1);
                    FUN_1418317e0(param_1,uVar13,*(undefined4 *)(lStack_138 + 0x1cc + param_1),7);
                  }
                  goto LAB_141838162;
                }
              }
            }
            uVar15 = (uint)uVar16;
            if ((*(float *)(lStack_138 + 0x1e8 + param_1) <= 0.0) &&
               (*(float *)(lStack_138 + 0x20c + param_1) == 0.0)) goto LAB_1418370db;
            uVar13 = *puVar6 << 0xd ^ *puVar6;
            uVar13 = uVar13 >> 0x11 ^ uVar13;
            uVar13 = uVar13 << 5 ^ uVar13;
            *puVar6 = uVar13;
            fVar35 = _DAT_145e77318;
            lVar9 = (longlong)(int)(uVar13 % 6);
            uStack_120 = *(int *)(&UNK_14619ac00 + lVar9 * 0xc) + iStack_144;
            iVar23 = *(int *)(&UNK_14619ac04 + lVar9 * 0xc) + iStack_140;
            iVar25 = *(int *)(&UNK_14619ac08 + lVar9 * 0xc) + iStack_13c;
            if (((-1 < (int)uStack_120) &&
                (((-1 < iVar23 && (-1 < iVar25)) && ((int)uStack_120 < *(int *)(param_1 + 0x150)))))
               && ((iVar23 < *(int *)(param_1 + 0x154) && (iVar25 < *(int *)(param_1 + 0x158))))) {
              uVar13 = (*(int *)(param_1 + 0x158) * iVar23 + iVar25) * *(int *)(param_1 + 0x150) +
                       uStack_120;
              uVar14 = (ulonglong)uVar13;
              if (*(uint *)(param_1 + 0xd1b8) <= uVar13) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar13);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              lVar9 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar14) * 0xd0 +
                      param_1;
              if (*(uint *)(param_1 + 0xd1b8) <= uVar13) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              if (*(char *)(uVar14 + *(longlong *)(param_1 + 0xd1c0)) == '\0') {
LAB_1418370db:
                fVar35 = _DAT_145e77318;
              }
              else {
                if (*(uint *)(param_1 + 0xd1b8) <= uVar13) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if (*(uint *)(param_1 + 0xd1b8) <= uVar15) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if ((*(char *)(uVar14 + *(longlong *)(param_1 + 0xd1c0)) ==
                     *(char *)(uVar16 + *(longlong *)(param_1 + 0xd1c0))) ||
                   (*(char *)(lVar9 + 0x180) == '\x03')) goto LAB_1418370db;
                fVar31 = *(float *)(lStack_138 + 0x1e8 + param_1);
                cVar7 = '\t';
                cStack_148 = '\t';
                fVar30 = 0.0;
                if (*(float *)(lVar9 + 0x1ec) <= fVar31 && fVar31 != *(float *)(lVar9 + 0x1ec)) {
                  fVar30 = (fVar31 - *(float *)(lVar9 + 0x1ec)) + 0.0;
                }
                if (*(float *)(lStack_138 + 0x20c + param_1) * *(float *)(lVar9 + 0x20c) < 0.0) {
                  fVar31 = *(float *)(lStack_138 + 0x20c + param_1) * *(float *)(lVar9 + 0x20c);
                  if (fVar31 != 0.0) {
                    fVar29 = (float)((uint)fVar31 & uVar19);
                  }
                  cVar7 = '\n';
                  cStack_148 = '\n';
                  fVar30 = fVar30 + fVar29 * _DAT_1459560e8;
                }
                if (fVar30 <= 0.0) goto LAB_1418370db;
                uVar19 = *puStack_128 << 0xd ^ *puStack_128;
                uVar19 = uVar19 >> 0x11 ^ uVar19;
                uVar19 = uVar19 << 5 ^ uVar19;
                *puStack_128 = uVar19;
                if ((float)(uVar19 & 0xffffff) / fVar28 < fVar30 * fVar32) {
                  fVar29 = *(float *)(lVar9 + 0x200);
                  if (*(float *)(lVar9 + 0x200) <= fVar35) {
                    fVar29 = fVar35;
                  }
                  uStack_178 = CONCAT71(uStack_178._1_7_,0x28);
                  iVar26 = (int)((fVar30 * _DAT_14619e42c) / fVar29);
                  if (iVar26 < 1) {
                    iVar26 = 1;
                  }
                  *pcStack_130 = '\x01';
                  FUN_141839410(param_1,uStack_120,iVar23,iVar25);
                  uVar19 = *(uint *)(param_1 + 0xd208);
                  if (uVar19 <= uVar13) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)uVar19;
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if (iVar26 < (int)(uint)*(byte *)(*(longlong *)(param_1 + 0xd210) + uVar14)) {
                    if (uVar19 <= uVar13) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)uVar19;
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    pcVar24 = (char *)(*(longlong *)(param_1 + 0xd210) + uVar14);
                    *pcVar24 = *pcVar24 - (char)iVar26;
                    if (*(uint *)(param_1 + 0xd238) <= uVar13) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd238);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar13);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    *(char *)(uVar14 + *(longlong *)(param_1 + 0xd240)) = cVar7;
                  }
                  else {
                    uStack_178 = CONCAT71(uStack_178._1_7_,1);
                    FUN_1418317e0(param_1,uVar13,*(undefined4 *)(lVar9 + 0x1f0),cVar7);
                  }
                  fVar29 = _DAT_14619e41c;
                  if (-1 < *(int *)(lStack_138 + 0x1f8 + param_1)) {
                    uVar19 = *puStack_128 << 0xd ^ *puStack_128;
                    uVar19 = uVar19 >> 0x11 ^ uVar19;
                    uVar19 = uVar19 << 5 ^ uVar19;
                    *puStack_128 = uVar19;
                    if ((float)(uVar19 & 0xffffff) / fVar28 < fVar29) {
                      iVar23 = 0;
                      do {
                        uVar19 = *puStack_128 << 0xd ^ *puStack_128;
                        uVar19 = uVar19 >> 0x11 ^ uVar19;
                        uVar19 = uVar19 << 5 ^ uVar19;
                        *puStack_128 = uVar19;
                        lVar9 = (longlong)(int)(uVar19 % 6);
                        iVar25 = iStack_140 + *(int *)(&UNK_14619ac04 + lVar9 * 0xc);
                        iVar26 = iStack_13c + *(int *)(&UNK_14619ac08 + lVar9 * 0xc);
                        iVar21 = *(int *)(&UNK_14619ac00 + lVar9 * 0xc) + iStack_144;
                        cVar7 = cStack_148;
                        if ((((-1 < iVar21) && (-1 < iVar25)) && (-1 < iVar26)) &&
                           (((iVar21 < *(int *)(param_1 + 0x150) &&
                             (iVar25 < *(int *)(param_1 + 0x154))) &&
                            (iVar26 < *(int *)(param_1 + 0x158))))) {
                          uVar19 = (iVar25 * *(int *)(param_1 + 0x158) + iVar26) *
                                   *(int *)(param_1 + 0x150) + iVar21;
                          if (*(uint *)(param_1 + 0xd1b8) <= uVar19) {
                            uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                            uStack_150 = 1;
                            uStack_158 = 0;
                            puStack_160 = &UNK_14592c57b;
                            puStack_168 = &UNK_14592f2a0;
                            puStack_170 = (uint *)&UNK_14592f1f8;
                            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,(ulonglong)uVar19);
                            FUN_144d5cf00();
                            pcVar5 = (code *)swi(3);
                            (*pcVar5)();
                            return;
                          }
                          if (*(char *)((ulonglong)uVar19 + *(longlong *)(param_1 + 0xd1c0)) == '\0'
                             ) {
                            uStack_178 = CONCAT71(uStack_178._1_7_,1);
                            FUN_1418317e0(param_1,(iVar26 + iVar25 * *(int *)(param_1 + 0x158)) *
                                                  *(int *)(param_1 + 0x150) + iVar21,
                                          *(undefined4 *)(lStack_138 + 0x1f8 + param_1),cStack_148);
                            break;
                          }
                        }
                        iVar23 = iVar23 + 1;
                      } while (iVar23 < 3);
                    }
                  }
                  bVar12 = 10;
                  if (cVar7 == '\n') {
                    bVar12 = 0x1e;
                  }
                  if (*(uint *)(param_1 + 0xd208) <= uVar15) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd208);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if (*(byte *)(*(longlong *)(param_1 + 0xd210) + uVar16) <= bVar12) {
                    uStack_178 = CONCAT71(uStack_178._1_7_,1);
                    iVar23 = *(int *)(lStack_138 + 500 + param_1);
                    if (iVar23 < 0) {
                      iVar23 = 0;
                    }
                    FUN_1418317e0(param_1,uVar16,iVar23,cVar7);
                    goto LAB_141838162;
                  }
                  if (*(uint *)(param_1 + 0xd208) <= uVar15) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd208);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  pcVar24 = (char *)(*(longlong *)(param_1 + 0xd210) + uVar16);
                  *pcVar24 = *pcVar24 - bVar12;
                }
              }
            }
            fVar32 = _DAT_14593704c;
            fVar29 = *(float *)(lStack_138 + 0x1fc + param_1);
            if (0.0 < fVar29) {
              uVar19 = *puStack_128 << 0xd ^ *puStack_128;
              uVar19 = uVar19 >> 0x11 ^ uVar19;
              uVar19 = uVar19 << 5 ^ uVar19;
              iVar26 = (int)(fVar29 * _DAT_14593704c);
              *puStack_128 = uVar19;
              fVar29 = _DAT_14619e40c;
              lVar9 = (longlong)(int)(uVar19 % 6);
              uStack_120 = *(int *)(&UNK_14619ac00 + lVar9 * 0xc) + iStack_144;
              iVar23 = *(int *)(&UNK_14619ac04 + lVar9 * 0xc) + iStack_140;
              iVar25 = *(int *)(&UNK_14619ac08 + lVar9 * 0xc) + iStack_13c;
              if (((-1 < (int)uStack_120) && (-1 < iVar23)) &&
                 ((-1 < iVar25 &&
                  ((((int)uStack_120 < *(int *)(param_1 + 0x150) &&
                    (iVar23 < *(int *)(param_1 + 0x154))) && (iVar25 < *(int *)(param_1 + 0x158)))))
                 )) {
                uVar19 = (iVar23 * *(int *)(param_1 + 0x158) + iVar25) * *(int *)(param_1 + 0x150) +
                         uStack_120;
                uVar14 = (ulonglong)uVar19;
                if (*(uint *)(param_1 + 0xd1b8) <= uVar19) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar19);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                lVar9 = (ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar14) * 0xd0;
                if (*(char *)(lVar9 + 0x180 + param_1) == '\x02') {
                  if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd1f0)) != '\0') {
                    if (*(uint *)(param_1 + 0xd1f8) <= uVar15) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    if (*(uint *)(param_1 + 0xd1b8) <= uVar19) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar14);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd200)) !=
                        *(char *)(uVar14 + *(longlong *)(param_1 + 0xd1c0))) goto LAB_141837641;
                  }
                  if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if ((0x5f < (int)(iVar26 - (uint)*(byte *)(*(longlong *)(param_1 + 0xd1f0) +
                                                            uVar16))) &&
                     (uVar13 = *puStack_128 << 0xd ^ *puStack_128, uVar13 = uVar13 >> 0x11 ^ uVar13,
                     uVar13 = uVar13 << 5 ^ uVar13, *puStack_128 = uVar13,
                     (float)(uVar13 & 0xffffff) / fVar28 < fVar29)) {
                    if (*(uint *)(param_1 + 0xd1b8) <= uVar19) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    if (*(uint *)(param_1 + 0xd1f8) <= uVar15) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd200)) =
                         *(undefined1 *)(uVar14 + *(longlong *)(param_1 + 0xd1c0));
                    if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    iVar23 = *(byte *)(*(longlong *)(param_1 + 0xd1f0) + uVar16) + 0xa0;
                    uVar18 = (char)iVar23;
                    if (iVar26 < iVar23) {
                      uVar18 = (char)iVar26;
                    }
                    if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd1f0)) = uVar18;
                    if (*(uint *)(param_1 + 0xd238) <= uVar15) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd238);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    uStack_178 = CONCAT71(uStack_178._1_7_,1);
                    *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd240)) = 0xb;
                    FUN_1418317e0(param_1,uVar14,0,0xb);
                    *pcStack_130 = '\x01';
                    goto LAB_141837c8d;
                  }
                }
LAB_141837641:
                if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if ((0x20 < *(byte *)(uVar16 + *(longlong *)(param_1 + 0xd1f0))) &&
                   (0.0 < *(float *)(lVar9 + 0x1fc + param_1))) {
                  if (*(uint *)(param_1 + 0xd1e8) <= uVar19) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if (*(char *)(uVar14 + *(longlong *)(param_1 + 0xd1f0)) != '\0') {
                    if (*(uint *)(param_1 + 0xd1f8) <= uVar15) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    if (*(uint *)(param_1 + 0xd1f8) <= uVar19) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar14);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    if (*(char *)(uVar14 + *(longlong *)(param_1 + 0xd200)) !=
                        *(char *)(uVar16 + *(longlong *)(param_1 + 0xd200))) goto LAB_141837c8d;
                  }
                  if (*(uint *)(param_1 + 0xd1e8) <= uVar19) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar14);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
                    uStack_150 = 1;
                    uStack_158 = 0;
                    puStack_160 = &UNK_14592c57b;
                    puStack_168 = &UNK_14592f2a0;
                    puStack_170 = (uint *)&UNK_14592f1f8;
                    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                    FUN_144d5cf00();
                    pcVar5 = (code *)swi(3);
                    (*pcVar5)();
                    return;
                  }
                  if ((*(byte *)(uVar14 + *(longlong *)(param_1 + 0xd1f0)) + 0x10 <
                       (uint)*(byte *)(*(longlong *)(param_1 + 0xd1f0) + uVar16)) &&
                     (uVar13 = *puStack_128 << 0xd ^ *puStack_128, uVar13 = uVar13 >> 0x11 ^ uVar13,
                     uVar13 = uVar13 << 5 ^ uVar13, *puStack_128 = uVar13,
                     (float)(uVar13 & 0xffffff) / fVar28 < fVar33)) {
                    if (*(uint *)(param_1 + 0xd1e8) <= uVar19) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar14);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    iVar26 = (int)(*(float *)(lVar9 + 0x1fc + param_1) * fVar32) -
                             (uint)*(byte *)(*(longlong *)(param_1 + 0xd1f0) + uVar14);
                    if (*(uint *)(param_1 + 0xd1e8) <= uVar19) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar14);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
                      uStack_150 = 1;
                      uStack_158 = 0;
                      puStack_160 = &UNK_14592c57b;
                      puStack_168 = &UNK_14592f2a0;
                      puStack_170 = (uint *)&UNK_14592f1f8;
                      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                      FUN_144d5cf00();
                      pcVar5 = (code *)swi(3);
                      (*pcVar5)();
                      return;
                    }
                    iVar21 = (int)((uint)*(byte *)(*(longlong *)(param_1 + 0xd1f0) + uVar16) -
                                  (uint)*(byte *)(uVar14 + *(longlong *)(param_1 + 0xd1f0))) / 2;
                    if (iVar21 < iVar26) {
                      iVar26 = iVar21;
                    }
                    if (0 < iVar26) {
                      if (*(uint *)(param_1 + 0xd1f8) <= uVar15) {
                        uStack_150 = 1;
                        uStack_158 = 0;
                        puStack_160 = &UNK_14592c57b;
                        puStack_168 = &UNK_14592f2a0;
                        puStack_170 = (uint *)&UNK_14592f1f8;
                        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                        FUN_144d5cf00();
                        pcVar5 = (code *)swi(3);
                        (*pcVar5)();
                        return;
                      }
                      if (*(uint *)(param_1 + 0xd1f8) <= uVar19) {
                        uStack_150 = 1;
                        uStack_158 = 0;
                        puStack_160 = &UNK_14592c57b;
                        puStack_168 = &UNK_14592f2a0;
                        puStack_170 = (uint *)&UNK_14592f1f8;
                        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1f8);
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar14);
                        FUN_144d5cf00();
                        pcVar5 = (code *)swi(3);
                        (*pcVar5)();
                        return;
                      }
                      *(undefined1 *)(uVar14 + *(longlong *)(param_1 + 0xd200)) =
                           *(undefined1 *)(uVar16 + *(longlong *)(param_1 + 0xd200));
                      if (*(uint *)(param_1 + 0xd1e8) <= uVar19) {
                        uStack_150 = 1;
                        uStack_158 = 0;
                        puStack_160 = &UNK_14592c57b;
                        puStack_168 = &UNK_14592f2a0;
                        puStack_170 = (uint *)&UNK_14592f1f8;
                        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19);
                        FUN_144d5cf00();
                        pcVar5 = (code *)swi(3);
                        (*pcVar5)();
                        return;
                      }
                      pcVar24 = (char *)(*(longlong *)(param_1 + 0xd1f0) + uVar14);
                      *pcVar24 = *pcVar24 + (char)iVar26;
                      if (*(uint *)(param_1 + 0xd1e8) <= uVar15) {
                        uStack_150 = 1;
                        uStack_158 = 0;
                        puStack_160 = &UNK_14592c57b;
                        puStack_168 = &UNK_14592f2a0;
                        puStack_170 = (uint *)&UNK_14592f1f8;
                        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1e8);
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                        FUN_144d5cf00();
                        pcVar5 = (code *)swi(3);
                        (*pcVar5)();
                        return;
                      }
                      pcVar24 = (char *)(*(longlong *)(param_1 + 0xd1f0) + uVar16);
                      *pcVar24 = *pcVar24 - (char)iVar26;
                      if (*(uint *)(param_1 + 0xd238) <= uVar19) {
                        uStack_150 = 1;
                        uStack_158 = 0;
                        puStack_160 = &UNK_14592c57b;
                        puStack_168 = &UNK_14592f2a0;
                        puStack_170 = (uint *)&UNK_14592f1f8;
                        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd238);
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar14);
                        FUN_144d5cf00();
                        pcVar5 = (code *)swi(3);
                        (*pcVar5)();
                        return;
                      }
                      uStack_178 = CONCAT71(uStack_178._1_7_,0x28);
                      *(undefined1 *)(uVar14 + *(longlong *)(param_1 + 0xd240)) = 0xb;
                      FUN_141839410(param_1,uStack_120,iVar23,iVar25);
                      *pcStack_130 = '\x01';
                    }
                  }
                }
              }
            }
LAB_141837c8d:
            pcVar24 = pcStack_130;
            if (0.0 < *(float *)(lStack_138 + 0x210 + param_1)) {
              uVar19 = *(uint *)(param_1 + 0xd218);
              if (uVar19 <= uVar15) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)uVar19;
                FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar16);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              if (*(short *)(*(longlong *)(param_1 + 0xd220) + uVar16 * 2) != 0) {
                if (uVar19 <= uVar15) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)uVar19;
                  FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                psVar2 = (short *)(*(longlong *)(param_1 + 0xd220) + uVar16 * 2);
                *psVar2 = *psVar2 + -1;
              }
              *pcStack_130 = '\x01';
              if (*(uint *)(param_1 + 0xd218) <= uVar15) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd218);
                FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar16);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              if (*(short *)(*(longlong *)(param_1 + 0xd220) + uVar16 * 2) == 0) {
                uStack_178 = CONCAT71(uStack_178._1_7_,1);
                FUN_1418317e0(param_1,uVar16,*(undefined4 *)(lStack_138 + 0x214 + param_1),0xd);
                goto LAB_141838162;
              }
            }
            if (*(uint *)(param_1 + 0xd248) <= uVar15) {
              uStack_150 = 1;
              uStack_158 = 0;
              puStack_160 = &UNK_14592c57b;
              puStack_168 = &UNK_14592f2a0;
              puStack_170 = (uint *)&UNK_14592f1f8;
              uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd248);
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              (*pcVar5)();
              return;
            }
            if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd250)) != '\0') {
              fVar33 = *(float *)(lStack_138 + 400 + param_1);
              if (fVar33 <= fVar35) {
                fVar33 = fVar35;
              }
              if (*(uint *)(param_1 + 0xd248) <= uVar15) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd248);
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              lVar9 = *(longlong *)(param_1 + 0xd250);
              fVar28 = (float)FUN_14182e460(param_1,uVar16);
              if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) =
                   ((float)*(byte *)(uVar16 + lVar9) * (fVar34 - fVar28) * _DAT_145dd42e8) / fVar33
                   + *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4);
              *pcVar24 = '\x01';
            }
            iVar26 = iStack_13c;
            iVar25 = iStack_140;
            iVar23 = iStack_144;
            if (*(uint *)(param_1 + 0xd1b8) <= uVar15) {
              uStack_150 = 1;
              uStack_158 = 0;
              puStack_160 = &UNK_14592c57b;
              puStack_168 = &UNK_14592f2a0;
              puStack_170 = (uint *)&UNK_14592f1f8;
              uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              (*pcVar5)();
              return;
            }
            if (*(char *)((ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar16) * 0xd0 +
                          0x180 + param_1) != '\0') {
              if (*(uint *)(param_1 + 0xd228) <= uVar15) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd228);
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              if ((*(byte *)(uVar16 + *(longlong *)(param_1 + 0xd230)) & 2) == 0) {
                puStack_170 = puStack_128;
                uStack_178 = CONCAT44(uStack_178._4_4_,uVar15);
                cVar7 = FUN_14182fdd0(param_1,iStack_144,iStack_140,iStack_13c);
                if (cVar7 != '\0') goto LAB_14183803f;
              }
            }
            cVar7 = *(char *)(lStack_138 + 0x180 + param_1);
            if ((cVar7 == '\0') || (cVar7 == '\x01')) {
              if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
                uStack_150 = 1;
                uStack_158 = 0;
                puStack_160 = &UNK_14592c57b;
                puStack_168 = &UNK_14592f2a0;
                puStack_170 = (uint *)&UNK_14592f1f8;
                uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16);
                FUN_144d5cf00();
                pcVar5 = (code *)swi(3);
                (*pcVar5)();
                return;
              }
              if (*(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) <
                  *(float *)(lStack_138 + 0x218 + param_1)) {
                if (*(uint *)(param_1 + 0xd228) <= uVar15) {
                  uStack_150 = 1;
                  uStack_158 = 0;
                  puStack_160 = &UNK_14592c57b;
                  puStack_168 = &UNK_14592f2a0;
                  puStack_170 = (uint *)&UNK_14592f1f8;
                  uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd228);
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16);
                  FUN_144d5cf00();
                  pcVar5 = (code *)swi(3);
                  (*pcVar5)();
                  return;
                }
                if ((*(byte *)(uVar16 + *(longlong *)(param_1 + 0xd230)) & 4) == 0)
                goto LAB_141838162;
              }
              uStack_178 = CONCAT44(uStack_178._4_4_,iVar26);
              FUN_141830a20(param_1,uVar16,iVar23,iVar25);
            }
            goto LAB_141838162;
          }
          iVar23 = *(int *)(param_1 + 0x208 + lVar9);
          uVar22 = 0x11;
        }
        else {
          iVar23 = *(int *)(param_1 + 0x1bc + lVar9);
          uVar22 = 6;
        }
      }
      else {
        iVar23 = *(int *)(param_1 + 0x1ac + lVar9);
        uVar22 = 4;
      }
    }
    else {
      uVar22 = 3;
    }
LAB_141835785:
    uStack_178 = CONCAT71(uStack_178._1_7_,1);
    FUN_1418317e0(param_1,uVar15,iVar23,uVar22);
    *pcVar24 = '\x01';
    goto LAB_141838162;
  }
  if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
    uStack_150 = 1;
    uStack_158 = 0;
    puStack_160 = &UNK_14592c57b;
    puStack_168 = &UNK_14592f2a0;
    puStack_170 = (uint *)&UNK_14592f1f8;
    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  fVar33 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) - *(float *)(param_1 + 0x16c);
  if (param_3 == *(int *)(param_1 + 0x154) + -1) {
    if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
      uStack_150 = 1;
      uStack_158 = 0;
      puStack_160 = &UNK_14592c57b;
      puStack_168 = &UNK_14592f2a0;
      puStack_170 = (uint *)&UNK_14592f1f8;
      uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
      FUN_144d5cf00();
      pcVar5 = (code *)swi(3);
      (*pcVar5)();
      return;
    }
    *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) = *(undefined4 *)(param_1 + 0x16c)
    ;
  }
  else {
    if (fVar33 == 0.0) {
      fVar28 = 0.0;
    }
    else {
      fVar28 = (float)((uint)fVar33 & uVar19);
    }
    if (_DAT_145d9473c < fVar28) {
      if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
        uStack_150 = 1;
        uStack_158 = 0;
        puStack_160 = &UNK_14592c57b;
        puStack_168 = &UNK_14592f2a0;
        puStack_170 = (uint *)&UNK_14592f1f8;
        uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
        FUN_144d5cf00();
        pcVar5 = (code *)swi(3);
        (*pcVar5)();
        return;
      }
      *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) =
           *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) - fVar33 * _DAT_145dd18c4;
      fVar28 = _DAT_14593ca70;
      if (*pcStack_130 == '\0') {
        if (fVar33 != 0.0) {
          fVar29 = (float)((uint)fVar33 & uVar19);
        }
        if (_DAT_145d9e398 < fVar29) goto LAB_141834d0c;
        cVar7 = '\0';
      }
      else {
LAB_141834d0c:
        cVar7 = '\x01';
      }
      *pcStack_130 = cVar7;
      if ((fVar28 < fVar33) && (param_3 + 1 < *(int *)(param_1 + 0x154))) {
        uVar19 = iStack_144 +
                 ((param_3 + 1) * *(int *)(param_1 + 0x158) + iStack_13c) *
                 *(int *)(param_1 + 0x150);
        uVar14 = (ulonglong)uVar19;
        if (*(uint *)(param_1 + 0xd1b8) <= uVar19) {
          uStack_150 = 1;
          uStack_158 = 0;
          puStack_160 = &UNK_14592c57b;
          puStack_168 = &UNK_14592f2a0;
          puStack_170 = (uint *)&UNK_14592f1f8;
          uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1b8);
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar19);
          FUN_144d5cf00();
          pcVar5 = (code *)swi(3);
          (*pcVar5)();
          return;
        }
        if (*(char *)(uVar14 + *(longlong *)(param_1 + 0xd1c0)) == '\0') {
          if (*(uint *)(param_1 + 0xd1d8) <= uVar19) {
            uStack_150 = 1;
            uStack_158 = 0;
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = (uint *)&UNK_14592f1f8;
            uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar14);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            (*pcVar5)();
            return;
          }
          if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
            uStack_150 = 1;
            uStack_158 = 0;
            puStack_160 = &UNK_14592c57b;
            puStack_168 = &UNK_14592f2a0;
            puStack_170 = (uint *)&UNK_14592f1f8;
            uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
            FUN_144d5cf00();
            pcVar5 = (code *)swi(3);
            (*pcVar5)();
            return;
          }
          fVar33 = *(float *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) - _DAT_14593ca6c;
          pfVar1 = (float *)(*(longlong *)(param_1 + 0xd1e0) + uVar14 * 4);
          if ((*pfVar1 <= fVar33 && fVar33 != *pfVar1) &&
             (uVar13 = *puStack_128 << 0xd ^ *puStack_128, uVar13 = uVar13 >> 0x11 ^ uVar13,
             uVar13 = uVar13 << 5 ^ uVar13, *puStack_128 = uVar13,
             (float)(uVar13 & 0xffffff) / _DAT_145eceaf4 < fVar34)) {
            if (*(uint *)(param_1 + 0xd1d8) <= uVar19) {
              uStack_150 = 1;
              uStack_158 = 0;
              puStack_160 = &UNK_14592c57b;
              puStack_168 = &UNK_14592f2a0;
              puStack_170 = (uint *)&UNK_14592f1f8;
              uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar19);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              (*pcVar5)();
              return;
            }
            lVar9 = *(longlong *)(param_1 + 0xd1e0);
            if (*(uint *)(param_1 + 0xd1d8) <= uVar15) {
              uStack_150 = 1;
              uStack_158 = 0;
              puStack_160 = &UNK_14592c57b;
              puStack_168 = &UNK_14592f2a0;
              puStack_170 = (uint *)&UNK_14592f1f8;
              uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd1d8);
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15);
              FUN_144d5cf00();
              pcVar5 = (code *)swi(3);
              (*pcVar5)();
              return;
            }
            uVar4 = *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4);
            *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + uVar16 * 4) =
                 *(undefined4 *)(lVar9 + uVar14 * 4);
            *(undefined4 *)(lVar9 + uVar14 * 4) = uVar4;
          }
        }
      }
    }
  }
  if (*(uint *)(param_1 + 0xd248) <= uVar15) {
    uStack_150 = 1;
    uStack_158 = 0;
    puStack_160 = &UNK_14592c57b;
    puStack_168 = &UNK_14592f2a0;
    puStack_170 = (uint *)&UNK_14592f1f8;
    uStack_178 = (ulonglong)*(uint *)(param_1 + 0xd248);
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15);
    FUN_144d5cf00();
    pcVar5 = (code *)swi(3);
    (*pcVar5)();
    return;
  }
  if (*(char *)(uVar16 + *(longlong *)(param_1 + 0xd250)) != '\0') {
    *pcStack_130 = '\x01';
  }
LAB_141838162:
  FUN_14588fce0(uStack_f0 ^ (ulonglong)auStack_198);
  return;
}


