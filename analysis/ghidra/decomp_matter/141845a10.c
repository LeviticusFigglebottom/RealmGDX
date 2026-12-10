
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141845a10(void)

{
  uint uVar1;
  code *pcVar2;
  float fVar3;
  float fVar4;
  short sVar5;
  int iVar6;
  ulonglong uVar7;
  longlong unaff_RBX;
  int iVar8;
  ulonglong uVar9;
  longlong lVar10;
  longlong unaff_RSI;
  undefined8 *unaff_RDI;
  char cVar11;
  undefined2 uVar12;
  uint uVar13;
  ulonglong unaff_R12;
  ulonglong uVar14;
  uint uVar15;
  ulonglong uVar16;
  ulonglong uVar17;
  float fVar18;
  undefined4 uVar19;
  uint uStack00000000000000f0;
  undefined8 *in_stack_000000f8;
  longlong in_stack_00000100;
  uint uStack0000000000000108;
  
  uVar13 = (uint)unaff_R12;
  uVar16 = unaff_R12 & 0xffffffff;
  *(uint *)(unaff_RBX + 0xd288) = uVar13;
  fVar4 = _DAT_145e72bdc;
  fVar3 = _DAT_145dd42f0;
  uStack0000000000000108 = uVar13;
  if ((int)uVar13 < *(int *)(unaff_RBX + 0x154)) {
    do {
      iVar6 = (int)uVar16;
      uVar9 = unaff_R12 & 0xffffffff;
      uStack00000000000000f0 = uVar13;
      if ((int)uVar13 < *(int *)(unaff_RBX + 0x158)) {
        do {
          iVar8 = (int)uVar9;
          uVar14 = unaff_R12 & 0xffffffff;
          if ((int)uVar13 < *(int *)(unaff_RBX + 0x150)) {
            do {
              iVar6 = FUN_141871f40(*unaff_RDI,uVar14,uVar16,uVar9);
              uVar17 = (ulonglong)iVar6;
              if (iVar6 != 0) {
                lVar10 = *(longlong *)(unaff_RSI + 8);
                cVar11 = (char)unaff_R12;
                if (iVar6 < 0) {
LAB_141845aeb:
                  if (lVar10 != 0) {
                    unaff_R12 = *(ulonglong *)(lVar10 + -8);
                  }
                  FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar17,unaff_R12);
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                uVar7 = unaff_R12;
                if (lVar10 != 0) {
                  uVar7 = *(ulonglong *)(lVar10 + -8);
                }
                if ((longlong)uVar7 <= (longlong)uVar17) goto LAB_141845aeb;
                iVar6 = *(int *)(*(longlong *)(unaff_RSI + 8) + uVar17 * 4);
                if ((0 < iVar6) && (iVar6 < *(int *)(unaff_RBX + 0xd178))) {
                  uVar15 = ((int)uVar16 * *(int *)(unaff_RBX + 0x158) + (int)uVar9) *
                           *(int *)(unaff_RBX + 0x150) + (int)uVar14;
                  uVar16 = (ulonglong)uVar15;
                  lVar10 = (longlong)iVar6 * 0xd0 + unaff_RBX;
                  if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar15) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,
                                  *(uint *)(unaff_RBX + 0xd1b8));
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  *(char *)(uVar16 + *(longlong *)(unaff_RBX + 0xd1c0)) = (char)iVar6;
                  if ((*(char *)(lVar10 + 0x180) != '\0') && (*(char *)(lVar10 + 0x180) != '\x01'))
                  {
                    uVar17 = unaff_R12 & 0xffffffff;
                  }
                  if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar15) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,
                                  *(uint *)(unaff_RBX + 0xd1c8));
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  *(char *)(uVar16 + *(longlong *)(unaff_RBX + 0xd1d0)) = (char)uVar17;
                  sVar5 = func_0x0001458bb210(*(undefined4 *)(lVar10 + 0x198));
                  if (sVar5 == 2) {
                    uVar19 = *(undefined4 *)(unaff_RBX + 0x16c);
                  }
                  else {
                    uVar19 = *(undefined4 *)(lVar10 + 0x198);
                  }
                  if (*(uint *)(unaff_RBX + 0xd1d8) <= uVar15) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,
                                  *(uint *)(unaff_RBX + 0xd1d8));
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  *(undefined4 *)(*(longlong *)(unaff_RBX + 0xd1e0) + uVar16 * 4) = uVar19;
                  if (*(char *)(lVar10 + 0x180) == cVar11) {
                    cVar11 = '\x02';
                  }
                  if (*(uint *)(unaff_RBX + 0xd228) <= uVar15) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,
                                  *(uint *)(unaff_RBX + 0xd228));
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  *(char *)(uVar16 + *(longlong *)(unaff_RBX + 0xd230)) = cVar11;
                  if (*(uint *)(unaff_RBX + 0xd238) <= uVar15) {
                    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,
                                  *(uint *)(unaff_RBX + 0xd238));
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  *(undefined1 *)(uVar16 + *(longlong *)(unaff_RBX + 0xd240)) = 1;
                  if (*(float *)(lVar10 + 0x210) <= 0.0) {
                    uVar12 = (undefined2)unaff_R12;
                  }
                  else {
                    fVar18 = *(float *)(lVar10 + 0x210) * fVar3;
                    if (fVar4 <= fVar18) {
                      fVar18 = fVar4;
                    }
                    uVar12 = (undefined2)(int)fVar18;
                  }
                  if (*(uint *)(unaff_RBX + 0xd218) <= uVar15) {
                    FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar16,
                                  *(uint *)(unaff_RBX + 0xd218));
                    FUN_144d5cf00();
                    pcVar2 = (code *)swi(3);
                    (*pcVar2)();
                    return;
                  }
                  *(undefined2 *)(*(longlong *)(unaff_RBX + 0xd220) + uVar16 * 2) = uVar12;
                  if (0.0 < *(float *)(lVar10 + 0x1e4)) {
                    uVar1 = *(uint *)(unaff_RBX + 0xd288);
                    if (uVar1 == *(uint *)(unaff_RBX + 0xd28c)) {
                      FUN_140141bf0(unaff_RBX + 0xd288,uVar1 + 1);
                      uVar1 = *(uint *)(unaff_RBX + 0xd288);
                      *(uint *)(unaff_RBX + 0xd288) = uVar1 + 1;
                    }
                    else {
                      *(uint *)(unaff_RBX + 0xd288) = uVar1 + 1;
                    }
                    *(uint *)(*(longlong *)(unaff_RBX + 0xd290) + (ulonglong)uVar1 * 4) = uVar15;
                  }
                  uVar16 = (ulonglong)uStack0000000000000108;
                  uVar9 = (ulonglong)uStack00000000000000f0;
                }
                unaff_RSI = in_stack_00000100;
                unaff_RDI = in_stack_000000f8;
              }
              iVar8 = (int)uVar9;
              uVar15 = (int)uVar14 + 1;
              uVar14 = (ulonglong)uVar15;
            } while ((int)uVar15 < *(int *)(unaff_RBX + 0x150));
          }
          iVar6 = (int)uVar16;
          uStack00000000000000f0 = iVar8 + 1;
          uVar9 = (ulonglong)uStack00000000000000f0;
        } while ((int)uStack00000000000000f0 < *(int *)(unaff_RBX + 0x158));
      }
      uStack0000000000000108 = iVar6 + 1;
      uVar16 = (ulonglong)uStack0000000000000108;
    } while ((int)uStack0000000000000108 < *(int *)(unaff_RBX + 0x154));
  }
  return;
}


