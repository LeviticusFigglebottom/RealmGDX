
void FUN_1418285e9(longlong param_1,undefined8 param_2,longlong *param_3)

{
  code *pcVar1;
  char cVar2;
  undefined1 uVar3;
  undefined4 uVar4;
  undefined8 uVar5;
  undefined8 *unaff_RBX;
  int unaff_EBP;
  undefined4 *puVar6;
  int unaff_EDI;
  int iVar7;
  longlong lVar8;
  undefined4 *puVar9;
  undefined4 *puVar10;
  longlong unaff_R13;
  int unaff_R14D;
  undefined4 *puVar11;
  undefined8 in_stack_00000050;
  code *in_stack_00000058;
  undefined1 uStack0000000000000060;
  undefined1 uStack000000000000006c;
  
  if (unaff_EBP < 1) {
    iVar7 = (unaff_EDI - unaff_EBP) - unaff_R14D;
    lVar8 = (longlong)iVar7;
    if (iVar7 < 0) {
      if (param_1 == 0) goto LAB_1418286ff;
    }
    else {
      if (param_1 == 0) {
LAB_1418286ff:
        uVar5 = 0;
        goto LAB_141828672;
      }
      if (lVar8 < *(longlong *)(param_1 + -8)) {
        param_1 = *(longlong *)(unaff_R13 + 8);
        puVar10 = (undefined4 *)(param_1 + lVar8 * 0x18);
        goto LAB_1418286d3;
      }
    }
    uVar5 = *(undefined8 *)(param_1 + -8);
LAB_141828672:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar5);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  puVar10 = (undefined4 *)*param_3;
  if (1 < unaff_EBP) {
    puVar11 = (undefined4 *)param_3[1];
    if (unaff_EBP < 3) {
LAB_14182876b:
      iVar7 = ((unaff_EDI - unaff_EBP) - unaff_R14D) + 2;
      lVar8 = (longlong)iVar7;
      if (iVar7 < 0) {
LAB_141828785:
        if (param_1 != 0) {
          uVar5 = *(undefined8 *)(param_1 + -8);
          goto LAB_141828792;
        }
      }
      else if (param_1 != 0) {
        if (lVar8 < *(longlong *)(param_1 + -8)) {
          param_1 = *(longlong *)(unaff_R13 + 8);
          puVar6 = (undefined4 *)(param_1 + lVar8 * 0x18);
          goto LAB_1418287f3;
        }
        goto LAB_141828785;
      }
      uVar5 = 0;
LAB_141828792:
      FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar5);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    puVar6 = (undefined4 *)param_3[2];
    if (3 < unaff_EBP) {
      puVar9 = (undefined4 *)param_3[3];
      goto LAB_141828864;
    }
LAB_1418287f3:
    iVar7 = ((unaff_EDI - unaff_EBP) - unaff_R14D) + 3;
    lVar8 = (longlong)iVar7;
    if (iVar7 < 0) {
LAB_14182880b:
      if (param_1 != 0) {
        uVar5 = *(undefined8 *)(param_1 + -8);
        goto LAB_141828818;
      }
    }
    else if (param_1 != 0) {
      if (lVar8 < *(longlong *)(param_1 + -8)) {
        puVar9 = (undefined4 *)(*(longlong *)(unaff_R13 + 8) + lVar8 * 0x18);
LAB_141828864:
        *(undefined4 *)unaff_RBX = 0;
        cVar2 = func_0x000144db8840(*puVar9,1);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 3;
          *(undefined4 *)(unaff_RBX + 1) = 1;
        }
        uVar3 = FUN_144e76440(puVar9);
        cVar2 = func_0x000144db8840(*puVar6,2);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 2;
          *(undefined4 *)(unaff_RBX + 1) = 2;
        }
        uVar4 = func_0x000144db73e0(puVar6);
        cVar2 = func_0x000144db8840(*puVar11,10);
        if (cVar2 == '\0') {
          *(undefined4 *)unaff_RBX = 2;
          *(undefined4 *)((longlong)unaff_RBX + 4) = 1;
          *(undefined4 *)(unaff_RBX + 1) = 10;
        }
        FUN_144db59c0(puVar11,&uStack0000000000000060);
        cVar2 = func_0x000144db8840(*puVar10,10);
        if (cVar2 == '\0') {
          *unaff_RBX = 2;
          *(undefined4 *)(unaff_RBX + 1) = 10;
        }
        FUN_144db59c0(puVar10,&uStack000000000000006c);
        (*in_stack_00000058)
                  (in_stack_00000050,&uStack000000000000006c,&uStack0000000000000060,uVar4,uVar3);
        return;
      }
      goto LAB_14182880b;
    }
    uVar5 = 0;
LAB_141828818:
    FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar5);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
LAB_1418286d3:
  iVar7 = ((unaff_EDI - unaff_EBP) - unaff_R14D) + 1;
  lVar8 = (longlong)iVar7;
  if (iVar7 < 0) {
LAB_1418286ed:
    if (param_1 != 0) {
      uVar5 = *(undefined8 *)(param_1 + -8);
      goto LAB_14182870a;
    }
  }
  else if (param_1 != 0) {
    if (lVar8 < *(longlong *)(param_1 + -8)) {
      param_1 = *(longlong *)(unaff_R13 + 8);
      puVar11 = (undefined4 *)(param_1 + lVar8 * 0x18);
      goto LAB_14182876b;
    }
    goto LAB_1418286ed;
  }
  uVar5 = 0;
LAB_14182870a:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar8,uVar5);
  FUN_144d5cf00();
  pcVar1 = (code *)swi(3);
  (*pcVar1)();
  return;
}


