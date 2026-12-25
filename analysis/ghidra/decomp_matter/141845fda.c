
void FUN_141845fda(undefined8 param_1)

{
  longlong lVar1;
  float *pfVar2;
  float *pfVar3;
  undefined8 uVar4;
  longlong lVar5;
  undefined8 unaff_RBX;
  longlong lVar6;
  undefined8 unaff_RBP;
  float *pfVar7;
  undefined8 unaff_RSI;
  undefined8 unaff_RDI;
  longlong lVar8;
  longlong in_R11;
  undefined8 unaff_R12;
  longlong unaff_R13;
  longlong unaff_R14;
  longlong unaff_R15;
  float fVar9;
  ulonglong in_stack_00000020;
  undefined8 in_stack_00000060;
  ulonglong in_stack_00000080;
  
  *(undefined8 *)(in_R11 + 0x10) = unaff_RBX;
  *(undefined8 *)(in_R11 + 0x18) = unaff_RBP;
  *(undefined8 *)(in_R11 + 0x20) = unaff_RSI;
  *(undefined8 *)(in_R11 + -0x20) = unaff_RDI;
  *(undefined8 *)(in_R11 + -0x28) = unaff_R12;
  do {
    if (in_stack_00000080 == 0) {
      FUN_141847150(param_1);
      return;
    }
    in_stack_00000080 = in_stack_00000080 - 1;
    lVar1 = unaff_R13 + -1;
    lVar5 = unaff_R13 - unaff_R15;
    if (lVar5 < 0) {
      lVar5 = lVar5 + 1;
    }
    fVar9 = *(float *)(unaff_R14 + unaff_R15 * 8);
    lVar5 = (lVar5 >> 1) + unaff_R15;
    pfVar7 = (float *)(unaff_R14 + lVar5 * 8);
    if (fVar9 < *pfVar7 || fVar9 == *pfVar7) {
      pfVar7 = (float *)(unaff_R14 + lVar1 * 8);
      if (fVar9 < *pfVar7 || fVar9 == *pfVar7) {
        fVar9 = *(float *)(unaff_R14 + lVar5 * 8);
        goto LAB_14184605a;
      }
      lVar5 = unaff_R15;
    }
    else {
      fVar9 = *(float *)(unaff_R14 + lVar5 * 8);
      pfVar7 = (float *)(unaff_R14 + lVar1 * 8);
      if (fVar9 < *pfVar7 || fVar9 == *pfVar7) {
        fVar9 = *(float *)(unaff_R14 + unaff_R15 * 8);
        lVar5 = unaff_R15;
LAB_14184605a:
        pfVar7 = (float *)(unaff_R14 + lVar1 * 8);
        if (*pfVar7 <= fVar9 && fVar9 != *pfVar7) {
          lVar5 = lVar1;
        }
      }
    }
    lVar6 = unaff_R15;
    pfVar7 = (float *)(unaff_R14 + lVar5 * 8);
    lVar8 = unaff_R13;
LAB_141846070:
    if (lVar6 != lVar5) {
      do {
        if (*(float *)(unaff_R14 + lVar6 * 8) <= *pfVar7) break;
        if (lVar6 == lVar1) {
          in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
          FUN_144d5d2d0(&UNK_14619e260,&UNK_145d94648,0xb0,&UNK_145d94618,in_stack_00000020);
          break;
        }
        lVar6 = lVar6 + 1;
      } while (lVar6 != lVar5);
    }
    lVar8 = lVar8 + -1;
    if (lVar8 != lVar5) {
      do {
        pfVar2 = (float *)(unaff_R14 + lVar8 * 8);
        if (*pfVar7 < *pfVar2 || *pfVar7 == *pfVar2) break;
        if (lVar8 == unaff_R15) {
          in_stack_00000020 = in_stack_00000020 & 0xffffffffffffff00;
          FUN_144d5d2d0(&UNK_14619e260,&UNK_145d94648,0xb7,&UNK_145d94618,in_stack_00000020);
          break;
        }
        lVar8 = lVar8 + -1;
      } while (lVar8 != lVar5);
    }
    if (lVar6 < lVar8) {
      pfVar2 = (float *)(unaff_R14 + lVar6 * 8);
      pfVar3 = (float *)(unaff_R14 + lVar8 * 8);
      if (pfVar7 == pfVar2) {
        uVar4 = *(undefined8 *)pfVar2;
        lVar6 = lVar6 + 1;
        *(undefined8 *)pfVar2 = *(undefined8 *)pfVar3;
        *(undefined8 *)pfVar3 = uVar4;
        pfVar7 = pfVar3;
      }
      else {
        uVar4 = *(undefined8 *)pfVar2;
        if (pfVar7 == pfVar3) {
          pfVar7 = pfVar2;
        }
        *(undefined8 *)pfVar2 = *(undefined8 *)pfVar3;
        lVar6 = lVar6 + 1;
        *(undefined8 *)pfVar3 = uVar4;
      }
      goto LAB_141846070;
    }
    in_stack_00000020 = in_stack_00000080;
    FUN_141845fb0(in_stack_00000060,lVar6,unaff_R13);
    param_1 = in_stack_00000060;
    unaff_R13 = lVar6;
    if (lVar6 - unaff_R15 < 0x11) {
      return;
    }
  } while( true );
}


