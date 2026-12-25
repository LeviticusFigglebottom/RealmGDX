
void FUN_14185d138(void)

{
  uint uVar1;
  ulonglong uVar2;
  code *pcVar3;
  int iVar4;
  int iVar5;
  undefined8 *puVar6;
  undefined4 in_EAX;
  int iVar7;
  int iVar8;
  ulonglong uVar9;
  longlong lVar10;
  undefined8 *puVar11;
  int *piVar12;
  undefined8 uVar13;
  longlong *plVar14;
  longlong lVar15;
  undefined8 unaff_RBX;
  int *unaff_RBP;
  undefined8 unaff_RSI;
  longlong lVar16;
  undefined8 unaff_RDI;
  longlong lVar17;
  undefined8 uVar18;
  longlong in_R11;
  uint *unaff_R12;
  undefined8 unaff_R13;
  undefined8 unaff_R14;
  undefined8 unaff_R15;
  undefined1 uStack0000000000000000;
  undefined *in_stack_00000020;
  undefined8 uStack0000000000000040;
  undefined1 uStack0000000000000048;
  undefined1 uStack0000000000000050;
  undefined1 uStack0000000000000058;
  undefined1 uStack0000000000000060;
  undefined1 uStack0000000000000068;
  undefined1 uStack0000000000000070;
  undefined1 uStack0000000000000078;
  
  *(undefined8 *)(in_R11 + 0x18) = unaff_RBX;
  *(undefined8 *)(in_R11 + -0x18) = unaff_RSI;
  *(undefined8 *)(in_R11 + -0x20) = unaff_RDI;
  *(undefined8 *)(in_R11 + -0x28) = unaff_R13;
  *(undefined8 *)(in_R11 + -0x30) = unaff_R14;
  *(undefined8 *)(in_R11 + -0x38) = unaff_R15;
  unaff_RBP[-0x1c] = 0;
  unaff_RBP[-0x1b] = 0;
  _uStack0000000000000070 = (undefined8 *)0x0;
  _uStack0000000000000060 = (undefined8 *)0x0;
  _uStack0000000000000050 = (undefined8 *)0x0;
  FUN_14018ba20(unaff_RBP + -0x1c,in_EAX);
  FUN_14018ba20(&uStack0000000000000070,unaff_R12[4]);
  FUN_14018b8e0(&uStack0000000000000060,unaff_R12[8]);
  FUN_1400cb3d0(&uStack0000000000000050,unaff_R12[0x14]);
  iVar8 = 6;
  if ((*(longlong *)(unaff_RBP + -0x1c) != 0) &&
     (*(longlong *)(*(longlong *)(unaff_RBP + -0x1c) + -0x18) != 1)) {
    lVar15 = *(longlong *)(unaff_RBP + -0x1c);
    if (lVar15 == 0) {
      iVar7 = FUN_1400db8b0(unaff_RBP + -0x1c,0);
    }
    else {
      uVar2 = *(ulonglong *)(lVar15 + -0x10);
      lVar10 = *(longlong *)(lVar15 + -8);
      if (*(longlong *)(lVar15 + -0x18) == 1) {
        if (*(longlong *)(unaff_RBP + -0x1c) == 0) {
          uVar9 = 0;
        }
        else {
          uVar9 = *(ulonglong *)(*(longlong *)(unaff_RBP + -0x1c) + -0x10);
        }
        if ((uVar9 < uVar2) && (iVar7 = FUN_1401177d0(unaff_RBP + -0x1c,uVar2), iVar7 != 0))
        goto LAB_14185d35a;
        if (*(longlong *)(unaff_RBP + -0x1c) == 0) {
          lVar15 = 0;
        }
        else {
          lVar15 = *(longlong *)(*(longlong *)(unaff_RBP + -0x1c) + -8);
        }
        if (lVar10 != lVar15) {
          if (*(longlong *)(unaff_RBP + -0x1c) == 0) {
            lVar15 = 0;
          }
          else {
            lVar15 = *(longlong *)(*(longlong *)(unaff_RBP + -0x1c) + -8);
          }
          lVar17 = *(longlong *)(unaff_RBP + -0x1c) + lVar10 * 0xc;
          FUN_1458e0bf0(lVar17,lVar17,(lVar15 - lVar10) * 0xc);
        }
      }
      else {
        puVar11 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
        if (puVar11 == (undefined8 *)0x0) {
          in_stack_00000020 = (undefined *)((ulonglong)in_stack_00000020 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
          iVar7 = 6;
          goto LAB_14185d356;
        }
        puVar6 = puVar11 + 3;
        *puVar11 = 1;
        puVar11[2] = 0;
        puVar11[1] = uVar2;
        lVar16 = lVar10 * 0xc;
        FUN_1458e0bf0(puVar6,*(undefined8 *)(unaff_RBP + -0x1c),lVar16);
        lVar15 = *(longlong *)(unaff_RBP + -0x1c);
        lVar17 = 0;
        if (lVar15 != 0) {
          lVar17 = *(longlong *)(lVar15 + -8);
        }
        FUN_1458e0bf0(lVar16 + (longlong)puVar6,lVar16 + lVar15,(lVar17 - lVar10) * 0xc);
        if (*(longlong *)(unaff_RBP + -0x1c) == 0) {
          uVar18 = 0;
        }
        else {
          uVar18 = *(undefined8 *)(*(longlong *)(unaff_RBP + -0x1c) + -8);
        }
        puVar11[2] = uVar18;
        lVar15 = *(longlong *)(unaff_RBP + -0x1c);
        *(undefined8 **)(unaff_RBP + -0x1c) = puVar6;
        if (lVar15 != 0) {
          plVar14 = (longlong *)(lVar15 + -0x18);
          LOCK();
          lVar15 = *plVar14;
          *plVar14 = *plVar14 + -1;
          UNLOCK();
          if (lVar15 == 1) {
            FUN_144d5e390(plVar14,0);
          }
        }
      }
      iVar7 = 0;
    }
LAB_14185d356:
    if (iVar7 != 0) {
LAB_14185d35a:
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                    (ulonglong)in_stack_00000020 & 0xffffffffffffff00);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(*(undefined8 *)(unaff_RBP + -0x1c),*(undefined8 *)(unaff_R12 + 2),
                (ulonglong)*unaff_R12 * 0xc);
  if ((_uStack0000000000000070 != (undefined8 *)0x0) && (_uStack0000000000000070[-3] != 1)) {
    if (_uStack0000000000000070 == (undefined8 *)0x0) {
      iVar7 = FUN_1400db8b0(&uStack0000000000000070,0);
    }
    else {
      uVar2 = _uStack0000000000000070[-2];
      lVar15 = _uStack0000000000000070[-1];
      if (_uStack0000000000000070[-3] == 1) {
        if (_uStack0000000000000070 == (undefined8 *)0x0) {
          uVar9 = 0;
        }
        else {
          uVar9 = _uStack0000000000000070[-2];
        }
        if ((uVar9 < uVar2) && (iVar7 = FUN_1401177d0(&uStack0000000000000070,uVar2), iVar7 != 0))
        goto LAB_14185d567;
        if (_uStack0000000000000070 == (undefined8 *)0x0) {
          lVar10 = 0;
        }
        else {
          lVar10 = _uStack0000000000000070[-1];
        }
        puVar6 = _uStack0000000000000070;
        if (lVar15 != lVar10) {
          if (_uStack0000000000000070 == (undefined8 *)0x0) {
            lVar10 = 0;
          }
          else {
            lVar10 = _uStack0000000000000070[-1];
          }
          lVar17 = (longlong)_uStack0000000000000070 + lVar15 * 0xc;
          FUN_1458e0bf0(lVar17,lVar17,(lVar10 - lVar15) * 0xc);
          puVar6 = _uStack0000000000000070;
        }
      }
      else {
        puVar11 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
        if (puVar11 == (undefined8 *)0x0) {
          in_stack_00000020 = (undefined *)((ulonglong)in_stack_00000020 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
          iVar7 = 6;
          goto LAB_14185d563;
        }
        puVar6 = puVar11 + 3;
        *puVar11 = 1;
        puVar11[2] = 0;
        puVar11[1] = uVar2;
        lVar17 = lVar15 * 0xc;
        FUN_1458e0bf0(puVar6,_uStack0000000000000070,lVar17);
        lVar10 = 0;
        if (_uStack0000000000000070 != (undefined8 *)0x0) {
          lVar10 = _uStack0000000000000070[-1];
        }
        FUN_1458e0bf0((longlong)puVar6 + lVar17,(longlong)_uStack0000000000000070 + lVar17,
                      (lVar10 - lVar15) * 0xc);
        if (_uStack0000000000000070 == (undefined8 *)0x0) {
          uVar18 = 0;
        }
        else {
          uVar18 = _uStack0000000000000070[-1];
        }
        puVar11[2] = uVar18;
        if (_uStack0000000000000070 != (undefined8 *)0x0) {
          plVar14 = _uStack0000000000000070 + -3;
          LOCK();
          lVar15 = *plVar14;
          *plVar14 = *plVar14 + -1;
          UNLOCK();
          if (lVar15 == 1) {
            _uStack0000000000000070 = puVar6;
            FUN_144d5e390(plVar14,0);
            puVar6 = _uStack0000000000000070;
          }
        }
      }
      _uStack0000000000000070 = puVar6;
      iVar7 = 0;
    }
LAB_14185d563:
    if (iVar7 != 0) {
LAB_14185d567:
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                    (ulonglong)in_stack_00000020 & 0xffffffffffffff00);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(_uStack0000000000000070,*(undefined8 *)(unaff_R12 + 6),(ulonglong)unaff_R12[4] * 0xc
               );
  if ((_uStack0000000000000060 != (undefined8 *)0x0) && (_uStack0000000000000060[-3] != 1)) {
    if (_uStack0000000000000060 == (undefined8 *)0x0) {
      iVar7 = FUN_14018e150(&uStack0000000000000060,0);
    }
    else {
      uVar2 = _uStack0000000000000060[-2];
      lVar15 = _uStack0000000000000060[-1];
      if (_uStack0000000000000060[-3] == 1) {
        if (_uStack0000000000000060 == (undefined8 *)0x0) {
          uVar9 = 0;
        }
        else {
          uVar9 = _uStack0000000000000060[-2];
        }
        if ((uVar9 < uVar2) && (iVar7 = FUN_1401aa330(&uStack0000000000000060,uVar2), iVar7 != 0))
        goto LAB_14185d762;
        if (_uStack0000000000000060 == (undefined8 *)0x0) {
          lVar10 = 0;
        }
        else {
          lVar10 = _uStack0000000000000060[-1];
        }
        puVar6 = _uStack0000000000000060;
        if (lVar15 != lVar10) {
          if (_uStack0000000000000060 == (undefined8 *)0x0) {
            lVar10 = 0;
          }
          else {
            lVar10 = _uStack0000000000000060[-1];
          }
          FUN_1458e0bf0(_uStack0000000000000060 + lVar15,_uStack0000000000000060 + lVar15,
                        (lVar10 - lVar15) * 8);
          puVar6 = _uStack0000000000000060;
        }
      }
      else {
        puVar11 = (undefined8 *)FUN_144d5e2b0(uVar2 * 8 + 0x18,0);
        if (puVar11 == (undefined8 *)0x0) {
          in_stack_00000020 = (undefined *)((ulonglong)in_stack_00000020 & 0xffffffffffffff00);
          FUN_144d5d2d0(&UNK_145da2480,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
          iVar7 = 6;
          goto LAB_14185d75e;
        }
        puVar6 = puVar11 + 3;
        *puVar11 = 1;
        puVar11[2] = 0;
        puVar11[1] = uVar2;
        FUN_1458e0bf0(puVar6,_uStack0000000000000060,lVar15 * 8);
        lVar10 = 0;
        if (_uStack0000000000000060 != (undefined8 *)0x0) {
          lVar10 = _uStack0000000000000060[-1];
        }
        FUN_1458e0bf0(puVar6 + lVar15,_uStack0000000000000060 + lVar15,(lVar10 - lVar15) * 8);
        if (_uStack0000000000000060 == (undefined8 *)0x0) {
          uVar18 = 0;
        }
        else {
          uVar18 = _uStack0000000000000060[-1];
        }
        puVar11[2] = uVar18;
        if (_uStack0000000000000060 != (undefined8 *)0x0) {
          plVar14 = _uStack0000000000000060 + -3;
          LOCK();
          lVar15 = *plVar14;
          *plVar14 = *plVar14 + -1;
          UNLOCK();
          if (lVar15 == 1) {
            _uStack0000000000000060 = puVar6;
            FUN_144d5e390(plVar14,0);
            puVar6 = _uStack0000000000000060;
          }
        }
      }
      _uStack0000000000000060 = puVar6;
      iVar7 = 0;
    }
LAB_14185d75e:
    if (iVar7 != 0) {
LAB_14185d762:
      FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                    (ulonglong)in_stack_00000020 & 0xffffffffffffff00);
      FUN_144d5cf00();
      pcVar3 = (code *)swi(3);
      (*pcVar3)();
      return;
    }
  }
  FUN_1458e0bf0(_uStack0000000000000060,*(undefined8 *)(unaff_R12 + 10),(ulonglong)unaff_R12[8] << 3
               );
  if ((_uStack0000000000000050 == (undefined8 *)0x0) || (_uStack0000000000000050[-3] == 1))
  goto LAB_14185d990;
  if (_uStack0000000000000050 == (undefined8 *)0x0) {
    iVar8 = FUN_14004a240(&uStack0000000000000050,0);
  }
  else {
    uVar2 = _uStack0000000000000050[-2];
    lVar15 = _uStack0000000000000050[-1];
    if (_uStack0000000000000050[-3] == 1) {
      if (_uStack0000000000000050 == (undefined8 *)0x0) {
        uVar9 = 0;
      }
      else {
        uVar9 = _uStack0000000000000050[-2];
      }
      if ((uVar2 <= uVar9) || (iVar8 = FUN_140055230(&uStack0000000000000050,uVar2), iVar8 == 0)) {
        if (_uStack0000000000000050 == (undefined8 *)0x0) {
          lVar10 = 0;
        }
        else {
          lVar10 = _uStack0000000000000050[-1];
        }
        puVar6 = _uStack0000000000000050;
        if (lVar15 != lVar10) {
          if (_uStack0000000000000050 == (undefined8 *)0x0) {
            lVar10 = 0;
          }
          else {
            lVar10 = _uStack0000000000000050[-1];
          }
          lVar17 = (longlong)_uStack0000000000000050 + lVar15 * 4;
          FUN_1458e0bf0(lVar17,lVar17,(lVar10 - lVar15) * 4);
          puVar6 = _uStack0000000000000050;
        }
LAB_14185d95a:
        _uStack0000000000000050 = puVar6;
        iVar8 = 0;
      }
    }
    else {
      puVar11 = (undefined8 *)FUN_144d5e2b0(uVar2 * 4 + 0x18,0);
      if (puVar11 != (undefined8 *)0x0) {
        puVar6 = puVar11 + 3;
        *puVar11 = 1;
        puVar11[2] = 0;
        puVar11[1] = uVar2;
        lVar10 = lVar15 * 4;
        FUN_1458e0bf0(puVar6,_uStack0000000000000050,lVar10);
        lVar17 = 0;
        if (_uStack0000000000000050 != (undefined8 *)0x0) {
          lVar17 = _uStack0000000000000050[-1];
        }
        FUN_1458e0bf0(lVar10 + (longlong)puVar6,lVar10 + (longlong)_uStack0000000000000050,
                      (lVar17 - lVar15) * 4);
        if (_uStack0000000000000050 == (undefined8 *)0x0) {
          uVar18 = 0;
        }
        else {
          uVar18 = _uStack0000000000000050[-1];
        }
        puVar11[2] = uVar18;
        if (_uStack0000000000000050 != (undefined8 *)0x0) {
          plVar14 = _uStack0000000000000050 + -3;
          LOCK();
          lVar15 = *plVar14;
          *plVar14 = *plVar14 + -1;
          UNLOCK();
          if (lVar15 == 1) {
            _uStack0000000000000050 = puVar6;
            FUN_144d5e390(plVar14,0);
            puVar6 = _uStack0000000000000050;
          }
        }
        goto LAB_14185d95a;
      }
      in_stack_00000020 = (undefined *)((ulonglong)in_stack_00000020 & 0xffffffffffffff00);
      FUN_144d5d2d0(&UNK_145936d18,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,in_stack_00000020);
    }
  }
  if (iVar8 != 0) {
    FUN_144d5d2d0(&UNK_145d93cd8,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                  (ulonglong)in_stack_00000020 & 0xffffffffffffff00);
    FUN_144d5cf00();
    pcVar3 = (code *)swi(3);
    (*pcVar3)();
    return;
  }
LAB_14185d990:
  FUN_1458e0bf0(_uStack0000000000000050,*(undefined8 *)(unaff_R12 + 0x16),
                (ulonglong)unaff_R12[0x14] << 2);
  FUN_144e664a0(unaff_RBP + -0x1a);
  FUN_144e6d6a0(unaff_RBP + -0x1a,0xd);
  FUN_144db3bd0(unaff_RBP + -0x14,unaff_RBP + -0x1e);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1a,0);
  if (piVar12 == unaff_RBP + -0x14) {
    iVar8 = unaff_RBP[-0x14];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[-0x14];
    iVar8 = 0;
    iVar7 = unaff_RBP[-0x11];
    iVar4 = unaff_RBP[-0x10];
    iVar5 = unaff_RBP[-0xf];
    piVar12[2] = unaff_RBP[-0x12];
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[-0x14] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + -0x14);
  }
  FUN_144db3bd0(unaff_RBP + -0xe,&uStack0000000000000068);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1a,1);
  if (piVar12 == unaff_RBP + -0xe) {
    iVar8 = unaff_RBP[-0xe];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[-0xe];
    iVar8 = 0;
    iVar7 = unaff_RBP[-0xb];
    iVar4 = unaff_RBP[-10];
    iVar5 = unaff_RBP[-9];
    piVar12[2] = unaff_RBP[-0xc];
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[-0xe] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + -0xe);
  }
  FUN_144db3b10(unaff_RBP + -8,&uStack0000000000000058);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1a,4);
  if (piVar12 == unaff_RBP + -8) {
    iVar8 = unaff_RBP[-8];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[-8];
    iVar8 = 0;
    iVar7 = unaff_RBP[-5];
    iVar4 = unaff_RBP[-4];
    iVar5 = unaff_RBP[-3];
    piVar12[2] = unaff_RBP[-6];
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[-8] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + -8);
  }
  uVar1 = unaff_R12[0x10];
  if (uVar1 == *unaff_R12) {
    unaff_RBP[-0x20] = 0;
    unaff_RBP[-0x1f] = 0;
    FUN_14018b640(unaff_RBP + -0x20,uVar1);
    uVar1 = unaff_R12[0x10];
    uVar18 = 0;
    if (*(longlong *)(unaff_RBP + -0x20) != 0) {
      if (*(longlong *)(*(longlong *)(unaff_RBP + -0x20) + -0x18) != 1) {
        lVar15 = *(longlong *)(unaff_RBP + -0x20);
        uVar18 = 0;
        if (lVar15 == 0) {
          uVar13 = 0;
        }
        else {
          uVar18 = *(undefined8 *)(lVar15 + -0x10);
          uVar13 = *(undefined8 *)(lVar15 + -8);
        }
        iVar8 = FUN_140112f70(unaff_RBP + -0x20,uVar13,0,uVar18);
        if (iVar8 != 0) {
          FUN_144d5d2d0(&UNK_145da2230,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                        (ulonglong)in_stack_00000020 & 0xffffffffffffff00);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
      }
      uVar18 = *(undefined8 *)(unaff_RBP + -0x20);
    }
    FUN_1458e0bf0(uVar18,*(undefined8 *)(unaff_R12 + 0x12),(ulonglong)uVar1 << 4);
    FUN_144db34c0(unaff_RBP + -2,&uStack0000000000000078);
    piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1a,3);
    if (piVar12 == unaff_RBP + -2) {
      iVar8 = unaff_RBP[-2];
    }
    else {
      if ((&UNK_14592c548)[*piVar12] != '\0') {
        FUN_144db7760(piVar12);
      }
      *piVar12 = 0;
      *piVar12 = unaff_RBP[-2];
      iVar8 = 0;
      iVar7 = unaff_RBP[1];
      iVar4 = unaff_RBP[2];
      iVar5 = unaff_RBP[3];
      piVar12[2] = *unaff_RBP;
      piVar12[3] = iVar7;
      piVar12[4] = iVar4;
      piVar12[5] = iVar5;
      unaff_RBP[-2] = 0;
    }
    if ((&UNK_14592c548)[iVar8] != '\0') {
      FUN_144db7760(unaff_RBP + -2);
    }
    if (*(longlong *)(unaff_RBP + -0x20) != 0) {
      LOCK();
      plVar14 = (longlong *)(*(longlong *)(unaff_RBP + -0x20) + -0x18);
      lVar15 = *plVar14;
      *plVar14 = *plVar14 + -1;
      UNLOCK();
      if (lVar15 == 1) {
        lVar15 = *(longlong *)(unaff_RBP + -0x20);
        unaff_RBP[-0x20] = 0;
        unaff_RBP[-0x1f] = 0;
        FUN_144d5e390(lVar15 + -0x18,0);
        if (*(longlong *)(unaff_RBP + -0x20) != 0) {
          in_stack_00000020 = &UNK_14592f530;
          FUN_144d5cf20(&UNK_145d92668,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
        }
      }
      else {
        unaff_RBP[-0x20] = 0;
        unaff_RBP[-0x1f] = 0;
      }
    }
  }
  uVar1 = unaff_R12[0xc];
  if (uVar1 == *unaff_R12) {
    unaff_RBP[-0x20] = 0;
    unaff_RBP[-0x1f] = 0;
    FUN_14018b8e0(unaff_RBP + -0x20,uVar1);
    uVar18 = 0;
    if (*(longlong *)(unaff_RBP + -0x20) != 0) {
      if (*(longlong *)(*(longlong *)(unaff_RBP + -0x20) + -0x18) != 1) {
        lVar15 = *(longlong *)(unaff_RBP + -0x20);
        uVar18 = 0;
        if (lVar15 == 0) {
          uVar13 = 0;
        }
        else {
          uVar18 = *(undefined8 *)(lVar15 + -0x10);
          uVar13 = *(undefined8 *)(lVar15 + -8);
        }
        iVar8 = FUN_1401983a0(unaff_RBP + -0x20,uVar13,0,uVar18);
        if (iVar8 != 0) {
          FUN_144d5d2d0(&UNK_145da2280,&UNK_14592f0b8,0xb1,&UNK_14592f440,
                        (ulonglong)in_stack_00000020 & 0xffffffffffffff00);
          FUN_144d5cf00();
          pcVar3 = (code *)swi(3);
          (*pcVar3)();
          return;
        }
      }
      uVar18 = *(undefined8 *)(unaff_RBP + -0x20);
    }
    FUN_1458e0bf0(uVar18,*(undefined8 *)(unaff_R12 + 0xe),(ulonglong)unaff_R12[0xc] << 3);
    FUN_144db3b10(unaff_RBP + 4,&uStack0000000000000078);
    piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1a,5);
    if (piVar12 == unaff_RBP + 4) {
      iVar8 = unaff_RBP[4];
    }
    else {
      if ((&UNK_14592c548)[*piVar12] != '\0') {
        FUN_144db7760(piVar12);
      }
      *piVar12 = 0;
      *piVar12 = unaff_RBP[4];
      iVar8 = 0;
      iVar7 = unaff_RBP[7];
      iVar4 = unaff_RBP[8];
      iVar5 = unaff_RBP[9];
      piVar12[2] = unaff_RBP[6];
      piVar12[3] = iVar7;
      piVar12[4] = iVar4;
      piVar12[5] = iVar5;
      unaff_RBP[4] = 0;
    }
    if ((&UNK_14592c548)[iVar8] != '\0') {
      FUN_144db7760(unaff_RBP + 4);
    }
    FUN_14005a480(unaff_RBP + -0x20);
  }
  FUN_144db3280(unaff_RBP + 10,&uStack0000000000000048);
  piVar12 = (int *)FUN_144e66560(unaff_RBP + -0x1a,0xc);
  if (piVar12 == unaff_RBP + 10) {
    iVar8 = unaff_RBP[10];
  }
  else {
    if ((&UNK_14592c548)[*piVar12] != '\0') {
      FUN_144db7760(piVar12);
    }
    *piVar12 = 0;
    *piVar12 = unaff_RBP[10];
    iVar8 = 0;
    iVar7 = unaff_RBP[0xd];
    iVar4 = unaff_RBP[0xe];
    iVar5 = unaff_RBP[0xf];
    piVar12[2] = unaff_RBP[0xc];
    piVar12[3] = iVar7;
    piVar12[4] = iVar4;
    piVar12[5] = iVar5;
    unaff_RBP[10] = 0;
  }
  if ((&UNK_14592c548)[iVar8] != '\0') {
    FUN_144db7760(unaff_RBP + 10);
  }
  puVar11 = uStack0000000000000040;
  uVar18 = *uStack0000000000000040;
  uVar13 = FUN_144d88c40(&uStack0000000000000078);
  FUN_144e664a0(&uStack0000000000000040);
  unaff_RBP[0x10] = 0;
  unaff_RBP[0x12] = 0;
  unaff_RBP[0x13] = 0;
  unaff_RBP[0x14] = 0;
  unaff_RBP[0x15] = 0;
  FUN_144e6e7b0(&uStack0000000000000040,0x1c,0x1495d1d28,unaff_RBP + 0x10);
  if ((&UNK_14592c548)[unaff_RBP[0x10]] != '\0') {
    FUN_144db7760(unaff_RBP + 0x10);
  }
  FUN_142ff47b0(uVar18,3,unaff_RBP + -0x1a,&uStack0000000000000040,uVar13);
  func_0x000144e66510(&uStack0000000000000040);
  func_0x000144d88d50(&uStack0000000000000078);
  lVar15 = *(longlong *)(unaff_RBP + -0x18);
  uVar18 = *puVar11;
  uStack0000000000000040 = (undefined8 *)0x0;
  if (lVar15 == 0) {
    unaff_RBP[-0x16] = 0;
    unaff_RBP[-0x15] = 0;
  }
  else {
    uVar13 = FUN_1458e1830(lVar15);
    *(undefined8 *)(unaff_RBP + -0x16) = uVar13;
  }
  *(longlong *)(unaff_RBP + -0x18) = lVar15;
  FUN_144d66330(&uStack0000000000000040,unaff_RBP + -0x18);
  iVar8 = (**(code **)(*(longlong *)*puVar11 + 0x1c8))();
  FUN_143011000(uVar18,iVar8 + -1,&uStack0000000000000040);
  if (uStack0000000000000040 != (undefined8 *)0x0) {
    LOCK();
    plVar14 = (longlong *)((longlong)uStack0000000000000040 + -0x18);
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      lVar15 = (longlong)uStack0000000000000040 + -0x18;
      uStack0000000000000040 = (undefined8 *)0x0;
      FUN_144d5e390(lVar15,0);
      if (uStack0000000000000040 != (undefined8 *)0x0) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  func_0x000144e66510(unaff_RBP + -0x1a);
  if (_uStack0000000000000050 != (undefined8 *)0x0) {
    LOCK();
    plVar14 = _uStack0000000000000050 + -3;
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      puVar11 = _uStack0000000000000050 + -3;
      _uStack0000000000000050 = (undefined8 *)0x0;
      FUN_144d5e390(puVar11,0);
      if (_uStack0000000000000050 != (undefined8 *)0x0) {
        FUN_144d5cf20(&UNK_14592f638,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      _uStack0000000000000050 = (undefined8 *)0x0;
    }
  }
  if (_uStack0000000000000060 != (undefined8 *)0x0) {
    LOCK();
    plVar14 = _uStack0000000000000060 + -3;
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      puVar11 = _uStack0000000000000060 + -3;
      _uStack0000000000000060 = (undefined8 *)0x0;
      FUN_144d5e390(puVar11,0);
      if (_uStack0000000000000060 != (undefined8 *)0x0) {
        FUN_144d5cf20(&UNK_145935a28,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      _uStack0000000000000060 = (undefined8 *)0x0;
    }
  }
  if (_uStack0000000000000070 != (undefined8 *)0x0) {
    LOCK();
    plVar14 = _uStack0000000000000070 + -3;
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      puVar11 = _uStack0000000000000070 + -3;
      _uStack0000000000000070 = (undefined8 *)0x0;
      FUN_144d5e390(puVar11,0);
      if (_uStack0000000000000070 != (undefined8 *)0x0) {
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
    else {
      _uStack0000000000000070 = (undefined8 *)0x0;
    }
  }
  if (*(longlong *)(unaff_RBP + -0x1c) != 0) {
    LOCK();
    plVar14 = (longlong *)(*(longlong *)(unaff_RBP + -0x1c) + -0x18);
    lVar15 = *plVar14;
    *plVar14 = *plVar14 + -1;
    UNLOCK();
    if (lVar15 == 1) {
      lVar15 = *(longlong *)(unaff_RBP + -0x1c);
      unaff_RBP[-0x1c] = 0;
      unaff_RBP[-0x1b] = 0;
      FUN_144d5e390(lVar15 + -0x18,0);
      if (*(longlong *)(unaff_RBP + -0x1c) != 0) {
        FUN_144d5cf20(&UNK_145d92648,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  FUN_14588fce0(*(ulonglong *)(unaff_RBP + 0x16) ^ (ulonglong)&uStack0000000000000000);
  return;
}


