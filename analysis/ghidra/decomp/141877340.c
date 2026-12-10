
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

float FUN_141877340(undefined8 param_1,undefined8 param_2,int param_3)

{
  uint uVar1;
  uint uVar2;
  uint uVar3;
  undefined1 in_XMM0 [16];
  undefined8 in_XMM1_Qb;
  float fVar4;
  float fVar5;
  undefined1 auVar6 [16];
  undefined1 auVar7 [16];
  float fVar8;
  float fVar9;
  float fVar10;
  
  auVar6._8_4_ = (int)in_XMM1_Qb;
  auVar6._0_8_ = param_2;
  auVar6._12_4_ = (int)((ulonglong)in_XMM1_Qb >> 0x20);
  auVar6 = roundss(ZEXT816(0),auVar6,1);
  auVar7 = roundss(ZEXT816(0),in_XMM0,1);
  fVar8 = (float)param_2 - (float)(int)auVar6._0_4_;
  fVar4 = in_XMM0._0_4_ - (float)(int)auVar7._0_4_;
  fVar10 = (_DAT_14593ca70 - fVar8 * _DAT_14593ca6c) * fVar8 * fVar8;
  uVar3 = param_3 * 0x27d4eb2f + (int)auVar6._0_4_ * 0x7fffffff + (int)auVar7._0_4_ * 0x165667b1;
  fVar9 = (_DAT_14593ca70 - fVar4 * _DAT_14593ca6c) * fVar4 * fVar4;
  uVar2 = (uVar3 >> 0xd ^ uVar3) * 0x4bf19f61;
  uVar1 = (uVar3 + 0x165667b1 >> 0xd ^ uVar3 + 0x165667b1) * 0x4bf19f61;
  fVar5 = (float)((double)(uVar2 >> 0x10 ^ uVar2) / _DAT_1461a1a00);
  uVar2 = (uVar3 + 0x7fffffff >> 0xd ^ uVar3 + 0x7fffffff) * 0x4bf19f61;
  fVar8 = (float)((double)(uVar1 ^ uVar1 >> 0x10) / _DAT_1461a1a00);
  uVar1 = (uVar3 + 0x965667b0 >> 0xd ^ uVar3 + 0x965667b0) * 0x4bf19f61;
  fVar4 = (float)((double)(uVar2 ^ uVar2 >> 0x10) / _DAT_1461a1a00);
  return (fVar8 - fVar5) * fVar9 + fVar5 + (fVar4 - fVar5) * fVar10 +
         (((fVar5 - fVar8) - fVar4) + (float)((double)(uVar1 ^ uVar1 >> 0x10) / _DAT_1461a1a00)) *
         fVar9 * fVar10;
}


