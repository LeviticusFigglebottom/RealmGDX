
longlong FUN_14186bf60(longlong param_1,longlong param_2,undefined8 param_3,undefined8 param_4,
                      undefined4 param_5,ulonglong param_6)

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
  ulonglong in_stack_ffffffffffffffc0;
  ulonglong *puVar13;
  ulonglong uStack_28;
  longlong lStack_20;
  
  *(undefined8 *)(param_2 + 8) = 0;
  if (*(int *)(param_1 + 0x160) == 0) {
    FUN_144d5cf20(&UNK_14619f8f0,&UNK_14619f470,0x254,&UNK_14619f868,&UNK_14619f748,
                  in_stack_ffffffffffffffc0 & 0xffffffffffffff00,0);
    return param_2;
  }
  puVar13 = &uStack_28;
  uStack_28 = 0;
  lStack_20 = 0;
  FUN_1418675e0(param_1,param_3,param_4,param_5,param_6,puVar13);
  FUN_14018ba20(param_2 + 8,uStack_28 & 0xffffffff);
  if ((int)uStack_28 == 0) goto code_r0x00014186c225;
  if ((*(longlong *)(param_2 + 8) != 0) && (*(longlong *)(*(longlong *)(param_2 + 8) + -0x18) != 1))
  {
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
        if (uVar6 < uVar2) {
          iVar5 = FUN_1401177d0(param_2 + 8,uVar2);
          if (iVar5 != 0) goto LAB_14186c1c7;
        }
        lVar10 = *(longlong *)(param_2 + 8);
        lVar7 = 0;
        if (lVar10 != 0) {
          lVar7 = *(longlong *)(lVar10 + -8);
        }
        if (lVar3 == lVar7) {
LAB_14186c1b7:
          iVar5 = 0;
        }
        else {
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
        if (puVar8 != (undefined8 *)0x0) {
          *puVar8 = 1;
          puVar8[2] = 0;
          puVar8[1] = uVar2;
          puVar1 = puVar8 + 3;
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
          goto LAB_14186c1b7;
        }
        puVar13 = (ulonglong *)((ulonglong)puVar13 & 0xffffffff00000000);
        param_6 = param_6 & 0xffffffffffffff00;
        FUN_144d5d2d0(&UNK_145d94010,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,param_6,puVar13);
        iVar5 = 6;
      }
    }
LAB_14186c1c7:
    if (iVar5 != 0) {
      FUN_144d5d2d0(&UNK_145da22c0,&UNK_14592f0b8,0xb1,&UNK_14592f440,param_6 & 0xffffffffffffff00,
                    (ulonglong)puVar13 & 0xffffffff00000000);
      FUN_144d5cf00();
      pcVar4 = (code *)swi(3);
      lVar10 = (*pcVar4)();
      return lVar10;
    }
  }
  FUN_1458e0bf0(*(undefined8 *)(param_2 + 8),lStack_20,(uStack_28 & 0xffffffff) * 0xc);
code_r0x00014186c225:
  if (lStack_20 != 0) {
    FUN_144d5e390(lStack_20,0);
  }
  return param_2;
}


