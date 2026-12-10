
void FUN_141845fb0(undefined8 param_1,longlong param_2,longlong param_3,longlong param_4,
                  ulonglong param_5)

{
  longlong lVar1;
  float *pfVar2;
  float *pfVar3;
  undefined8 uVar4;
  longlong lVar5;
  longlong lVar6;
  float *pfVar7;
  longlong lVar8;
  float fVar9;
  ulonglong in_stack_ffffffffffffffc8;
  
  if (0x10 < param_3 - param_2) {
    do {
      if (param_5 == 0) {
        FUN_141847150(param_1,param_2,param_3,param_3,param_4);
        return;
      }
      param_5 = param_5 - 1;
      lVar1 = param_3 + -1;
      lVar5 = param_3 - param_2;
      if (lVar5 < 0) {
        lVar5 = lVar5 + 1;
      }
      fVar9 = *(float *)(param_4 + param_2 * 8);
      lVar5 = (lVar5 >> 1) + param_2;
      pfVar7 = (float *)(param_4 + lVar5 * 8);
      if (fVar9 < *pfVar7 || fVar9 == *pfVar7) {
        pfVar7 = (float *)(param_4 + lVar1 * 8);
        if (fVar9 < *pfVar7 || fVar9 == *pfVar7) {
          fVar9 = *(float *)(param_4 + lVar5 * 8);
          goto LAB_14184605a;
        }
        lVar5 = param_2;
      }
      else {
        fVar9 = *(float *)(param_4 + lVar5 * 8);
        pfVar7 = (float *)(param_4 + lVar1 * 8);
        if (fVar9 < *pfVar7 || fVar9 == *pfVar7) {
          fVar9 = *(float *)(param_4 + param_2 * 8);
          lVar5 = param_2;
LAB_14184605a:
          pfVar7 = (float *)(param_4 + lVar1 * 8);
          if (*pfVar7 <= fVar9 && fVar9 != *pfVar7) {
            lVar5 = lVar1;
          }
        }
      }
      lVar6 = param_2;
      pfVar7 = (float *)(param_4 + lVar5 * 8);
      lVar8 = param_3;
LAB_141846070:
      if (lVar6 != lVar5) {
        do {
          if (*(float *)(param_4 + lVar6 * 8) <= *pfVar7) break;
          if (lVar6 == lVar1) {
            in_stack_ffffffffffffffc8 = in_stack_ffffffffffffffc8 & 0xffffffffffffff00;
            FUN_144d5d2d0(&UNK_14619e260,&UNK_145d94648,0xb0,&UNK_145d94618,
                          in_stack_ffffffffffffffc8,0);
            break;
          }
          lVar6 = lVar6 + 1;
        } while (lVar6 != lVar5);
      }
      lVar8 = lVar8 + -1;
      if (lVar8 != lVar5) {
        do {
          pfVar2 = (float *)(param_4 + lVar8 * 8);
          if (*pfVar7 < *pfVar2 || *pfVar7 == *pfVar2) break;
          if (lVar8 == param_2) {
            in_stack_ffffffffffffffc8 = in_stack_ffffffffffffffc8 & 0xffffffffffffff00;
            FUN_144d5d2d0(&UNK_14619e260,&UNK_145d94648,0xb7,&UNK_145d94618,
                          in_stack_ffffffffffffffc8,0);
            break;
          }
          lVar8 = lVar8 + -1;
        } while (lVar8 != lVar5);
      }
      if (lVar6 < lVar8) {
        pfVar2 = (float *)(param_4 + lVar6 * 8);
        pfVar3 = (float *)(param_4 + lVar8 * 8);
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
      in_stack_ffffffffffffffc8 = param_5;
      FUN_141845fb0(param_1,lVar6,param_3,param_4,param_5);
      param_3 = lVar6;
    } while (0x10 < lVar6 - param_2);
  }
  return;
}


