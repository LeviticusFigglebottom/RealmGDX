
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141839361(void)

{
  undefined8 uVar1;
  undefined8 *puVar2;
  longlong *plVar3;
  longlong lVar4;
  int iVar5;
  ulonglong uVar6;
  uint uVar7;
  uint uVar8;
  uint uVar9;
  longlong unaff_RSI;
  uint uVar10;
  uint uVar11;
  longlong unaff_R13;
  uint uVar12;
  int unaff_R14D;
  int unaff_R15D;
  longlong unaff_GS_OFFSET;
  float fVar13;
  float fVar14;
  float fVar15;
  float unaff_XMM6_Da;
  float unaff_XMM7_Da;
  float unaff_XMM8_Da;
  float unaff_XMM9_Da;
  float unaff_XMM10_Da;
  longlong in_stack_00000050;
  undefined8 uStack0000000000000058;
  undefined8 in_stack_00000060;
  undefined8 uStack0000000000000068;
  longlong in_stack_00000070;
  int in_stack_00000078;
  uint in_stack_00000120;
  int in_stack_00000128;
  int in_stack_00000130;
  longlong in_stack_00000138;
  
code_r0x000141839361:
  do {
    uVar8 = in_stack_00000120;
    in_stack_00000120 = uVar8;
    if (in_stack_00000070 != 0) {
      uStack0000000000000068 = CONCAT44(uStack0000000000000068._4_4_,(int)unaff_R13);
      FUN_144d5e390(in_stack_00000070,0);
      in_stack_00000120 = uVar8;
    }
    while( true ) {
      uVar8 = in_stack_00000120 + 1;
      in_stack_00000130 = in_stack_00000130 + 0x9e37;
      in_stack_00000120 = uVar8;
      if (0x4f1b7 < in_stack_00000130) {
        *(int *)(unaff_RSI + 0xd3c4) = unaff_R14D;
        *(int *)(unaff_RSI + 0xd3c8) = unaff_R15D;
        plVar3 = (longlong *)func_0x000144df43b0();
        lVar4 = (**(code **)(*plVar3 + 0x228))(plVar3);
        *(float *)(unaff_RSI + 0xd3cc) =
             (float)(ulonglong)(lVar4 - in_stack_00000050) / _DAT_145937050;
        return;
      }
      uVar9 = uVar8 & 1;
      uStack0000000000000068 = 0;
      in_stack_00000078 = in_stack_00000130 + *(int *)(unaff_RSI + 0xd360) * -0x61c8864f;
      in_stack_00000070 = unaff_R13;
      if (*(int *)(unaff_RSI + 0x160) <= (int)uVar9) break;
      uVar11 = (int)uVar8 >> 1 & 1;
      do {
        if ((int)uVar11 < *(int *)(unaff_RSI + 0x164)) {
          uVar12 = (int)uVar8 >> 2 & 1;
          uVar10 = uVar11;
          do {
            iVar5 = *(int *)(unaff_RSI + 0x15c);
            uVar7 = uVar12;
            if ((int)uVar12 < iVar5) {
              do {
                if (*(char *)((ulonglong)
                              (iVar5 * (uVar9 * *(int *)(unaff_RSI + 0x164) + uVar10) + uVar7) +
                             *(longlong *)(unaff_RSI + 0xd2f8)) != '\0') {
                  unaff_R15D = unaff_R15D + 1;
                  fVar15 = unaff_XMM8_Da - ((float)(int)uVar10 + unaff_XMM6_Da);
                  fVar13 = unaff_XMM10_Da - ((float)(int)uVar7 + unaff_XMM6_Da);
                  fVar14 = unaff_XMM9_Da - ((float)(int)uVar9 + unaff_XMM6_Da);
                  fVar13 = (float)FUN_1458b9110(fVar13 * fVar13 + fVar14 * fVar14 + fVar15 * fVar15)
                  ;
                  if (fVar13 <= unaff_XMM7_Da) {
                    uVar6 = uStack0000000000000068 & 0xffffffff;
                    if ((int)uStack0000000000000068 == uStack0000000000000068._4_4_) {
                      FUN_140a9e480(&uStack0000000000000068,(int)uStack0000000000000068 + 1);
                      uVar6 = uStack0000000000000068 & 0xffffffff;
                      uStack0000000000000068 =
                           CONCAT44(uStack0000000000000068._4_4_,(int)uStack0000000000000068 + 1);
                      *(uint *)(in_stack_00000070 + uVar6 * 0xc) = uVar7;
                      *(uint *)(in_stack_00000070 + 4 + uVar6 * 0xc) = uVar9;
                      *(uint *)(in_stack_00000070 + 8 + uVar6 * 0xc) = uVar10;
                    }
                    else {
                      uStack0000000000000068 =
                           CONCAT44(uStack0000000000000068._4_4_,(int)uStack0000000000000068 + 1);
                      *(uint *)(in_stack_00000070 + uVar6 * 0xc) = uVar7;
                      *(uint *)(in_stack_00000070 + 4 + uVar6 * 0xc) = uVar9;
                      *(uint *)(in_stack_00000070 + 8 + uVar6 * 0xc) = uVar10;
                    }
                  }
                }
                iVar5 = *(int *)(unaff_RSI + 0x15c);
                uVar7 = uVar7 + 2;
              } while ((int)uVar7 < iVar5);
            }
            uVar10 = uVar10 + 2;
          } while ((int)uVar10 < *(int *)(unaff_RSI + 0x164));
        }
        uVar1 = _DAT_1496d6908;
        uVar9 = uVar9 + 2;
      } while ((int)uVar9 < *(int *)(unaff_RSI + 0x160));
      unaff_R13 = 0;
      unaff_R14D = in_stack_00000128;
      if ((int)uStack0000000000000068 == 0) goto code_r0x000141839361;
      unaff_R14D = in_stack_00000128 + (int)uStack0000000000000068;
      in_stack_00000128 = unaff_R14D;
      if ((*(int *)(*(longlong *)(*(longlong *)(unaff_GS_OFFSET + 0x58) + in_stack_00000138 * 8) +
                   0x1018) < _DAT_149528548) &&
         (FUN_14588fb6c(&DAT_149528548), _DAT_149528548 == -1)) {
        FUN_144d86a00(&DAT_149528540,&UNK_14619b330,1);
        FUN_14588fae8(&UNK_1458ed070);
        FUN_14588fb00(&DAT_149528548);
      }
      puVar2 = (undefined8 *)FUN_144d5e2b0(0x20,0);
      if (puVar2 == (undefined8 *)0x0) {
        puVar2 = (undefined8 *)0x0;
      }
      else {
        *puVar2 = &UNK_14619b9a0;
      }
      puVar2[2] = FUN_14182e390;
      puVar2[3] = &uStack0000000000000068;
      puVar2[1] = unaff_RSI;
      uStack0000000000000058 = 0;
      in_stack_00000060 = 0;
      FUN_1450655f0(uVar1,&uStack0000000000000058,0,0,puVar2);
      FUN_144e6f8b0(&uStack0000000000000058);
      FUN_14506e060(_DAT_1496d6908);
      if (in_stack_00000070 != 0) {
        uStack0000000000000068 = uStack0000000000000068 & 0xffffffff00000000;
        FUN_144d5e390(in_stack_00000070,0);
      }
    }
  } while( true );
}


