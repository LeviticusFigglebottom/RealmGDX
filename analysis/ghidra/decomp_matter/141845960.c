
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141845960(longlong param_1,longlong *param_2,longlong param_3)

{
  uint uVar1;
  code *pcVar2;
  float fVar3;
  float fVar4;
  short sVar5;
  int iVar6;
  undefined8 uVar7;
  longlong lVar8;
  longlong lVar9;
  undefined1 uVar10;
  undefined2 uVar11;
  undefined *puVar12;
  int iVar13;
  uint uVar14;
  ulonglong uVar15;
  longlong lVar16;
  float fVar17;
  undefined4 uVar18;
  int iStackX_8;
  int iStackX_20;
  ulonglong in_stack_ffffffffffffff38;
  undefined8 in_stack_ffffffffffffff40;
  int iStack_98;
  
  uVar14 = (uint)((ulonglong)in_stack_ffffffffffffff40 >> 0x20);
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  lVar16 = *param_2;
  if (lVar16 != 0) {
    iStack_98 = (int)*(undefined8 *)(lVar16 + 0x150);
    if (((iStack_98 == *(int *)(param_1 + 0x150)) &&
        ((int)((ulonglong)*(undefined8 *)(lVar16 + 0x150) >> 0x20) == *(int *)(param_1 + 0x154))) &&
       (*(int *)(lVar16 + 0x158) == *(int *)(param_1 + 0x158))) {
      if ((*(longlong *)(param_3 + 8) != 0) &&
         (0xff < *(longlong *)(*(longlong *)(param_3 + 8) + -8))) {
        *(undefined4 *)(param_1 + 0xd288) = 0;
        fVar4 = _DAT_145e72bdc;
        fVar3 = _DAT_145dd42f0;
        iStackX_20 = 0;
        if (*(int *)(param_1 + 0x154) < 1) {
          return;
        }
        do {
          iStackX_8 = 0;
          if (0 < *(int *)(param_1 + 0x158)) {
            do {
              iVar13 = 0;
              if (0 < *(int *)(param_1 + 0x150)) {
                do {
                  iVar6 = FUN_141871f40(*param_2,iVar13,iStackX_20,iStackX_8);
                  lVar16 = (longlong)iVar6;
                  if (iVar6 != 0) {
                    lVar9 = *(longlong *)(param_3 + 8);
                    if (iVar6 < 0) {
LAB_141845aeb:
                      if (lVar9 == 0) {
                        uVar7 = 0;
                      }
                      else {
                        uVar7 = *(undefined8 *)(lVar9 + -8);
                      }
                      FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,lVar16,uVar7,&UNK_14592f1f8,
                                    &UNK_14592f1f0,&UNK_14592c57b,0,1);
                      FUN_144d5cf00();
                      pcVar2 = (code *)swi(3);
                      (*pcVar2)();
                      return;
                    }
                    lVar8 = 0;
                    if (lVar9 != 0) {
                      lVar8 = *(longlong *)(lVar9 + -8);
                    }
                    if (lVar8 <= lVar16) goto LAB_141845aeb;
                    iVar6 = *(int *)(*(longlong *)(param_3 + 8) + lVar16 * 4);
                    if ((0 < iVar6) && (iVar6 < *(int *)(param_1 + 0xd178))) {
                      uVar14 = (iStackX_20 * *(int *)(param_1 + 0x158) + iStackX_8) *
                               *(int *)(param_1 + 0x150) + iVar13;
                      uVar15 = (ulonglong)uVar14;
                      lVar9 = (longlong)iVar6 * 0xd0 + param_1;
                      if (*(uint *)(param_1 + 0xd1b8) <= uVar14) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,
                                      *(uint *)(param_1 + 0xd1b8),&UNK_14592f1f8,&UNK_14592f2a0,
                                      &UNK_14592c57b,0,1);
                        FUN_144d5cf00();
                        pcVar2 = (code *)swi(3);
                        (*pcVar2)();
                        return;
                      }
                      *(char *)(uVar15 + *(longlong *)(param_1 + 0xd1c0)) = (char)iVar6;
                      if ((*(char *)(lVar9 + 0x180) != '\0') && (*(char *)(lVar9 + 0x180) != '\x01')
                         ) {
                        lVar16 = 0;
                      }
                      if (*(uint *)(param_1 + 0xd1c8) <= uVar14) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,
                                      *(uint *)(param_1 + 0xd1c8),&UNK_14592f1f8,&UNK_14592f2a0,
                                      &UNK_14592c57b,0,1);
                        FUN_144d5cf00();
                        pcVar2 = (code *)swi(3);
                        (*pcVar2)();
                        return;
                      }
                      *(char *)(uVar15 + *(longlong *)(param_1 + 0xd1d0)) = (char)lVar16;
                      sVar5 = func_0x0001458bb210(*(undefined4 *)(lVar9 + 0x198));
                      if (sVar5 == 2) {
                        uVar18 = *(undefined4 *)(param_1 + 0x16c);
                      }
                      else {
                        uVar18 = *(undefined4 *)(lVar9 + 0x198);
                      }
                      if (*(uint *)(param_1 + 0xd1d8) <= uVar14) {
                        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar15,
                                      *(uint *)(param_1 + 0xd1d8),&UNK_14592f1f8,&UNK_14592f2a0,
                                      &UNK_14592c57b,0,1);
                        FUN_144d5cf00();
                        pcVar2 = (code *)swi(3);
                        (*pcVar2)();
                        return;
                      }
                      *(undefined4 *)(*(longlong *)(param_1 + 0xd1e0) + uVar15 * 4) = uVar18;
                      uVar10 = 0;
                      if (*(char *)(lVar9 + 0x180) == '\0') {
                        uVar10 = 2;
                      }
                      if (*(uint *)(param_1 + 0xd228) <= uVar14) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,
                                      *(uint *)(param_1 + 0xd228),&UNK_14592f1f8,&UNK_14592f2a0,
                                      &UNK_14592c57b,0,1);
                        FUN_144d5cf00();
                        pcVar2 = (code *)swi(3);
                        (*pcVar2)();
                        return;
                      }
                      *(undefined1 *)(uVar15 + *(longlong *)(param_1 + 0xd230)) = uVar10;
                      if (*(uint *)(param_1 + 0xd238) <= uVar14) {
                        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar15,
                                      *(uint *)(param_1 + 0xd238),&UNK_14592f1f8,&UNK_14592f2a0,
                                      &UNK_14592c57b,0,1);
                        FUN_144d5cf00();
                        pcVar2 = (code *)swi(3);
                        (*pcVar2)();
                        return;
                      }
                      *(undefined1 *)(uVar15 + *(longlong *)(param_1 + 0xd240)) = 1;
                      if (*(float *)(lVar9 + 0x210) <= 0.0) {
                        uVar11 = 0;
                      }
                      else {
                        fVar17 = *(float *)(lVar9 + 0x210) * fVar3;
                        if (fVar4 <= fVar17) {
                          fVar17 = fVar4;
                        }
                        uVar11 = (undefined2)(int)fVar17;
                      }
                      if (*(uint *)(param_1 + 0xd218) <= uVar14) {
                        FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar15,
                                      *(uint *)(param_1 + 0xd218),&UNK_14592f1f8,&UNK_14592f2a0,
                                      &UNK_14592c57b,0,1);
                        FUN_144d5cf00();
                        pcVar2 = (code *)swi(3);
                        (*pcVar2)();
                        return;
                      }
                      *(undefined2 *)(*(longlong *)(param_1 + 0xd220) + uVar15 * 2) = uVar11;
                      if (0.0 < *(float *)(lVar9 + 0x1e4)) {
                        uVar1 = *(uint *)(param_1 + 0xd288);
                        if (uVar1 == *(uint *)(param_1 + 0xd28c)) {
                          FUN_140141bf0(param_1 + 0xd288,uVar1 + 1);
                          uVar1 = *(uint *)(param_1 + 0xd288);
                          *(uint *)(param_1 + 0xd288) = uVar1 + 1;
                        }
                        else {
                          *(uint *)(param_1 + 0xd288) = uVar1 + 1;
                        }
                        *(uint *)(*(longlong *)(param_1 + 0xd290) + (ulonglong)uVar1 * 4) = uVar14;
                      }
                    }
                  }
                  iVar13 = iVar13 + 1;
                } while (iVar13 < *(int *)(param_1 + 0x150));
              }
              iStackX_8 = iStackX_8 + 1;
            } while (iStackX_8 < *(int *)(param_1 + 0x158));
          }
          iStackX_20 = iStackX_20 + 1;
          if (*(int *)(param_1 + 0x154) <= iStackX_20) {
            return;
          }
        } while( true );
      }
      puVar12 = &UNK_14619b278;
      uVar7 = 0x11f;
      goto code_r0x000141845f7b;
    }
  }
  puVar12 = &UNK_14619b210;
  uVar7 = 0x11e;
code_r0x000141845f7b:
  FUN_144d5d2d0(&UNK_14619b258,&UNK_14619ae60,uVar7,puVar12,
                in_stack_ffffffffffffff38 & 0xffffffffffffff00,(ulonglong)uVar14 << 0x20);
  return;
}


