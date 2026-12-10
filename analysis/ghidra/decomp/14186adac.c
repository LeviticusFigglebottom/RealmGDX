
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14186adac(longlong param_1)

{
  int iVar1;
  int iVar2;
  char cVar3;
  code *pcVar4;
  int in_EAX;
  int iVar5;
  int iVar6;
  int iVar7;
  int iVar8;
  int iVar9;
  int iVar10;
  undefined8 *puVar11;
  undefined8 uVar12;
  int iVar13;
  int iVar14;
  int iVar15;
  char *pcVar16;
  ulonglong uVar17;
  uint uVar18;
  undefined8 *unaff_RBP;
  longlong unaff_RSI;
  int iVar19;
  int iVar20;
  int iVar21;
  int iVar22;
  int iVar23;
  int iVar24;
  undefined8 *unaff_R14;
  int iVar25;
  int iVar26;
  longlong unaff_GS_OFFSET;
  int iStack0000000000000050;
  int iStack000000000000007c;
  int iStack0000000000000080;
  int iStack0000000000000084;
  int iStack000000000000008c;
  int iStack0000000000000098;
  undefined4 uStack00000000000000a8;
  int iStack00000000000000ac;
  int in_stack_000000b0;
  int iStack00000000000000b4;
  int in_stack_000000b8;
  int iStack00000000000000bc;
  undefined8 uStack00000000000000c0;
  undefined8 in_stack_000000c8;
  uint uStack0000000000000110;
  
  iVar5 = *(int *)(param_1 + 0x154) + 7;
  iVar25 = (int)((in_EAX >> 0x1f & 7U) + in_EAX) >> 3;
  iVar6 = *(int *)(param_1 + 0x150) + 7;
  iVar23 = (int)((iVar5 >> 0x1f & 7U) + iVar5) >> 3;
  iVar5 = (int)(iVar6 + (iVar6 >> 0x1f & 7U)) >> 3;
  iStack0000000000000080 = iVar25;
  iStack0000000000000084 = iVar5;
  if (((iVar5 != *(int *)(param_1 + 0x1d70)) || (iVar23 != *(int *)(param_1 + 0x1d74))) ||
     (iVar25 != *(int *)(param_1 + 0x1d78))) {
    *(int *)(param_1 + 0x1d70) = iVar5;
    *(int *)(param_1 + 0x1d74) = iVar23;
    *(int *)(param_1 + 0x1d78) = iVar25;
    FUN_140518db0(param_1 + 0x1d80,iVar5 * iVar23 * iVar25);
    FUN_140518db0(unaff_RSI + 0x1d90,*(undefined4 *)(unaff_RSI + 0x1d80));
    FUN_1458e1290(*(undefined8 *)(unaff_RSI + 0x1d98),0xff,*(undefined4 *)(unaff_RSI + 0x1d90));
  }
  iVar6 = *(int *)(unaff_R14 + 1);
  iVar14 = *(int *)(unaff_RBP + 1);
  _iStack0000000000000050 = *unaff_RBP;
  iStack0000000000000098 = (int)*unaff_R14;
  if (((iStack0000000000000050 <= iStack0000000000000098) ||
      (iVar13 = (int)((ulonglong)*unaff_R14 >> 0x20),
      (int)((ulonglong)_iStack0000000000000050 >> 0x20) <= iVar13)) || (iVar14 <= iVar6)) {
    _iStack0000000000000050 = *(undefined8 *)(unaff_RSI + 0x150);
    iStack0000000000000098 = 0;
    iVar14 = *(int *)(unaff_RSI + 0x158);
    iVar13 = 0;
    iVar6 = 0;
  }
  iVar20 = (int)((iVar6 >> 0x1f & 7U) + iVar6) >> 3;
  iVar13 = (int)((iVar13 >> 0x1f & 7U) + iVar13) >> 3;
  iVar6 = (int)(iStack0000000000000098 + (iStack0000000000000098 >> 0x1f & 7U)) >> 3;
  iStack000000000000008c = 0;
  if (0 < iVar20) {
    iStack000000000000008c = iVar20;
  }
  iVar20 = 0;
  if (0 < iVar13) {
    iVar20 = iVar13;
  }
  iVar13 = 0;
  if (0 < iVar6) {
    iVar13 = iVar6;
  }
  iVar21 = (int)((iVar14 + 7 >> 0x1f & 7U) + iVar14 + 7) >> 3;
  iVar6 = (int)((ulonglong)_iStack0000000000000050 >> 0x20) + 7;
  iVar14 = (int)((iVar6 >> 0x1f & 7U) + iVar6) >> 3;
  iVar6 = (int)(iStack0000000000000050 + 7 + (iStack0000000000000050 + 7 >> 0x1f & 7U)) >> 3;
  iStack000000000000007c = iVar25;
  if (iVar21 < iVar25) {
    iStack000000000000007c = iVar21;
  }
  if (iVar14 < iVar23) {
    iVar23 = iVar14;
  }
  iVar14 = iVar20;
  uVar12 = _DAT_1496d6908;
  iVar21 = iVar5;
  if (iVar6 < iVar5) {
    iVar21 = iVar6;
  }
  do {
    iVar6 = iStack000000000000008c;
    _DAT_1496d6908 = uVar12;
    if (iVar23 <= iVar14) {
      in_stack_000000b0 = 0;
      if (0 < iStack000000000000008c + -0x18) {
        in_stack_000000b0 = iStack000000000000008c + -0x18;
      }
      iStack00000000000000ac = 0;
      if (0 < iVar20 + -0x18) {
        iStack00000000000000ac = iVar20 + -0x18;
      }
      uStack00000000000000a8 = 0;
      if (0 < iVar13 + -0x18) {
        uStack00000000000000a8 = iVar13 + -0x18;
      }
      iStack00000000000000bc = iVar25;
      if (iStack000000000000007c + 0x18 < iVar25) {
        iStack00000000000000bc = iStack000000000000007c + 0x18;
      }
      iStack00000000000000b4 = iVar5;
      if (iVar21 + 0x18 < iVar5) {
        iStack00000000000000b4 = iVar21 + 0x18;
      }
      in_stack_000000b8 = iVar23;
      if ((*(int *)(*(longlong *)
                     (*(longlong *)(unaff_GS_OFFSET + 0x58) + (ulonglong)__tls_index * 8) + 0x1018)
           < _DAT_149528628) && (FUN_14588fb6c(&DAT_149528628), _DAT_149528628 == -1)) {
        FUN_144d86a00(&DAT_149528620,&UNK_14619f738,1);
        FUN_14588fae8(&UNK_1458ed090);
        FUN_14588fb00(&DAT_149528628);
      }
      puVar11 = (undefined8 *)FUN_144d5e2b0(0x20,0);
      if (puVar11 != (undefined8 *)0x0) {
        *puVar11 = &UNK_14619fb60;
      }
      puVar11[2] = FUN_141865700;
      puVar11[3] = &uStack00000000000000a8;
      puVar11[1] = unaff_RSI;
      uStack00000000000000c0 = 0;
      in_stack_000000c8 = 0;
      uVar12 = FUN_1450655f0(uVar12,&uStack00000000000000c0,0,0,puVar11);
      FUN_144e6f8b0(&uStack00000000000000c0);
      FUN_14506e060(_DAT_1496d6908,uVar12);
      return;
    }
    for (; iVar6 < iStack000000000000007c; iVar6 = iVar6 + 1) {
      if (iVar13 < iVar21) {
        iVar2 = iVar14 * 8;
        iVar1 = iVar2 + 8;
        _iStack0000000000000050 = (longlong)iVar13 * 8;
        iVar5 = (iVar25 * iVar14 + iVar6) * iVar5;
        uStack0000000000000110 = iVar5 + iVar13;
        iVar5 = -iVar5;
        do {
          iVar22 = 0;
          iVar25 = *(int *)(unaff_RSI + 0x154);
          if (iVar1 < *(int *)(unaff_RSI + 0x154)) {
            iVar25 = iVar1;
          }
          if (iVar2 < iVar25) {
            iVar7 = iVar6 * 8;
            iVar25 = iVar7 + 8;
            iVar24 = iVar2;
            do {
              iVar15 = *(int *)(unaff_RSI + 0x158);
              iVar8 = iVar15;
              if (iVar25 < iVar15) {
                iVar8 = iVar25;
              }
              if (iVar7 < iVar8) {
                iVar9 = iVar5 + uStack0000000000000110;
                iVar8 = iVar9 * 8;
                iVar26 = iVar8 + 8;
                iVar19 = iVar7;
                do {
                  uVar18 = (iVar24 * iVar15 + iVar19) * *(int *)(unaff_RSI + 0x150);
                  if (*(uint *)(unaff_RSI + 0x160) <= uVar18) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar18,
                                  *(uint *)(unaff_RSI + 0x160));
                    FUN_144d5cf00();
                    pcVar4 = (code *)swi(3);
                    (*pcVar4)();
                    return;
                  }
                  iVar15 = *(int *)(unaff_RSI + 0x150);
                  if (iVar26 < *(int *)(unaff_RSI + 0x150)) {
                    iVar15 = iVar26;
                  }
                  if (iVar8 < iVar15) {
                    pcVar16 = (char *)(*(longlong *)(unaff_RSI + 0x168) + (ulonglong)uVar18 +
                                      _iStack0000000000000050);
                    uVar17 = (ulonglong)(uint)(iVar15 + iVar9 * -8);
                    do {
                      cVar3 = *pcVar16;
                      pcVar16 = pcVar16 + 1;
                      iVar22 = iVar22 + (uint)(cVar3 != '\0');
                      uVar17 = uVar17 - 1;
                    } while (uVar17 != 0);
                  }
                  iVar15 = *(int *)(unaff_RSI + 0x158);
                  iVar19 = iVar19 + 1;
                  iVar10 = iVar15;
                  if (iVar25 < iVar15) {
                    iVar10 = iVar25;
                  }
                } while (iVar19 < iVar10);
              }
              iVar24 = iVar24 + 1;
              iVar15 = *(int *)(unaff_RSI + 0x154);
              if (iVar1 < *(int *)(unaff_RSI + 0x154)) {
                iVar15 = iVar1;
              }
            } while (iVar24 < iVar15);
          }
          uVar17 = (ulonglong)uStack0000000000000110;
          if (*(uint *)(unaff_RSI + 0x1d80) <= uStack0000000000000110) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar17,*(uint *)(unaff_RSI + 0x1d80));
            FUN_144d5cf00();
            pcVar4 = (code *)swi(3);
            (*pcVar4)();
            return;
          }
          uStack0000000000000110 = uStack0000000000000110 + 1;
          _iStack0000000000000050 = _iStack0000000000000050 + 8;
          *(char *)(uVar17 + *(longlong *)(unaff_RSI + 0x1d88)) =
               (char)((int)(iVar22 * 0xff + (iVar22 * 0xff >> 0x1f & 0x1ffU)) >> 9);
        } while ((int)(iVar5 + uStack0000000000000110) < iVar21);
        iVar25 = iStack0000000000000080;
        iVar5 = iStack0000000000000084;
      }
    }
    iVar14 = iVar14 + 1;
    uVar12 = _DAT_1496d6908;
  } while( true );
}


