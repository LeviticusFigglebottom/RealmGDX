
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

longlong *
FUN_14183baa0(longlong param_1,longlong *param_2,int param_3,float param_4,float *param_5)

{
  float fVar1;
  undefined8 uVar2;
  code *pcVar3;
  undefined1 auVar4 [12];
  undefined1 auVar5 [12];
  undefined1 auVar6 [12];
  undefined8 uVar7;
  undefined4 uVar8;
  undefined4 uVar9;
  undefined4 uVar10;
  char cVar11;
  longlong lVar12;
  longlong lVar13;
  longlong *plVar14;
  ulonglong uVar15;
  undefined8 *puVar16;
  uint uVar17;
  uint uVar18;
  uint uVar19;
  uint uVar20;
  int iVar21;
  uint uVar22;
  undefined8 *puVar23;
  int iVar24;
  undefined1 auVar25 [12];
  undefined1 auVar26 [16];
  undefined1 auVar27 [16];
  undefined1 auVar28 [16];
  float fVar29;
  float fVar30;
  float fVar31;
  float fVar32;
  float fVar33;
  float fVar34;
  float fVar35;
  float fVar36;
  float fVar37;
  float fVar38;
  float fVar39;
  float fVar40;
  float fVar41;
  float fVar42;
  int iStackX_18;
  ulonglong in_stack_fffffffffffffd98;
  undefined8 in_stack_fffffffffffffda0;
  int iStack_238;
  int iStack_234;
  undefined8 uStack_228;
  longlong lStack_220;
  undefined8 uStack_218;
  longlong lStack_210;
  undefined8 uStack_208;
  longlong lStack_200;
  undefined8 uStack_1f8;
  longlong lStack_1f0;
  undefined8 uStack_1e8;
  longlong lStack_1e0;
  undefined8 uStack_1d8;
  longlong lStack_1d0;
  undefined8 uStack_1c8;
  longlong lStack_1c0;
  undefined8 uStack_1b8;
  longlong lStack_1b0;
  undefined8 uStack_1a8;
  longlong lStack_1a0;
  undefined8 uStack_198;
  longlong lStack_190;
  undefined8 uStack_188;
  longlong lStack_180;
  undefined8 uStack_178;
  longlong lStack_170;
  float fStack_168;
  float fStack_164;
  float fStack_160;
  int iStack_15c;
  undefined1 auStack_158 [16];
  float fStack_148;
  float fStack_144;
  uint uStack_140;
  uint uStack_13c;
  int iStack_138;
  int iStack_134;
  int iStack_130;
  int iStack_12c;
  float fStack_128;
  float fStack_124;
  float fStack_120;
  float fStack_11c;
  float fStack_118;
  float fStack_114;
  float fStack_110;
  float fStack_10c;
  float fStack_108;
  float fStack_104;
  float fStack_100;
  float fStack_fc;
  float fStack_f8;
  undefined4 uStack_f4;
  undefined4 uStack_f0;
  undefined4 uStack_ec;
  
  uVar22 = (uint)((ulonglong)in_stack_fffffffffffffda0 >> 0x20);
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  *param_2 = 0;
  lVar12 = FUN_144d5e2b0(0x2e0,0);
  if (lVar12 != 0) {
    lVar13 = FUN_142fddd80(lVar12);
    lVar12 = 0;
    if (lVar13 == 0) goto code_r0x00014183bb24;
    cVar11 = FUN_144de8880(lVar13);
    lVar12 = lVar13;
    if (cVar11 != '\0') goto code_r0x00014183bb24;
  }
  lVar12 = 0;
code_r0x00014183bb24:
  FUN_144dde580(lVar12);
  plVar14 = (longlong *)*param_2;
  *param_2 = lVar12;
  if (((plVar14 != (longlong *)0x0) && (cVar11 = FUN_144de8da0(plVar14), cVar11 != '\0')) &&
     (cVar11 = FUN_144dde600(plVar14), cVar11 != '\0')) {
    (**(code **)(*plVar14 + 0x148))(plVar14,0);
    FUN_144d5e390(plVar14,0);
  }
  if ((param_3 < 0) ||
     (iVar21 = *(int *)(param_1 + 0xd32c), iVar21 * *(int *)(param_1 + 0xd330) <= param_3)) {
    FUN_144d5d2d0(&UNK_14619b618,&UNK_14619ae60,0x5ed,&UNK_14619b5a0,
                  in_stack_fffffffffffffd98 & 0xffffffffffffff00,(ulonglong)uVar22 << 0x20);
  }
  else {
    iVar24 = *(int *)(param_1 + 0xd328);
    uStack_1c8 = 0;
    lStack_1c0 = 0;
    iStack_238 = (param_3 / iVar21) * iVar24;
    iStackX_18 = (param_3 % iVar21) * iVar24;
    uStack_1b8 = 0;
    lStack_1b0 = 0;
    uStack_1a8 = 0;
    lStack_1a0 = 0;
    uStack_198 = 0;
    lStack_190 = 0;
    uStack_188 = 0;
    lStack_180 = 0;
    iStack_138 = *(int *)(param_1 + 0x150);
    if (iVar24 + iStackX_18 < *(int *)(param_1 + 0x150)) {
      iStack_138 = iVar24 + iStackX_18;
    }
    uStack_178 = 0;
    iVar21 = *(int *)(param_1 + 0x158);
    if (iVar24 + iStack_238 < *(int *)(param_1 + 0x158)) {
      iVar21 = iVar24 + iStack_238;
    }
    lStack_170 = 0;
    uStack_228 = 0;
    lStack_220 = 0;
    uStack_218 = 0;
    lStack_210 = 0;
    uStack_208 = 0;
    lStack_200 = 0;
    uStack_1f8 = 0;
    lStack_1f0 = 0;
    uStack_1e8 = 0;
    lStack_1e0 = 0;
    uStack_1d8 = 0;
    lStack_1d0 = 0;
    iStack_15c = 0;
    iStack_134 = iStackX_18;
    iStack_130 = iVar21;
    iStack_12c = iStack_238;
    if (0 < *(int *)(param_1 + 0x154)) {
      fVar38 = _DAT_145937014;
      iVar24 = iStack_138;
      do {
        iStack_234 = iStack_15c;
        if (iStack_238 < iVar21) {
          do {
            if (iStackX_18 < iVar24) {
              uStack_13c = iStack_238 * 0x4f9ffb7;
              uStack_140 = iStack_234 * 0x127409f;
              fStack_144 = (float)iStack_234 + fVar38;
              fStack_148 = (float)iStack_238 + fVar38;
              do {
                fVar32 = 0.0;
                fStack_f8 = 0.0;
                fStack_160 = 0.0;
                fStack_164 = 0.0;
                auStack_158._0_8_ = 2;
                fVar33 = fVar32;
                fVar35 = fVar32;
                fVar36 = fVar32;
                fVar34 = fVar32;
                fVar39 = fVar32;
                fVar40 = fVar32;
                fVar41 = fVar32;
                fVar42 = fVar32;
                do {
                  iVar21 = 0;
                  do {
                    iVar24 = 0;
                    do {
                      if (((-1 < iVar24 + iStackX_18) && (-1 < iStack_234)) &&
                         (-1 < iVar21 + iStack_238)) {
                        if ((iVar24 + iStackX_18 < *(int *)(param_1 + 0x150)) &&
                           (iStack_234 < *(int *)(param_1 + 0x154))) {
                          if (iVar21 + iStack_238 < *(int *)(param_1 + 0x158)) {
                            uVar22 = (iVar21 + *(int *)(param_1 + 0x158) * iStack_234 + iStack_238)
                                     * *(int *)(param_1 + 0x150) + iVar24 + iStackX_18;
                            uVar15 = (ulonglong)uVar22;
                            if (*(uint *)(param_1 + 0xd1b8) <= uVar22) {
                              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar15,
                                            *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,
                                            &UNK_14592f2a0,&UNK_14592c57b,0,1);
                              FUN_144d5cf00();
                              pcVar3 = (code *)swi(3);
                              plVar14 = (longlong *)(*pcVar3)();
                              return plVar14;
                            }
                            if (*(char *)(uVar15 + *(longlong *)(param_1 + 0xd1c0)) != '\0') {
                              if (*(uint *)(param_1 + 0xd1b8) <= uVar22) {
                                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar15,
                                              *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,
                                              &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                FUN_144d5cf00();
                                pcVar3 = (code *)swi(3);
                                plVar14 = (longlong *)(*pcVar3)();
                                return plVar14;
                              }
                              lVar12 = (ulonglong)
                                       *(byte *)(uVar15 + *(longlong *)(param_1 + 0xd1c0)) * 0xd0;
                              if (*(char *)(lVar12 + 0x180 + param_1) == '\x03') {
                                if (*(float *)(lVar12 + 0x210 + param_1) <= _DAT_145faaa40) {
                                  fVar31 = fVar38;
                                }
                                else {
                                  if (*(uint *)(param_1 + 0xd218) <= uVar22) {
                                    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xee,uVar15,
                                                  *(uint *)(param_1 + 0xd218),&UNK_14592f1f8,
                                                  &UNK_14592f2a0,&UNK_14592c57b,0,1);
                                    FUN_144d5cf00();
                                    pcVar3 = (code *)swi(3);
                                    plVar14 = (longlong *)(*pcVar3)();
                                    return plVar14;
                                  }
                                  fVar29 = ((float)*(ushort *)
                                                    (*(longlong *)(param_1 + 0xd220) + uVar15 * 2) /
                                           (*(float *)(lVar12 + 0x210 + param_1) * _DAT_145dd42f0))
                                           * _DAT_145ed20e0;
                                  fVar31 = _DAT_14619e40c;
                                  if (_DAT_14619e40c <= fVar29) {
                                    fVar31 = fVar38;
                                    if (fVar29 <= fVar38) {
                                      fVar31 = fVar29;
                                    }
                                  }
                                }
                                fVar29 = *(float *)(lVar12 + 0x238 + param_1);
                                fVar37 = *(float *)(lVar12 + 0x234 + param_1);
                                fVar1 = *(float *)(lVar12 + 0x230 + param_1);
                                fVar30 = *(float *)(lVar12 + 0x23c + param_1) * fVar31;
                                fVar31 = *(float *)(lVar12 + 0x240 + param_1) * fVar31;
                                if (*(int *)(lVar12 + 0x244 + param_1) == 1) {
                                  fVar33 = fVar33 + fVar30;
                                  fStack_f8 = fStack_f8 + fVar1;
                                  fStack_160 = fStack_160 + fVar37;
                                  fStack_164 = fStack_164 + fVar29;
                                  fVar35 = fVar35 + fVar31;
                                  fVar42 = fVar42 + _DAT_145937014;
                                  fVar38 = _DAT_145937014;
                                }
                                else {
                                  fVar39 = fVar39 + fVar1;
                                  fVar41 = fVar41 + fVar37;
                                  fVar40 = fVar40 + fVar29;
                                  fVar36 = fVar36 + fVar30;
                                  fVar34 = fVar34 + fVar31;
                                  fVar32 = fVar32 + fVar38;
                                }
                              }
                            }
                          }
                        }
                      }
                      iVar24 = iVar24 + 1;
                    } while (iVar24 < 2);
                    iVar21 = iVar21 + 1;
                    fStack_168 = fVar33;
                  } while (iVar21 < 2);
                  iStack_234 = iStack_234 + 1;
                  lVar12 = auStack_158._0_8_ + -1;
                  auStack_158._0_8_ = lVar12;
                } while (lVar12 != 0);
                uVar22 = iStackX_18 * 0x466f45d ^ uStack_140 ^ uStack_13c;
                fVar33 = (fStack_148 + param_5[2]) * param_4;
                fVar31 = (fStack_144 + param_5[1]) * param_4;
                uVar22 = (uVar22 >> 0xd ^ uVar22) * 0x5bd1e995;
                fVar29 = ((float)iStackX_18 + fVar38 + *param_5) * param_4;
                uVar22 = uVar22 >> 0xf ^ uVar22;
                if (_DAT_145faaa40 < fVar32) {
                  puVar23 = (undefined8 *)0x149289b60;
                  uVar20 = (uint)uStack_1c8;
                  fVar37 = (fVar36 / _DAT_145dd4194) * _DAT_145ed20e0;
                  fVar40 = fVar40 / fVar32;
                  fVar41 = fVar41 / fVar32;
                  fVar39 = fVar39 / fVar32;
                  fVar36 = fVar38;
                  if (fVar37 <= fVar38) {
                    fVar36 = fVar37;
                  }
                  fStack_124 = (float)(uVar22 & 0xff) / _DAT_14619e438 + fVar34 / fVar32;
                  fStack_128 = (fVar32 / _DAT_145dd4194 + fVar38) * param_4 * _DAT_145ed20e0;
                  uVar7 = CONCAT44(fStack_124,fStack_128);
                  fStack_118 = fVar39;
                  fStack_114 = fVar41;
                  fStack_110 = fVar40;
                  fStack_10c = fVar36;
                  while( true ) {
                    if ((uint)uStack_1c8 == uStack_1c8._4_4_) {
                      FUN_14055c1c0(&uStack_1c8,(uint)uStack_1c8 + 1);
                      uVar15 = uStack_1c8 & 0xffffffff;
                      *(ulonglong *)(lStack_1c0 + uVar15 * 0xc) = CONCAT44(fVar31,fVar29);
                      uStack_1c8 = CONCAT44(uStack_1c8._4_4_,(uint)uStack_1c8 + 1);
                      *(float *)(lStack_1c0 + 8 + uVar15 * 0xc) = fVar33;
                    }
                    else {
                      uVar15 = (ulonglong)(uint)uStack_1c8;
                      uStack_1c8 = CONCAT44(uStack_1c8._4_4_,(uint)uStack_1c8 + 1);
                      *(ulonglong *)(lStack_1c0 + uVar15 * 0xc) = CONCAT44(fVar31,fVar29);
                      *(float *)(lStack_1c0 + 8 + uVar15 * 0xc) = fVar33;
                    }
                    uVar15 = uStack_1b8 & 0xffffffff;
                    if ((int)uStack_1b8 == uStack_1b8._4_4_) {
                      FUN_14055c1c0(&uStack_1b8,(int)uStack_1b8 + 1);
                      uVar15 = uStack_1b8 & 0xffffffff;
                      uStack_1b8 = CONCAT44(uStack_1b8._4_4_,(int)uStack_1b8 + 1);
                      *(undefined4 *)(lStack_1b0 + uVar15 * 0xc) = 0;
                      *(undefined8 *)(lStack_1b0 + 4 + uVar15 * 0xc) = 0x3f800000;
                    }
                    else {
                      uStack_1b8 = CONCAT44(uStack_1b8._4_4_,(int)uStack_1b8 + 1);
                      *(undefined4 *)(lStack_1b0 + uVar15 * 0xc) = 0;
                      *(undefined8 *)(lStack_1b0 + 4 + uVar15 * 0xc) = 0x3f800000;
                    }
                    if ((int)uStack_1a8 == uStack_1a8._4_4_) {
                      FUN_14133f350(&uStack_1a8,(int)uStack_1a8 + 1);
                      uVar15 = uStack_1a8 & 0xffffffff;
                      uStack_1a8 = CONCAT44(uStack_1a8._4_4_,(int)uStack_1a8 + 1);
                      auStack_158._4_4_ = fVar41;
                      auStack_158._0_4_ = fVar39;
                      auStack_158._8_4_ = fVar40;
                      auStack_158._12_4_ = fVar36;
                      *(undefined1 (*) [16])(uVar15 * 0x10 + lStack_1a0) = auStack_158;
                    }
                    else {
                      puVar16 = (undefined8 *)((uStack_1a8 & 0xffffffff) * 0x10 + lStack_1a0);
                      uStack_1a8 = CONCAT44(uStack_1a8._4_4_,(int)uStack_1a8 + 1);
                      *puVar16 = CONCAT44(fVar41,fVar39);
                      puVar16[1] = CONCAT44(fVar36,fVar40);
                    }
                    uVar15 = uStack_198 & 0xffffffff;
                    uVar2 = *puVar23;
                    if ((int)uStack_198 == uStack_198._4_4_) {
                      FUN_14027e2f0(&uStack_198,(int)uStack_198 + 1);
                      uVar15 = uStack_198 & 0xffffffff;
                      uStack_198 = CONCAT44(uStack_198._4_4_,(int)uStack_198 + 1);
                      *(undefined8 *)(lStack_190 + uVar15 * 8) = uVar2;
                    }
                    else {
                      uStack_198 = CONCAT44(uStack_198._4_4_,(int)uStack_198 + 1);
                      *(undefined8 *)(lStack_190 + uVar15 * 8) = uVar2;
                    }
                    uVar15 = uStack_188 & 0xffffffff;
                    if ((int)uStack_188 == uStack_188._4_4_) {
                      FUN_14027e2f0(&uStack_188,(int)uStack_188 + 1);
                      uVar15 = uStack_188 & 0xffffffff;
                      uStack_188 = CONCAT44(uStack_188._4_4_,(int)uStack_188 + 1);
                      *(undefined8 *)(lStack_180 + uVar15 * 8) = uVar7;
                    }
                    else {
                      uStack_188 = CONCAT44(uStack_188._4_4_,(int)uStack_188 + 1);
                      *(undefined8 *)(lStack_180 + uVar15 * 8) = uVar7;
                    }
                    puVar23 = puVar23 + 1;
                    if (0x149289b7f < (longlong)puVar23) break;
                  }
                  uVar18 = (uint)uStack_178;
                  uVar19 = uStack_178._4_4_;
                  if ((uint)uStack_178 == uStack_178._4_4_) {
                    FUN_1401b2620(&uStack_178,(uint)uStack_178 + 1);
                    uVar18 = (uint)uStack_178;
                    uVar19 = uStack_178._4_4_;
                  }
                  iVar21 = uVar20 + 2;
                  uVar17 = uVar18 + 1;
                  uStack_178 = CONCAT44(uStack_178._4_4_,uVar17);
                  uVar15 = (ulonglong)uVar17;
                  *(uint *)(lStack_170 + (ulonglong)uVar18 * 4) = uVar20;
                  if (uVar17 == uVar19) {
                    FUN_1401b2620(&uStack_178,uVar18 + 2);
                    uVar15 = uStack_178 & 0xffffffff;
                    uVar18 = (uint)uStack_178 + 1;
                    uVar19 = uStack_178._4_4_;
                  }
                  else {
                    uVar18 = uVar18 + 2;
                  }
                  *(int *)(lStack_170 + uVar15 * 4) = iVar21;
                  if (uVar18 == uVar19) {
                    uStack_178._0_4_ = uVar18;
                    FUN_1401b2620(&uStack_178,uVar18 + 1);
                    uVar18 = (uint)uStack_178;
                    uVar19 = uStack_178._4_4_;
                  }
                  uStack_178._0_4_ = uVar18 + 1;
                  *(uint *)(lStack_170 + (ulonglong)uVar18 * 4) = uVar20 + 1;
                  if ((uint)uStack_178 == uVar19) {
                    FUN_1401b2620(&uStack_178,uVar18 + 2);
                    uVar18 = (uint)uStack_178 + 1;
                    uVar19 = uStack_178._4_4_;
                  }
                  else {
                    uVar18 = uVar18 + 2;
                  }
                  *(uint *)(lStack_170 + (ulonglong)(uint)uStack_178 * 4) = uVar20;
                  if (uVar18 == uVar19) {
                    uStack_178._0_4_ = uVar18;
                    FUN_1401b2620(&uStack_178,uVar18 + 1);
                    uVar18 = (uint)uStack_178;
                    uVar19 = uStack_178._4_4_;
                  }
                  uVar17 = uVar18 + 1;
                  *(uint *)(lStack_170 + (ulonglong)uVar18 * 4) = uVar20 + 3;
                  uStack_178 = CONCAT44(uStack_178._4_4_,uVar17);
                  if (uVar17 == uVar19) {
                    FUN_1401b2620(&uStack_178,uVar18 + 2);
                    uVar15 = uStack_178 & 0xffffffff;
                    uStack_178 = CONCAT44(uStack_178._4_4_,(uint)uStack_178 + 1);
                    *(int *)(lStack_170 + uVar15 * 4) = iVar21;
                  }
                  else {
                    uStack_178 = CONCAT44(uStack_178._4_4_,uVar18 + 2);
                    *(int *)(lStack_170 + (ulonglong)uVar17 * 4) = iVar21;
                  }
                }
                uVar10 = uStack_ec;
                uVar9 = uStack_f0;
                uVar8 = uStack_f4;
                if (_DAT_145faaa40 < fVar42) {
                  puVar23 = (undefined8 *)0x149289b60;
                  iVar21 = (int)uStack_228;
                  fVar34 = (fStack_168 / _DAT_145dd4194) * _DAT_14593ca6c;
                  fVar40 = fStack_164 / fVar42;
                  fVar41 = fStack_160 / fVar42;
                  fVar39 = fStack_f8 / fVar42;
                  fVar36 = fVar38;
                  if (fVar34 <= fVar38) {
                    fVar36 = fVar34;
                  }
                  fStack_11c = (float)(uVar22 & 0xff) / _DAT_14619e438 + fVar35 / fVar42;
                  fStack_120 = (fVar42 / _DAT_145dd4194 + _DAT_145e72bc4) * param_4 * _DAT_1459560e8
                  ;
                  uVar7 = CONCAT44(fStack_11c,fStack_120);
                  fStack_108 = fVar39;
                  fStack_104 = fVar41;
                  fStack_100 = fVar40;
                  fStack_fc = fVar36;
                  do {
                    uVar15 = uStack_228 & 0xffffffff;
                    if ((int)uStack_228 == uStack_228._4_4_) {
                      FUN_14055c1c0(&uStack_228,(int)uStack_228 + 1);
                      uVar15 = uStack_228 & 0xffffffff;
                      *(ulonglong *)(lStack_220 + uVar15 * 0xc) = CONCAT44(fVar31,fVar29);
                      uStack_228 = CONCAT44(uStack_228._4_4_,(int)uStack_228 + 1);
                      *(float *)(lStack_220 + 8 + uVar15 * 0xc) = fVar33;
                    }
                    else {
                      uStack_228 = CONCAT44(uStack_228._4_4_,(int)uStack_228 + 1);
                      *(ulonglong *)(lStack_220 + uVar15 * 0xc) = CONCAT44(fVar31,fVar29);
                      *(float *)(lStack_220 + 8 + uVar15 * 0xc) = fVar33;
                    }
                    uVar15 = uStack_218 & 0xffffffff;
                    if ((int)uStack_218 == uStack_218._4_4_) {
                      FUN_14055c1c0(&uStack_218,(int)uStack_218 + 1);
                      uVar15 = uStack_218 & 0xffffffff;
                      uStack_218 = CONCAT44(uStack_218._4_4_,(int)uStack_218 + 1);
                      *(undefined4 *)(lStack_210 + uVar15 * 0xc) = 0;
                      *(undefined8 *)(lStack_210 + 4 + uVar15 * 0xc) = 0x3f800000;
                    }
                    else {
                      uStack_218 = CONCAT44(uStack_218._4_4_,(int)uStack_218 + 1);
                      *(undefined4 *)(lStack_210 + uVar15 * 0xc) = 0;
                      *(undefined8 *)(lStack_210 + 4 + uVar15 * 0xc) = 0x3f800000;
                    }
                    if ((int)uStack_208 == uStack_208._4_4_) {
                      FUN_14133f350(&uStack_208,(int)uStack_208 + 1);
                      auVar26._4_4_ = uVar8;
                      auVar26._0_4_ = fVar39;
                      auVar26._8_4_ = uVar9;
                      auVar26._12_4_ = uVar10;
                      auVar4._4_8_ = auVar26._8_8_;
                      auVar4._0_4_ = fVar39;
                      auVar27._0_8_ = auVar4._0_8_ << 0x20;
                      auVar27._8_4_ = uVar9;
                      auVar27._12_4_ = uVar10;
                      uVar15 = uStack_208 & 0xffffffff;
                      auVar5._4_8_ = auVar27._8_8_;
                      auVar5._0_4_ = fVar39;
                      auVar28._0_8_ = auVar5._0_8_ << 0x20;
                      auVar28._8_4_ = fVar41;
                      auVar28._12_4_ = uVar10;
                      uStack_208 = CONCAT44(uStack_208._4_4_,(int)uStack_208 + 1);
                      auVar6._4_8_ = auVar28._8_8_;
                      auVar6._0_4_ = fVar39;
                      auVar25._0_8_ = auVar6._0_8_ << 0x20;
                      auVar25._8_4_ = fVar41;
                      auStack_158._0_8_ = auVar25._4_8_;
                      auStack_158._8_4_ = fVar40;
                      auStack_158._12_4_ = fVar36;
                      *(undefined1 (*) [16])(uVar15 * 0x10 + lStack_200) = auStack_158;
                    }
                    else {
                      puVar16 = (undefined8 *)((uStack_208 & 0xffffffff) * 0x10 + lStack_200);
                      uStack_208 = CONCAT44(uStack_208._4_4_,(int)uStack_208 + 1);
                      *puVar16 = CONCAT44(fVar41,fVar39);
                      puVar16[1] = CONCAT44(fVar36,fVar40);
                    }
                    uVar15 = uStack_1f8 & 0xffffffff;
                    uVar2 = *puVar23;
                    if ((int)uStack_1f8 == uStack_1f8._4_4_) {
                      FUN_14027e2f0(&uStack_1f8,(int)uStack_1f8 + 1);
                      uVar15 = uStack_1f8 & 0xffffffff;
                      uStack_1f8 = CONCAT44(uStack_1f8._4_4_,(int)uStack_1f8 + 1);
                      *(undefined8 *)(lStack_1f0 + uVar15 * 8) = uVar2;
                    }
                    else {
                      uStack_1f8 = CONCAT44(uStack_1f8._4_4_,(int)uStack_1f8 + 1);
                      *(undefined8 *)(lStack_1f0 + uVar15 * 8) = uVar2;
                    }
                    uVar15 = uStack_1e8 & 0xffffffff;
                    if ((int)uStack_1e8 == uStack_1e8._4_4_) {
                      FUN_14027e2f0(&uStack_1e8,(int)uStack_1e8 + 1);
                      uVar15 = uStack_1e8 & 0xffffffff;
                      uStack_1e8 = CONCAT44(uStack_1e8._4_4_,(int)uStack_1e8 + 1);
                      *(undefined8 *)(lStack_1e0 + uVar15 * 8) = uVar7;
                    }
                    else {
                      uStack_1e8 = CONCAT44(uStack_1e8._4_4_,(int)uStack_1e8 + 1);
                      *(undefined8 *)(lStack_1e0 + uVar15 * 8) = uVar7;
                    }
                    puVar23 = puVar23 + 1;
                  } while ((longlong)puVar23 < 0x149289b80);
                  uVar22 = (uint)uStack_1d8;
                  uVar20 = uStack_1d8._4_4_;
                  if ((uint)uStack_1d8 == uStack_1d8._4_4_) {
                    FUN_1401b2620(&uStack_1d8,(uint)uStack_1d8 + 1);
                    uVar22 = (uint)uStack_1d8;
                    uVar20 = uStack_1d8._4_4_;
                  }
                  iVar24 = iVar21 + 2;
                  uVar18 = uVar22 + 1;
                  uStack_1d8 = CONCAT44(uStack_1d8._4_4_,uVar18);
                  uVar15 = (ulonglong)uVar18;
                  *(int *)(lStack_1d0 + (ulonglong)uVar22 * 4) = iVar21;
                  if (uVar18 == uVar20) {
                    FUN_1401b2620(&uStack_1d8,uVar22 + 2);
                    uVar15 = uStack_1d8 & 0xffffffff;
                    uVar22 = (uint)uStack_1d8 + 1;
                    uVar20 = uStack_1d8._4_4_;
                  }
                  else {
                    uVar22 = uVar22 + 2;
                  }
                  *(int *)(lStack_1d0 + uVar15 * 4) = iVar24;
                  if (uVar22 == uVar20) {
                    uStack_1d8._0_4_ = uVar22;
                    FUN_1401b2620(&uStack_1d8,uVar22 + 1);
                    uVar22 = (uint)uStack_1d8;
                    uVar20 = uStack_1d8._4_4_;
                  }
                  uStack_1d8._0_4_ = uVar22 + 1;
                  *(int *)(lStack_1d0 + (ulonglong)uVar22 * 4) = iVar21 + 1;
                  if ((uint)uStack_1d8 == uVar20) {
                    FUN_1401b2620(&uStack_1d8,uVar22 + 2);
                    uVar22 = (uint)uStack_1d8 + 1;
                    uVar20 = uStack_1d8._4_4_;
                  }
                  else {
                    uVar22 = uVar22 + 2;
                  }
                  *(int *)(lStack_1d0 + (ulonglong)(uint)uStack_1d8 * 4) = iVar21;
                  if (uVar22 == uVar20) {
                    uStack_1d8._0_4_ = uVar22;
                    FUN_1401b2620(&uStack_1d8,uVar22 + 1);
                    uVar22 = (uint)uStack_1d8;
                    uVar20 = uStack_1d8._4_4_;
                  }
                  uVar18 = uVar22 + 1;
                  *(int *)(lStack_1d0 + (ulonglong)uVar22 * 4) = iVar21 + 3;
                  uStack_1d8 = CONCAT44(uStack_1d8._4_4_,uVar18);
                  if (uVar18 == uVar20) {
                    FUN_1401b2620(&uStack_1d8,uVar22 + 2);
                    uVar15 = uStack_1d8 & 0xffffffff;
                    uStack_1d8 = CONCAT44(uStack_1d8._4_4_,(uint)uStack_1d8 + 1);
                    *(int *)(lStack_1d0 + uVar15 * 4) = iVar24;
                  }
                  else {
                    uStack_1d8 = CONCAT44(uStack_1d8._4_4_,uVar22 + 2);
                    *(int *)(lStack_1d0 + (ulonglong)uVar18 * 4) = iVar24;
                  }
                }
                iStackX_18 = iStackX_18 + 2;
                iStack_234 = iStack_15c;
              } while (iStackX_18 < iStack_138);
              iStackX_18 = iStack_134;
              iVar21 = iStack_130;
              iVar24 = iStack_138;
            }
            iStack_238 = iStack_238 + 2;
          } while (iStack_238 < iVar21);
          iStack_238 = iStack_12c;
        }
        iStack_15c = iStack_234 + 2;
      } while (iStack_15c < *(int *)(param_1 + 0x154));
    }
    FUN_141839a40(&uStack_1c8,param_2,&UNK_145dca784);
    FUN_141839a40(&uStack_228,param_2,&UNK_145f437e8);
    FUN_14182ba40(&uStack_228);
    FUN_14182ba40(&uStack_1c8);
  }
  return param_2;
}


