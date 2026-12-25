
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141845a37(void)

{
  uint uVar1;
  code *pcVar2;
  float fVar3;
  float fVar4;
  short sVar5;
  int iVar6;
  ulonglong uVar7;
  longlong unaff_RBX;
  ulonglong uVar8;
  longlong lVar9;
  longlong unaff_RSI;
  undefined8 *unaff_RDI;
  char cVar10;
  undefined2 uVar11;
  uint uVar12;
  ulonglong unaff_R12;
  ulonglong uVar13;
  int unaff_R14D;
  uint uVar14;
  ulonglong uVar15;
  float fVar16;
  undefined4 uVar17;
  uint uStack00000000000000f0;
  undefined8 *in_stack_000000f8;
  longlong in_stack_00000100;
  int in_stack_00000108;
  
  fVar4 = _DAT_145e72bdc;
  fVar3 = _DAT_145dd42f0;
  do {
    uVar12 = (uint)unaff_R12;
    uVar8 = unaff_R12 & 0xffffffff;
    uStack00000000000000f0 = uVar12;
    if ((int)uVar12 < *(int *)(unaff_RBX + 0x158)) {
      do {
        iVar6 = (int)uVar8;
        uVar13 = unaff_R12 & 0xffffffff;
        if ((int)uVar12 < *(int *)(unaff_RBX + 0x150)) {
          do {
            iVar6 = FUN_141871f40(*unaff_RDI,uVar13,unaff_R14D,uVar8);
            uVar15 = (ulonglong)iVar6;
            if (iVar6 != 0) {
              lVar9 = *(longlong *)(unaff_RSI + 8);
              cVar10 = (char)unaff_R12;
              if (iVar6 < 0) {
LAB_141845aeb:
                if (lVar9 != 0) {
                  unaff_R12 = *(ulonglong *)(lVar9 + -8);
                }
                FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar15,unaff_R12);
                FUN_144d5cf00();
                pcVar2 = (code *)swi(3);
                (*pcVar2)();
                return;
              }
              uVar7 = unaff_R12;
              if (lVar9 != 0) {
                uVar7 = *(ulonglong *)(lVar9 + -8);
              }
              if ((longlong)uVar7 <= (longlong)uVar15) goto LAB_141845aeb;
              iVar6 = *(int *)(*(longlong *)(unaff_RSI + 8) + uVar15 * 4);
              if ((0 < iVar6) && (iVar6 < *(int *)(unaff_RBX + 0xd178))) {
                uVar14 = (unaff_R14D * *(int *)(unaff_RBX + 0x158) + (int)uVar8) *
                         *(int *)(unaff_RBX + 0x150) + (int)uVar13;
                uVar8 = (ulonglong)uVar14;
                lVar9 = (longlong)iVar6 * 0xd0 + unaff_RBX;
                if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar14) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar8,
                                *(uint *)(unaff_RBX + 0xd1b8));
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                *(char *)(uVar8 + *(longlong *)(unaff_RBX + 0xd1c0)) = (char)iVar6;
                if ((*(char *)(lVar9 + 0x180) != '\0') && (*(char *)(lVar9 + 0x180) != '\x01')) {
                  uVar15 = unaff_R12 & 0xffffffff;
                }
                if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar14) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar8,
                                *(uint *)(unaff_RBX + 0xd1c8));
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                *(char *)(uVar8 + *(longlong *)(unaff_RBX + 0xd1d0)) = (char)uVar15;
                sVar5 = func_0x0001458bb210(*(undefined4 *)(lVar9 + 0x198));
                if (sVar5 == 2) {
                  uVar17 = *(undefined4 *)(unaff_RBX + 0x16c);
                }
                else {
                  uVar17 = *(undefined4 *)(lVar9 + 0x198);
                }
                if (*(uint *)(unaff_RBX + 0xd1d8) <= uVar14) {
                  FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar8,
                                *(uint *)(unaff_RBX + 0xd1d8));
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                *(undefined4 *)(*(longlong *)(unaff_RBX + 0xd1e0) + uVar8 * 4) = uVar17;
                if (*(char *)(lVar9 + 0x180) == cVar10) {
                  cVar10 = '\x02';
                }
                if (*(uint *)(unaff_RBX + 0xd228) <= uVar14) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar8,
                                *(uint *)(unaff_RBX + 0xd228));
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                *(char *)(uVar8 + *(longlong *)(unaff_RBX + 0xd230)) = cVar10;
                if (*(uint *)(unaff_RBX + 0xd238) <= uVar14) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar8,
                                *(uint *)(unaff_RBX + 0xd238));
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                *(undefined1 *)(uVar8 + *(longlong *)(unaff_RBX + 0xd240)) = 1;
                if (*(float *)(lVar9 + 0x210) <= 0.0) {
                  uVar11 = (undefined2)unaff_R12;
                }
                else {
                  fVar16 = *(float *)(lVar9 + 0x210) * fVar3;
                  if (fVar4 <= fVar16) {
                    fVar16 = fVar4;
                  }
                  uVar11 = (undefined2)(int)fVar16;
                }
                if (*(uint *)(unaff_RBX + 0xd218) <= uVar14) {
                  FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,uVar8,
                                *(uint *)(unaff_RBX + 0xd218));
                  FUN_144d5cf00();
                  pcVar2 = (code *)swi(3);
                  (*pcVar2)();
                  return;
                }
                *(undefined2 *)(*(longlong *)(unaff_RBX + 0xd220) + uVar8 * 2) = uVar11;
                if (0.0 < *(float *)(lVar9 + 0x1e4)) {
                  uVar1 = *(uint *)(unaff_RBX + 0xd288);
                  if (uVar1 == *(uint *)(unaff_RBX + 0xd28c)) {
                    FUN_140141bf0(unaff_RBX + 0xd288,uVar1 + 1);
                    uVar1 = *(uint *)(unaff_RBX + 0xd288);
                    *(uint *)(unaff_RBX + 0xd288) = uVar1 + 1;
                  }
                  else {
                    *(uint *)(unaff_RBX + 0xd288) = uVar1 + 1;
                  }
                  *(uint *)(*(longlong *)(unaff_RBX + 0xd290) + (ulonglong)uVar1 * 4) = uVar14;
                }
                uVar8 = (ulonglong)uStack00000000000000f0;
                unaff_R14D = in_stack_00000108;
              }
              unaff_RSI = in_stack_00000100;
              unaff_RDI = in_stack_000000f8;
            }
            iVar6 = (int)uVar8;
            uVar14 = (int)uVar13 + 1;
            uVar13 = (ulonglong)uVar14;
          } while ((int)uVar14 < *(int *)(unaff_RBX + 0x150));
        }
        uStack00000000000000f0 = iVar6 + 1;
        uVar8 = (ulonglong)uStack00000000000000f0;
      } while ((int)uStack00000000000000f0 < *(int *)(unaff_RBX + 0x158));
    }
    in_stack_00000108 = unaff_R14D + 1;
    unaff_R14D = in_stack_00000108;
    if (*(int *)(unaff_RBX + 0x154) <= in_stack_00000108) {
      return;
    }
  } while( true );
}


