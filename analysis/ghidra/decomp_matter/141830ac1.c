
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141830ac1(void)

{
  byte *pbVar1;
  char cVar2;
  code *pcVar3;
  int iVar4;
  uint uVar5;
  longlong in_RAX;
  longlong lVar6;
  undefined8 uVar7;
  uint uVar8;
  longlong lVar9;
  longlong unaff_RBX;
  char unaff_BPL;
  byte bVar10;
  uint uVar11;
  longlong unaff_RDI;
  int unaff_R13D;
  uint uVar12;
  longlong lVar13;
  int unaff_R15D;
  float fVar14;
  ulonglong uStack00000000000000c0;
  uint uStack00000000000000c8;
  int in_stack_000000d0;
  int in_stack_000000d8;
  int in_stack_000000e0;
  
  lVar13 = (ulonglong)*(byte *)(in_RAX + unaff_RDI) * 0xd0;
  cVar2 = *(char *)(lVar13 + 0x180 + unaff_RBX);
  uVar11 = (uint)unaff_RDI;
  if ((cVar2 == '\0') || (cVar2 == '\x01')) {
    if (*(uint *)(unaff_RBX + 0xd228) <= uVar11) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    if ((*(longlong *)(unaff_RBX + 0xd1b0) != 0) &&
       (0 < *(longlong *)(*(longlong *)(unaff_RBX + 0xd1b0) + -8))) {
      bVar10 = *(byte *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd230)) & 4;
      if (bVar10 == 0) {
        fVar14 = 0.0;
      }
      else {
        fVar14 = _DAT_14619e42c;
      }
      if (*(uint *)(unaff_RBX + 0xd1d8) <= uVar11) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if (*(float *)(lVar13 + 0x218 + unaff_RBX) - fVar14 <=
          *(float *)(*(longlong *)(unaff_RBX + 0xd1e0) + unaff_RDI * 4)) {
        if (*(uint *)(unaff_RBX + 0xd1d8) <= uVar11) {
          FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        uVar7 = 0;
        lVar9 = *(longlong *)(unaff_RBX + 0xd1b0);
        lVar6 = 0;
        fVar14 = *(float *)(*(longlong *)(unaff_RBX + 0xd1e0) + unaff_RDI * 4) -
                 *(float *)(lVar13 + 0x218 + unaff_RBX);
        if (lVar9 != 0) {
          lVar6 = *(longlong *)(lVar9 + -8);
        }
        iVar4 = (int)(fVar14 / _DAT_14619e430);
        if (iVar4 < 0) {
          uStack00000000000000c0 = 0;
        }
        else {
          uStack00000000000000c0 = (longlong)iVar4;
          if ((longlong)(lVar6 - 1U) < (longlong)iVar4) {
            uStack00000000000000c0 = lVar6 - 1U;
          }
        }
        uVar8 = (uint)uStack00000000000000c0;
        if (bVar10 != 0) {
          uVar12 = 0xffffffff;
          uStack00000000000000c8 = 0;
          lVar13 = 0;
          while( true ) {
            lVar6 = 0;
            if (lVar9 != 0) {
              lVar6 = *(longlong *)(lVar9 + -8);
            }
            if (lVar6 <= lVar13) {
              if ((int)uVar12 < 0) goto LAB_141830e9c;
              iVar4 = -(uVar8 - uVar12);
              if (iVar4 < 0) {
                iVar4 = uVar8 - uVar12;
              }
              if (iVar4 != 1) goto LAB_141830e9c;
              uVar5 = uVar12;
              if ((int)uVar12 < (int)uVar8) {
                uVar5 = uVar8;
              }
              fVar14 = fVar14 - (float)(int)uVar5 * _DAT_14619e430;
              if (fVar14 == 0.0) {
                fVar14 = 0.0;
              }
              else {
                fVar14 = (float)((uint)fVar14 & _DAT_145937090);
              }
              if (_DAT_145eceaac <= fVar14) goto LAB_141830e9c;
              uStack00000000000000c0 = (ulonglong)uVar12;
              goto LAB_141830eac;
            }
            if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar11) {
              FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
              FUN_144d5cf00();
              pcVar3 = (code *)swi(3);
              (*pcVar3)();
              return;
            }
            if (lVar13 < 0) break;
            if (lVar9 == 0) goto LAB_141830e0f;
            if (*(longlong *)(lVar9 + -8) <= lVar13) goto LAB_141830d83;
            lVar9 = *(longlong *)(unaff_RBX + 0xd1b0);
            if (*(uint *)(lVar9 + lVar13 * 4) ==
                (uint)*(byte *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0))) {
              uVar12 = uStack00000000000000c8;
            }
            uStack00000000000000c8 = uStack00000000000000c8 + 1;
            lVar13 = lVar13 + 1;
          }
          if (lVar9 == 0) {
LAB_141830e0f:
            uVar7 = 0;
            goto LAB_141830d87;
          }
LAB_141830d83:
          uVar7 = *(undefined8 *)(lVar9 + -8);
LAB_141830d87:
          FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,lVar13,uVar7);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
LAB_141830e9c:
        if ((int)uVar8 < 0) {
          uStack00000000000000c0 = (ulonglong)(int)uVar8;
LAB_141830f58:
          if (lVar9 != 0) {
            uVar7 = *(undefined8 *)(lVar9 + -8);
          }
          FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uStack00000000000000c0,uVar7);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
LAB_141830eac:
        lVar13 = 0;
        if (lVar9 != 0) {
          lVar13 = *(longlong *)(lVar9 + -8);
        }
        uStack00000000000000c0 = uStack00000000000000c0 & 0xffffffff;
        if (lVar13 <= (longlong)uStack00000000000000c0) goto LAB_141830f58;
        unaff_BPL = *(char *)(*(longlong *)(unaff_RBX + 0xd1b0) + uStack00000000000000c0 * 4);
        if (*(uint *)(unaff_RBX + 0xd228) <= uVar11) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        pbVar1 = (byte *)(*(longlong *)(unaff_RBX + 0xd230) + unaff_RDI);
        *pbVar1 = *pbVar1 | 4;
        goto LAB_1418311da;
      }
    }
    if (*(uint *)(unaff_RBX + 0xd228) <= uVar11) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    if ((*(byte *)(*(longlong *)(unaff_RBX + 0xd230) + unaff_RDI) & 4) == 0) {
      if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar11) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if (*(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0)) != '\0') {
        if (*(uint *)(unaff_RBX + 0xd238) <= uVar11) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        if (*(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd240)) == '\x01') {
          if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar11) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
          unaff_BPL = *(char *)(*(longlong *)(unaff_RBX + 0xd1d0) + unaff_RDI);
          goto LAB_14183116d;
        }
      }
    }
    lVar9 = *(longlong *)(lVar13 + 0x228 + unaff_RBX);
    if ((lVar9 == 0) || (lVar9 = *(longlong *)(lVar9 + -8), lVar9 == 0)) {
      unaff_BPL = '\0';
    }
    else {
      uVar8 = unaff_R15D * 0x4f9ffb7 ^ unaff_R13D * 0x466f45d ^ in_stack_000000d8 * 0x127409f;
      uVar8 = (uVar8 >> 0xd ^ uVar8) * 0x5bd1e995;
      lVar6 = (longlong)(ulonglong)(uVar8 >> 0xf ^ uVar8) % lVar9;
      if ((lVar6 < 0) || (lVar9 <= lVar6)) {
        FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,lVar6,lVar9);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      unaff_BPL = *(char *)(*(longlong *)(lVar13 + 0x228 + unaff_RBX) + lVar6 * 4);
    }
    if (*(uint *)(unaff_RBX + 0xd238) <= uVar11) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    if (*(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd240)) == '\x01') {
      if (*(uint *)(unaff_RBX + 0xd228) <= uVar11) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        (*pcVar3)();
        return;
      }
      if ((*(byte *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd230)) & 4) == 0) {
        if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar11) {
          FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
        if (*(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0)) != '\0') {
          if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar11) {
            FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
            FUN_144d5cf00();
            pcVar3 = (code *)swi(3);
            (*pcVar3)();
            return;
          }
          unaff_BPL = *(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0));
        }
      }
    }
  }
LAB_14183116d:
  if (*(uint *)(unaff_RBX + 0xd228) <= uVar11) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2);
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
  pbVar1 = (byte *)(*(longlong *)(unaff_RBX + 0xd230) + unaff_RDI);
  *pbVar1 = *pbVar1 & 0xfb;
  in_stack_000000e0 = unaff_R15D;
  in_stack_000000d0 = unaff_R13D;
LAB_1418311da:
  if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar11) {
    FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RDI,*(uint *)(unaff_RBX + 0xd1c8));
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
  if (unaff_BPL != *(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0))) {
    if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar11) {
      FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_RDI,*(uint *)(unaff_RBX + 0xd1c8));
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
    *(char *)(unaff_RDI + *(longlong *)(unaff_RBX + 0xd1d0)) = unaff_BPL;
    if (*(longlong *)(unaff_RBX + 0xd320) != 0) {
      FUN_1418749e0(*(longlong *)(unaff_RBX + 0xd320),in_stack_000000d0,in_stack_000000d8,
                    in_stack_000000e0,unaff_BPL);
    }
    if (*(longlong *)(unaff_RBX + 0xd340) != 0) {
      *(undefined1 *)
       ((ulonglong)
        (uint)((in_stack_000000e0 / *(int *)(unaff_RBX + 0xd328)) * *(int *)(unaff_RBX + 0xd32c) +
              in_stack_000000d0 / *(int *)(unaff_RBX + 0xd328)) + *(longlong *)(unaff_RBX + 0xd338))
           = 1;
    }
  }
  return;
}


