
void FUN_141845f60(int param_1)

{
  code *pcVar1;
  short sVar2;
  int iVar3;
  ulonglong in_RAX;
  ulonglong uVar4;
  longlong unaff_RBX;
  ulonglong uVar5;
  longlong lVar6;
  char cVar7;
  undefined2 uVar8;
  ulonglong unaff_R12;
  uint uVar9;
  ulonglong unaff_R13;
  int iVar10;
  uint uVar11;
  ulonglong unaff_R14;
  ulonglong uVar12;
  float fVar13;
  undefined4 uVar14;
  float unaff_XMM7_Da;
  float unaff_XMM8_Da;
  float unaff_XMM9_Da;
  uint in_stack_000000f0;
  undefined8 *in_stack_000000f8;
  longlong in_stack_00000100;
  int in_stack_00000108;
  
code_r0x000141845f60:
  *(int *)(unaff_RBX + 0xd288) = param_1;
  do {
    *(int *)(*(longlong *)(unaff_RBX + 0xd290) + in_RAX * 4) = (int)unaff_R14;
    do {
      uVar5 = (ulonglong)in_stack_000000f0;
      iVar10 = in_stack_00000108;
      do {
        do {
          uVar9 = (int)unaff_R13 + 1;
          unaff_R13 = (ulonglong)uVar9;
          uVar11 = (uint)unaff_R12;
          if (*(int *)(unaff_RBX + 0x150) <= (int)uVar9) {
            do {
              in_stack_000000f0 = (int)uVar5 + 1;
              uVar5 = (ulonglong)in_stack_000000f0;
              if (*(int *)(unaff_RBX + 0x158) <= (int)in_stack_000000f0) {
                do {
                  in_stack_00000108 = iVar10 + 1;
                  if (*(int *)(unaff_RBX + 0x154) <= in_stack_00000108) {
                    return;
                  }
                  uVar5 = unaff_R12 & 0xffffffff;
                  in_stack_000000f0 = uVar11;
                  iVar10 = in_stack_00000108;
                } while (*(int *)(unaff_RBX + 0x158) <= (int)uVar11);
              }
              unaff_R13 = unaff_R12 & 0xffffffff;
            } while (*(int *)(unaff_RBX + 0x150) <= (int)uVar11);
          }
          iVar3 = FUN_141871f40(*in_stack_000000f8,unaff_R13,iVar10,uVar5);
          uVar12 = (ulonglong)iVar3;
        } while (iVar3 == 0);
        lVar6 = *(longlong *)(in_stack_00000100 + 8);
        cVar7 = (char)unaff_R12;
        if (iVar3 < 0) {
LAB_141845aeb:
          if (lVar6 != 0) {
            unaff_R12 = *(ulonglong *)(lVar6 + -8);
          }
          FUN_144d5d680(&UNK_145d93cc0,&UNK_14592f0b8,0xd0,uVar12,unaff_R12);
          FUN_144d5cf00();
          pcVar1 = (code *)swi(3);
          (*pcVar1)();
          return;
        }
        uVar4 = unaff_R12;
        if (lVar6 != 0) {
          uVar4 = *(ulonglong *)(lVar6 + -8);
        }
        if ((longlong)uVar4 <= (longlong)uVar12) goto LAB_141845aeb;
        iVar3 = *(int *)(*(longlong *)(in_stack_00000100 + 8) + uVar12 * 4);
      } while ((iVar3 < 1) || (*(int *)(unaff_RBX + 0xd178) <= iVar3));
      uVar11 = (iVar10 * *(int *)(unaff_RBX + 0x158) + (int)uVar5) * *(int *)(unaff_RBX + 0x150) +
               (int)unaff_R13;
      unaff_R14 = (ulonglong)uVar11;
      lVar6 = (longlong)iVar3 * 0xd0 + unaff_RBX;
      if (*(uint *)(unaff_RBX + 0xd1b8) <= uVar11) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,uVar11,*(uint *)(unaff_RBX + 0xd1b8));
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
      *(char *)(unaff_R14 + *(longlong *)(unaff_RBX + 0xd1c0)) = (char)iVar3;
      if ((*(char *)(lVar6 + 0x180) != '\0') && (*(char *)(lVar6 + 0x180) != '\x01')) {
        uVar12 = unaff_R12 & 0xffffffff;
      }
      if (*(uint *)(unaff_RBX + 0xd1c8) <= uVar11) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_R14,*(uint *)(unaff_RBX + 0xd1c8));
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
      *(char *)(unaff_R14 + *(longlong *)(unaff_RBX + 0xd1d0)) = (char)uVar12;
      sVar2 = func_0x0001458bb210(*(undefined4 *)(lVar6 + 0x198));
      if (sVar2 == 2) {
        uVar14 = *(undefined4 *)(unaff_RBX + 0x16c);
      }
      else {
        uVar14 = *(undefined4 *)(lVar6 + 0x198);
      }
      if (*(uint *)(unaff_RBX + 0xd1d8) <= uVar11) {
        FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,unaff_R14,*(uint *)(unaff_RBX + 0xd1d8));
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
      *(undefined4 *)(*(longlong *)(unaff_RBX + 0xd1e0) + unaff_R14 * 4) = uVar14;
      if (*(char *)(lVar6 + 0x180) == cVar7) {
        cVar7 = '\x02';
      }
      if (*(uint *)(unaff_RBX + 0xd228) <= uVar11) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_R14,*(uint *)(unaff_RBX + 0xd228));
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
      *(char *)(unaff_R14 + *(longlong *)(unaff_RBX + 0xd230)) = cVar7;
      if (*(uint *)(unaff_RBX + 0xd238) <= uVar11) {
        FUN_144d5d680(&UNK_145ef58e0,&UNK_14592f2a8,0xf2,unaff_R14,*(uint *)(unaff_RBX + 0xd238));
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
      *(undefined1 *)(unaff_R14 + *(longlong *)(unaff_RBX + 0xd240)) = 1;
      if (*(float *)(lVar6 + 0x210) <= unaff_XMM7_Da) {
        uVar8 = (undefined2)unaff_R12;
      }
      else {
        fVar13 = *(float *)(lVar6 + 0x210) * unaff_XMM8_Da;
        if (unaff_XMM9_Da <= fVar13) {
          fVar13 = unaff_XMM9_Da;
        }
        uVar8 = (undefined2)(int)fVar13;
      }
      if (*(uint *)(unaff_RBX + 0xd218) <= uVar11) {
        FUN_144d5d680(&UNK_14619bb28,&UNK_14592f2a8,0xf2,unaff_R14,*(uint *)(unaff_RBX + 0xd218));
        FUN_144d5cf00();
        pcVar1 = (code *)swi(3);
        (*pcVar1)();
        return;
      }
      *(undefined2 *)(*(longlong *)(unaff_RBX + 0xd220) + unaff_R14 * 2) = uVar8;
    } while (*(float *)(lVar6 + 0x1e4) <= unaff_XMM7_Da);
    uVar11 = *(uint *)(unaff_RBX + 0xd288);
    in_RAX = (ulonglong)uVar11;
    param_1 = uVar11 + 1;
    if (uVar11 != *(uint *)(unaff_RBX + 0xd28c)) goto code_r0x000141845f60;
    FUN_140141bf0(unaff_RBX + 0xd288,param_1);
    in_RAX = (ulonglong)*(uint *)(unaff_RBX + 0xd288);
    *(uint *)(unaff_RBX + 0xd288) = *(uint *)(unaff_RBX + 0xd288) + 1;
  } while( true );
}


