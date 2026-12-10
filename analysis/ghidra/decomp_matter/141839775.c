
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141839775(undefined8 param_1,undefined8 param_2,int param_3,int param_4)

{
  code *pcVar1;
  float fVar2;
  float fVar3;
  float fVar4;
  int unaff_EBX;
  uint uVar5;
  int unaff_ESI;
  longlong unaff_RDI;
  float *unaff_R12;
  int unaff_R13D;
  int unaff_R15D;
  float fVar6;
  float fVar7;
  float fVar8;
  float unaff_XMM8_Da;
  float unaff_XMM14_Da;
  int in_stack_00000050;
  int in_stack_00000160;
  int in_stack_00000168;
  int in_stack_00000170;
  
  fVar4 = _DAT_14619e43c;
  fVar3 = _DAT_145d9473c;
  fVar2 = _DAT_145937014;
  do {
    if (unaff_EBX <= param_3) {
      do {
        if (unaff_ESI <= unaff_R13D) {
          do {
            fVar7 = unaff_R12[1] - ((float)unaff_R15D + fVar3);
            fVar8 = unaff_R12[2] - ((float)unaff_EBX + fVar3);
            fVar6 = *unaff_R12 - ((float)unaff_ESI + fVar3);
            fVar6 = (float)FUN_1458b9110(fVar6 * fVar6 + fVar7 * fVar7 + fVar8 * fVar8);
            if (fVar6 <= unaff_XMM8_Da) {
              uVar5 = (unaff_R15D * *(int *)(unaff_RDI + 0x158) + unaff_EBX) *
                      *(int *)(unaff_RDI + 0x150) + unaff_ESI;
              if (*(uint *)(unaff_RDI + 0xd1d8) <= uVar5) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar5,*(uint *)(unaff_RDI + 0xd1d8)
                             );
                FUN_144d5cf00();
                pcVar1 = (code *)swi(3);
                (*pcVar1)();
                return;
              }
              fVar7 = (fVar2 - fVar6 / unaff_XMM8_Da) * unaff_XMM14_Da +
                      *(float *)(*(longlong *)(unaff_RDI + 0xd1e0) + (ulonglong)uVar5 * 4);
              if (fVar7 <= fVar4) {
                fVar7 = fVar4;
              }
              if (*(uint *)(unaff_RDI + 0xd1d8) <= uVar5) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar5,*(uint *)(unaff_RDI + 0xd1d8)
                             );
                FUN_144d5cf00();
                pcVar1 = (code *)swi(3);
                (*pcVar1)();
                return;
              }
              *(float *)(*(longlong *)(unaff_RDI + 0xd1e0) + (ulonglong)uVar5 * 4) = fVar7;
              FUN_141839410(fVar6,unaff_ESI,unaff_R15D,unaff_EBX,0x28);
            }
            unaff_ESI = unaff_ESI + 1;
          } while (unaff_ESI <= unaff_R13D);
          param_3 = in_stack_00000160;
          unaff_ESI = in_stack_00000170;
        }
        unaff_EBX = unaff_EBX + 1;
      } while (unaff_EBX <= param_3);
      unaff_EBX = in_stack_00000168;
      param_4 = in_stack_00000050;
    }
    unaff_R15D = unaff_R15D + 1;
    if (param_4 < unaff_R15D) {
      return;
    }
  } while( true );
}


