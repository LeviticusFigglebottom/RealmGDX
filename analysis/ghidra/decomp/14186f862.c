
void FUN_14186f862(float param_1,undefined8 param_2,undefined8 param_3,int param_4)

{
  undefined1 auVar1 [16];
  undefined1 auVar2 [16];
  undefined1 auVar3 [16];
  undefined1 auVar4 [16];
  undefined1 auVar5 [16];
  undefined1 auVar6 [16];
  undefined1 auVar7 [16];
  undefined1 auVar8 [16];
  undefined1 auVar9 [16];
  undefined1 auVar10 [16];
  longlong in_RAX;
  undefined8 unaff_RDI;
  int in_R10D;
  int in_R11D;
  float unaff_XMM8_Da;
  float fVar11;
  undefined4 unaff_XMM8_Db;
  undefined4 unaff_XMM8_Dc;
  undefined4 unaff_XMM8_Dd;
  float unaff_XMM11_Da;
  float unaff_XMM15_Da;
  float in_stack_000000b0;
  
  *(undefined8 *)(in_RAX + 0x10) = unaff_RDI;
  do {
    auVar6._4_4_ = unaff_XMM8_Db;
    auVar6._0_4_ = unaff_XMM8_Da * unaff_XMM15_Da;
    auVar6._8_4_ = unaff_XMM8_Dc;
    auVar6._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar6,1);
    auVar1._4_4_ = unaff_XMM8_Db;
    auVar1._0_4_ = unaff_XMM8_Da * param_1;
    auVar1._8_4_ = unaff_XMM8_Dc;
    auVar1._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar1,1);
    fVar11 = unaff_XMM8_Da * unaff_XMM11_Da;
    auVar7._4_4_ = unaff_XMM8_Db;
    auVar7._0_4_ = fVar11 * unaff_XMM15_Da;
    auVar7._8_4_ = unaff_XMM8_Dc;
    auVar7._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar7,1);
    auVar2._4_4_ = unaff_XMM8_Db;
    auVar2._0_4_ = fVar11 * in_stack_000000b0;
    auVar2._8_4_ = unaff_XMM8_Dc;
    auVar2._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar2,1);
    fVar11 = fVar11 * unaff_XMM11_Da;
    auVar8._4_4_ = unaff_XMM8_Db;
    auVar8._0_4_ = fVar11 * unaff_XMM15_Da;
    auVar8._8_4_ = unaff_XMM8_Dc;
    auVar8._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar8,1);
    auVar3._4_4_ = unaff_XMM8_Db;
    auVar3._0_4_ = fVar11 * in_stack_000000b0;
    auVar3._8_4_ = unaff_XMM8_Dc;
    auVar3._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar3,1);
    fVar11 = fVar11 * unaff_XMM11_Da;
    auVar9._4_4_ = unaff_XMM8_Db;
    auVar9._0_4_ = fVar11 * unaff_XMM15_Da;
    auVar9._8_4_ = unaff_XMM8_Dc;
    auVar9._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar9,1);
    auVar4._4_4_ = unaff_XMM8_Db;
    auVar4._0_4_ = fVar11 * in_stack_000000b0;
    auVar4._8_4_ = unaff_XMM8_Dc;
    auVar4._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar4,1);
    unaff_XMM8_Da = fVar11 * unaff_XMM11_Da;
    in_R10D = in_R10D + 4;
    param_1 = in_stack_000000b0;
  } while (in_R10D < param_4 + -3);
  for (; in_R10D < in_R11D; in_R10D = in_R10D + 1) {
    auVar5._4_4_ = unaff_XMM8_Db;
    auVar5._0_4_ = unaff_XMM8_Da * in_stack_000000b0;
    auVar5._8_4_ = unaff_XMM8_Dc;
    auVar5._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar5,1);
    auVar10._4_4_ = unaff_XMM8_Db;
    auVar10._0_4_ = unaff_XMM8_Da * unaff_XMM15_Da;
    auVar10._8_4_ = unaff_XMM8_Dc;
    auVar10._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar10,1);
    unaff_XMM8_Da = unaff_XMM8_Da * unaff_XMM11_Da;
  }
  return;
}


