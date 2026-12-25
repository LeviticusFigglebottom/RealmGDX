
ulonglong FUN_14182bb00(longlong *param_1,int param_2,int param_3,int param_4,int param_5)

{
  float *pfVar1;
  float fVar2;
  char cVar3;
  uint uVar4;
  longlong lVar5;
  longlong lVar6;
  code *pcVar7;
  ulonglong in_RAX;
  ulonglong uVar8;
  longlong lVar9;
  uint uVar10;
  
  lVar5 = *param_1;
  if ((((-1 < param_2) && (-1 < param_3)) && (-1 < param_4)) &&
     ((param_2 < *(int *)(lVar5 + 0x150) && (param_3 < *(int *)(lVar5 + 0x154))))) {
    uVar10 = *(uint *)(lVar5 + 0x158);
    in_RAX = (ulonglong)uVar10;
    if (param_4 < (int)uVar10) {
      uVar10 = (param_4 + uVar10 * param_3) * *(int *)(lVar5 + 0x150) + param_2;
      uVar8 = (ulonglong)uVar10;
      if (*(uint *)(lVar5 + 0xd228) <= uVar10) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar8,*(uint *)(lVar5 + 0xd228),
                      &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        uVar8 = (*pcVar7)();
        return uVar8;
      }
      in_RAX = *(ulonglong *)(lVar5 + 0xd230);
      if ((*(byte *)(in_RAX + uVar8) & 2) == 0) {
        lVar5 = *param_1;
        if (*(uint *)(lVar5 + 0xd1b8) <= uVar10) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar8,*(uint *)(lVar5 + 0xd1b8),
                        &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          uVar8 = (*pcVar7)();
          return uVar8;
        }
        lVar9 = (ulonglong)*(byte *)(*(longlong *)(lVar5 + 0xd1c0) + uVar8) * 0xd0;
        cVar3 = *(char *)(lVar9 + 0x180 + lVar5);
        in_RAX = 0;
        if ((cVar3 != '\0') && (cVar3 != '\x01')) {
          lVar6 = *param_1;
          uVar4 = *(uint *)param_1[1];
          if (*(uint *)(lVar6 + 0xd1b8) <= uVar4) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar4,*(uint *)(lVar6 + 0xd1b8),
                          &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            uVar8 = (*pcVar7)();
            return uVar8;
          }
          if (*(uint *)(lVar6 + 0xd1b8) <= uVar10) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar8,*(uint *)(lVar6 + 0xd1b8),
                          &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            uVar8 = (*pcVar7)();
            return uVar8;
          }
          in_RAX = 0;
          if (*(char *)(*(longlong *)(lVar6 + 0xd1c0) + uVar8) !=
              *(char *)((ulonglong)uVar4 + *(longlong *)(lVar6 + 0xd1c0))) {
            if (-1 < param_5) {
              if (0 < param_5) {
                pfVar1 = (float *)param_1[2];
                fVar2 = *(float *)(lVar9 + 0x184 + lVar5);
                return CONCAT71((int7)((ulonglong)pfVar1 >> 8),*pfVar1 <= fVar2 && fVar2 != *pfVar1)
                ;
              }
              if ((*(char *)(param_1[3] + 8) == '\x03') &&
                 (*(char *)(lVar9 + 0x180 + lVar5) == '\x03')) {
                return CONCAT71((int7)((ulonglong)param_1[3] >> 8),1);
              }
            }
            fVar2 = *(float *)param_1[2];
            pfVar1 = (float *)(lVar9 + 0x184 + lVar5);
            return CONCAT71((int7)((ulonglong)param_1[2] >> 8),*pfVar1 <= fVar2 && fVar2 != *pfVar1)
            ;
          }
        }
      }
    }
  }
  return in_RAX & 0xffffffffffffff00;
}


