
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14183473c(void)

{
  float *pfVar1;
  char *pcVar2;
  short *psVar3;
  byte *pbVar4;
  float fVar5;
  float fVar6;
  code *pcVar7;
  bool bVar8;
  char in_AL;
  char cVar9;
  short sVar10;
  int iVar11;
  longlong lVar12;
  longlong lVar13;
  uint uVar14;
  byte bVar15;
  int unaff_EBX;
  uint uVar16;
  ulonglong unaff_RBP;
  int *piVar17;
  longlong unaff_RSI;
  undefined1 uVar18;
  int unaff_EDI;
  int iVar19;
  undefined8 uVar20;
  int iVar21;
  uint uVar22;
  int unaff_R13D;
  int iVar23;
  ulonglong unaff_R14;
  int iVar24;
  int *unaff_R15;
  int *piVar25;
  float fVar26;
  float fVar27;
  double dVar28;
  ulonglong uVar29;
  ulonglong uVar30;
  float fVar31;
  float fVar32;
  float fVar33;
  float unaff_XMM10_Da;
  float unaff_XMM11_Da;
  float unaff_XMM12_Da;
  double unaff_XMM13_Qa;
  uint unaff_XMM14_Da;
  float unaff_XMM15_Da;
  undefined1 uStack0000000000000000;
  undefined8 in_stack_00000020;
  undefined7 uVar34;
  undefined4 uVar35;
  char cStack0000000000000050;
  int iStack0000000000000054;
  int iStack0000000000000058;
  int iStack000000000000005c;
  longlong in_stack_00000060;
  char *in_stack_00000068;
  uint *in_stack_00000070;
  uint in_stack_00000078;
  char in_stack_00000080;
  int iStack0000000000000088;
  int iStack0000000000000090;
  ulonglong in_stack_000000a8;
  
  do {
    iStack0000000000000088 = unaff_R15[-1] + unaff_EBX;
    iVar23 = unaff_R13D + unaff_R15[1];
    iVar21 = *unaff_R15 + unaff_EDI;
    uVar22 = (uint)unaff_RBP;
    if ((((-1 < iStack0000000000000088) && (-1 < iVar21)) && (-1 < iVar23)) &&
       ((iStack0000000000000088 < *(int *)(unaff_RSI + 0x150) &&
        (iVar21 < *(int *)(unaff_RSI + 0x154))))) {
      unaff_EBX = iStack0000000000000054;
      if (iVar23 < *(int *)(unaff_RSI + 0x158)) {
        uVar16 = (*(int *)(unaff_RSI + 0x158) * iVar21 + iVar23) * *(int *)(unaff_RSI + 0x150) +
                 iStack0000000000000088;
        uVar30 = (ulonglong)uVar16;
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_R14,*(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar16) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar30,*(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        fVar33 = *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + uVar30 * 4) -
                 *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4);
        if (fVar33 == unaff_XMM12_Da) {
          dVar28 = unaff_XMM13_Qa;
        }
        else {
          dVar28 = (double)(float)((uint)fVar33 & unaff_XMM14_Da);
        }
        unaff_EDI = iStack0000000000000058;
        if (_DAT_145e77318 <= (float)dVar28) {
          if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,*(uint *)(unaff_RSI + 0xd1b8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          fVar32 = *(float *)(in_stack_00000060 + 0x194 + unaff_RSI);
          lVar12 = (ulonglong)*(byte *)(*(longlong *)(unaff_RSI + 0xd1c0) + uVar30) * 0xd0;
          fVar26 = *(float *)(lVar12 + 0x194 + unaff_RSI);
          if (fVar26 <= fVar32) {
            fVar32 = fVar26;
          }
          if (unaff_XMM12_Da < fVar32 * unaff_XMM10_Da) {
            fVar26 = *(float *)(lVar12 + 400 + unaff_RSI);
            fVar5 = *(float *)(in_stack_00000060 + 400 + unaff_RSI);
            fVar32 = ((fVar26 * fVar5) / (fVar26 + fVar5)) * fVar32 * unaff_XMM10_Da * fVar33;
            if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                            *(uint *)(unaff_RSI + 0xd1d8));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            unaff_R14 = unaff_RBP & 0xffffffff;
            *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_R14 * 4) =
                 fVar32 / fVar5 + *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_R14 * 4);
            if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar16) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(unaff_RSI + 0xd1d8))
              ;
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + uVar30 * 4) =
                 *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + uVar30 * 4) - fVar32 / fVar26;
            if (fVar33 == unaff_XMM12_Da) {
              dVar28 = unaff_XMM13_Qa;
            }
            else {
              dVar28 = (double)(float)((uint)fVar33 & unaff_XMM14_Da);
            }
            if (unaff_XMM11_Da <= (float)dVar28) {
              unaff_XMM11_Da = (float)dVar28;
            }
            if (fVar32 / fVar26 == unaff_XMM12_Da) {
              dVar28 = unaff_XMM13_Qa;
            }
            else {
              dVar28 = (double)(float)((uint)(fVar32 / fVar26) & unaff_XMM14_Da);
            }
            if (_DAT_145e72bbc < (float)dVar28) {
              in_stack_00000020 = CONCAT71((int7)((ulonglong)in_stack_00000020 >> 8),0x28);
              FUN_141839410((float)dVar28,iStack0000000000000088,iVar21,iVar23,in_stack_00000020);
            }
            if (fVar32 / fVar5 == unaff_XMM12_Da) {
              dVar28 = unaff_XMM13_Qa;
            }
            else {
              dVar28 = (double)(float)((uint)(fVar32 / fVar5) & unaff_XMM14_Da);
            }
            if (unaff_XMM15_Da < (float)dVar28) {
              *in_stack_00000068 = '\x01';
            }
            goto LAB_141834b40;
          }
        }
        unaff_R14 = unaff_RBP & 0xffffffff;
      }
    }
LAB_141834b40:
    fVar33 = _DAT_145d9473c;
    unaff_R15 = unaff_R15 + 6;
    unaff_R13D = iStack000000000000005c;
  } while ((longlong)unaff_R15 < 0x14619ac4c);
  if (in_AL != '\0') {
    if (*(uint *)(unaff_RSI + 0xd268) <= uVar22) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                    *(uint *)(unaff_RSI + 0xd268));
      FUN_144d5cf00();
      pcVar7 = (code *)swi(3);
      (*pcVar7)();
      return;
    }
    if ((*(char *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd270)) == in_stack_00000080) &&
       (1 < *(uint *)(unaff_RSI + 0xd360))) {
LAB_14183803f:
      *in_stack_00000068 = '\x01';
    }
    else {
      sVar10 = func_0x0001458bb210(*(undefined4 *)(unaff_RSI + 0x19c + in_stack_00000060));
      fVar33 = _DAT_145dd1948;
      if (sVar10 != 2) {
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) =
             (*(float *)(unaff_RSI + 0x19c + in_stack_00000060) -
             *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4)) * _DAT_145dd1948 +
             *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4);
        *in_stack_00000068 = '\x01';
      }
      fVar32 = _DAT_145eceaf4;
      if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                      *(uint *)(unaff_RSI + 0xd1e8));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      if (*(char *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1f0)) != '\0') {
        if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1f8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        lVar12 = (ulonglong)*(byte *)(*(longlong *)(unaff_RSI + 0xd200) + unaff_RBP) * 0xd0 +
                 unaff_RSI;
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        fVar26 = *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4);
        if (*(float *)(lVar12 + 0x1b0) <= fVar26 && fVar26 != *(float *)(lVar12 + 0x1b0)) {
          if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                          *(uint *)(unaff_RSI + 0xd1e8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          iVar21 = *(byte *)(*(longlong *)(unaff_RSI + 0xd1f0) + unaff_RBP) - 0xc;
          uVar18 = 0;
          if (0 < iVar21) {
            uVar18 = (char)iVar21;
          }
          if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                          *(uint *)(unaff_RSI + 0xd1e8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1f0)) = uVar18;
          if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                          *(uint *)(unaff_RSI + 0xd1d8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          *(undefined4 *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) =
               *(undefined4 *)(lVar12 + 0x1b0);
          *in_stack_00000068 = '\x01';
          if (-1 < *(int *)(lVar12 + 0x1b4)) {
            uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
            uVar16 = uVar16 >> 0x11 ^ uVar16;
            uVar16 = uVar16 << 5 ^ uVar16;
            *in_stack_00000070 = uVar16;
            fVar26 = (float)(uVar16 & 0xffffff) / fVar32;
            if (fVar26 < fVar33) {
              uVar16 = uVar16 << 0xd ^ uVar16;
              uVar16 = uVar16 >> 0x11 ^ uVar16;
              uVar16 = uVar16 << 5 ^ uVar16;
              *in_stack_00000070 = uVar16;
              lVar13 = (longlong)(int)(uVar16 % 6);
              iVar21 = iStack0000000000000058 + *(int *)(&UNK_14619ac04 + lVar13 * 0xc);
              iVar23 = iStack000000000000005c + *(int *)(&UNK_14619ac08 + lVar13 * 0xc);
              iVar24 = *(int *)(&UNK_14619ac00 + lVar13 * 0xc) + iStack0000000000000054;
              if ((((-1 < iVar24) && (-1 < iVar21)) && (-1 < iVar23)) &&
                 (((iVar24 < *(int *)(unaff_RSI + 0x150) && (iVar21 < *(int *)(unaff_RSI + 0x154)))
                  && (iVar23 < *(int *)(unaff_RSI + 0x158))))) {
                uVar16 = (*(int *)(unaff_RSI + 0x158) * iVar21 + iVar23) *
                         *(int *)(unaff_RSI + 0x150) + iVar24;
                if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,(ulonglong)uVar16,
                                *(uint *)(unaff_RSI + 0xd1b8));
                  FUN_144d5cf00();
                  pcVar7 = (code *)swi(3);
                  (*pcVar7)();
                  return;
                }
                if (*(char *)((ulonglong)uVar16 + *(longlong *)(unaff_RSI + 0xd1c0)) == '\0') {
                  in_stack_00000020 = CONCAT71((int7)((ulonglong)in_stack_00000020 >> 8),1);
                  FUN_1418317e0(fVar26,(iVar21 * *(int *)(unaff_RSI + 0x158) + iVar23) *
                                       *(int *)(unaff_RSI + 0x150) + iVar24,
                                *(undefined4 *)(lVar12 + 0x1b4),5,in_stack_00000020);
                  uVar16 = (iVar23 + iVar21 * *(int *)(unaff_RSI + 0x158)) *
                           *(int *)(unaff_RSI + 0x150) + iVar24;
                  if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar16) {
                    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,
                                  *(uint *)(unaff_RSI + 0xd1d8));
                    FUN_144d5cf00();
                    pcVar7 = (code *)swi(3);
                    (*pcVar7)();
                    return;
                  }
                  *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + (ulonglong)uVar16 * 4) =
                       *(float *)(lVar12 + 0x1b0) + _DAT_145db6278;
                }
              }
            }
          }
          if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                          *(uint *)(unaff_RSI + 0xd1e8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          if (*(char *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1f0)) == '\0') {
            if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar22) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                            *(uint *)(unaff_RSI + 0xd1f8));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd200)) = 0;
            if (*(uint *)(unaff_RSI + 0xd238) <= uVar22) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                            *(uint *)(unaff_RSI + 0xd238));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd240)) = 0xc;
          }
        }
      }
      fVar33 = _DAT_145fb90c4;
      if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                      *(uint *)(unaff_RSI + 0xd1d8));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      fVar26 = *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4);
      uVar34 = (undefined7)((ulonglong)in_stack_00000020 >> 8);
      if ((*(float *)(unaff_RSI + 0x1a0 + in_stack_00000060) <= fVar26) &&
         (iVar21 = *(int *)(unaff_RSI + 0x1a4 + in_stack_00000060), -1 < iVar21)) {
        uVar20 = 3;
LAB_141835785:
        FUN_1418317e0(fVar26,unaff_RBP & 0xffffffff,iVar21,uVar20,CONCAT71(uVar34,1));
        *in_stack_00000068 = '\x01';
        goto LAB_141838162;
      }
      if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                      *(uint *)(unaff_RSI + 0xd1d8));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      if ((*(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) <=
           *(float *)(unaff_RSI + 0x1a8 + in_stack_00000060)) &&
         (-1 < *(int *)(unaff_RSI + 0x1ac + in_stack_00000060))) {
        uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
        uVar16 = uVar16 >> 0x11 ^ uVar16;
        uVar16 = uVar16 << 5 ^ uVar16;
        *in_stack_00000070 = uVar16;
        fVar26 = (float)(uVar16 & 0xffffff) / fVar32;
        if (fVar26 < fVar33) {
          iVar21 = *(int *)(unaff_RSI + 0x1ac + in_stack_00000060);
          uVar20 = 4;
          goto LAB_141835785;
        }
      }
      fVar6 = _DAT_146008c34;
      fVar5 = _DAT_145937014;
      if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                      *(uint *)(unaff_RSI + 0xd1d8));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      if ((*(float *)(unaff_RSI + 0x1b0 + in_stack_00000060) <=
           *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4)) &&
         (-1 < *(int *)(unaff_RSI + 0x1b4 + in_stack_00000060))) {
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        fVar26 = (*(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) -
                 *(float *)(unaff_RSI + 0x1b0 + in_stack_00000060)) / _DAT_145d9e3a8;
        fVar27 = _DAT_145db6254;
        if ((_DAT_145db6254 <= fVar26) && (fVar27 = _DAT_145937014, fVar26 <= _DAT_145937014)) {
          fVar27 = fVar26;
        }
        uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
        uVar16 = uVar16 >> 0x11 ^ uVar16;
        uVar16 = uVar16 << 5 ^ uVar16;
        *in_stack_00000070 = uVar16;
        fVar26 = (float)(uVar16 & 0xffffff) / fVar32;
        if (fVar26 < fVar27) {
          iVar21 = *(int *)(unaff_RSI + 0x1b4 + in_stack_00000060);
          uVar20 = 5;
          goto LAB_141835785;
        }
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) =
             (*(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) -
             *(float *)(unaff_RSI + 0x1b0 + in_stack_00000060)) * fVar6 +
             *(float *)(unaff_RSI + 0x1b0 + in_stack_00000060);
        *in_stack_00000068 = '\x01';
      }
      fVar27 = _DAT_145e77318;
      if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                      *(uint *)(unaff_RSI + 0xd1d8));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      if ((*(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) <=
           *(float *)(unaff_RSI + 0x1b8 + in_stack_00000060)) &&
         (-1 < *(int *)(unaff_RSI + 0x1bc + in_stack_00000060))) {
        uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
        uVar16 = uVar16 >> 0x11 ^ uVar16;
        uVar16 = uVar16 << 5 ^ uVar16;
        *in_stack_00000070 = uVar16;
        fVar26 = (float)(uVar16 & 0xffffff) / fVar32;
        if (fVar26 < fVar27) {
          iVar21 = *(int *)(unaff_RSI + 0x1bc + in_stack_00000060);
          uVar20 = 6;
          goto LAB_141835785;
        }
      }
      fVar27 = _DAT_14593ca68;
      if (((unaff_XMM12_Da < *(float *)(unaff_RSI + 0x204 + in_stack_00000060)) &&
          ((fVar5 - *(float *)(unaff_RSI + 0x204 + in_stack_00000060)) * _DAT_145dcb69c <
           unaff_XMM11_Da)) && (-1 < *(int *)(unaff_RSI + 0x208 + in_stack_00000060))) {
        uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
        uVar16 = uVar16 >> 0x11 ^ uVar16;
        uVar16 = uVar16 << 5 ^ uVar16;
        *in_stack_00000070 = uVar16;
        fVar26 = (float)(uVar16 & 0xffffff) / fVar32;
        if (fVar26 < fVar27) {
          iVar21 = *(int *)(unaff_RSI + 0x208 + in_stack_00000060);
          uVar20 = 0x11;
          goto LAB_141835785;
        }
      }
      if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                      *(uint *)(unaff_RSI + 0xd1e8));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      if (*(char *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1f0)) == '\0') {
        _in_stack_00000080 = 0;
LAB_141835ca8:
        bVar8 = false;
        fVar26 = *(float *)(in_stack_00000060 + 0x1c0 + unaff_RSI);
      }
      else {
        if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1f8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        _in_stack_00000080 =
             (ulonglong)*(byte *)(*(longlong *)(unaff_RSI + 0xd200) + unaff_RBP) * 0xd0 + 0x178 +
             unaff_RSI;
        if ((_in_stack_00000080 == 0) || (*(float *)(_in_stack_00000080 + 0x4c) <= unaff_XMM12_Da))
        goto LAB_141835ca8;
        bVar8 = true;
        fVar26 = *(float *)(in_stack_00000060 + 0x1c0 + unaff_RSI);
        if (*(float *)(_in_stack_00000080 + 0x48) <= fVar26) {
          fVar26 = *(float *)(_in_stack_00000080 + 0x48);
        }
      }
      if ((unaff_XMM12_Da < *(float *)(in_stack_00000060 + 0x1c4 + unaff_RSI)) || (bVar8)) {
        piVar25 = &iStack0000000000000090;
        piVar17 = (int *)&UNK_14619ac04;
        uVar22 = 0;
        iVar21 = 0;
        do {
          iVar23 = *piVar17 + iStack0000000000000058;
          iVar24 = iStack000000000000005c + piVar17[1];
          iVar19 = piVar17[-1] + iStack0000000000000054;
          if (((((-1 < iVar19) && (-1 < iVar23)) && (-1 < iVar24)) &&
              ((iVar19 < *(int *)(unaff_RSI + 0x150) && (iVar23 < *(int *)(unaff_RSI + 0x154))))) &&
             (iVar24 < *(int *)(unaff_RSI + 0x158))) {
            uVar16 = (iVar24 + *(int *)(unaff_RSI + 0x158) * iVar23) * *(int *)(unaff_RSI + 0x150) +
                     iVar19;
            uVar30 = (ulonglong)uVar16;
            if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,*(uint *)(unaff_RSI + 0xd1b8))
              ;
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            if (unaff_XMM12_Da <
                *(float *)((ulonglong)*(byte *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1c0)) * 0xd0 +
                           0x1dc + unaff_RSI)) {
              if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar30,
                              *(uint *)(unaff_RSI + 0xd1b8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              if (*(char *)((ulonglong)*(byte *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1c0)) * 0xd0
                            + 0x180 + unaff_RSI) == '\x03') {
                uVar22 = uVar22 + 1;
                *piVar25 = iVar21;
                piVar25 = piVar25 + 1;
              }
            }
          }
          iVar21 = iVar21 + 1;
          piVar17 = piVar17 + 3;
        } while (iVar21 < 6);
        unaff_RBP = (ulonglong)in_stack_00000078;
        if (*(uint *)(unaff_RSI + 0xd228) <= in_stack_00000078) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,in_stack_00000078,
                        *(uint *)(unaff_RSI + 0xd228));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        if ((*(byte *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd230)) & 1) == 0) {
          if (*(uint *)(unaff_RSI + 0xd1d8) <= in_stack_00000078) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP,*(uint *)(unaff_RSI + 0xd1d8)
                         );
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          if ((fVar26 <= *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4)) &&
             (0 < (int)uVar22)) {
            if (*(uint *)(unaff_RSI + 0xd228) <= in_stack_00000078) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,
                            *(uint *)(unaff_RSI + 0xd228));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            pbVar4 = (byte *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd230));
            *pbVar4 = *pbVar4 | 1;
            if (*(uint *)(unaff_RSI + 0xd238) <= in_stack_00000078) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,
                            *(uint *)(unaff_RSI + 0xd238));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd240)) = 0x10;
            if (bVar8) {
              fVar26 = _DAT_14593ca6c;
            }
            else {
              fVar26 = unaff_XMM12_Da;
            }
            fVar27 = *(float *)(in_stack_00000060 + 0x1c4 + unaff_RSI);
            if (fVar27 <= fVar26) {
              fVar27 = fVar26;
            }
            uVar22 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
            uVar22 = uVar22 >> 0x11 ^ uVar22;
            fVar27 = fVar27 * _DAT_145dd42f0;
            uVar22 = uVar22 << 5 ^ uVar22;
            *in_stack_00000070 = uVar22;
            fVar26 = (((float)(uVar22 & 0xffffff) / fVar32) * fVar6 + _DAT_145e776b0) * fVar27 +
                     fVar5;
            if (_DAT_145e72bdc <= fVar26) {
              fVar26 = _DAT_145e72bdc;
            }
            if (*(uint *)(unaff_RSI + 0xd218) <= in_stack_00000078) {
              FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,unaff_RBP,
                            *(uint *)(unaff_RSI + 0xd218));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            *(short *)(*(longlong *)(unaff_RSI + 0xd220) + unaff_RBP * 2) = (short)(int)fVar26;
            *in_stack_00000068 = '\x01';
          }
        }
        else if (uVar22 == 0) {
          if (*(uint *)(unaff_RSI + 0xd228) <= in_stack_00000078) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,*(uint *)(unaff_RSI + 0xd228)
                         );
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          pbVar4 = (byte *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd230));
          *pbVar4 = *pbVar4 & 0xfe;
          if (*(uint *)(unaff_RSI + 0xd238) <= in_stack_00000078) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,*(uint *)(unaff_RSI + 0xd238)
                         );
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd240)) = 8;
          *in_stack_00000068 = '\x01';
        }
        else {
          if (bVar8) {
            fVar26 = *(float *)(_in_stack_00000080 + 0x50);
          }
          else {
            fVar26 = unaff_XMM12_Da;
          }
          fVar31 = *(float *)(in_stack_00000060 + 0x1c8 + unaff_RSI);
          if (fVar31 <= fVar26) {
            fVar31 = fVar26;
          }
          if (*(uint *)(unaff_RSI + 0xd1d8) <= in_stack_00000078) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP,*(uint *)(unaff_RSI + 0xd1d8)
                         );
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          fVar26 = *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4);
          if (fVar26 <= fVar31) {
            fVar26 = fVar31;
          }
          if (*(uint *)(unaff_RSI + 0xd1d8) <= in_stack_00000078) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP,*(uint *)(unaff_RSI + 0xd1d8)
                         );
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) = fVar26;
          *in_stack_00000068 = '\x01';
          if ((bVar8) &&
             (uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070,
             uVar16 = uVar16 >> 0x11 ^ uVar16, uVar16 = uVar16 << 5 ^ uVar16,
             *in_stack_00000070 = uVar16, (float)(uVar16 & 0xffffff) / fVar32 < fVar27)) {
            if (*(uint *)(unaff_RSI + 0xd1e8) <= in_stack_00000078) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,
                            *(uint *)(unaff_RSI + 0xd1e8));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            iVar21 = *(byte *)(*(longlong *)(unaff_RSI + 0xd1f0) + unaff_RBP) - 8;
            uVar18 = 0;
            if (0 < iVar21) {
              uVar18 = (char)iVar21;
            }
            if (*(uint *)(unaff_RSI + 0xd1e8) <= in_stack_00000078) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,
                            *(uint *)(unaff_RSI + 0xd1e8));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1f0)) = uVar18;
          }
          fVar26 = _DAT_145e72bbc;
          iVar21 = *(int *)(in_stack_00000060 + 0x1d0 + unaff_RSI);
          if (iVar21 < 0) {
            if (bVar8) {
              iVar21 = *(int *)(_in_stack_00000080 + 0x58);
            }
            else {
              iVar21 = -1;
            }
          }
          iVar23 = *(int *)(in_stack_00000060 + 0x1d4 + unaff_RSI);
          if (iVar23 < 0) {
            if (bVar8) {
              iVar23 = *(int *)(_in_stack_00000080 + 0x5c);
            }
            else {
              iVar23 = -1;
            }
          }
          uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
          uVar16 = uVar16 >> 0x11 ^ uVar16;
          uVar16 = uVar16 << 5 ^ uVar16;
          *in_stack_00000070 = uVar16;
          fVar27 = (float)(uVar16 & 0xffffff) / fVar32;
          if (fVar27 < fVar26) {
            uVar16 = uVar16 << 0xd ^ uVar16;
            uVar16 = uVar16 >> 0x11 ^ uVar16;
            uVar16 = uVar16 << 5 ^ uVar16;
            *in_stack_00000070 = uVar16;
            lVar12 = (longlong)
                     *(int *)((longlong)&iStack0000000000000090 +
                             ((ulonglong)uVar16 % (ulonglong)uVar22) * 4);
            uVar22 = ((*(int *)(&UNK_14619ac04 + lVar12 * 0xc) + iStack0000000000000058) *
                      *(int *)(unaff_RSI + 0x158) + *(int *)(&UNK_14619ac08 + lVar12 * 0xc) +
                     iStack000000000000005c) * *(int *)(unaff_RSI + 0x150) +
                     *(int *)(&UNK_14619ac00 + lVar12 * 0xc) + iStack0000000000000054;
            uVar30 = (ulonglong)uVar22;
            if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar22) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar22,*(uint *)(unaff_RSI + 0xd1b8))
              ;
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            if (*(char *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1c0)) == '\0') {
              if (iVar23 < 0) {
LAB_1418369bb:
                if (iVar21 < 0) goto LAB_141836a96;
                in_stack_00000020 = CONCAT71(uVar34,1);
                FUN_1418317e0(fVar27,uVar22,iVar21,&UNK_14619ac07,in_stack_00000020);
              }
              else {
                if (-1 < iVar21) {
                  uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
                  uVar16 = uVar16 >> 0x11 ^ uVar16;
                  uVar16 = uVar16 << 5 ^ uVar16;
                  *in_stack_00000070 = uVar16;
                  fVar27 = *(float *)(in_stack_00000060 + 0x1d8 + unaff_RSI);
                  if (fVar27 <= (float)(uVar16 & 0xffffff) / fVar32) goto LAB_1418369bb;
                }
                in_stack_00000020 = CONCAT71(uVar34,1);
                FUN_1418317e0(fVar27,uVar22,iVar23,&UNK_14619ac07,in_stack_00000020);
                fVar31 = fVar31 * _DAT_145d9473c;
              }
              if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar22,
                              *(uint *)(unaff_RSI + 0xd1d8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              fVar26 = *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + uVar30 * 4);
              if (fVar26 <= fVar31) {
                fVar26 = fVar31;
              }
              if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
                FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar22,
                              *(uint *)(unaff_RSI + 0xd1d8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + uVar30 * 4) = fVar26;
            }
          }
LAB_141836a96:
          uVar22 = *(uint *)(unaff_RSI + 0xd218);
          if (uVar22 <= in_stack_00000078) {
            FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,unaff_RBP,uVar22);
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          if (*(short *)(*(longlong *)(unaff_RSI + 0xd220) + unaff_RBP * 2) != 0) {
            if (uVar22 <= in_stack_00000078) {
              FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,unaff_RBP,uVar22);
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            psVar3 = (short *)(*(longlong *)(unaff_RSI + 0xd220) + unaff_RBP * 2);
            *psVar3 = *psVar3 + -1;
          }
          if (*(uint *)(unaff_RSI + 0xd218) <= in_stack_00000078) {
            FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,unaff_RBP,*(uint *)(unaff_RSI + 0xd218)
                         );
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          if (*(short *)(*(longlong *)(unaff_RSI + 0xd220) + unaff_RBP * 2) == 0) {
            if (*(uint *)(unaff_RSI + 0xd228) <= in_stack_00000078) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,
                            *(uint *)(unaff_RSI + 0xd228));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            pbVar4 = (byte *)(*(longlong *)(unaff_RSI + 0xd230) + unaff_RBP);
            *pbVar4 = *pbVar4 & 0xfe;
            fVar33 = *(float *)(in_stack_00000060 + 0x1c4 + unaff_RSI);
            if (fVar33 <= unaff_XMM12_Da) {
              if (*(uint *)(unaff_RSI + 0xd1e8) <= in_stack_00000078) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,
                              *(uint *)(unaff_RSI + 0xd1e8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1f0)) = 0;
              if (*(uint *)(unaff_RSI + 0xd1f8) <= in_stack_00000078) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,
                              *(uint *)(unaff_RSI + 0xd1f8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd200)) = 0;
              if (*(uint *)(unaff_RSI + 0xd238) <= in_stack_00000078) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP,
                              *(uint *)(unaff_RSI + 0xd238));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd240)) = 7;
            }
            else {
              FUN_1418317e0(fVar33,in_stack_00000078,
                            *(undefined4 *)(in_stack_00000060 + 0x1cc + unaff_RSI),7,1);
            }
            goto LAB_141838162;
          }
        }
      }
      uVar22 = (uint)unaff_RBP;
      if ((*(float *)(in_stack_00000060 + 0x1e8 + unaff_RSI) <= unaff_XMM12_Da) &&
         (*(float *)(in_stack_00000060 + 0x20c + unaff_RSI) == unaff_XMM12_Da)) goto LAB_1418370db;
      uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
      uVar16 = uVar16 >> 0x11 ^ uVar16;
      uVar16 = uVar16 << 5 ^ uVar16;
      *in_stack_00000070 = uVar16;
      fVar26 = _DAT_145e77318;
      lVar12 = (longlong)(int)(uVar16 % 6);
      iVar21 = *(int *)(&UNK_14619ac00 + lVar12 * 0xc) + iStack0000000000000054;
      iVar23 = *(int *)(&UNK_14619ac04 + lVar12 * 0xc) + iStack0000000000000058;
      iVar24 = *(int *)(&UNK_14619ac08 + lVar12 * 0xc) + iStack000000000000005c;
      if (((-1 < iVar21) &&
          (((-1 < iVar23 && (-1 < iVar24)) && (iVar21 < *(int *)(unaff_RSI + 0x150))))) &&
         ((iVar23 < *(int *)(unaff_RSI + 0x154) && (iVar24 < *(int *)(unaff_RSI + 0x158))))) {
        uVar16 = (*(int *)(unaff_RSI + 0x158) * iVar23 + iVar24) * *(int *)(unaff_RSI + 0x150) +
                 iVar21;
        uVar30 = (ulonglong)uVar16;
        if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,*(uint *)(unaff_RSI + 0xd1b8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        lVar12 = (ulonglong)*(byte *)(*(longlong *)(unaff_RSI + 0xd1c0) + uVar30) * 0xd0 + unaff_RSI
        ;
        if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(unaff_RSI + 0xd1b8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        if (*(char *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1c0)) == '\0') {
LAB_1418370db:
          fVar26 = _DAT_145e77318;
        }
        else {
          if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(unaff_RSI + 0xd1b8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar22) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                          *(uint *)(unaff_RSI + 0xd1b8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          if ((*(char *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1c0)) ==
               *(char *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1c0))) ||
             (*(char *)(lVar12 + 0x180) == '\x03')) goto LAB_1418370db;
          fVar27 = *(float *)(in_stack_00000060 + 0x1e8 + unaff_RSI);
          cVar9 = '\t';
          cStack0000000000000050 = '\t';
          fVar31 = unaff_XMM12_Da;
          if (*(float *)(lVar12 + 0x1ec) <= fVar27 && fVar27 != *(float *)(lVar12 + 0x1ec)) {
            fVar31 = (fVar27 - *(float *)(lVar12 + 0x1ec)) + unaff_XMM12_Da;
          }
          if (*(float *)(in_stack_00000060 + 0x20c + unaff_RSI) * *(float *)(lVar12 + 0x20c) <
              unaff_XMM12_Da) {
            fVar27 = *(float *)(in_stack_00000060 + 0x20c + unaff_RSI) * *(float *)(lVar12 + 0x20c);
            if (fVar27 != unaff_XMM12_Da) {
              unaff_XMM13_Qa = (double)(float)((uint)fVar27 & unaff_XMM14_Da);
            }
            cVar9 = '\n';
            cStack0000000000000050 = '\n';
            fVar31 = fVar31 + (float)unaff_XMM13_Qa * _DAT_1459560e8;
          }
          if (fVar31 <= unaff_XMM12_Da) goto LAB_1418370db;
          uVar14 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
          uVar14 = uVar14 >> 0x11 ^ uVar14;
          uVar14 = uVar14 << 5 ^ uVar14;
          *in_stack_00000070 = uVar14;
          if ((float)(uVar14 & 0xffffff) / fVar32 < fVar31 * fVar6) {
            fVar6 = *(float *)(lVar12 + 0x200);
            if (*(float *)(lVar12 + 0x200) <= fVar26) {
              fVar6 = fVar26;
            }
            in_stack_00000020 = CONCAT71((int7)((ulonglong)in_stack_00000020 >> 8),0x28);
            iVar19 = (int)((fVar31 * _DAT_14619e42c) / fVar6);
            if (iVar19 < 1) {
              iVar19 = 1;
            }
            *in_stack_00000068 = '\x01';
            uVar29 = FUN_141839410(fVar6,iVar21,iVar23,iVar24,in_stack_00000020);
            uVar14 = *(uint *)(unaff_RSI + 0xd208);
            if (uVar14 <= uVar16) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,uVar14);
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            if (iVar19 < (int)(uint)*(byte *)(*(longlong *)(unaff_RSI + 0xd210) + uVar30)) {
              if (uVar14 <= uVar16) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,uVar14);
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              pcVar2 = (char *)(*(longlong *)(unaff_RSI + 0xd210) + uVar30);
              *pcVar2 = *pcVar2 - (char)iVar19;
              if (*(uint *)(unaff_RSI + 0xd238) <= uVar16) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,
                              *(uint *)(unaff_RSI + 0xd238));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              *(char *)(uVar30 + *(longlong *)(unaff_RSI + 0xd240)) = cVar9;
            }
            else {
              in_stack_00000020 = CONCAT71((int7)((ulonglong)in_stack_00000020 >> 8),1);
              uVar29 = FUN_1418317e0(uVar29,uVar16,*(undefined4 *)(lVar12 + 0x1f0),cVar9,
                                     in_stack_00000020);
            }
            fVar6 = _DAT_14619e41c;
            if (-1 < *(int *)(in_stack_00000060 + 0x1f8 + unaff_RSI)) {
              uVar29 = (ulonglong)(uint)_DAT_14619e41c;
              uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
              uVar16 = uVar16 >> 0x11 ^ uVar16;
              uVar16 = uVar16 << 5 ^ uVar16;
              *in_stack_00000070 = uVar16;
              if ((float)(uVar16 & 0xffffff) / fVar32 < fVar6) {
                iVar21 = 0;
                do {
                  uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
                  uVar16 = uVar16 >> 0x11 ^ uVar16;
                  uVar16 = uVar16 << 5 ^ uVar16;
                  *in_stack_00000070 = uVar16;
                  lVar12 = (longlong)(int)(uVar16 % 6);
                  iVar23 = iStack0000000000000058 + *(int *)(&UNK_14619ac04 + lVar12 * 0xc);
                  iVar24 = iStack000000000000005c + *(int *)(&UNK_14619ac08 + lVar12 * 0xc);
                  iVar19 = *(int *)(&UNK_14619ac00 + lVar12 * 0xc) + iStack0000000000000054;
                  cVar9 = cStack0000000000000050;
                  if ((((-1 < iVar19) && (-1 < iVar23)) && (-1 < iVar24)) &&
                     (((iVar19 < *(int *)(unaff_RSI + 0x150) &&
                       (iVar23 < *(int *)(unaff_RSI + 0x154))) &&
                      (iVar24 < *(int *)(unaff_RSI + 0x158))))) {
                    uVar16 = (iVar23 * *(int *)(unaff_RSI + 0x158) + iVar24) *
                             *(int *)(unaff_RSI + 0x150) + iVar19;
                    if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
                      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,(ulonglong)uVar16,
                                    *(uint *)(unaff_RSI + 0xd1b8));
                      FUN_144d5cf00();
                      pcVar7 = (code *)swi(3);
                      (*pcVar7)();
                      return;
                    }
                    if (*(char *)((ulonglong)uVar16 + *(longlong *)(unaff_RSI + 0xd1c0)) == '\0') {
                      in_stack_00000020 = CONCAT71((int7)((ulonglong)in_stack_00000020 >> 8),1);
                      uVar29 = FUN_1418317e0(uVar29,(iVar24 + iVar23 * *(int *)(unaff_RSI + 0x158))
                                                    * *(int *)(unaff_RSI + 0x150) + iVar19,
                                             *(undefined4 *)(in_stack_00000060 + 0x1f8 + unaff_RSI),
                                             cStack0000000000000050,in_stack_00000020);
                      break;
                    }
                  }
                  iVar21 = iVar21 + 1;
                } while (iVar21 < 3);
              }
            }
            bVar15 = 10;
            if (cVar9 == '\n') {
              bVar15 = 0x1e;
            }
            if (*(uint *)(unaff_RSI + 0xd208) <= uVar22) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                            *(uint *)(unaff_RSI + 0xd208));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            if (*(byte *)(*(longlong *)(unaff_RSI + 0xd210) + unaff_RBP) <= bVar15) {
              iVar21 = *(int *)(in_stack_00000060 + 500 + unaff_RSI);
              if (iVar21 < 0) {
                iVar21 = 0;
              }
              FUN_1418317e0(uVar29,unaff_RBP & 0xffffffff,iVar21,cVar9,1);
              goto LAB_141838162;
            }
            if (*(uint *)(unaff_RSI + 0xd208) <= uVar22) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                            *(uint *)(unaff_RSI + 0xd208));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            pcVar2 = (char *)(*(longlong *)(unaff_RSI + 0xd210) + unaff_RBP);
            *pcVar2 = *pcVar2 - bVar15;
          }
        }
      }
      fVar27 = _DAT_14593704c;
      uVar35 = (undefined4)((ulonglong)in_stack_00000020 >> 0x20);
      fVar6 = *(float *)(in_stack_00000060 + 0x1fc + unaff_RSI);
      if (unaff_XMM12_Da < fVar6) {
        uVar16 = *in_stack_00000070 << 0xd ^ *in_stack_00000070;
        uVar16 = uVar16 >> 0x11 ^ uVar16;
        uVar16 = uVar16 << 5 ^ uVar16;
        iVar19 = (int)(fVar6 * _DAT_14593704c);
        *in_stack_00000070 = uVar16;
        fVar6 = _DAT_14619e40c;
        lVar12 = (longlong)(int)(uVar16 % 6);
        iVar21 = *(int *)(&UNK_14619ac00 + lVar12 * 0xc) + iStack0000000000000054;
        iVar23 = *(int *)(&UNK_14619ac04 + lVar12 * 0xc) + iStack0000000000000058;
        iVar24 = *(int *)(&UNK_14619ac08 + lVar12 * 0xc) + iStack000000000000005c;
        if (((-1 < iVar21) && (-1 < iVar23)) &&
           ((-1 < iVar24 &&
            (((iVar21 < *(int *)(unaff_RSI + 0x150) && (iVar23 < *(int *)(unaff_RSI + 0x154))) &&
             (iVar24 < *(int *)(unaff_RSI + 0x158))))))) {
          uVar16 = (iVar23 * *(int *)(unaff_RSI + 0x158) + iVar24) * *(int *)(unaff_RSI + 0x150) +
                   iVar21;
          uVar30 = (ulonglong)uVar16;
          if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,uVar16,*(uint *)(unaff_RSI + 0xd1b8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          lVar12 = (ulonglong)*(byte *)(*(longlong *)(unaff_RSI + 0xd1c0) + uVar30) * 0xd0;
          uVar34 = (undefined7)((ulonglong)in_stack_00000020 >> 8);
          if (*(char *)(lVar12 + 0x180 + unaff_RSI) == '\x02') {
            if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                            *(uint *)(unaff_RSI + 0xd1e8));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            if (*(char *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1f0)) != '\0') {
              if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar22) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                              *(uint *)(unaff_RSI + 0xd1f8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar30,
                              *(uint *)(unaff_RSI + 0xd1b8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              if (*(char *)((unaff_RBP & 0xffffffff) + *(longlong *)(unaff_RSI + 0xd200)) !=
                  *(char *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1c0))) goto LAB_141837641;
            }
            if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                            *(uint *)(unaff_RSI + 0xd1e8));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            if ((0x5f < (int)(iVar19 - (uint)*(byte *)(*(longlong *)(unaff_RSI + 0xd1f0) + unaff_RBP
                                                      ))) &&
               (uVar14 = *in_stack_00000070 << 0xd ^ *in_stack_00000070,
               uVar14 = uVar14 >> 0x11 ^ uVar14, uVar14 = uVar14 << 5 ^ uVar14,
               *in_stack_00000070 = uVar14, (float)(uVar14 & 0xffffff) / fVar32 < fVar6)) {
              if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,
                              *(uint *)(unaff_RSI + 0xd1b8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar22) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                              *(uint *)(unaff_RSI + 0xd1f8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd200)) =
                   *(undefined1 *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1c0));
              if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                              *(uint *)(unaff_RSI + 0xd1e8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              iVar21 = *(byte *)(*(longlong *)(unaff_RSI + 0xd1f0) + unaff_RBP) + 0xa0;
              uVar18 = (char)iVar21;
              if (iVar19 < iVar21) {
                uVar18 = (char)iVar19;
              }
              if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                              *(uint *)(unaff_RSI + 0xd1e8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1f0)) = uVar18;
              if (*(uint *)(unaff_RSI + 0xd238) <= uVar22) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                              *(uint *)(unaff_RSI + 0xd238));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              uVar20 = CONCAT71(uVar34,1);
              *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd240)) = 0xb;
              FUN_1418317e0(fVar6,uVar30,0,0xb,uVar20);
              uVar35 = (undefined4)((ulonglong)uVar20 >> 0x20);
              *in_stack_00000068 = '\x01';
              goto LAB_141837c8d;
            }
          }
LAB_141837641:
          if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                          *(uint *)(unaff_RSI + 0xd1e8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          if ((0x20 < *(byte *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd1f0))) &&
             (unaff_XMM12_Da < *(float *)(lVar12 + 0x1fc + unaff_RSI))) {
            if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar16) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(unaff_RSI + 0xd1e8))
              ;
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            if (*(char *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1f0)) != '\0') {
              if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar22) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                              *(uint *)(unaff_RSI + 0xd1f8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar16) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar30,
                              *(uint *)(unaff_RSI + 0xd1f8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              if (*(char *)(uVar30 + *(longlong *)(unaff_RSI + 0xd200)) !=
                  *(char *)((unaff_RBP & 0xffffffff) + *(longlong *)(unaff_RSI + 0xd200)))
              goto LAB_141837c8d;
            }
            if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar16) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar30,*(uint *)(unaff_RSI + 0xd1e8))
              ;
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                            *(uint *)(unaff_RSI + 0xd1e8));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            if ((*(byte *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1f0)) + 0x10 <
                 (uint)*(byte *)(*(longlong *)(unaff_RSI + 0xd1f0) + unaff_RBP)) &&
               (uVar14 = *in_stack_00000070 << 0xd ^ *in_stack_00000070,
               uVar14 = uVar14 >> 0x11 ^ uVar14, uVar14 = uVar14 << 5 ^ uVar14,
               *in_stack_00000070 = uVar14, (float)(uVar14 & 0xffffff) / fVar32 < fVar33)) {
              if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar16) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar30,
                              *(uint *)(unaff_RSI + 0xd1e8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              fVar27 = *(float *)(lVar12 + 0x1fc + unaff_RSI) * fVar27;
              iVar19 = (int)fVar27 - (uint)*(byte *)(*(longlong *)(unaff_RSI + 0xd1f0) + uVar30);
              if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar16) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar30,
                              *(uint *)(unaff_RSI + 0xd1e8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
                FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                              *(uint *)(unaff_RSI + 0xd1e8));
                FUN_144d5cf00();
                pcVar7 = (code *)swi(3);
                (*pcVar7)();
                return;
              }
              iVar11 = (int)((uint)*(byte *)(*(longlong *)(unaff_RSI + 0xd1f0) + unaff_RBP) -
                            (uint)*(byte *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1f0))) / 2;
              if (iVar11 < iVar19) {
                iVar19 = iVar11;
              }
              if (0 < iVar19) {
                if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar22) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                                *(uint *)(unaff_RSI + 0xd1f8));
                  FUN_144d5cf00();
                  pcVar7 = (code *)swi(3);
                  (*pcVar7)();
                  return;
                }
                if (*(uint *)(unaff_RSI + 0xd1f8) <= uVar16) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar30,
                                *(uint *)(unaff_RSI + 0xd1f8));
                  FUN_144d5cf00();
                  pcVar7 = (code *)swi(3);
                  (*pcVar7)();
                  return;
                }
                *(undefined1 *)(uVar30 + *(longlong *)(unaff_RSI + 0xd200)) =
                     *(undefined1 *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd200));
                if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar16) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,
                                *(uint *)(unaff_RSI + 0xd1e8));
                  FUN_144d5cf00();
                  pcVar7 = (code *)swi(3);
                  (*pcVar7)();
                  return;
                }
                pcVar2 = (char *)(*(longlong *)(unaff_RSI + 0xd1f0) + uVar30);
                *pcVar2 = *pcVar2 + (char)iVar19;
                if (*(uint *)(unaff_RSI + 0xd1e8) <= uVar22) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                                *(uint *)(unaff_RSI + 0xd1e8));
                  FUN_144d5cf00();
                  pcVar7 = (code *)swi(3);
                  (*pcVar7)();
                  return;
                }
                pcVar2 = (char *)(*(longlong *)(unaff_RSI + 0xd1f0) + unaff_RBP);
                *pcVar2 = *pcVar2 - (char)iVar19;
                if (*(uint *)(unaff_RSI + 0xd238) <= uVar16) {
                  FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar30,
                                *(uint *)(unaff_RSI + 0xd238));
                  FUN_144d5cf00();
                  pcVar7 = (code *)swi(3);
                  (*pcVar7)();
                  return;
                }
                uVar20 = CONCAT71(uVar34,0x28);
                *(undefined1 *)(uVar30 + *(longlong *)(unaff_RSI + 0xd240)) = 0xb;
                FUN_141839410(fVar27,iVar21,iVar23,iVar24,uVar20);
                uVar35 = (undefined4)((ulonglong)uVar20 >> 0x20);
                *in_stack_00000068 = '\x01';
              }
            }
          }
        }
      }
LAB_141837c8d:
      fVar33 = *(float *)(in_stack_00000060 + 0x210 + unaff_RSI);
      uVar30 = (ulonglong)(uint)fVar33;
      if (unaff_XMM12_Da < fVar33) {
        uVar16 = *(uint *)(unaff_RSI + 0xd218);
        if (uVar16 <= uVar22) {
          FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,uVar16);
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        if (*(short *)(*(longlong *)(unaff_RSI + 0xd220) + unaff_RBP * 2) != 0) {
          if (uVar16 <= uVar22) {
            FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,uVar16);
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          psVar3 = (short *)(*(longlong *)(unaff_RSI + 0xd220) + unaff_RBP * 2);
          *psVar3 = *psVar3 + -1;
        }
        *in_stack_00000068 = '\x01';
        if (*(uint *)(unaff_RSI + 0xd218) <= uVar22) {
          FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd218));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        if (*(short *)(*(longlong *)(unaff_RSI + 0xd220) + unaff_RBP * 2) == 0) {
          FUN_1418317e0(uVar30,unaff_RBP & 0xffffffff,
                        *(undefined4 *)(in_stack_00000060 + 0x214 + unaff_RSI),0xd,1);
          goto LAB_141838162;
        }
      }
      if (*(uint *)(unaff_RSI + 0xd248) <= uVar22) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                      *(uint *)(unaff_RSI + 0xd248));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      if (*(char *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd250)) != '\0') {
        fVar33 = *(float *)(in_stack_00000060 + 400 + unaff_RSI);
        if (fVar33 <= fVar26) {
          fVar33 = fVar26;
        }
        if (*(uint *)(unaff_RSI + 0xd248) <= uVar22) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd248));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        lVar12 = *(longlong *)(unaff_RSI + 0xd250);
        uVar30 = FUN_14182e460(uVar30,unaff_RBP & 0xffffffff);
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) =
             ((float)*(byte *)(unaff_RBP + lVar12) * (fVar5 - (float)uVar30) * _DAT_145dd42e8) /
             fVar33 + *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4);
        *in_stack_00000068 = '\x01';
      }
      if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar22) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,unaff_RBP & 0xffffffff,
                      *(uint *)(unaff_RSI + 0xd1b8));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      if (*(char *)((ulonglong)*(byte *)(*(longlong *)(unaff_RSI + 0xd1c0) + unaff_RBP) * 0xd0 +
                    0x180 + unaff_RSI) != '\0') {
        if (*(uint *)(unaff_RSI + 0xd228) <= uVar22) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xee,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd228));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        if ((*(byte *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd230)) & 2) == 0) {
          uVar20 = CONCAT44(uVar35,uVar22);
          cVar9 = FUN_14182fdd0(uVar30,iStack0000000000000054,iStack0000000000000058,
                                iStack000000000000005c,uVar20);
          uVar35 = (undefined4)((ulonglong)uVar20 >> 0x20);
          if (cVar9 != '\0') goto LAB_14183803f;
        }
      }
      cVar9 = *(char *)(in_stack_00000060 + 0x180 + unaff_RSI);
      if ((cVar9 == '\0') || (cVar9 == '\x01')) {
        if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                        *(uint *)(unaff_RSI + 0xd1d8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        fVar33 = *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4);
        if (fVar33 < *(float *)(in_stack_00000060 + 0x218 + unaff_RSI)) {
          if (*(uint *)(unaff_RSI + 0xd228) <= uVar22) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                          *(uint *)(unaff_RSI + 0xd228));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          if ((*(byte *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd230)) & 4) == 0)
          goto LAB_141838162;
        }
        FUN_141830a20(fVar33,unaff_RBP & 0xffffffff,iStack0000000000000054,iStack0000000000000058,
                      CONCAT44(uVar35,iStack000000000000005c));
      }
    }
    goto LAB_141838162;
  }
  if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
    FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                  *(uint *)(unaff_RSI + 0xd1d8));
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  fVar32 = *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) -
           *(float *)(unaff_RSI + 0x16c);
  if (unaff_EDI == *(int *)(unaff_RSI + 0x154) + -1) {
    if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
      FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                    *(uint *)(unaff_RSI + 0xd1d8));
      FUN_144d5cf00();
      pcVar7 = (code *)swi(3);
      (*pcVar7)();
      return;
    }
    *(undefined4 *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) =
         *(undefined4 *)(unaff_RSI + 0x16c);
  }
  else {
    if (fVar32 == unaff_XMM12_Da) {
      dVar28 = unaff_XMM13_Qa;
    }
    else {
      dVar28 = (double)(float)((uint)fVar32 & unaff_XMM14_Da);
    }
    if (_DAT_145d9473c < (float)dVar28) {
      if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                      *(uint *)(unaff_RSI + 0xd1d8));
        FUN_144d5cf00();
        pcVar7 = (code *)swi(3);
        (*pcVar7)();
        return;
      }
      *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) =
           *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) - fVar32 * _DAT_145dd18c4;
      fVar26 = _DAT_14593ca70;
      if (*in_stack_00000068 == '\0') {
        if (fVar32 != unaff_XMM12_Da) {
          unaff_XMM13_Qa = (double)(float)((uint)fVar32 & unaff_XMM14_Da);
        }
        if (_DAT_145d9e398 < (float)unaff_XMM13_Qa) goto LAB_141834d0c;
        cVar9 = '\0';
      }
      else {
LAB_141834d0c:
        cVar9 = '\x01';
      }
      *in_stack_00000068 = cVar9;
      if ((fVar26 < fVar32) && (unaff_EDI + 1 < *(int *)(unaff_RSI + 0x154))) {
        uVar16 = iStack0000000000000054 +
                 ((unaff_EDI + 1) * *(int *)(unaff_RSI + 0x158) + iStack000000000000005c) *
                 *(int *)(unaff_RSI + 0x150);
        uVar30 = (ulonglong)uVar16;
        if (*(uint *)(unaff_RSI + 0xd1b8) <= uVar16) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(unaff_RSI + 0xd1b8));
          FUN_144d5cf00();
          pcVar7 = (code *)swi(3);
          (*pcVar7)();
          return;
        }
        if (*(char *)(uVar30 + *(longlong *)(unaff_RSI + 0xd1c0)) == '\0') {
          if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar16) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar30,*(uint *)(unaff_RSI + 0xd1d8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
            FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                          *(uint *)(unaff_RSI + 0xd1d8));
            FUN_144d5cf00();
            pcVar7 = (code *)swi(3);
            (*pcVar7)();
            return;
          }
          fVar32 = *(float *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) - _DAT_14593ca6c;
          pfVar1 = (float *)(*(longlong *)(unaff_RSI + 0xd1e0) + uVar30 * 4);
          if ((*pfVar1 <= fVar32 && fVar32 != *pfVar1) &&
             (uVar14 = *in_stack_00000070 << 0xd ^ *in_stack_00000070,
             uVar14 = uVar14 >> 0x11 ^ uVar14, uVar14 = uVar14 << 5 ^ uVar14,
             *in_stack_00000070 = uVar14, (float)(uVar14 & 0xffffff) / _DAT_145eceaf4 < fVar33)) {
            if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar16) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar16,*(uint *)(unaff_RSI + 0xd1d8))
              ;
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            lVar12 = *(longlong *)(unaff_RSI + 0xd1e0);
            if (*(uint *)(unaff_RSI + 0xd1d8) <= uVar22) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                            *(uint *)(unaff_RSI + 0xd1d8));
              FUN_144d5cf00();
              pcVar7 = (code *)swi(3);
              (*pcVar7)();
              return;
            }
            uVar35 = *(undefined4 *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4);
            *(undefined4 *)(*(longlong *)(unaff_RSI + 0xd1e0) + unaff_RBP * 4) =
                 *(undefined4 *)(lVar12 + uVar30 * 4);
            *(undefined4 *)(lVar12 + uVar30 * 4) = uVar35;
          }
        }
      }
    }
  }
  if (*(uint *)(unaff_RSI + 0xd248) <= uVar22) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RBP & 0xffffffff,
                  *(uint *)(unaff_RSI + 0xd248));
    FUN_144d5cf00();
    pcVar7 = (code *)swi(3);
    (*pcVar7)();
    return;
  }
  if (*(char *)(unaff_RBP + *(longlong *)(unaff_RSI + 0xd250)) != '\0') {
    *in_stack_00000068 = '\x01';
  }
LAB_141838162:
  FUN_14588fce0(in_stack_000000a8 ^ (ulonglong)&uStack0000000000000000);
  return;
}


