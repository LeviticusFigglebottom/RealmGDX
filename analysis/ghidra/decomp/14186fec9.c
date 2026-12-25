
void FUN_14186fec9(float param_1)

{
  undefined1 auVar1 [16];
  undefined1 auVar2 [16];
  int in_R10D;
  int in_R11D;
  float unaff_XMM8_Da;
  undefined4 unaff_XMM8_Db;
  undefined4 unaff_XMM8_Dc;
  undefined4 unaff_XMM8_Dd;
  float unaff_XMM11_Da;
  float unaff_XMM15_Da;
  float in_stack_000000b0;
  
  for (; in_R10D < in_R11D; in_R10D = in_R10D + 1) {
    auVar1._4_4_ = unaff_XMM8_Db;
    auVar1._0_4_ = unaff_XMM8_Da * param_1;
    auVar1._8_4_ = unaff_XMM8_Dc;
    auVar1._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar1,1);
    auVar2._4_4_ = unaff_XMM8_Db;
    auVar2._0_4_ = unaff_XMM8_Da * unaff_XMM15_Da;
    auVar2._8_4_ = unaff_XMM8_Dc;
    auVar2._12_4_ = unaff_XMM8_Dd;
    roundss(ZEXT816(0),auVar2,1);
    unaff_XMM8_Da = unaff_XMM8_Da * unaff_XMM11_Da;
    param_1 = in_stack_000000b0;
  }
  return;
}


