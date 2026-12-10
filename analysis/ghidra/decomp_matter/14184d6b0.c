
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14184d6b0(longlong param_1)

{
  float fVar1;
  float fVar2;
  undefined8 uVar3;
  undefined4 uVar4;
  longlong *plVar5;
  longlong lVar6;
  ulonglong uVar7;
  undefined8 *puVar8;
  ulonglong uVar9;
  uint uVar10;
  longlong lVar11;
  uint uVar12;
  uint uVar13;
  uint uVar14;
  uint uVar15;
  int iVar16;
  int iVar17;
  longlong unaff_GS_OFFSET;
  float fVar18;
  float fVar19;
  float fVar20;
  float fVar21;
  float fVar22;
  float fVar23;
  float fVar24;
  uint uStackX_8;
  int iStackX_10;
  int iStackX_18;
  uint in_stack_ffffffffffffff10;
  undefined8 uStack_c0;
  undefined8 uStack_b8;
  undefined8 uStack_b0;
  longlong lStack_a8;
  int iStack_a0;
  
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  if (*(int *)(param_1 + 0x168) == 0) {
    FUN_144d5cf20(&UNK_14619b368,&UNK_14619ae60,0x228,&UNK_14619b2f8,&UNK_14619b348,
                  in_stack_ffffffffffffff10 & 0xffffff00,0);
    return;
  }
  plVar5 = (longlong *)func_0x000144df43b0();
  lVar6 = (**(code **)(*plVar5 + 0x228))(plVar5);
  fVar1 = _DAT_145937014;
  *(int *)(param_1 + 0xd360) = *(int *)(param_1 + 0xd360) + 1;
  FUN_141831fb0(param_1,fVar1 / *(float *)(param_1 + 0xd368));
  fVar2 = _DAT_145d9473c;
  iVar16 = 0;
  iVar17 = 0;
  uVar7 = (ulonglong)__tls_index;
  fVar21 = *(float *)(param_1 + 0xd35c) / _DAT_145dd3f94;
  iStackX_10 = 0;
  uStackX_8 = 0;
  iStackX_18 = 0;
  fVar22 = *(float *)(param_1 + 0xd358) / _DAT_145dd3f94;
  fVar23 = *(float *)(param_1 + 0xd354) / _DAT_145dd3f94;
  fVar24 = *(float *)(param_1 + 0xd350) / _DAT_145dd3f94;
  do {
    uVar12 = uStackX_8 & 1;
    uStack_b0 = 0;
    lStack_a8 = 0;
    iStack_a0 = iStackX_18 + *(int *)(param_1 + 0xd360) * -0x61c8864f;
    if ((int)uVar12 < *(int *)(param_1 + 0x160)) {
      uVar14 = (int)uStackX_8 >> 1 & 1;
      do {
        if ((int)uVar14 < *(int *)(param_1 + 0x164)) {
          uVar15 = (int)uStackX_8 >> 2 & 1;
          uVar13 = uVar14;
          do {
            iVar16 = *(int *)(param_1 + 0x15c);
            uVar10 = uVar15;
            if ((int)uVar15 < iVar16) {
              do {
                if (*(char *)((ulonglong)
                              (iVar16 * (uVar12 * *(int *)(param_1 + 0x164) + uVar13) + uVar10) +
                             *(longlong *)(param_1 + 0xd2f8)) != '\0') {
                  iVar17 = iVar17 + 1;
                  fVar20 = fVar22 - ((float)(int)uVar13 + fVar2);
                  fVar18 = fVar24 - ((float)(int)uVar10 + fVar2);
                  fVar19 = fVar23 - ((float)(int)uVar12 + fVar2);
                  fVar18 = (float)FUN_1458b9110(fVar18 * fVar18 + fVar19 * fVar19 + fVar20 * fVar20)
                  ;
                  if (fVar18 <= fVar21 + fVar1) {
                    uVar9 = uStack_b0 & 0xffffffff;
                    if ((int)uStack_b0 == uStack_b0._4_4_) {
                      FUN_140a9e480(&uStack_b0,(int)uStack_b0 + 1);
                      uVar9 = uStack_b0 & 0xffffffff;
                      uStack_b0 = CONCAT44(uStack_b0._4_4_,(int)uStack_b0 + 1);
                      *(uint *)(lStack_a8 + uVar9 * 0xc) = uVar10;
                      *(uint *)(lStack_a8 + 4 + uVar9 * 0xc) = uVar12;
                      *(uint *)(lStack_a8 + 8 + uVar9 * 0xc) = uVar13;
                    }
                    else {
                      uStack_b0 = CONCAT44(uStack_b0._4_4_,(int)uStack_b0 + 1);
                      *(uint *)(lStack_a8 + uVar9 * 0xc) = uVar10;
                      *(uint *)(lStack_a8 + 4 + uVar9 * 0xc) = uVar12;
                      *(uint *)(lStack_a8 + 8 + uVar9 * 0xc) = uVar13;
                    }
                  }
                }
                iVar16 = *(int *)(param_1 + 0x15c);
                uVar10 = uVar10 + 2;
              } while ((int)uVar10 < iVar16);
            }
            uVar13 = uVar13 + 2;
          } while ((int)uVar13 < *(int *)(param_1 + 0x164));
        }
        uVar3 = _DAT_1496d6908;
        uVar12 = uVar12 + 2;
      } while ((int)uVar12 < *(int *)(param_1 + 0x160));
      if ((int)uStack_b0 == 0) {
        iVar16 = iStackX_10;
        goto LAB_141839368;
      }
      iVar16 = iStackX_10 + (int)uStack_b0;
      if ((*(int *)(*(longlong *)(*(longlong *)(unaff_GS_OFFSET + 0x58) + uVar7 * 8) + 0x1018) <
           _DAT_149528548) && (FUN_14588fb6c(&DAT_149528548), _DAT_149528548 == -1)) {
        FUN_144d86a00(&DAT_149528540,&UNK_14619b330,1);
        FUN_14588fae8(&UNK_1458ed070);
        FUN_14588fb00(&DAT_149528548);
      }
      lVar11 = _DAT_149528540 + 8;
      if (_DAT_149528540 == 0) {
        lVar11 = 0x149551cc8;
      }
      uVar4 = (int)uStack_b0;
      puVar8 = (undefined8 *)FUN_144d5e2b0(0x20,0);
      if (puVar8 == (undefined8 *)0x0) {
        puVar8 = (undefined8 *)0x0;
      }
      else {
        *puVar8 = &UNK_14619b9a0;
      }
      puVar8[2] = FUN_14182e390;
      puVar8[3] = &uStack_b0;
      puVar8[1] = param_1;
      uStack_c0 = 0;
      uStack_b8 = 0;
      FUN_1450655f0(uVar3,&uStack_c0,0,0,puVar8,uVar4,0xffffffff,1,lVar11);
      FUN_144e6f8b0(&uStack_c0);
      FUN_14506e060(_DAT_1496d6908);
      iStackX_10 = iVar16;
      if (lStack_a8 != 0) {
        uStack_b0 = uStack_b0 & 0xffffffff00000000;
        FUN_144d5e390(lStack_a8,0);
      }
    }
    else {
LAB_141839368:
      if (lStack_a8 != 0) {
        uStack_b0 = uStack_b0 & 0xffffffff00000000;
        FUN_144d5e390(lStack_a8,0);
      }
    }
    uStackX_8 = uStackX_8 + 1;
    iStackX_18 = iStackX_18 + 0x9e37;
    if (0x4f1b7 < iStackX_18) {
      *(int *)(param_1 + 0xd3c4) = iVar16;
      *(int *)(param_1 + 0xd3c8) = iVar17;
      plVar5 = (longlong *)func_0x000144df43b0();
      lVar11 = (**(code **)(*plVar5 + 0x228))(plVar5);
      *(float *)(param_1 + 0xd3cc) = (float)(ulonglong)(lVar11 - lVar6) / _DAT_145937050;
      return;
    }
  } while( true );
}


