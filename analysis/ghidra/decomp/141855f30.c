
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141855f30(longlong param_1,float *param_2)

{
  code *pcVar1;
  uint uVar2;
  uint uVar3;
  float fVar4;
  undefined1 auVar5 [16];
  int iStack_f8;
  int iStack_f4;
  int iStack_f0;
  int iStack_e8;
  int iStack_e4;
  int iStack_e0;
  undefined8 uStack_dc;
  undefined4 uStack_d4;
  int iStack_d0;
  int iStack_cc;
  int iStack_c8;
  int iStack_c0;
  int iStack_bc;
  int iStack_b8;
  
  if (*(int *)(param_1 + 0x160) == 0) {
    return;
  }
  fVar4 = (float)*(int *)(param_1 + 0x15c);
  auVar5 = roundss(ZEXT816(0),ZEXT416((uint)(*param_2 / fVar4 - _DAT_145d9473c)),1);
  iStack_f8 = (int)auVar5._0_4_;
  auVar5 = roundss(ZEXT816(0),ZEXT416((uint)(param_2[1] / fVar4 - _DAT_145d9473c)),1);
  iStack_f4 = (int)auVar5._0_4_;
  auVar5 = roundss(ZEXT816(0),ZEXT416((uint)(param_2[2] / fVar4 - _DAT_145d9473c)),1);
  iStack_f0 = (int)auVar5._0_4_;
  func_0x0001453f0ca0(&iStack_f8,&iStack_c0);
  uVar3 = 0;
  do {
    uStack_dc = 0;
    uStack_d4 = 0;
    iStack_cc = (uVar3 >> 1 & 1) + iStack_f4;
    iStack_d0 = iStack_f8 + (uVar3 & 1);
    iStack_c8 = (uVar3 >> 2 & 1) + iStack_f0;
    iStack_e8 = *(int *)(param_1 + 0x150) + -1;
    iStack_e4 = *(int *)(param_1 + 0x154) + -1;
    iStack_e0 = *(int *)(param_1 + 0x158) + -1;
    FUN_1453f0de0(&iStack_d0,&iStack_c0,&uStack_dc,&iStack_e8);
    uVar2 = (iStack_b8 * *(int *)(param_1 + 0x154) + iStack_bc) * *(int *)(param_1 + 0x150) +
            iStack_c0;
    if (*(uint *)(param_1 + 0x160) <= uVar2) {
      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xee,uVar2,*(uint *)(param_1 + 0x160),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    uVar3 = uVar3 + 1;
  } while ((int)uVar3 < 8);
  return;
}


