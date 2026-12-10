
void FUN_1418579b0(void)

{
  longlong *plVar1;
  code *pcVar2;
  char cVar3;
  ulonglong *puVar4;
  longlong lVar5;
  ulonglong uVar6;
  int iVar7;
  ulonglong uVar8;
  uint uVar9;
  int iVar10;
  longlong unaff_RDI;
  int unaff_R12D;
  int iVar11;
  int iVar12;
  ulonglong unaff_R15;
  undefined4 uVar13;
  undefined8 in_stack_00000020;
  undefined8 uStack0000000000000050;
  int in_stack_00000058;
  undefined8 uStack00000000000000a8;
  
  do {
    iVar12 = (int)unaff_R15;
    uVar8 = unaff_R15 & 0xffffffff;
    if (iVar12 < *(int *)(unaff_RDI + 0x154)) {
      do {
        iVar7 = *(int *)(unaff_RDI + 0x150);
        uVar6 = unaff_R15 & 0xffffffff;
        iVar11 = (int)uVar8;
        if (0 < iVar7) {
          do {
            iVar10 = (int)uVar6;
            uVar9 = (unaff_R12D * *(int *)(unaff_RDI + 0x154) + iVar11) * iVar7 + iVar10;
            uVar8 = (ulonglong)uVar9;
            if (*(uint *)(unaff_RDI + 0x160) <= uVar9) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar8,*(uint *)(unaff_RDI + 0x160));
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              (*pcVar2)();
              return;
            }
            *(int *)(*(longlong *)(unaff_RDI + 0x168) + uVar8 * 4) = iVar12;
            if (*(uint *)(unaff_RDI + 0x180) <= uVar9) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar8,*(uint *)(unaff_RDI + 0x180));
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              (*pcVar2)();
              return;
            }
            *(int *)(*(longlong *)(unaff_RDI + 0x188) + uVar8 * 4) = iVar12;
            uStack0000000000000050._0_4_ = iVar10;
            uStack0000000000000050._4_4_ = iVar11;
            in_stack_00000058 = unaff_R12D;
            uVar13 = FUN_141871e30(*uStack00000000000000a8,&uStack0000000000000050);
            if (*(uint *)(unaff_RDI + 0x170) <= uVar9) {
              FUN_144d5d680(&UNK_145ef57a0,&UNK_14592f2a8,0xf2,uVar8,*(uint *)(unaff_RDI + 0x170));
              FUN_144d5cf00();
              pcVar2 = (code *)swi(3);
              (*pcVar2)();
              return;
            }
            uVar6 = (ulonglong)(iVar10 + 1U);
            *(undefined4 *)(*(longlong *)(unaff_RDI + 0x178) + uVar8 * 4) = uVar13;
            iVar7 = *(int *)(unaff_RDI + 0x150);
          } while ((int)(iVar10 + 1U) < iVar7);
        }
        uVar8 = (ulonglong)(iVar11 + 1U);
      } while ((int)(iVar11 + 1U) < *(int *)(unaff_RDI + 0x154));
    }
    unaff_R12D = unaff_R12D + 1;
    if (*(int *)(unaff_RDI + 0x158) <= unaff_R12D) {
      FUN_14014a330(unaff_RDI + 0x1b0);
      uVar13 = (undefined4)((ulonglong)in_stack_00000020 >> 0x20);
      uVar8 = unaff_R15 & 0xffffffff;
      if (iVar12 < *(int *)(unaff_RDI + 0x158)) {
        do {
          in_stack_00000020 = CONCAT44((int)((ulonglong)in_stack_00000020 >> 0x20),2);
          puVar4 = (ulonglong *)
                   FUN_144f59880(&uStack00000000000000a8,*(undefined4 *)(unaff_RDI + 0x150),
                                 *(undefined4 *)(unaff_RDI + 0x154),0,in_stack_00000020);
          FUN_1401b2380(unaff_RDI + 0x1b0,puVar4);
          if (*puVar4 != 0) {
            cVar3 = FUN_144de8da0();
            if (((cVar3 != '\0') && (plVar1 = (longlong *)*puVar4, plVar1 != (longlong *)0x0)) &&
               (cVar3 = FUN_144dde600(plVar1), cVar3 != '\0')) {
              (**(code **)(*plVar1 + 0x148))(plVar1,0);
              FUN_144d5e390(plVar1,0);
            }
            *puVar4 = unaff_R15;
          }
          uVar13 = (undefined4)((ulonglong)in_stack_00000020 >> 0x20);
          uVar9 = (int)uVar8 + 1;
          uVar8 = (ulonglong)uVar9;
        } while ((int)uVar9 < *(int *)(unaff_RDI + 0x158));
      }
      lVar5 = FUN_144d5e2b0(0x220,0);
      if ((lVar5 == 0) ||
         ((uVar6 = FUN_142b3d1f0(lVar5), uVar8 = unaff_R15, uVar6 != 0 &&
          (cVar3 = FUN_144de8880(uVar6), uVar8 = uVar6, cVar3 == '\0')))) {
        uVar8 = unaff_R15;
      }
      FUN_144dde580(uVar8);
      plVar1 = *(longlong **)(unaff_RDI + 400);
      *(ulonglong *)(unaff_RDI + 400) = uVar8;
      if (((plVar1 != (longlong *)0x0) && (cVar3 = FUN_144de8da0(plVar1), cVar3 != '\0')) &&
         (cVar3 = FUN_144dde600(plVar1), cVar3 != '\0')) {
        (**(code **)(*plVar1 + 0x148))(plVar1,0);
        FUN_144d5e390(plVar1,0);
      }
      FUN_142b436b0(*(undefined8 *)(unaff_RDI + 400),2,*(undefined4 *)(unaff_RDI + 0x150),
                    *(undefined4 *)(unaff_RDI + 0x154),
                    CONCAT44(uVar13,*(undefined4 *)(unaff_RDI + 0x158)));
      return;
    }
  } while( true );
}


