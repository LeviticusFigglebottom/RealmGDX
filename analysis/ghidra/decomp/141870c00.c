
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141870c00(int param_1,int param_2,float *param_3,int param_4)

{
  int iVar1;
  longlong lVar2;
  code *pcVar3;
  float fVar4;
  longlong lVar5;
  uint uVar6;
  uint uVar7;
  uint uVar8;
  int unaff_EBX;
  ulonglong uVar9;
  char cVar10;
  longlong unaff_RDI;
  int in_R10D;
  int in_R11D;
  longlong unaff_R13;
  ulonglong uVar11;
  longlong unaff_R15;
  float in_XMM4_Da;
  float in_XMM5_Da;
  float unaff_XMM6_Da;
  float fVar12;
  float fVar13;
  float fVar14;
  float fVar15;
  float fVar16;
  float fVar17;
  float unaff_XMM14_Da;
  int in_stack_00000050;
  float fStack0000000000000054;
  int iStack0000000000000058;
  int iStack000000000000005c;
  int iStack0000000000000060;
  int iStack0000000000000064;
  float *in_stack_00000158;
  float in_stack_00000160;
  float in_stack_00000168;
  float fStack0000000000000170;
  int in_stack_00000178;
  float in_stack_00000180;
  undefined4 in_stack_00000188;
  char in_stack_00000190;
  
  fVar4 = _DAT_145d9473c;
  fVar12 = unaff_XMM6_Da - in_XMM5_Da;
  fStack0000000000000170 = fVar12;
  do {
    fVar17 = (((float)unaff_EBX + fVar4) - param_3[1]) / in_XMM4_Da;
    fVar16 = fVar12 * fVar17 + in_XMM5_Da;
    if (in_R10D <= param_4) {
      fVar12 = (float)unaff_EBX;
      fStack0000000000000054 = fVar12;
      do {
        if (param_2 <= param_1) {
          fVar15 = fVar12 * _DAT_1461a19f0;
          fVar12 = fVar12 * _DAT_145e72bb8;
          do {
            fVar13 = ((float)in_R10D + fVar4) - param_3[2];
            fVar14 = ((float)param_2 + fVar4) - *param_3;
            fVar13 = (float)FUN_1458b9110(fVar13 * fVar13 + fVar14 * fVar14);
            fVar14 = (float)func_0x0001458bbb30();
            fVar14 = (float)FUN_141877340((float)((double)fVar14 + _DAT_145937018) * _DAT_145ee6880
                                          + fVar12,fVar15,in_stack_00000188);
            if (fVar13 <= (unaff_XMM14_Da - fVar14 * in_stack_00000180) * fVar16) {
              fVar14 = fVar16;
              if (fVar16 <= unaff_XMM14_Da) {
                fVar14 = unaff_XMM14_Da;
              }
              uVar7 = param_2 * 0x165667b1 + unaff_EBX * 0x27d4eb2f + in_R10D * 0x7fffffff;
              uVar6 = (uVar7 >> 0xd ^ uVar7) * 0x4bf19f61;
              uVar7 = (unaff_EBX * *(int *)(unaff_R13 + 0x158) + in_R10D) *
                      *(int *)(unaff_R13 + 0x150) + param_2;
              uVar11 = (ulonglong)uVar7;
              cVar10 = (char)unaff_RDI;
              if (*(uint *)(unaff_R13 + 0x160) <= uVar7) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar11,*(uint *)(unaff_R13 + 0x160)
                             );
                FUN_144d5cf00();
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              if ((in_stack_00000190 == cVar10) ||
                 (*(char *)(uVar11 + *(longlong *)(unaff_R13 + 0x168)) == cVar10)) {
                lVar2 = *(longlong *)(unaff_R15 + 8);
                lVar5 = unaff_RDI;
                if (lVar2 != 0) {
                  lVar5 = *(longlong *)(lVar2 + -8);
                }
                uVar8 = (int)lVar5 - 1;
                uVar6 = (uint)((float)(int)lVar5 *
                              ((fVar13 / fVar14) * _DAT_145fa2414 + _DAT_14593ca68 +
                               fVar17 * _DAT_145dd1948 +
                              (float)((double)(uVar6 >> 0x10 ^ uVar6) / _DAT_1461a1a00) *
                              _DAT_145dd1948));
                uVar7 = (uint)unaff_RDI;
                if (-1 < (int)uVar6) {
                  uVar7 = uVar6;
                  if ((int)uVar8 < (int)uVar6) {
                    uVar7 = uVar8;
                  }
                  if ((int)uVar7 < 0) {
                    uVar9 = (ulonglong)(int)uVar7;
                    goto LAB_141870eed;
                  }
                }
                lVar5 = unaff_RDI;
                if (lVar2 != 0) {
                  lVar5 = *(longlong *)(lVar2 + -8);
                }
                uVar9 = (ulonglong)uVar7;
                if (lVar5 <= (longlong)uVar9) {
LAB_141870eed:
                  if (lVar2 != 0) {
                    unaff_RDI = *(longlong *)(lVar2 + -8);
                  }
                  FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar9,unaff_RDI);
                  FUN_144d5cf00();
                  pcVar3 = (code *)swi(3);
                  (*pcVar3)();
                  return;
                }
                iVar1 = *(int *)(*(longlong *)(unaff_R15 + 8) + uVar9 * 4);
                if ((-1 < iVar1) && (cVar10 = (char)iVar1, 0xff < iVar1)) {
                  cVar10 = -1;
                }
                *(char *)(uVar11 + *(longlong *)(unaff_R13 + 0x168)) = cVar10;
                unaff_EBX = in_stack_00000178;
              }
            }
            param_2 = param_2 + 1;
            param_3 = in_stack_00000158;
          } while (param_2 <= in_stack_00000050);
          param_4 = iStack000000000000005c;
          param_2 = iStack0000000000000058;
          fVar12 = fStack0000000000000054;
          param_1 = in_stack_00000050;
        }
        in_R10D = in_R10D + 1;
      } while (in_R10D <= param_4);
      in_XMM4_Da = in_stack_00000160;
      in_XMM5_Da = in_stack_00000168;
      fVar12 = fStack0000000000000170;
      in_R10D = iStack0000000000000060;
      in_R11D = iStack0000000000000064;
    }
    unaff_EBX = unaff_EBX + 1;
    in_stack_00000178 = unaff_EBX;
    if (in_R11D < unaff_EBX) {
      return;
    }
  } while( true );
}


