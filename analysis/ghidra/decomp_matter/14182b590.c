
/* WARNING: Removing unreachable block (ram,0x000144dc85a8) */
/* WARNING: Removing unreachable block (ram,0x000144dc85be) */
/* WARNING: Removing unreachable block (ram,0x000144dc85d7) */
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14182b590(undefined8 *param_1)

{
  uint uVar1;
  longlong *plVar2;
  code *pcVar3;
  undefined1 auVar4 [16];
  char cVar5;
  int iVar6;
  undefined4 uVar7;
  undefined8 uVar8;
  ulonglong uVar9;
  undefined8 uVar10;
  undefined4 *puVar11;
  ulonglong uVar12;
  longlong lVar13;
  uint uVar14;
  undefined8 *puVar15;
  longlong *plVar16;
  uint uVar17;
  longlong lVar18;
  ulonglong uVar19;
  longlong *plVar20;
  uint uVar21;
  ulonglong uVar22;
  longlong *plVar23;
  undefined8 uStackX_18;
  undefined1 auStackX_20 [8];
  ulonglong in_stack_ffffffffffffff58;
  undefined *puStack_88;
  undefined8 uStack_80;
  longlong lStack_78;
  undefined8 uStack_70;
  undefined1 auStack_68 [16];
  undefined4 uStack_58;
  
  *param_1 = &UNK_14619a680;
  if (*(char *)(param_1 + 0x1a77) != '\0') {
    FUN_144dc2fb0(param_1 + 0x1a74);
    *(undefined1 *)(param_1 + 0x1a77) = 0;
  }
  FUN_144dc2b10(param_1 + 0x1a74);
  if (param_1[0x1a73] != 0) {
    *(undefined4 *)(param_1 + 0x1a72) = 0;
    FUN_144d5e390(param_1[0x1a73],0);
    param_1[0x1a73] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd394) = 0;
  }
  if (param_1[0x1a71] != 0) {
    *(undefined4 *)(param_1 + 0x1a70) = 0;
    FUN_144d5e390(param_1[0x1a71],0);
    param_1[0x1a71] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd384) = 0;
  }
  if (param_1[0x1a6f] != 0) {
    *(undefined4 *)(param_1 + 0x1a6e) = 0;
    FUN_144d5e390(param_1[0x1a6f],0);
    param_1[0x1a6f] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd374) = 0;
  }
  if (param_1[0x1a69] != 0) {
    func_0x00014588f8b8();
  }
  if (param_1[0x1a68] != 0) {
    func_0x00014588f8b8();
  }
  if (param_1[0x1a67] != 0) {
    func_0x00014588f8b8();
  }
  if (param_1[0x1a64] != 0) {
    cVar5 = FUN_144de8da0();
    if (((cVar5 != '\0') && (plVar23 = (longlong *)param_1[0x1a64], plVar23 != (longlong *)0x0)) &&
       (cVar5 = FUN_144dde600(plVar23), cVar5 != '\0')) {
      (**(code **)(*plVar23 + 0x148))(plVar23,0);
      FUN_144d5e390(plVar23,0);
    }
    param_1[0x1a64] = 0;
  }
  if (param_1[0x1a63] != 0) {
    *(undefined4 *)(param_1 + 0x1a62) = 0;
    FUN_144d5e390(param_1[0x1a63],0);
    param_1[0x1a63] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd314) = 0;
  }
  if (param_1[0x1a61] != 0) {
    *(undefined4 *)(param_1 + 0x1a60) = 0;
    FUN_144d5e390(param_1[0x1a61],0);
    param_1[0x1a61] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd304) = 0;
  }
  if (param_1[0x1a5f] != 0) {
    func_0x00014588f8b8();
  }
  if (param_1[0x1a5e] != 0) {
    *(undefined4 *)(param_1 + 0x1a5d) = 0;
    FUN_144d5e390(param_1[0x1a5e],0);
    param_1[0x1a5e] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd2ec) = 0;
  }
  if (param_1[0x1a52] != 0) {
    *(undefined4 *)(param_1 + 0x1a51) = 0;
    FUN_144d5e390(param_1[0x1a52],0);
    param_1[0x1a52] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd28c) = 0;
  }
  if (param_1[0x1a50] != 0) {
    uVar14 = 0;
    if (*(int *)(param_1 + 0x1a4f) != 0) {
      do {
        func_0x000144d88d50(param_1[0x1a50] + (ulonglong)uVar14 * 8);
        uVar14 = uVar14 + 1;
      } while (uVar14 < *(uint *)(param_1 + 0x1a4f));
    }
    *(undefined4 *)(param_1 + 0x1a4f) = 0;
    if (param_1[0x1a50] != 0) {
      FUN_144d5e390(param_1[0x1a50],0);
      param_1[0x1a50] = 0;
      *(undefined4 *)((longlong)param_1 + 0xd27c) = 0;
    }
  }
  if (param_1[0x1a4e] != 0) {
    *(undefined4 *)(param_1 + 0x1a4d) = 0;
    FUN_144d5e390(param_1[0x1a4e],0);
    param_1[0x1a4e] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd26c) = 0;
  }
  if (param_1[0x1a4c] != 0) {
    *(undefined4 *)(param_1 + 0x1a4b) = 0;
    FUN_144d5e390(param_1[0x1a4c],0);
    param_1[0x1a4c] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd25c) = 0;
  }
  if (param_1[0x1a4a] != 0) {
    *(undefined4 *)(param_1 + 0x1a49) = 0;
    FUN_144d5e390(param_1[0x1a4a],0);
    param_1[0x1a4a] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd24c) = 0;
  }
  if (param_1[0x1a48] != 0) {
    *(undefined4 *)(param_1 + 0x1a47) = 0;
    FUN_144d5e390(param_1[0x1a48],0);
    param_1[0x1a48] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd23c) = 0;
  }
  if (param_1[0x1a46] != 0) {
    *(undefined4 *)(param_1 + 0x1a45) = 0;
    FUN_144d5e390(param_1[0x1a46],0);
    param_1[0x1a46] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd22c) = 0;
  }
  if (param_1[0x1a44] != 0) {
    *(undefined4 *)(param_1 + 0x1a43) = 0;
    FUN_144d5e390(param_1[0x1a44],0);
    param_1[0x1a44] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd21c) = 0;
  }
  if (param_1[0x1a42] != 0) {
    *(undefined4 *)(param_1 + 0x1a41) = 0;
    FUN_144d5e390(param_1[0x1a42],0);
    param_1[0x1a42] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd20c) = 0;
  }
  if (param_1[0x1a40] != 0) {
    *(undefined4 *)(param_1 + 0x1a3f) = 0;
    FUN_144d5e390(param_1[0x1a40],0);
    param_1[0x1a40] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd1fc) = 0;
  }
  if (param_1[0x1a3e] != 0) {
    *(undefined4 *)(param_1 + 0x1a3d) = 0;
    FUN_144d5e390(param_1[0x1a3e],0);
    param_1[0x1a3e] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd1ec) = 0;
  }
  if (param_1[0x1a3c] != 0) {
    *(undefined4 *)(param_1 + 0x1a3b) = 0;
    FUN_144d5e390(param_1[0x1a3c],0);
    param_1[0x1a3c] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd1dc) = 0;
  }
  if (param_1[0x1a3a] != 0) {
    *(undefined4 *)(param_1 + 0x1a39) = 0;
    FUN_144d5e390(param_1[0x1a3a],0);
    param_1[0x1a3a] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd1cc) = 0;
  }
  if (param_1[0x1a38] != 0) {
    *(undefined4 *)(param_1 + 0x1a37) = 0;
    FUN_144d5e390(param_1[0x1a38],0);
    param_1[0x1a38] = 0;
    *(undefined4 *)((longlong)param_1 + 0xd1bc) = 0;
  }
  FUN_14002db00(param_1 + 0x1a36);
  lVar18 = param_1[0x1a33];
  while (lVar18 != 0) {
    lVar13 = *(longlong *)(lVar18 + 8);
    FUN_14002df10(lVar18 + 0x10);
    FUN_144d5e390(lVar18,0);
    lVar18 = lVar13;
  }
  if (param_1[0x1a30] != 0) {
    FUN_144d5e390(param_1[0x1a30],0);
    FUN_144d5e390(param_1[0x1a31],0);
  }
  lVar18 = 0x100;
  puVar15 = param_1 + 0x1a2f;
  do {
    FUN_14002db00(puVar15 + -4);
    FUN_14002df10(puVar15 + -0x1a);
    lVar18 = lVar18 + -1;
    puVar15 = puVar15 + -0x1a;
  } while (lVar18 != 0);
  uVar22 = 0;
  *param_1 = &UNK_148846a40;
  if ((*(byte *)((longlong)param_1 + 100) & 4) != 0) {
    uVar8 = FUN_144de3980(param_1,auStackX_20);
    uStack_80 = 0xf7;
    puStack_88 = &UNK_148847c80;
    FUN_144d66330(auStackX_20 + -0x10,&puStack_88);
    uVar8 = FUN_1400208e0(&uStackX_18,auStackX_20 + -0x10,uVar8);
    in_stack_ffffffffffffff58 = in_stack_ffffffffffffff58 & 0xffffffffffffff00;
    FUN_144d5d3f0(&UNK_148847d78,&UNK_148846c30,0x95f,uVar8,in_stack_ffffffffffffff58,0);
    FUN_14002df10(&uStackX_18);
  }
  if (*(int *)((longlong)param_1 + 0x44) != 0) {
    plVar23 = param_1 + 4;
    uStackX_18 = plVar23;
    do {
      plVar20 = (longlong *)(param_1[6] + 0x10);
      plVar16 = *(longlong **)(param_1[6] + 0xa0);
      if (plVar16 != (longlong *)0x0) {
        do {
          lVar18 = FUN_144e71fd0(plVar16 + 7);
          if (lVar18 != 0) {
            uVar9 = *(ulonglong *)(lVar18 + 0x18);
            uVar12 = param_1[3];
            if (uVar9 < uVar12) {
              uVar19 = uVar9;
              uVar9 = uVar12;
            }
            else {
              uVar19 = uVar12;
              if (uVar9 == uVar12) {
                uVar9 = 0;
              }
            }
            if (uVar19 != 0) {
              iVar6 = func_0x000145890af0(uVar19);
              if (iVar6 != 0) goto LAB_144dc8b16;
              if (*(int *)(uVar19 + 0x4c) == 0x7fffffff) {
                *(undefined4 *)(uVar19 + 0x4c) = 0x7ffffffe;
                goto LAB_144dc8b32;
              }
            }
            if (uVar9 != 0) {
              iVar6 = func_0x000145890af0(uVar9);
              if (iVar6 != 0) {
LAB_144dc8b16:
                FUN_145890e98(5);
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
              if (*(int *)(uVar9 + 0x4c) == 0x7fffffff) {
                *(undefined4 *)(uVar9 + 0x4c) = 0x7ffffffe;
LAB_144dc8b32:
                FUN_145890e98(6);
                pcVar3 = (code *)swi(3);
                (*pcVar3)();
                return;
              }
            }
            plVar23 = *(longlong **)(lVar18 + 0x48);
            plVar2 = (longlong *)plVar16[10];
            if ((plVar23 != (longlong *)0x0) && (plVar2 != (longlong *)0x0)) {
              if ((longlong *)plVar2[7] == plVar23) {
                if ((longlong *)*plVar23 == plVar2) {
                  *plVar23 = plVar2[5];
                }
                if ((longlong *)plVar23[1] == plVar2) {
                  plVar23[1] = plVar2[6];
                }
                if (plVar2[6] != 0) {
                  *(longlong *)(plVar2[6] + 0x28) = plVar2[5];
                }
                if (plVar2[5] != 0) {
                  *(longlong *)(plVar2[5] + 0x30) = plVar2[6];
                }
                FUN_144e6f8b0(plVar2 + 2);
                if (*plVar2 != 0) {
                  FUN_144d88270(plVar2);
                }
                FUN_144d5e390(plVar2,0);
                *(int *)(plVar23 + 2) = (int)plVar23[2] + -1;
              }
              else {
                in_stack_ffffffffffffff58 = in_stack_ffffffffffffff58 & 0xffffffffffffff00;
                FUN_144d5d2d0(&UNK_145f18aa0,&UNK_14592f310,0xe4,&UNK_14592fda8,
                              in_stack_ffffffffffffff58,0);
              }
              lVar13 = *(longlong *)(lVar18 + 0x48);
              if (*(int *)(lVar13 + 0x10) == 0) {
                if (lVar13 != 0) {
                  FUN_144d5e390(lVar13,0);
                }
                *(undefined8 *)(lVar18 + 0x48) = 0;
              }
            }
            if (uVar9 != 0) {
              FUN_145890b1c(uVar9);
            }
            if (uVar19 != 0) {
              FUN_145890b1c(uVar19);
            }
            if (plVar16 == (longlong *)0x0) break;
          }
          plVar16 = (longlong *)*plVar16;
        } while (plVar16 != (longlong *)0x0);
        plVar23 = uStackX_18;
      }
      if ((*plVar23 != 0) && (*(int *)((longlong)plVar23 + 0x24) != 0)) {
        lVar18 = *plVar20;
        if (lVar18 == 0) {
          iVar6 = FUN_144d87d00();
        }
        else {
          iVar6 = *(int *)(lVar18 + 0x14);
        }
        if (iVar6 == 0) {
          iVar6 = 1;
        }
        cVar5 = FUN_144dd1050(plVar23,plVar20,iVar6,auStackX_20 + -0x10);
        if (cVar5 != '\0') {
          lVar18 = plVar23[1];
          uVar14 = *(uint *)(&UNK_14592c380 + (ulonglong)*(uint *)(plVar23 + 4) * 4);
          lVar13 = *(longlong *)(&UNK_14592c400 + (ulonglong)*(uint *)(plVar23 + 4) * 8);
          uVar9 = (ulonglong)(uVar14 != 1);
          uVar17 = 0;
          if (*(int *)(lVar18 + uVar9 * 4) != 0) {
            do {
              uVar21 = (uint)uVar9;
              uVar1 = *(uint *)(lVar18 + uVar9 * 4);
              auVar4._8_8_ = 0;
              auVar4._0_8_ = (ulonglong)uVar1 * lVar13;
              if (uVar21 == SUB164(ZEXT416(uVar14) * auVar4,8)) break;
              uVar12 = (ulonglong)uVar17;
              *(undefined4 *)(lVar18 + uVar9 * 4) = *(undefined4 *)(lVar18 + uVar12 * 4);
              *(uint *)(lVar18 + uVar12 * 4) = uVar1;
              lVar18 = *plVar23;
              uVar8 = *(undefined8 *)(lVar18 + uVar9 * 8);
              puVar15 = (undefined8 *)(lVar18 + uVar12 * 8);
              *(undefined8 *)(lVar18 + uVar9 * 8) = *puVar15;
              *puVar15 = uVar8;
              lVar18 = plVar23[1];
              uVar9 = 0;
              if (uVar21 + 1 != uVar14) {
                uVar9 = (ulonglong)(uVar21 + 1);
              }
              uVar17 = uVar21;
            } while (*(int *)(lVar18 + uVar9 * 4) != 0);
          }
          *(undefined4 *)(lVar18 + (ulonglong)uVar17 * 4) = 0;
          lVar18 = (ulonglong)uVar17 * 8;
          lVar13 = *plVar23;
          if ((longlong *)plVar23[2] == *(longlong **)(lVar13 + lVar18)) {
            plVar23[2] = **(longlong **)(lVar13 + lVar18);
          }
          if (plVar23[3] == *(longlong *)(lVar13 + lVar18)) {
            plVar23[3] = *(longlong *)(*(longlong *)(lVar13 + lVar18) + 8);
          }
          puVar15 = (undefined8 *)(*(undefined8 **)(lVar13 + lVar18))[1];
          if (puVar15 != (undefined8 *)0x0) {
            *puVar15 = **(undefined8 **)(lVar13 + lVar18);
          }
          lVar13 = **(longlong **)(lVar18 + *plVar23);
          if (lVar13 != 0) {
            *(longlong *)(lVar13 + 8) = (*(longlong **)(lVar18 + *plVar23))[1];
          }
          lVar18 = *(longlong *)(*plVar23 + (ulonglong)uVar17 * 8);
          if (lVar18 != 0) {
            FUN_144dc8490(lVar18 + 0x10);
            FUN_144d5e390(lVar18,0);
          }
          *(int *)((longlong)plVar23 + 0x24) = *(int *)((longlong)plVar23 + 0x24) + -1;
        }
      }
    } while (*(int *)((longlong)param_1 + 0x44) != 0);
  }
  while ((plVar23 = (longlong *)param_1[9], plVar23 != (longlong *)0x0 && ((int)plVar23[2] != 0))) {
    lVar18 = *plVar23;
    FUN_144d866f0(&lStack_78,lVar18);
    uStack_70 = *(undefined8 *)(lVar18 + 8);
    FUN_144e6f5e0(auStack_68,lVar18 + 0x10);
    uStack_58 = *(undefined4 *)(lVar18 + 0x20);
    uVar8 = FUN_144e72110(&lStack_78);
    uVar10 = FUN_144e71fb0(&lStack_78,auStackX_20 + -0x18);
    cVar5 = FUN_144dcdcd0(uVar8,uVar10,auStack_68,1);
    if (param_1 != (undefined8 *)0x0) {
      FUN_144d88270(auStackX_20 + -0x18);
    }
    if (((cVar5 == '\0') && ((longlong *)param_1[9] != (longlong *)0x0)) &&
       (*(longlong *)param_1[9] != 0)) {
      FUN_14066b3f0(param_1 + 9);
    }
    FUN_144e6f8b0(auStack_68);
    if (lStack_78 != 0) {
      FUN_144d88270(&lStack_78);
    }
  }
  if (param_1[0xb] != 0) {
    FUN_144de2350(param_1);
    param_1[0xb] = 0;
  }
  *(byte *)((longlong)param_1 + 100) = *(byte *)((longlong)param_1 + 100) | 8;
  if (param_1[0x24] != 0) {
    if (*(int *)(param_1 + 0x25) != 0) {
      do {
        lVar18 = param_1[0x24];
        lVar13 = uVar22 * 0x20;
        pcVar3 = *(code **)(lVar13 + 0x10 + lVar18);
        if (pcVar3 != (code *)0x0) {
          (*pcVar3)(*(undefined8 *)(lVar13 + 8 + lVar18),param_1,*(undefined8 *)(lVar13 + lVar18));
        }
        uVar14 = (int)uVar22 + 1;
        uVar22 = (ulonglong)uVar14;
      } while (uVar14 < *(uint *)(param_1 + 0x25));
    }
    FUN_144d5e390(param_1[0x24],0);
  }
  if (param_1[3] != 0) {
    FUN_144d5e390(param_1[3],0);
  }
  if (param_1[0x26] != 0) {
    FUN_144d88270();
  }
  FUN_14018c5c0(param_1 + 0x14);
  FUN_140022af0(param_1 + 0xe);
  FUN_140666e60(param_1 + 9);
  if (param_1[7] != 0) {
    lVar18 = param_1[7];
    do {
      lVar13 = *(longlong *)(lVar18 + 8);
      FUN_144dc8490(lVar18 + 0x10);
      FUN_144d5e390(lVar18,0);
      lVar18 = lVar13;
    } while (lVar13 != 0);
  }
  if (param_1[4] == 0) {
    return;
  }
  FUN_144d5e390(param_1[4],0);
  lVar18 = param_1[5];
  if (lVar18 == 0) {
    FUN_144d5d2d0(&UNK_14883d0a0,&UNK_14883d050,0xae,&UNK_14883d080);
    return;
  }
  LOCK();
  _DAT_149551cb0 = _DAT_149551cb0 - *(longlong *)(lVar18 + -0x10);
  UNLOCK();
  if ((lVar18 + -0x10 != 0) && (iVar6 = HeapFree(_DAT_1496db6a8,0,lVar18 + -0x10), iVar6 == 0)) {
    uVar7 = GetLastError();
    uVar7 = FUN_1458a4c7c(uVar7);
    puVar11 = (undefined4 *)FUN_1458a4dbc();
    *puVar11 = uVar7;
  }
  return;
}


