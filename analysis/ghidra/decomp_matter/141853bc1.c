
void FUN_141853bc1(undefined8 param_1)

{
  undefined4 in_EAX;
  undefined4 *unaff_RBX;
  undefined8 in_XMM0_Qb;
  undefined4 auStackX_20 [2];
  undefined8 uStack0000000000000028;
  undefined8 uStack0000000000000030;
  undefined4 uStack0000000000000038;
  undefined8 uStack0000000000000040;
  undefined4 uStack0000000000000048;
  undefined1 uStack0000000000000070;
  
  uStack0000000000000048 = 6;
  auStackX_20[0] = 0;
  uStack0000000000000038 = 0;
  uStack0000000000000040 = 0;
  _uStack0000000000000070 = 0;
  uStack0000000000000028 = param_1;
  uStack0000000000000030 = in_XMM0_Qb;
  FUN_14029da50(in_EAX,&uStack0000000000000070,auStackX_20);
  *unaff_RBX = auStackX_20[0];
  *(undefined8 *)(unaff_RBX + 2) = uStack0000000000000028;
  *(undefined8 *)(unaff_RBX + 4) = uStack0000000000000030;
  unaff_RBX[6] = uStack0000000000000038;
  *(undefined8 *)(unaff_RBX + 8) = uStack0000000000000040;
  unaff_RBX[10] = uStack0000000000000048;
  uStack0000000000000028 = 0;
  uStack0000000000000030 = 0;
  uStack0000000000000040 = 0;
  FUN_14009d2c0(auStackX_20);
  return;
}


