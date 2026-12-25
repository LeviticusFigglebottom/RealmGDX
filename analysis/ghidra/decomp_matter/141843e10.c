
longlong FUN_141843e10(longlong param_1,longlong param_2)

{
  undefined8 *puVar1;
  ulonglong uVar2;
  longlong lVar3;
  code *pcVar4;
  int iVar5;
  ulonglong uVar6;
  longlong lVar7;
  undefined8 *puVar8;
  undefined8 uVar9;
  longlong lVar10;
  longlong *plVar11;
  longlong lVar12;
  
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  *(undefined8 *)(param_2 + 8) = 0;
  FUN_14018ba20(param_2 + 8,*(undefined4 *)(param_1 + 0xd380));
  if (*(int *)(param_1 + 0xd380) == 0) {
    return param_2;
  }
  if ((*(longlong *)(param_2 + 8) == 0) || (*(longlong *)(*(longlong *)(param_2 + 8) + -0x18) == 1))
  goto LAB_141844059;
  lVar10 = *(longlong *)(param_2 + 8);
  if (lVar10 == 0) {
    iVar5 = FUN_1400db8b0(param_2 + 8,0);
  }
  else {
    uVar2 = *(ulonglong *)(lVar10 + -0x10);
    lVar3 = *(longlong *)(lVar10 + -8);
    if (*(longlong *)(lVar10 + -0x18) == 1) {
      if (*(longlong *)(param_2 + 8) == 0) {
        uVar6 = 0;
      }
      else {
        uVar6 = *(ulonglong *)(*(longlong *)(param_2 + 8) + -0x10);
      }
      if ((uVar2 <= uVar6) || (iVar5 = FUN_1401177d0(param_2 + 8,uVar2), iVar5 == 0)) {
        lVar10 = *(longlong *)(param_2 + 8);
        lVar7 = 0;
        if (lVar10 != 0) {
          lVar7 = *(longlong *)(lVar10 + -8);
        }
        if (lVar3 == lVar7) goto LAB_14184400b;
        lVar7 = 0;
        if (lVar10 != 0) {
          lVar7 = *(longlong *)(lVar10 + -8);
        }
        lVar10 = lVar10 + lVar3 * 0xc;
        FUN_1458e0bf0(lVar10,lVar10,(lVar7 - lVar3) * 0xc);
        iVar5 = 0;
      }
    }
    else {
      puVar8 = (undefined8 *)FUN_144d5e2b0((uVar2 + 2) * 0xc,0);
      if (puVar8 == (undefined8 *)0x0) {
        FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,0,0);
        iVar5 = 6;
      }
      else {
        *puVar8 = 1;
        puVar8[2] = 0;
        puVar1 = puVar8 + 3;
        puVar8[1] = uVar2;
        lVar12 = lVar3 * 0xc;
        FUN_1458e0bf0(puVar1,*(undefined8 *)(param_2 + 8),lVar12);
        lVar10 = *(longlong *)(param_2 + 8);
        lVar7 = 0;
        if (lVar10 != 0) {
          lVar7 = *(longlong *)(lVar10 + -8);
        }
        FUN_1458e0bf0(lVar12 + (longlong)puVar1,lVar10 + lVar12,(lVar7 - lVar3) * 0xc);
        if (*(longlong *)(param_2 + 8) == 0) {
          uVar9 = 0;
        }
        else {
          uVar9 = *(undefined8 *)(*(longlong *)(param_2 + 8) + -8);
        }
        puVar8[2] = uVar9;
        lVar10 = *(longlong *)(param_2 + 8);
        *(undefined8 **)(param_2 + 8) = puVar1;
        if (lVar10 != 0) {
          plVar11 = (longlong *)(lVar10 + -0x18);
          LOCK();
          lVar10 = *plVar11;
          *plVar11 = *plVar11 + -1;
          UNLOCK();
          if (lVar10 == 1) {
            FUN_144d5e390(plVar11,0);
          }
        }
LAB_14184400b:
        iVar5 = 0;
      }
    }
  }
  if (iVar5 != 0) {
    FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,0,0);
    FUN_144d5cf00();
    pcVar4 = (code *)swi(3);
    lVar10 = (*pcVar4)();
    return lVar10;
  }
LAB_141844059:
  FUN_1458e0bf0(*(undefined8 *)(param_2 + 8),*(undefined8 *)(param_1 + 0xd388),
                (ulonglong)*(uint *)(param_1 + 0xd380) * 0xc);
  return param_2;
}


