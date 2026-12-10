
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141865700(longlong param_1,uint param_2,int *param_3)

{
  code *pcVar1;
  float *pfVar2;
  int iVar3;
  float *pfVar4;
  uint uVar5;
  float fVar6;
  float fVar7;
  undefined1 auVar8 [16];
  float fVar9;
  undefined1 auVar10 [16];
  float fVar11;
  float fVar12;
  int iStack_e8;
  int iStack_e4;
  int iStack_e0;
  undefined1 auStack_d8 [176];
  
  uVar5 = param_3[3] - *param_3;
  iStack_e8 = param_2 % uVar5 + *param_3;
  iStack_e4 = param_2 / ((param_3[5] - param_3[2]) * uVar5) + param_3[1];
  iStack_e0 = (int)(((ulonglong)param_2 / (ulonglong)uVar5) %
                   (ulonglong)(uint)(param_3[5] - param_3[2])) + param_3[2];
  pfVar2 = (float *)func_0x0001453f0ca0(&iStack_e8,auStack_d8);
  pfVar4 = (float *)0x149528560;
  fVar12 = 0.0;
  do {
    iVar3 = 1;
    fVar11 = _DAT_145937014;
    do {
      if (fVar11 <= _UNK_145dd18c4) break;
      fVar6 = (float)iVar3;
      auVar10 = roundss(ZEXT816(0),ZEXT416((uint)(fVar6 * pfVar4[1] + pfVar2[1] + _DAT_145d9473c)),1
                       );
      fVar9 = auVar10._0_4_;
      auVar8 = roundss(ZEXT816(0),ZEXT416((uint)(fVar6 * *pfVar4 + *pfVar2 + _DAT_145d9473c)),1);
      auVar10 = roundss(ZEXT816(0),ZEXT416((uint)(fVar6 * pfVar4[2] + pfVar2[2] + _DAT_145d9473c)),1
                       );
      if (*(int *)(param_1 + 0x1d74) <= (int)fVar9) break;
      fVar6 = auVar8._0_4_;
      if ((((-1 < (int)fVar6) && (fVar7 = auVar10._0_4_, -1 < (int)fVar7)) && (-1 < (int)fVar9)) &&
         (((int)fVar6 < *(int *)(param_1 + 0x1d70) && ((int)fVar7 < *(int *)(param_1 + 0x1d78))))) {
        uVar5 = ((int)fVar9 * *(int *)(param_1 + 0x1d78) + (int)fVar7) * *(int *)(param_1 + 0x1d70)
                + (int)fVar6;
        if (*(uint *)(param_1 + 0x1d80) <= uVar5) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar5,*(uint *)(param_1 + 0x1d80),
                        &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar1 = (code *)swi(3);
          (*pcVar1)();
          return;
        }
        fVar11 = fVar11 * (_DAT_145937014 -
                          ((float)*(byte *)(*(longlong *)(param_1 + 0x1d88) + (ulonglong)uVar5) *
                          _UNK_1461a19f8) / _DAT_14593704c);
      }
      iVar3 = iVar3 + 1;
    } while (iVar3 < 0x19);
    pfVar4 = pfVar4 + 3;
    fVar12 = fVar12 + fVar11;
    if (pfVar4 == (float *)&DAT_149528620) {
      fVar11 = (fVar12 / _UNK_145dd3f94) * _DAT_14593704c + _DAT_145d9473c;
      fVar12 = 0.0;
      if ((0.0 <= fVar11) && (fVar12 = _DAT_14593704c, fVar11 <= _DAT_14593704c)) {
        fVar12 = fVar11;
      }
      uVar5 = (iStack_e4 * *(int *)(param_1 + 0x1d78) + iStack_e0) * *(int *)(param_1 + 0x1d70) +
              iStack_e8;
      if (uVar5 < *(uint *)(param_1 + 0x1d90)) {
        *(char *)((ulonglong)uVar5 + *(longlong *)(param_1 + 0x1d98)) = (char)(int)fVar12;
        return;
      }
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar5,*(uint *)(param_1 + 0x1d90),
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
  } while( true );
}


