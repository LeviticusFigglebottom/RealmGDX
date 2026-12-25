
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141838efb(void)

{
  float fVar1;
  float fVar2;
  undefined8 uVar3;
  longlong *plVar4;
  longlong lVar5;
  ulonglong uVar6;
  undefined8 *puVar7;
  longlong lVar8;
  ulonglong uVar9;
  uint uVar10;
  uint uVar11;
  longlong unaff_RSI;
  uint uVar12;
  uint uVar13;
  uint uVar14;
  int iVar15;
  int iVar16;
  longlong unaff_GS_OFFSET;
  undefined4 extraout_XMM0_Da;
  float fVar17;
  float fVar18;
  float fVar19;
  float fVar20;
  float fVar21;
  float fVar22;
  float fVar23;
  undefined8 uStack0000000000000058;
  undefined8 in_stack_00000060;
  undefined8 uStack0000000000000068;
  longlong in_stack_00000070;
  int in_stack_00000078;
  uint uStack0000000000000120;
  int iStack0000000000000128;
  int iStack0000000000000130;
  
  plVar4 = (longlong *)func_0x000144df43b0();
  lVar5 = (**(code **)(*plVar4 + 0x228))(plVar4);
  fVar1 = _DAT_145937014;
  *(int *)(unaff_RSI + 0xd360) = *(int *)(unaff_RSI + 0xd360) + 1;
  FUN_141831fb0(extraout_XMM0_Da,fVar1 / *(float *)(unaff_RSI + 0xd368));
  fVar2 = _DAT_145d9473c;
  iVar15 = 0;
  iVar16 = 0;
  uVar6 = (ulonglong)__tls_index;
  fVar20 = *(float *)(unaff_RSI + 0xd35c) / _DAT_145dd3f94;
  iStack0000000000000128 = 0;
  uStack0000000000000120 = 0;
  iStack0000000000000130 = 0;
  fVar21 = *(float *)(unaff_RSI + 0xd358) / _DAT_145dd3f94;
  fVar22 = *(float *)(unaff_RSI + 0xd354) / _DAT_145dd3f94;
  fVar23 = *(float *)(unaff_RSI + 0xd350) / _DAT_145dd3f94;
  do {
    uVar11 = uStack0000000000000120 & 1;
    uStack0000000000000068 = 0;
    in_stack_00000070 = 0;
    in_stack_00000078 = iStack0000000000000130 + *(int *)(unaff_RSI + 0xd360) * -0x61c8864f;
    if ((int)uVar11 < *(int *)(unaff_RSI + 0x160)) {
      uVar13 = (int)uStack0000000000000120 >> 1 & 1;
      do {
        if ((int)uVar13 < *(int *)(unaff_RSI + 0x164)) {
          uVar14 = (int)uStack0000000000000120 >> 2 & 1;
          uVar12 = uVar13;
          do {
            iVar15 = *(int *)(unaff_RSI + 0x15c);
            uVar10 = uVar14;
            if ((int)uVar14 < iVar15) {
              do {
                if (*(char *)((ulonglong)
                              (iVar15 * (uVar11 * *(int *)(unaff_RSI + 0x164) + uVar12) + uVar10) +
                             *(longlong *)(unaff_RSI + 0xd2f8)) != '\0') {
                  iVar16 = iVar16 + 1;
                  fVar19 = fVar21 - ((float)(int)uVar12 + fVar2);
                  fVar17 = fVar23 - ((float)(int)uVar10 + fVar2);
                  fVar18 = fVar22 - ((float)(int)uVar11 + fVar2);
                  fVar17 = (float)FUN_1458b9110(fVar17 * fVar17 + fVar18 * fVar18 + fVar19 * fVar19)
                  ;
                  if (fVar17 <= fVar20 + fVar1) {
                    uVar9 = uStack0000000000000068 & 0xffffffff;
                    if ((int)uStack0000000000000068 == uStack0000000000000068._4_4_) {
                      FUN_140a9e480(&uStack0000000000000068,(int)uStack0000000000000068 + 1);
                      uVar9 = uStack0000000000000068 & 0xffffffff;
                      uStack0000000000000068 =
                           CONCAT44(uStack0000000000000068._4_4_,(int)uStack0000000000000068 + 1);
                      *(uint *)(in_stack_00000070 + uVar9 * 0xc) = uVar10;
                      *(uint *)(in_stack_00000070 + 4 + uVar9 * 0xc) = uVar11;
                      *(uint *)(in_stack_00000070 + 8 + uVar9 * 0xc) = uVar12;
                    }
                    else {
                      uStack0000000000000068 =
                           CONCAT44(uStack0000000000000068._4_4_,(int)uStack0000000000000068 + 1);
                      *(uint *)(in_stack_00000070 + uVar9 * 0xc) = uVar10;
                      *(uint *)(in_stack_00000070 + 4 + uVar9 * 0xc) = uVar11;
                      *(uint *)(in_stack_00000070 + 8 + uVar9 * 0xc) = uVar12;
                    }
                  }
                }
                iVar15 = *(int *)(unaff_RSI + 0x15c);
                uVar10 = uVar10 + 2;
              } while ((int)uVar10 < iVar15);
            }
            uVar12 = uVar12 + 2;
          } while ((int)uVar12 < *(int *)(unaff_RSI + 0x164));
        }
        uVar3 = _DAT_1496d6908;
        uVar11 = uVar11 + 2;
      } while ((int)uVar11 < *(int *)(unaff_RSI + 0x160));
      if ((int)uStack0000000000000068 == 0) {
        iVar15 = iStack0000000000000128;
        goto LAB_141839368;
      }
      iVar15 = iStack0000000000000128 + (int)uStack0000000000000068;
      if ((*(int *)(*(longlong *)(*(longlong *)(unaff_GS_OFFSET + 0x58) + uVar6 * 8) + 0x1018) <
           _DAT_149528548) && (FUN_14588fb6c(&DAT_149528548), _DAT_149528548 == -1)) {
        FUN_144d86a00(&DAT_149528540,&UNK_14619b330,1);
        FUN_14588fae8(&UNK_1458ed070);
        FUN_14588fb00(&DAT_149528548);
      }
      puVar7 = (undefined8 *)FUN_144d5e2b0(0x20,0);
      if (puVar7 == (undefined8 *)0x0) {
        puVar7 = (undefined8 *)0x0;
      }
      else {
        *puVar7 = &UNK_14619b9a0;
      }
      puVar7[2] = FUN_14182e390;
      puVar7[3] = &uStack0000000000000068;
      puVar7[1] = unaff_RSI;
      uStack0000000000000058 = 0;
      in_stack_00000060 = 0;
      FUN_1450655f0(uVar3,&uStack0000000000000058,0,0,puVar7);
      FUN_144e6f8b0(&uStack0000000000000058);
      FUN_14506e060(_DAT_1496d6908);
      iStack0000000000000128 = iVar15;
      if (in_stack_00000070 != 0) {
        uStack0000000000000068 = uStack0000000000000068 & 0xffffffff00000000;
        FUN_144d5e390(in_stack_00000070,0);
      }
    }
    else {
LAB_141839368:
      if (in_stack_00000070 != 0) {
        uStack0000000000000068 = uStack0000000000000068 & 0xffffffff00000000;
        FUN_144d5e390(in_stack_00000070,0);
      }
    }
    uStack0000000000000120 = uStack0000000000000120 + 1;
    iStack0000000000000130 = iStack0000000000000130 + 0x9e37;
    if (0x4f1b7 < iStack0000000000000130) {
      *(int *)(unaff_RSI + 0xd3c4) = iVar15;
      *(int *)(unaff_RSI + 0xd3c8) = iVar16;
      plVar4 = (longlong *)func_0x000144df43b0();
      lVar8 = (**(code **)(*plVar4 + 0x228))(plVar4);
      *(float *)(unaff_RSI + 0xd3cc) = (float)(ulonglong)(lVar8 - lVar5) / _DAT_145937050;
      return;
    }
  } while( true );
}


