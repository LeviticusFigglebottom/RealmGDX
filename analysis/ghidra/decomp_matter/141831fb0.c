
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141831fb0(longlong param_1,float param_2,undefined8 param_3,undefined8 param_4,
                  undefined1 param_5,undefined1 param_6,undefined1 param_7,undefined1 param_8,
                  undefined1 param_9,undefined1 param_10)

{
  byte *pbVar1;
  undefined4 *puVar2;
  undefined4 *puVar3;
  undefined8 uVar4;
  longlong lVar5;
  code *pcVar6;
  undefined4 uVar7;
  undefined4 uVar8;
  undefined4 uVar9;
  float fVar10;
  float fVar11;
  float fVar12;
  float fVar13;
  float fVar14;
  char cVar15;
  int iVar16;
  longlong lVar17;
  longlong *plVar18;
  float *pfVar19;
  ulonglong uVar20;
  longlong lVar21;
  uint uVar22;
  uint uVar23;
  uint *puVar24;
  uint uVar25;
  ulonglong uVar26;
  int iVar27;
  ulonglong uVar28;
  ulonglong uVar29;
  uint uVar30;
  int iVar31;
  uint uVar32;
  int iVar33;
  uint *puVar34;
  int iVar35;
  int iVar36;
  undefined1 uVar37;
  uint *puVar38;
  int *piVar39;
  ulonglong uVar40;
  float fVar41;
  float fVar42;
  float fVar43;
  undefined4 unaff_XMM6_Da;
  undefined4 unaff_XMM6_Db;
  undefined4 unaff_XMM6_Dc;
  undefined4 unaff_XMM6_Dd;
  undefined4 unaff_XMM7_Da;
  float fVar44;
  undefined4 unaff_XMM7_Db;
  undefined4 unaff_XMM7_Dc;
  undefined4 unaff_XMM7_Dd;
  float fVar45;
  undefined1 unaff_XMM8 [16];
  undefined4 unaff_XMM9_Da;
  undefined4 unaff_XMM9_Db;
  undefined4 unaff_XMM9_Dc;
  undefined4 unaff_XMM9_Dd;
  undefined4 unaff_XMM10_Da;
  undefined4 unaff_XMM10_Db;
  undefined4 unaff_XMM10_Dc;
  undefined4 unaff_XMM10_Dd;
  undefined4 unaff_XMM11_Da;
  undefined4 unaff_XMM11_Db;
  undefined4 unaff_XMM11_Dc;
  undefined4 unaff_XMM11_Dd;
  undefined4 unaff_XMM12_Da;
  undefined4 unaff_XMM12_Db;
  undefined4 unaff_XMM12_Dc;
  undefined4 unaff_XMM12_Dd;
  undefined4 unaff_XMM13_Da;
  undefined4 unaff_XMM13_Db;
  undefined4 unaff_XMM13_Dc;
  undefined4 unaff_XMM13_Dd;
  undefined4 unaff_XMM14_Da;
  undefined4 unaff_XMM14_Db;
  undefined4 unaff_XMM14_Dc;
  undefined4 unaff_XMM14_Dd;
  undefined4 unaff_XMM15_Da;
  undefined4 unaff_XMM15_Db;
  undefined4 unaff_XMM15_Dc;
  undefined4 unaff_XMM15_Dd;
  undefined8 uStackX_8;
  undefined1 uStack0000000000000034;
  undefined1 uStack000000000000003c;
  undefined8 uStack_1168;
  int iStack_1160;
  uint *puStack_1158;
  int aiStack_1150 [4];
  longlong lStack_1140;
  longlong lStack_1138;
  int aiStack_1130 [6];
  undefined1 auStack_1118 [12];
  undefined1 auStack_110c [12];
  undefined1 auStack_1100 [12];
  undefined1 auStack_10f4 [12];
  uint auStack_10e8 [4];
  uint auStack_10d8 [2];
  longlong alStack_10d0 [509];
  uint auStack_e8 [2];
  longlong alStack_e0 [22];
  undefined8 uStack_30;
  
  uStack_30 = 0x141831fda;
  lVar17 = FUN_14588fc80();
  lVar17 = -lVar17;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1118) = unaff_XMM13_Da;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x111c) = unaff_XMM13_Db;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1120) = unaff_XMM13_Dc;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1124) = unaff_XMM13_Dd;
  alStack_e0[1] = _DAT_1492dbf00 ^ (longlong)alStack_e0 + lVar17 + 0xb8;
  puVar34 = *(uint **)(param_1 + 0xd378);
  puVar24 = puVar34 + *(uint *)(param_1 + 0xd370);
  for (; puVar34 != puVar24; puVar34 = puVar34 + 1) {
    uVar32 = *puVar34;
    uVar40 = (ulonglong)uVar32;
    uVar22 = *(uint *)(param_1 + 0xd248);
    if (uVar22 <= uVar32) {
      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
      *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
      *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
      *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
      *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832077;
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar32);
      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183207c;
      FUN_144d5cf00();
      pcVar6 = (code *)swi(3);
      (*pcVar6)();
      return;
    }
    *(undefined1 *)(uVar40 + *(longlong *)(param_1 + 0xd250)) = 0;
    uVar22 = *(uint *)(param_1 + 0xd228);
    if (uVar22 <= uVar32) {
      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
      *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
      *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
      *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
      *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418320e2;
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar40);
      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418320e7;
      FUN_144d5cf00();
      pcVar6 = (code *)swi(3);
      (*pcVar6)();
      return;
    }
    pbVar1 = (byte *)(uVar40 + *(longlong *)(param_1 + 0xd230));
    *pbVar1 = *pbVar1 & 0xf7;
  }
  uVar29 = 0;
  *(undefined4 *)(param_1 + 0xd370) = 0;
  *(undefined8 *)(&param_7 + lVar17) = 0;
  *(undefined4 *)(param_1 + 0xd380) = 0;
  uVar40 = 0;
  *(undefined4 *)(&param_8 + lVar17) = 0;
  puStack_1158 = (uint *)0x0;
  *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832147;
  iVar16 = func_0x000145890af0(param_1 + 0xd298);
  if (iVar16 != 0) {
    *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833cac;
    FUN_145890e98(5);
    pcVar6 = (code *)swi(3);
    (*pcVar6)();
    return;
  }
  if (*(int *)(param_1 + 0xd2e4) == 0x7fffffff) {
    *(undefined4 *)(param_1 + 0xd2e4) = 0x7ffffffe;
    *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833ca1;
    FUN_145890e98(6);
    pcVar6 = (code *)swi(3);
    (*pcVar6)();
    return;
  }
  uVar32 = *(uint *)(param_1 + 0xd288);
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1128) = unaff_XMM12_Da;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x112c) = unaff_XMM12_Db;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1130) = unaff_XMM12_Dc;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1134) = unaff_XMM12_Dd;
  uVar30 = 0;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1108) = unaff_XMM14_Da;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x110c) = unaff_XMM14_Db;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1110) = unaff_XMM14_Dc;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1114) = unaff_XMM14_Dd;
  uVar28 = 0;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x10f8) = unaff_XMM15_Da;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x10fc) = unaff_XMM15_Db;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1100) = unaff_XMM15_Dc;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1104) = unaff_XMM15_Dd;
  *(undefined8 *)(&param_9 + lVar17) = 0xff;
  uVar22 = 0;
  uVar20 = uVar40;
  if (uVar32 != 0) {
    do {
      if (uVar32 <= (uint)uVar28) {
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
        *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
        *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
        *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
        *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar32;
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418321f7;
        FUN_144d5d680(&UNK_145fa2e18,&UNK_14592f2a8,0xf2,uVar28);
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418321fc;
        FUN_144d5cf00();
        pcVar6 = (code *)swi(3);
        (*pcVar6)();
        return;
      }
      uVar22 = *(uint *)(*(longlong *)(param_1 + 0xd290) + uVar28 * 4);
      uVar26 = (ulonglong)uVar22;
      uVar25 = *(uint *)(param_1 + 0xd1b8);
      if (uVar25 <= uVar22) {
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
        *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
        *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
        *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
        *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar25;
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832268;
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar26);
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183226d;
        FUN_144d5cf00();
        pcVar6 = (code *)swi(3);
        (*pcVar6)();
        return;
      }
      uVar20 = uVar40;
      if (0.0 < *(float *)((ulonglong)*(byte *)(uVar26 + *(longlong *)(param_1 + 0xd1c0)) * 0xd0 +
                           0x1e4 + param_1)) {
        if (uVar32 <= uVar30) {
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
          *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
          *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
          *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
          *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar32;
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418322f0;
          FUN_144d5d680(&UNK_145fa2e18,&UNK_14592f2a8,0xf2,uVar30);
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418322f5;
          FUN_144d5cf00();
          pcVar6 = (code *)swi(3);
          (*pcVar6)();
          return;
        }
        lVar21 = *(longlong *)(param_1 + 0xd290);
        uVar20 = (ulonglong)uVar30;
        uVar30 = uVar30 + 1;
        *(uint *)(&param_7 + lVar17) = uVar22;
        *(uint *)(lVar21 + uVar20 * 4) = uVar22;
        uVar32 = *(uint *)(param_1 + 0xd1b8);
        if (uVar32 <= uVar22) {
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
          *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
          *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
          *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
          *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar32;
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832362;
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar26);
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832367;
          FUN_144d5cf00();
          pcVar6 = (code *)swi(3);
          (*pcVar6)();
          return;
        }
        iVar16 = (int)*(float *)((ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar26) *
                                 0xd0 + 0x1e4 + param_1);
        if (iVar16 < 1) {
          iVar16 = 1;
        }
        else if (0xff < iVar16) {
          iVar16 = 0xff;
        }
        (&uStack000000000000003c)[lVar17] = (char)iVar16;
        uVar32 = (uint)uVar40;
        uVar25 = uVar32 + 1;
        uVar22 = (uint)uVar29;
        if (uVar32 == uVar22) {
          if (uVar22 < uVar25) {
            uVar22 = (uVar22 + 1 >> 1) + uVar22;
            if (uVar22 < 2) {
              uVar22 = 2;
            }
            uVar32 = uVar25;
            if (uVar25 <= uVar22) {
              uVar32 = uVar22;
            }
            uVar29 = (ulonglong)uVar32;
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418323dd;
            puStack_1158 = (uint *)FUN_144d5e4c0(puStack_1158,(ulonglong)uVar32 << 3);
            if (puStack_1158 == (uint *)0x0) {
              *(undefined4 *)((longlong)&uStackX_8 + lVar17) = 0;
              *(undefined1 *)((longlong)register0x00000020 + lVar17) = 0;
              *(undefined **)((longlong)alStack_e0 + lVar17 + 0xd8) = &UNK_14592f848;
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183241a;
              FUN_144d5cf20(&UNK_14619c5a0,&UNK_14592f2a8,0xd7,&UNK_14592f858);
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183241f;
              FUN_144d5cf00();
              pcVar6 = (code *)swi(3);
              (*pcVar6)();
              return;
            }
          }
          else if (uVar25 < uVar32) {
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183242c;
            cVar15 = FUN_144d5ff70();
            if (cVar15 != '\0') {
              *(undefined4 *)((longlong)register0x00000020 + lVar17) = 1;
              *(undefined1 *)((longlong)alStack_e0 + lVar17 + 0xd8) = 0;
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183245d;
              FUN_144d5d2d0(&UNK_14619c5a0,&UNK_14592f2a8,0xd9,&UNK_14592f100);
            }
          }
        }
        uVar20 = (ulonglong)uVar25;
        *(undefined8 *)(puStack_1158 + uVar40 * 2) = *(undefined8 *)(&param_7 + lVar17);
      }
      uVar22 = *(uint *)(param_1 + 0xd288);
      uVar25 = (uint)uVar28 + 1;
      uVar28 = (ulonglong)uVar25;
      uVar40 = uVar20;
      uVar32 = uVar22;
    } while (uVar25 < uVar22);
    *(ulonglong *)(&param_7 + lVar17) = uVar29;
    *(int *)(&param_8 + lVar17) = (int)uVar20;
  }
  uVar32 = (uint)uVar20;
  if (uVar22 <= uVar30) {
    if (uVar30 <= uVar22) goto FUN_1418324ad;
    *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418324a6;
    FUN_140141bf0(param_1 + 0xd288,uVar30);
  }
  *(uint *)(param_1 + 0xd288) = uVar30;
FUN_1418324ad:
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1188) = unaff_XMM6_Da;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x118c) = unaff_XMM6_Db;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1190) = unaff_XMM6_Dc;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1194) = unaff_XMM6_Dd;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1178) = unaff_XMM7_Da;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x117c) = unaff_XMM7_Db;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1180) = unaff_XMM7_Dc;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1184) = unaff_XMM7_Dd;
  *(undefined1 (*) [16])((longlong)register0x00000020 + lVar17 + 0x1168) = unaff_XMM8;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1158) = unaff_XMM9_Da;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x115c) = unaff_XMM9_Db;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1160) = unaff_XMM9_Dc;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1164) = unaff_XMM9_Dd;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1148) = unaff_XMM10_Da;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x114c) = unaff_XMM10_Db;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1150) = unaff_XMM10_Dc;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1154) = unaff_XMM10_Dd;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1138) = unaff_XMM11_Da;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x113c) = unaff_XMM11_Db;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1140) = unaff_XMM11_Dc;
  *(undefined4 *)((longlong)register0x00000020 + lVar17 + 0x1144) = unaff_XMM11_Dd;
  *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418324e9;
  FUN_145890b1c(param_1 + 0xd298);
  fVar12 = _DAT_145e775dc;
  fVar14 = _DAT_145e77318;
  fVar11 = _DAT_145d9e398;
  fVar13 = _DAT_145d9473c;
  fVar10 = _DAT_14593ca6c;
  iVar16 = *(int *)(param_1 + 0xd360);
  uVar22 = *(uint *)(param_1 + 0xd390);
  uVar25 = 0;
  *(undefined4 *)(&param_10 + lVar17) = 0;
  uVar30 = iVar16 * 0x2c9277b5 + 1;
  *(uint *)(&param_5 + lVar17) = uVar30;
  if (uVar22 != 0) {
    do {
      uVar40 = (ulonglong)uVar25;
      if (uVar22 <= uVar25) {
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
        *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
        *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
        *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
        *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418325a5;
        FUN_144d5d680(&UNK_14619ba00,&UNK_14592f2a8,0xf2,uVar25);
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418325aa;
        FUN_144d5cf00();
        pcVar6 = (code *)swi(3);
        (*pcVar6)();
        return;
      }
      lStack_1140 = *(longlong *)(param_1 + 0xd398);
      lStack_1138 = uVar40 * 5;
      fVar41 = *(float *)(lStack_1140 + 0x10 + uVar40 * 0x14) - param_2;
      *(float *)(lStack_1140 + 0x10 + uVar40 * 0x14) = fVar41;
      if (0.0 < fVar41) {
        uVar29 = *(ulonglong *)(lStack_1140 + uVar40 * 0x14);
        lVar21 = 0x30;
        iVar16 = *(int *)(lStack_1140 + 8 + uVar40 * 0x14);
        uStack_1168._4_4_ = (int)(uVar29 >> 0x20);
        uStack_1168._0_4_ = (int)uVar29;
        *(undefined4 *)(&param_5 + lVar17) = 0xffffffff;
        iVar35 = uStack_1168._4_4_;
        iVar36 = (int)uStack_1168;
        fVar41 = fVar12;
        uStack_1168 = uVar29;
        iStack_1160 = iVar16;
        do {
          uVar30 = uVar30 << 0xd ^ uVar30;
          uVar30 = uVar30 >> 0x11 ^ uVar30;
          uVar22 = uVar30 << 5 ^ uVar30;
          uVar32 = uVar22 << 0xd ^ uVar22;
          uVar32 = uVar32 >> 0x11 ^ uVar32;
          uVar32 = uVar32 << 5 ^ uVar32;
          uVar30 = uVar32 << 0xd ^ uVar32;
          uVar30 = uVar30 >> 0x11 ^ uVar30;
          uVar30 = uVar30 << 5 ^ uVar30;
          iVar33 = (uVar32 % 0xd - 6) + iVar35;
          iVar31 = (uVar22 % 0xd - 6) + iVar16;
          iVar27 = (uVar30 - 6) + iVar36 + (uVar30 / 0xd) * -0xd;
          if (iVar27 < 0) {
LAB_141832802:
            uVar32 = *(uint *)(&param_5 + lVar17);
          }
          else {
            if (iVar33 < 0) goto LAB_141832802;
            if (iVar31 < 0) goto LAB_141832802;
            if (*(int *)(param_1 + 0x150) <= iVar27) goto LAB_141832802;
            if (*(int *)(param_1 + 0x154) <= iVar33) goto LAB_141832802;
            if (*(int *)(param_1 + 0x158) <= iVar31) goto LAB_141832802;
            uVar32 = (iVar31 + *(int *)(param_1 + 0x158) * iVar33) * *(int *)(param_1 + 0x150) +
                     iVar27;
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832781;
            fVar42 = (float)FUN_14182e460(param_1,uVar32);
            if (fVar42 < fVar14) {
LAB_1418327f6:
              iVar16 = iStack_1160;
              iVar35 = uStack_1168._4_4_;
              iVar36 = (int)uStack_1168;
              goto LAB_141832802;
            }
            aiStack_1130[0] = iVar27 - (int)uStack_1168;
            aiStack_1130[1] = iVar33 - uStack_1168._4_4_;
            aiStack_1130[2] = iVar31 - iStack_1160;
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418327a9;
            pfVar19 = (float *)func_0x0001453f0ca0(aiStack_1130,auStack_1118);
            fVar43 = *pfVar19;
            fVar44 = pfVar19[1];
            fVar45 = pfVar19[2];
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418327d0;
            fVar43 = (float)FUN_1458b9110(fVar44 * fVar44 + fVar43 * fVar43 + fVar45 * fVar45);
            fVar43 = fVar43 - fVar42 * fVar11;
            if (fVar41 <= fVar43) goto LAB_1418327f6;
            *(uint *)(&param_5 + lVar17) = uVar32;
            iVar16 = iStack_1160;
            iVar35 = uStack_1168._4_4_;
            iVar36 = (int)uStack_1168;
            fVar41 = fVar43;
          }
          lVar21 = lVar21 + -1;
        } while (lVar21 != 0);
        uVar22 = *(uint *)(&param_8 + lVar17);
        uVar20 = (ulonglong)uVar22;
        *(uint *)(&param_5 + lVar17) = uVar30;
        if (uVar32 == 0xffffffff) {
          if (((((-1 < iVar36) && (-1 < iVar35)) && (-1 < iVar16)) &&
              ((iVar36 < *(int *)(param_1 + 0x150) && (iVar35 < *(int *)(param_1 + 0x154))))) &&
             (iVar16 < *(int *)(param_1 + 0x158))) {
            fVar41 = *(float *)(lStack_1140 + 0xc + lStack_1138 * 4);
            uVar32 = *(uint *)(param_1 + 0xd1d8);
            uVar22 = (*(int *)(param_1 + 0x158) * iVar35 + iVar16) * *(int *)(param_1 + 0x150) +
                     iVar36;
            if (uVar32 <= uVar22) {
              *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
              *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
              *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
              *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
              *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
              *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar32;
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832b2d;
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar22);
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832b32;
              FUN_144d5cf00();
              pcVar6 = (code *)swi(3);
              (*pcVar6)();
              return;
            }
            lVar21 = *(longlong *)(param_1 + 0xd1e0);
            *(undefined1 *)((longlong)alStack_e0 + lVar17 + 0xd8) = 0x28;
            *(float *)(lVar21 + (ulonglong)uVar22 * 4) =
                 fVar41 * fVar10 + *(float *)(lVar21 + (ulonglong)uVar22 * 4);
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832b5c;
            FUN_141839410(param_1,uStack_1168 & 0xffffffff,uStack_1168._4_4_,iStack_1160);
          }
        }
        else {
          *(uint *)(&param_6 + lVar17) = uVar32;
          iVar16 = (int)*(float *)(lStack_1140 + 0xc + lStack_1138 * 4);
          if (iVar16 < 1) {
            iVar16 = 1;
          }
          else if (0xff < iVar16) {
            iVar16 = 0xff;
          }
          (&uStack0000000000000034)[lVar17] = (char)iVar16;
          uVar25 = (uint)*(undefined8 *)(&param_7 + lVar17);
          if (uVar22 == uVar25) {
            uVar23 = uVar22 + 1;
            if (uVar25 < uVar23) {
              uVar25 = (uVar25 + 1 >> 1) + uVar25;
              if (uVar25 < 2) {
                uVar25 = 2;
              }
              if (uVar23 <= uVar25) {
                uVar23 = uVar25;
              }
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832892;
              puStack_1158 = (uint *)FUN_144d5e4c0(puStack_1158,(ulonglong)uVar23 << 3,0);
              if (puStack_1158 == (uint *)0x0) {
                *(undefined4 *)((longlong)&uStackX_8 + lVar17) = 0;
                *(undefined1 *)((longlong)register0x00000020 + lVar17) = 0;
                *(undefined **)((longlong)alStack_e0 + lVar17 + 0xd8) = &UNK_14592f848;
                *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418328cf;
                FUN_144d5cf20(&UNK_14619c5a0,&UNK_14592f2a8,0xd7,&UNK_14592f858);
                *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418328d4;
                FUN_144d5cf00();
                pcVar6 = (code *)swi(3);
                (*pcVar6)();
                return;
              }
              *(uint *)(&param_7 + lVar17) = uVar23;
            }
            else if (uVar23 < uVar22) {
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418328e5;
              cVar15 = FUN_144d5ff70();
              if (cVar15 != '\0') {
                *(undefined4 *)((longlong)register0x00000020 + lVar17) = 1;
                *(undefined1 *)((longlong)alStack_e0 + lVar17 + 0xd8) = 0;
                *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832916;
                FUN_144d5d2d0(&UNK_14619c5a0,&UNK_14592f2a8,0xd9,&UNK_14592f100);
              }
            }
          }
          *(undefined8 *)(puStack_1158 + uVar20 * 2) = *(undefined8 *)(&param_6 + lVar17);
          uVar20 = (ulonglong)(uVar22 + 1);
          *(uint *)(&param_8 + lVar17) = uVar22 + 1;
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832938;
          pfVar19 = (float *)func_0x0001453f0ca0(&uStack_1168,auStack_110c);
          puVar24 = (uint *)(param_1 + 0xd380);
          fVar41 = pfVar19[2];
          fVar42 = pfVar19[1];
          fVar43 = *pfVar19;
          uVar22 = *puVar24;
          if (uVar22 == *(uint *)(param_1 + 0xd384)) {
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832977;
            FUN_14055c1c0(puVar24,uVar22 + 1);
            uVar22 = *puVar24;
            *puVar24 = uVar22 + 1;
          }
          else {
            *puVar24 = uVar22 + 1;
          }
          uVar40 = (ulonglong)uVar22;
          lVar21 = *(longlong *)(param_1 + 0xd388);
          *(float *)(lVar21 + uVar40 * 0xc) = fVar43 + fVar13;
          *(float *)(lVar21 + 4 + uVar40 * 0xc) = fVar42 + fVar13;
          *(float *)(lVar21 + 8 + uVar40 * 0xc) = fVar41 + fVar13;
          uVar22 = *(uint *)(param_1 + 0x150);
          aiStack_1130[3] = uVar32 % uVar22;
          aiStack_1130[4] = uVar32 / (*(uint *)(param_1 + 0x158) * uVar22);
          aiStack_1130[5] =
               (int)(((ulonglong)uVar32 / (ulonglong)uVar22) % (ulonglong)*(uint *)(param_1 + 0x158)
                    );
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418329e6;
          pfVar19 = (float *)func_0x0001453f0ca0(aiStack_1130 + 3,auStack_1100);
          fVar41 = pfVar19[2];
          fVar42 = pfVar19[1];
          fVar43 = *pfVar19;
          uVar32 = *puVar24;
          uVar40 = (ulonglong)uVar32;
          if (uVar32 == *(uint *)(param_1 + 0xd384)) {
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832a1a;
            FUN_14055c1c0(puVar24);
            uVar40 = (ulonglong)*puVar24;
            lVar21 = *(longlong *)(param_1 + 0xd388);
            *puVar24 = *puVar24 + 1;
            *(float *)(lVar21 + uVar40 * 0xc) = fVar43 + fVar13;
            *(float *)(lVar21 + 4 + uVar40 * 0xc) = fVar42 + fVar13;
            *(float *)(lVar21 + 8 + uVar40 * 0xc) = fVar41 + fVar13;
          }
          else {
            *puVar24 = uVar32 + 1;
            lVar21 = *(longlong *)(param_1 + 0xd388);
            *(float *)(lVar21 + uVar40 * 0xc) = fVar43 + fVar13;
            *(float *)(lVar21 + 4 + uVar40 * 0xc) = fVar42 + fVar13;
            *(float *)(lVar21 + 8 + uVar40 * 0xc) = fVar41 + fVar13;
          }
        }
        uVar25 = *(int *)(&param_10 + lVar17) + 1;
        *(uint *)(&param_10 + lVar17) = uVar25;
      }
      else {
        uVar32 = *(uint *)(param_1 + 0xd390);
        if (uVar25 < uVar32) {
          uVar32 = uVar32 - 1;
          *(uint *)(param_1 + 0xd390) = uVar32;
          if (uVar25 < uVar32) {
            lVar21 = *(longlong *)(param_1 + 0xd398);
            puVar2 = (undefined4 *)(lVar21 + (ulonglong)uVar32 * 0x14);
            uVar7 = puVar2[1];
            uVar8 = puVar2[2];
            uVar9 = puVar2[3];
            puVar3 = (undefined4 *)(lVar21 + uVar40 * 0x14);
            *puVar3 = *puVar2;
            puVar3[1] = uVar7;
            puVar3[2] = uVar8;
            puVar3[3] = uVar9;
            *(undefined4 *)(lVar21 + 0x10 + uVar40 * 0x14) =
                 *(undefined4 *)(lVar21 + 0x10 + (ulonglong)uVar32 * 0x14);
          }
        }
        else {
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 0;
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
          *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
          *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
          *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
          *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar32;
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832625;
          FUN_144d5d680(&UNK_14619ba50,&UNK_14592f2a8,0x8a,uVar40);
        }
      }
      uVar32 = (uint)uVar20;
      uVar22 = *(uint *)(param_1 + 0xd390);
    } while (uVar25 < uVar22);
  }
  if (uVar32 == 0) {
    *(undefined4 *)(param_1 + 0xd3d0) = 0;
  }
  else {
    lVar21 = 0x100;
    plVar18 = alStack_10d0;
    do {
      plVar18[-1] = 0;
      *plVar18 = 0;
      plVar18 = plVar18 + 2;
      lVar21 = lVar21 + -1;
    } while (lVar21 != 0);
    puVar24 = puStack_1158 + (ulonglong)uVar32 * 2;
    fVar10 = _DAT_145937014;
    fVar11 = _DAT_14593ca70;
    fVar12 = _DAT_145e72bbc;
    fVar41 = _DAT_145eceaf4;
    fVar42 = _DAT_14619e428;
    puVar34 = puStack_1158;
    while( true ) {
      _DAT_145937014 = fVar10;
      _DAT_14593ca70 = fVar11;
      _DAT_145e72bbc = fVar12;
      _DAT_145eceaf4 = fVar41;
      _DAT_14619e428 = fVar42;
      if (puVar34 == puVar24) break;
      uVar32 = *puVar34;
      uVar22 = *(uint *)(param_1 + 0xd248);
      if (uVar22 <= uVar32) {
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
        *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
        *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
        *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
        *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832c35;
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar32);
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832c3a;
        FUN_144d5cf00();
        pcVar6 = (code *)swi(3);
        (*pcVar6)();
        return;
      }
      if (*(byte *)((ulonglong)uVar32 + *(longlong *)(param_1 + 0xd250)) < (byte)puVar34[1]) {
        uVar32 = *puVar34;
        uVar22 = *(uint *)(param_1 + 0xd248);
        if (uVar22 <= uVar32) {
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
          *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
          *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
          *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
          *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832c9f;
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar32);
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832ca4;
          FUN_144d5cf00();
          pcVar6 = (code *)swi(3);
          (*pcVar6)();
          return;
        }
        *(byte *)((ulonglong)uVar32 + *(longlong *)(param_1 + 0xd250)) = (byte)puVar34[1];
        uVar40 = (ulonglong)(byte)puVar34[1];
        puVar38 = auStack_10d8 + uVar40 * 4;
        uVar32 = *puVar38;
        if (uVar32 == auStack_10d8[uVar40 * 4 + 1]) {
          uVar22 = *puVar34;
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832cd9;
          FUN_140141bf0(puVar38,uVar32 + 1);
          uVar32 = *puVar38;
          *puVar38 = uVar32 + 1;
          *(uint *)(alStack_10d0[uVar40 * 2] + (ulonglong)uVar32 * 4) = uVar22;
        }
        else {
          *puVar38 = uVar32 + 1;
          *(uint *)(alStack_10d0[uVar40 * 2] + (ulonglong)uVar32 * 4) = *puVar34;
        }
      }
      puVar34 = puVar34 + 2;
      fVar10 = _DAT_145937014;
      fVar11 = _DAT_14593ca70;
      fVar12 = _DAT_145e72bbc;
      fVar41 = _DAT_145eceaf4;
      fVar42 = _DAT_14619e428;
    }
    puVar24 = auStack_e8;
    uVar29 = 0xff;
    uVar40 = 0xff;
    *(undefined8 *)(&param_7 + lVar17) = 0xff;
    *(uint **)(&param_6 + lVar17) = puVar24;
    do {
      uVar20 = 0;
      uVar32 = (uint)uVar29;
      if (249999 < *(uint *)(param_1 + 0xd370)) break;
      uVar22 = *puVar24;
      *(undefined4 *)(&param_10 + lVar17) = 0;
      if (uVar22 != 0) {
        do {
          uVar32 = (uint)uVar29;
          puVar34 = (uint *)(param_1 + 0xd370);
          if (249999 < *puVar34) break;
          if (uVar22 <= (uint)uVar20) {
            *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
            *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
            *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
            *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
            *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
            *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832de1;
            FUN_144d5d680(&UNK_145fa2e18,&UNK_14592f2a8,0xf2,uVar20);
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832de6;
            FUN_144d5cf00();
            pcVar6 = (code *)swi(3);
            (*pcVar6)();
            return;
          }
          uVar22 = *(uint *)(*(longlong *)(puVar24 + 2) + uVar20 * 4);
          uVar20 = (ulonglong)uVar22;
          uVar30 = *(uint *)(param_1 + 0xd248);
          if (uVar30 <= uVar22) {
            *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
            *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
            *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
            *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
            *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
            *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar30;
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832e46;
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar22);
            *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832e4b;
            FUN_144d5cf00();
            pcVar6 = (code *)swi(3);
            (*pcVar6)();
            return;
          }
          if (*(byte *)(*(longlong *)(param_1 + 0xd250) + uVar20) == uVar32) {
            uVar32 = *(uint *)(param_1 + 0xd228);
            if (uVar32 <= uVar22) {
              *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
              *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
              *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
              *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
              *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
              *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar32;
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832eb7;
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20);
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832ebc;
              FUN_144d5cf00();
              pcVar6 = (code *)swi(3);
              (*pcVar6)();
              return;
            }
            if ((*(byte *)(uVar20 + *(longlong *)(param_1 + 0xd230)) & 8) == 0) {
              uVar32 = *(uint *)(param_1 + 0xd228);
              if (uVar32 <= uVar22) {
                *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
                *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
                *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
                *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
                *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
                *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar32;
                *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832f21;
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar20);
                *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832f26;
                FUN_144d5cf00();
                pcVar6 = (code *)swi(3);
                (*pcVar6)();
                return;
              }
              pbVar1 = (byte *)(*(longlong *)(param_1 + 0xd230) + uVar20);
              *pbVar1 = *pbVar1 | 8;
              uVar32 = *puVar34;
              if (uVar32 == *(uint *)(param_1 + 0xd374)) {
                *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832f4a;
                FUN_140141bf0(puVar34);
                uVar32 = *puVar34;
                *puVar34 = uVar32 + 1;
              }
              else {
                *puVar34 = uVar32 + 1;
              }
              lVar21 = *(longlong *)(param_1 + 0xd378);
              *(undefined1 *)((longlong)alStack_e0 + lVar17 + 0xd8) = 10;
              *(uint *)(lVar21 + (ulonglong)uVar32 * 4) = uVar22;
              uVar32 = *(uint *)(param_1 + 0x150);
              uVar29 = (ulonglong)uVar22 % (ulonglong)uVar32;
              aiStack_1150[0] = (int)uVar29;
              uVar40 = (ulonglong)uVar22 / (ulonglong)(*(uint *)(param_1 + 0x158) * uVar32);
              aiStack_1150[1] = (int)uVar40;
              uVar20 = ((ulonglong)uVar22 / (ulonglong)uVar32) %
                       (ulonglong)*(uint *)(param_1 + 0x158);
              aiStack_1150[2] = (int)uVar20;
              *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141832fb1;
              FUN_141839410(param_1,uVar29,uVar40,uVar20);
              uVar4 = *(undefined8 *)(&param_9 + lVar17);
              piVar39 = (int *)&UNK_14619ac04;
              do {
                iVar16 = aiStack_1150[1] + *piVar39;
                iVar35 = aiStack_1150[2] + piVar39[1];
                iVar36 = piVar39[-1] + aiStack_1150[0];
                if (((-1 < iVar36) && (-1 < iVar16)) &&
                   ((-1 < iVar35 &&
                    (((iVar36 < *(int *)(param_1 + 0x150) && (iVar16 < *(int *)(param_1 + 0x154)))
                     && (iVar35 < *(int *)(param_1 + 0x158))))))) {
                  uVar32 = (iVar35 + *(int *)(param_1 + 0x158) * iVar16) * *(int *)(param_1 + 0x150)
                           + iVar36;
                  uVar40 = (ulonglong)uVar32;
                  *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833034;
                  fVar43 = (float)FUN_14182e460(param_1,uVar40);
                  if (fVar14 <= fVar43) {
                    iVar35 = (int)uVar4 - (int)((fVar10 - fVar43) * fVar42);
                    uVar22 = *(uint *)(param_1 + 0xd248);
                    iVar16 = iVar35 + -1;
                    if (uVar22 <= uVar32) {
                      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
                      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
                      *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b
                      ;
                      *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
                      *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
                      *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418330b4;
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar32);
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418330b9;
                      FUN_144d5cf00();
                      pcVar6 = (code *)swi(3);
                      (*pcVar6)();
                      return;
                    }
                    if ((int)(uint)*(byte *)(*(longlong *)(param_1 + 0xd250) + uVar40) < iVar16) {
                      uVar22 = *(uint *)(param_1 + 0xd248);
                      if (uVar22 <= uVar32) {
                        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
                        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
                        *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) =
                             &UNK_14592c57b;
                        *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
                        *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
                        *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
                        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833128;
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar32);
                        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183312d;
                        FUN_144d5cf00();
                        pcVar6 = (code *)swi(3);
                        (*pcVar6)();
                        return;
                      }
                      lVar21 = (longlong)iVar35;
                      puVar24 = auStack_10e8 + lVar21 * 4;
                      *(char *)(uVar40 + *(longlong *)(param_1 + 0xd250)) = (char)iVar16;
                      uVar22 = *puVar24;
                      if (uVar22 == auStack_10e8[lVar21 * 4 + 1]) {
                        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833159;
                        FUN_140141bf0(puVar24,uVar22 + 1);
                        uVar22 = *puVar24;
                        *puVar24 = uVar22 + 1;
                      }
                      else {
                        *puVar24 = uVar22 + 1;
                      }
                      *(uint *)(*(longlong *)(auStack_10e8 + lVar21 * 4 + 2) + (ulonglong)uVar22 * 4
                               ) = uVar32;
                    }
                  }
                }
                piVar39 = piVar39 + 3;
              } while ((longlong)piVar39 < 0x14619ac4c);
              uVar40 = *(ulonglong *)(&param_7 + lVar17);
              uVar32 = *(uint *)(&param_5 + lVar17);
              if (uVar40 < 0x8d) {
                *(uint *)(&param_5 + lVar17) = uVar32;
                if (0x3c < uVar40) goto LAB_14183358f;
              }
              else {
                uVar32 = uVar32 << 0xd ^ uVar32;
                uVar32 = uVar32 >> 0x11 ^ uVar32;
                uVar32 = uVar32 << 5 ^ uVar32;
                if ((uVar32 & 0xf) == 0) {
                  iVar16 = 2;
                  uVar32 = uVar32 << 0xd ^ uVar32;
                  uVar32 = uVar32 >> 0x11 ^ uVar32;
                  uVar32 = uVar32 << 5 ^ uVar32;
                  lStack_1140 = (longlong)(int)(uVar32 % 6) * 3;
                  while( true ) {
                    iVar35 = iVar16 * *(int *)(&UNK_14619ac00 + lStack_1140 * 4) + aiStack_1150[0];
                    iVar36 = iVar16 * *(int *)(&UNK_14619ac04 + lStack_1140 * 4) + aiStack_1150[1];
                    iVar33 = iVar16 * *(int *)(&UNK_14619ac08 + lStack_1140 * 4) + aiStack_1150[2];
                    *(int *)(&param_8 + lVar17) = iVar35;
                    if (((iVar35 < 0) || (iVar36 < 0)) ||
                       (((iVar33 < 0 ||
                         ((*(int *)(param_1 + 0x150) <= iVar35 ||
                          (*(int *)(param_1 + 0x154) <= iVar36)))) ||
                        (*(int *)(param_1 + 0x158) <= iVar33)))) {
                      uVar40 = *(ulonglong *)(&param_7 + lVar17);
                      goto LAB_14183358f;
                    }
                    uVar22 = (iVar33 + *(int *)(param_1 + 0x158) * iVar36) *
                             *(int *)(param_1 + 0x150) + iVar35;
                    uVar40 = (ulonglong)uVar22;
                    *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183328b;
                    fVar43 = (float)FUN_14182e460(param_1,uVar40);
                    if (fVar12 <= fVar43) break;
                    uVar30 = *(uint *)(param_1 + 0xd1b8);
                    if (uVar30 <= uVar22) {
                      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
                      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
                      *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b
                      ;
                      *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
                      *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
                      *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar30;
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418332f3;
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar22);
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418332f8;
                      FUN_144d5cf00();
                      pcVar6 = (code *)swi(3);
                      (*pcVar6)();
                      return;
                    }
                    if ((*(char *)((ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar40) *
                                   0xd0 + 0x180 + param_1) != '\x03') ||
                       (iVar16 = iVar16 + 1, 4 < iVar16)) goto LAB_14183357c;
                  }
                  iVar16 = (int)*(undefined8 *)(&param_9 + lVar17) + iVar16 * -0x1e;
                  uVar30 = *(uint *)(param_1 + 0xd248);
                  if (uVar30 <= uVar22) {
                    *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
                    *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
                    *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
                    *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
                    *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
                    *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar30;
                    *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833398;
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar22);
                    *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183339d;
                    FUN_144d5cf00();
                    pcVar6 = (code *)swi(3);
                    (*pcVar6)();
                    return;
                  }
                  if ((int)(uint)*(byte *)(*(longlong *)(param_1 + 0xd250) + uVar40) < iVar16) {
                    uVar30 = *(uint *)(param_1 + 0xd248);
                    if (uVar30 <= uVar22) {
                      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
                      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
                      *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b
                      ;
                      *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
                      *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
                      *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar30;
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183340e;
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar22);
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833413;
                      FUN_144d5cf00();
                      pcVar6 = (code *)swi(3);
                      (*pcVar6)();
                      return;
                    }
                    lVar21 = (longlong)iVar16;
                    *(char *)(uVar40 + *(longlong *)(param_1 + 0xd250)) = (char)iVar16;
                    puVar24 = auStack_10d8 + lVar21 * 4;
                    uVar30 = *puVar24;
                    if (uVar30 == auStack_10d8[lVar21 * 4 + 1]) {
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833445;
                      FUN_140141bf0(puVar24,uVar30 + 1);
                      uVar30 = *puVar24;
                      *puVar24 = uVar30 + 1;
                    }
                    else {
                      *puVar24 = uVar30 + 1;
                    }
                    *(uint *)(alStack_10d0[lVar21 * 2] + (ulonglong)uVar30 * 4) = uVar22;
                    *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183346f;
                    pfVar19 = (float *)func_0x0001453f0ca0(aiStack_1150,auStack_10f4);
                    puVar24 = (uint *)(param_1 + 0xd380);
                    fVar43 = pfVar19[2];
                    fVar44 = pfVar19[1];
                    fVar45 = *pfVar19;
                    uVar22 = *puVar24;
                    uVar40 = (ulonglong)uVar22;
                    if (uVar22 == *(uint *)(param_1 + 0xd384)) {
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418334aa;
                      FUN_14055c1c0(puVar24);
                      uVar40 = (ulonglong)*puVar24;
                      lVar21 = *(longlong *)(param_1 + 0xd388);
                      *puVar24 = *puVar24 + 1;
                      *(float *)(lVar21 + uVar40 * 0xc) = fVar45 + fVar13;
                      *(float *)(lVar21 + 4 + uVar40 * 0xc) = fVar44 + fVar13;
                      *(float *)(lVar21 + 8 + uVar40 * 0xc) = fVar43 + fVar13;
                    }
                    else {
                      *puVar24 = uVar22 + 1;
                      lVar21 = *(longlong *)(param_1 + 0xd388);
                      *(float *)(lVar21 + uVar40 * 0xc) = fVar45 + fVar13;
                      *(float *)(lVar21 + 4 + uVar40 * 0xc) = fVar44 + fVar13;
                      *(float *)(lVar21 + 8 + uVar40 * 0xc) = fVar43 + fVar13;
                    }
                    uVar22 = *puVar24;
                    uVar29 = (ulonglong)uVar22;
                    iVar16 = *(int *)(&param_8 + lVar17);
                    if (uVar22 == *(uint *)(param_1 + 0xd384)) {
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x14183352c;
                      FUN_14055c1c0(puVar24);
                      uVar29 = (ulonglong)*puVar24;
                      lVar21 = *(longlong *)(param_1 + 0xd388);
                      uVar40 = *(ulonglong *)(&param_7 + lVar17);
                      *puVar24 = *puVar24 + 1;
                      *(float *)(lVar21 + uVar29 * 0xc) = (float)iVar16 + fVar13;
                      *(float *)(lVar21 + 4 + uVar29 * 0xc) = (float)iVar36 + fVar13;
                      *(float *)(lVar21 + 8 + uVar29 * 0xc) = (float)iVar33 + fVar13;
                    }
                    else {
                      uVar40 = *(ulonglong *)(&param_7 + lVar17);
                      lVar21 = *(longlong *)(param_1 + 0xd388);
                      *puVar24 = uVar22 + 1;
                      *(float *)(lVar21 + uVar29 * 0xc) = (float)iVar16 + fVar13;
                      *(float *)(lVar21 + 4 + uVar29 * 0xc) = (float)iVar36 + fVar13;
                      *(float *)(lVar21 + 8 + uVar29 * 0xc) = (float)iVar33 + fVar13;
                    }
                    goto LAB_14183358f;
                  }
LAB_14183357c:
                  uVar40 = *(ulonglong *)(&param_7 + lVar17);
                }
LAB_14183358f:
                puVar24 = (uint *)(param_1 + 0xd380);
                uVar32 = uVar32 << 0xd ^ uVar32;
                uVar32 = uVar32 >> 0x11 ^ uVar32;
                uVar32 = uVar32 << 5 ^ uVar32;
                *(uint *)(&param_5 + lVar17) = uVar32;
                if (uVar32 == (uVar32 / 0x5a) * 0x5a) {
                  uVar32 = uVar32 << 0xd ^ uVar32;
                  uVar32 = uVar32 >> 0x11 ^ uVar32;
                  uVar32 = uVar32 << 5 ^ uVar32;
                  *(uint *)(&param_5 + lVar17) = uVar32;
                  uVar22 = uVar32 % 6;
                  lVar21 = (longlong)(int)uVar22;
                  iVar35 = aiStack_1150[1] + *(int *)(&UNK_14619ac04 + lVar21 * 0xc);
                  iVar16 = aiStack_1150[2] + *(int *)(&UNK_14619ac08 + lVar21 * 0xc);
                  iVar36 = *(int *)(&UNK_14619ac00 + lVar21 * 0xc) + aiStack_1150[0];
                  if ((((-1 < iVar36) && (-1 < iVar35)) && (-1 < iVar16)) &&
                     (((iVar36 < *(int *)(param_1 + 0x150) && (iVar35 < *(int *)(param_1 + 0x154)))
                      && (iVar16 < *(int *)(param_1 + 0x158))))) {
                    uVar30 = *(uint *)(param_1 + 0xd1b8);
                    uVar25 = (*(int *)(param_1 + 0x158) * iVar35 + iVar16) *
                             *(int *)(param_1 + 0x150) + iVar36;
                    if (uVar30 <= uVar25) {
                      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
                      *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
                      *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b
                      ;
                      *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
                      *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
                      *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar30;
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418336d2;
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar25);
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418336d7;
                      FUN_144d5cf00();
                      pcVar6 = (code *)swi(3);
                      (*pcVar6)();
                      return;
                    }
                    if (*(char *)((ulonglong)uVar25 + *(longlong *)(param_1 + 0xd1c0)) == '\0') {
                      *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418336f6;
                      pfVar19 = (float *)func_0x0001453f0ca0(aiStack_1150,auStack_10e8);
                      uVar30 = *puVar24;
                      uVar29 = (ulonglong)uVar30;
                      fVar43 = (float)*(int *)(&UNK_14619ac08 + (longlong)(int)uVar22 * 0xc) *
                               fVar13 + pfVar19[2] + fVar13;
                      fVar45 = (float)*(int *)(&UNK_14619ac00 + (longlong)(int)uVar22 * 0xc) *
                               fVar13 + *pfVar19 + fVar13;
                      fVar44 = (float)*(int *)(&UNK_14619ac04 + (longlong)(int)uVar22 * 0xc) *
                               fVar13 + pfVar19[1] + fVar13;
                      if (uVar30 == *(uint *)(param_1 + 0xd384)) {
                        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833779;
                        FUN_14055c1c0(puVar24);
                        uVar29 = (ulonglong)*puVar24;
                        lVar21 = *(longlong *)(param_1 + 0xd388);
                        *puVar24 = *puVar24 + 1;
                        *(float *)(lVar21 + uVar29 * 0xc) = fVar45;
                        *(float *)(lVar21 + 4 + uVar29 * 0xc) = fVar44;
                        *(float *)(lVar21 + 8 + uVar29 * 0xc) = fVar43;
                      }
                      else {
                        *puVar24 = uVar30 + 1;
                        lVar21 = *(longlong *)(param_1 + 0xd388);
                        *(float *)(lVar21 + uVar29 * 0xc) = fVar45;
                        *(float *)(lVar21 + 4 + uVar29 * 0xc) = fVar44;
                        *(float *)(lVar21 + 8 + uVar29 * 0xc) = fVar43;
                      }
                      uVar32 = uVar32 << 0xd ^ uVar32;
                      uVar32 = uVar32 >> 0x11 ^ uVar32;
                      uVar32 = uVar32 << 5 ^ uVar32;
                      uVar30 = uVar32 << 0xd ^ uVar32;
                      uVar30 = uVar30 >> 0x11 ^ uVar30;
                      uVar30 = uVar30 << 5 ^ uVar30;
                      uVar25 = uVar30 << 0xd ^ uVar30;
                      uVar25 = uVar25 >> 0x11 ^ uVar25;
                      uVar25 = uVar25 << 5 ^ uVar25;
                      lVar21 = (longlong)(int)uVar22;
                      *(uint *)(&param_5 + lVar17) = uVar25;
                      uVar22 = *puVar24;
                      uVar29 = (ulonglong)uVar22;
                      fVar43 = (float)*(int *)(&UNK_14619ac08 + lVar21 * 0xc) * _DAT_1459560e8 +
                               ((float)(uVar32 & 0xffffff) / fVar41 - fVar13) * fVar11 + fVar43;
                      fVar44 = (float)*(int *)(&UNK_14619ac04 + lVar21 * 0xc) * _DAT_1459560e8 +
                               ((float)(uVar30 & 0xffffff) / fVar41 - fVar13) * fVar11 + fVar44;
                      fVar45 = (float)*(int *)(&UNK_14619ac00 + lVar21 * 0xc) * _DAT_1459560e8 +
                               ((float)(uVar25 & 0xffffff) / fVar41 - fVar13) * fVar11 + fVar45;
                      if (uVar22 == *(uint *)(param_1 + 0xd384)) {
                        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x1418338f9;
                        FUN_14055c1c0(puVar24);
                        uVar29 = (ulonglong)*puVar24;
                        lVar21 = *(longlong *)(param_1 + 0xd388);
                        *puVar24 = *puVar24 + 1;
                        *(float *)(lVar21 + uVar29 * 0xc) = fVar45;
                        *(float *)(lVar21 + 4 + uVar29 * 0xc) = fVar44;
                        *(float *)(lVar21 + 8 + uVar29 * 0xc) = fVar43;
                      }
                      else {
                        *puVar24 = uVar22 + 1;
                        lVar21 = *(longlong *)(param_1 + 0xd388);
                        *(float *)(lVar21 + uVar29 * 0xc) = fVar45;
                        *(float *)(lVar21 + 4 + uVar29 * 0xc) = fVar44;
                        *(float *)(lVar21 + 8 + uVar29 * 0xc) = fVar43;
                      }
                    }
                  }
                }
              }
              uVar29 = *(ulonglong *)(&param_9 + lVar17);
            }
            puVar24 = *(uint **)(&param_6 + lVar17);
          }
          uVar32 = (uint)uVar29;
          uVar22 = *puVar24;
          uVar30 = *(int *)(&param_10 + lVar17) + 1;
          uVar20 = (ulonglong)uVar30;
          *(uint *)(&param_10 + lVar17) = uVar30;
        } while (uVar30 < uVar22);
      }
      uVar29 = (ulonglong)(uVar32 - 1);
      *puVar24 = 0;
      puVar24 = puVar24 + -4;
      *(ulonglong *)(&param_9 + lVar17) = uVar29;
      uVar40 = uVar40 - 1;
      *(uint **)(&param_6 + lVar17) = puVar24;
      *(ulonglong *)(&param_7 + lVar17) = uVar40;
    } while (0 < (longlong)uVar40);
    puVar34 = *(uint **)(param_1 + 0xd378);
    puVar24 = puVar34 + *(uint *)(param_1 + 0xd370);
    for (; puVar34 != puVar24; puVar34 = puVar34 + 1) {
      uVar32 = *puVar34;
      uVar40 = (ulonglong)uVar32;
      uVar22 = *(uint *)(param_1 + 0xd1b8);
      if (uVar22 <= uVar32) {
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
        *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
        *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
        *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
        *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833a0c;
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar32);
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833a11;
        FUN_144d5cf00();
        pcVar6 = (code *)swi(3);
        (*pcVar6)();
        return;
      }
      if (((*(char *)((ulonglong)*(byte *)(*(longlong *)(param_1 + 0xd1c0) + uVar40) * 0xd0 + 0x180
                     + param_1) == '\x02') && ((*(byte *)(param_1 + 0xd360) & 0xf) == 0)) &&
         (*(longlong *)(param_1 + 0xd340) != 0)) {
        *(undefined1 *)
         ((ulonglong)
          (uint)(((int)(((ulonglong)uVar32 / (ulonglong)*(uint *)(param_1 + 0x150)) %
                       (ulonglong)*(uint *)(param_1 + 0x158)) / *(int *)(param_1 + 0xd328)) *
                 *(int *)(param_1 + 0xd32c) +
                (int)(uVar32 % *(uint *)(param_1 + 0x150)) / *(int *)(param_1 + 0xd328)) +
         *(longlong *)(param_1 + 0xd340)) = 1;
      }
      uVar22 = *(uint *)(param_1 + 0xd238);
      if (uVar22 <= uVar32) {
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
        *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
        *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
        *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
        *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833ac9;
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar40);
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833ace;
        FUN_144d5cf00();
        pcVar6 = (code *)swi(3);
        (*pcVar6)();
        return;
      }
      if (*(char *)(uVar40 + *(longlong *)(param_1 + 0xd240)) == '\x01') {
        uVar37 = 0xe;
      }
      else {
        if (uVar22 <= uVar32) {
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
          *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
          *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
          *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
          *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
          *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833b2f;
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar40);
          *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833b34;
          FUN_144d5cf00();
          pcVar6 = (code *)swi(3);
          (*pcVar6)();
          return;
        }
        uVar37 = *(undefined1 *)(uVar40 + *(longlong *)(param_1 + 0xd240));
      }
      if (uVar22 <= uVar32) {
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x20) = 1;
        *(undefined1 *)((longlong)register0x00000020 + lVar17 + 0x18) = 0;
        *(undefined **)((longlong)register0x00000020 + lVar17 + 0x10) = &UNK_14592c57b;
        *(undefined **)((longlong)&uStackX_8 + lVar17) = &UNK_14592f2a0;
        *(undefined **)((longlong)register0x00000020 + lVar17) = &UNK_14592f1f8;
        *(ulonglong *)((longlong)alStack_e0 + lVar17 + 0xd8) = (ulonglong)uVar22;
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833b96;
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar40);
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833b9b;
        FUN_144d5cf00();
        pcVar6 = (code *)swi(3);
        (*pcVar6)();
        return;
      }
      *(undefined1 *)(uVar40 + *(longlong *)(param_1 + 0xd240)) = uVar37;
    }
    *(undefined4 *)(param_1 + 0xd3d0) = *(undefined4 *)(param_1 + 0xd370);
    lVar21 = 0x100;
    plVar18 = alStack_e0 + 1;
    do {
      lVar5 = plVar18[-1];
      lVar21 = lVar21 + -1;
      if (lVar5 != 0) {
        *(undefined4 *)(plVar18 + -2) = 0;
        *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833beb;
        FUN_144d5e390(lVar5,0);
        plVar18[-1] = 0;
        *(undefined4 *)((longlong)plVar18 + -0xc) = 0;
      }
      plVar18 = plVar18 + -2;
    } while (lVar21 != 0);
  }
  if (puStack_1158 != (uint *)0x0) {
    *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833c59;
    FUN_144d5e390(puStack_1158,0);
  }
  *(undefined8 *)((longlong)alStack_e0 + lVar17 + 0xb0) = 0x141833c68;
  FUN_14588fce0(alStack_e0[1] ^ (longlong)alStack_e0 + lVar17 + 0xb8);
  return;
}


