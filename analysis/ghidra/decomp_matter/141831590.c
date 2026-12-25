
/* WARNING: Removing unreachable block (ram,0x000144d80f7f) */

ulonglong FUN_141831590(longlong param_1,int *param_2)

{
  longlong lVar1;
  uint uVar2;
  code *pcVar3;
  char cVar4;
  int iVar5;
  undefined8 uVar6;
  ulonglong uVar7;
  ulonglong uVar8;
  longlong lVar9;
  longlong lVar10;
  longlong *plVar11;
  uint *puVar12;
  undefined *puVar13;
  longlong lVar14;
  byte bVar15;
  bool bVar16;
  bool bVar17;
  bool bVar18;
  undefined8 uStackX_10;
  longlong lStackX_18;
  longlong lStackX_20;
  ulonglong in_stack_ffffffffffffff88;
  ulonglong in_stack_ffffffffffffff90;
  undefined8 in_stack_ffffffffffffff98;
  uint uVar19;
  ulonglong in_stack_ffffffffffffffa8;
  undefined1 auStack_44 [4];
  undefined1 auStack_26 [6];
  
  uVar19 = (uint)((ulonglong)in_stack_ffffffffffffff98 >> 0x20);
  iVar5 = *param_2;
  if ((iVar5 == 4) || (iVar5 == 0x15)) {
    FUN_144db7260(param_2,&lStackX_18);
    iVar5 = 0;
    if (lStackX_18 != 0) {
      iVar5 = (int)*(undefined8 *)(lStackX_18 + -8);
    }
    uVar7 = 0xffffffffffffffff;
    if (iVar5 != 0) {
      if (lStackX_18 == 0) {
        iVar5 = 0;
      }
      else {
        iVar5 = (int)*(undefined8 *)(lStackX_18 + -8);
      }
      if ((iVar5 != 1) && (cVar4 = FUN_144d62fe0(&lStackX_18,&UNK_145da1354), cVar4 == '\0')) {
        uStackX_10 = uStackX_10 & 0xffffffff00000000;
        if ((*(longlong *)(param_1 + 0xd180) != 0) && (*(int *)(param_1 + 0xd1a4) != 0)) {
          iVar5 = func_0x000144d6d2f0(&lStackX_18);
          if (iVar5 == 0) {
            iVar5 = 1;
          }
          cVar4 = FUN_14002b480(param_1 + 0xd180,&lStackX_18,iVar5,&uStackX_10);
          if ((cVar4 != '\0') &&
             (puVar12 = (uint *)(*(longlong *)
                                  (*(longlong *)(param_1 + 0xd180) + (uStackX_10 & 0xffffffff) * 8)
                                + 0x18), puVar12 != (uint *)0x0)) {
            uVar7 = (ulonglong)*puVar12;
            goto LAB_14183179e;
          }
        }
        lStackX_20 = 0;
        if (lStackX_18 != 0) {
          lVar10 = *(longlong *)(lStackX_18 + -0x18);
          do {
            if (lVar10 == 0) goto LAB_1418316c5;
            lVar9 = lVar10 + 1;
            LOCK();
            lVar14 = *(longlong *)(lStackX_18 + -0x18);
            bVar17 = lVar10 == lVar14;
            if (bVar17) {
              *(longlong *)(lStackX_18 + -0x18) = lVar9;
            }
            else {
              lVar10 = lVar14;
            }
            UNLOCK();
          } while (!bVar17);
          if (lVar9 == 0) {
LAB_1418316c5:
            lStackX_20 = 0;
          }
          else {
            lStackX_20 = lStackX_18;
          }
        }
        uStackX_10 = 0;
        FUN_144d66330(&uStackX_10,auStack_26 + -10);
        uVar6 = FUN_1400208e0(auStack_44 + 0xc,&uStackX_10,&lStackX_20);
        FUN_144d5d230(&UNK_14619af08,&UNK_14619ae60,0xb9,&UNK_14619aef0,uVar6,0,0);
        FUN_14002df10(auStack_44 + 0xc);
        if (uStackX_10 != 0) {
          LOCK();
          plVar11 = (longlong *)(uStackX_10 - 0x18);
          lVar10 = *plVar11;
          *plVar11 = *plVar11 + -1;
          UNLOCK();
          if (lVar10 == 1) {
            lVar10 = uStackX_10 - 0x18;
            uStackX_10 = 0;
            FUN_144d5e390(lVar10,0);
            if (uStackX_10 != 0) {
              FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
            }
          }
        }
      }
    }
LAB_14183179e:
    FUN_14002df10(&lStackX_18);
    return uVar7 & 0xffffffff;
  }
  if (iVar5 != 2) {
    return 0xffffffffffffffff;
  }
  iVar5 = *param_2;
  if (iVar5 == 0) {
    return 0;
  }
  if (iVar5 == 1) {
    return (ulonglong)((char)param_2[2] != '\0');
  }
  if (iVar5 == 2) {
    return (ulonglong)(uint)param_2[2];
  }
  if (iVar5 == 3) {
    return (ulonglong)(uint)(int)*(double *)(param_2 + 2);
  }
  if (iVar5 != 4) {
    return 0;
  }
  plVar11 = (longlong *)(param_2 + 2);
  lVar10 = *plVar11;
  if (lVar10 == 0) {
    iVar5 = 0;
  }
  else {
    iVar5 = (int)*(undefined8 *)(lVar10 + -8);
  }
  if (iVar5 == 0) {
    return 0;
  }
  if (lVar10 == 0) {
    iVar5 = 0;
  }
  else {
    iVar5 = (int)*(undefined8 *)(lVar10 + -8);
  }
  if (iVar5 == 1) {
    return 0;
  }
  if (lVar10 == 0) {
    iVar5 = 0;
  }
  else {
    iVar5 = (int)*(undefined8 *)(lVar10 + -8);
  }
  if (iVar5 != 0) {
    if (lVar10 == 0) {
      iVar5 = 0;
    }
    else {
      iVar5 = (int)*(undefined8 *)(lVar10 + -8);
    }
    if (0 < iVar5 + -1) {
      if (lVar10 == 0) {
        iVar5 = 0;
      }
      else {
        iVar5 = (int)*(undefined8 *)(lVar10 + -8);
      }
      if (iVar5 == 0) {
        iVar5 = 0;
      }
      else if (lVar10 == 0) {
        iVar5 = -1;
      }
      else {
        iVar5 = (int)*(undefined8 *)(lVar10 + -8) + -1;
      }
      if ((lVar10 == 0) && (iVar5 != 0)) {
        in_stack_ffffffffffffff90 = in_stack_ffffffffffffff90 & 0xffffffff00000000;
        in_stack_ffffffffffffff88 = in_stack_ffffffffffffff88 & 0xffffffffffffff00;
        FUN_144d5d2d0(&UNK_145d92580,&UNK_14592f3f8,0x50,&UNK_14592f390,in_stack_ffffffffffffff88,
                      in_stack_ffffffffffffff90);
      }
      else {
        uVar7 = 0;
        if ((longlong)iVar5 != 0) {
          do {
            if (*(int *)(lVar10 + uVar7 * 4) == 0x2e) goto LAB_144d80b14;
            uVar7 = uVar7 + 1;
          } while (uVar7 < (ulonglong)(longlong)iVar5);
        }
      }
      uVar7 = 0xffffffffffffffff;
LAB_144d80b14:
      if (-1 < (int)uVar7) {
        lVar10 = *plVar11;
        if (lVar10 == 0) {
          iVar5 = 0;
        }
        else {
          iVar5 = (int)*(undefined8 *)(lVar10 + -8);
        }
        if (iVar5 != 0) {
          if (lVar10 == 0) {
            iVar5 = 0;
          }
          else {
            iVar5 = (int)*(undefined8 *)(lVar10 + -8);
          }
          if (0 < iVar5 + -1) {
            if (lVar10 == 0) {
              iVar5 = 0;
            }
            else {
              iVar5 = (int)*(undefined8 *)(lVar10 + -8);
            }
            if (iVar5 == 0) {
              iVar5 = 0;
            }
            else if (lVar10 == 0) {
              iVar5 = -1;
            }
            else {
              iVar5 = (int)*(undefined8 *)(lVar10 + -8) + -1;
            }
            uVar8 = (ulonglong)iVar5;
            if ((lVar10 == 0) && (uVar8 != 0)) {
              in_stack_ffffffffffffff90 = in_stack_ffffffffffffff90 & 0xffffffff00000000;
              FUN_144d5d2d0(&UNK_145d92580,&UNK_14592f3f8,0x50,&UNK_14592f390,
                            in_stack_ffffffffffffff88 & 0xffffffffffffff00,in_stack_ffffffffffffff90
                           );
              uVar7 = 0xffffffffffffffff;
            }
            else {
              uVar7 = 0;
              if (uVar8 != 0) {
                do {
                  if (*(int *)(lVar10 + uVar7 * 4) == 0x2e) goto LAB_144d80bf1;
                  uVar7 = uVar7 + 1;
                } while (uVar7 < uVar8);
              }
              uVar7 = 0xffffffffffffffff;
            }
            goto LAB_144d80bf1;
          }
        }
        uVar7 = 0xffffffff;
        goto LAB_144d80bf1;
      }
    }
  }
  lVar10 = *plVar11;
  if (lVar10 == 0) {
    iVar5 = 0;
  }
  else {
    iVar5 = (int)*(undefined8 *)(lVar10 + -8);
  }
  if (iVar5 == 0) {
    uVar7 = 0;
  }
  else if (lVar10 == 0) {
    uVar7 = 0xffffffff;
  }
  else {
    uVar7 = (ulonglong)((int)*(undefined8 *)(lVar10 + -8) - 1);
  }
LAB_144d80bf1:
  uVar8 = 0;
  bVar15 = 0;
  iVar5 = 0;
  bVar17 = true;
  if (0 < (int)uVar7) {
    do {
      lVar10 = *plVar11;
      if (lVar10 == 0) {
        lVar9 = 0;
      }
      else {
        lVar9 = *(longlong *)(lVar10 + -8);
      }
      lVar14 = (longlong)iVar5;
      if (lVar14 != lVar9) {
        if (iVar5 < 0) {
          if (lVar10 != 0) {
LAB_144d80c62:
            uVar6 = *(undefined8 *)(lVar10 + -8);
            goto LAB_144d80c66;
          }
        }
        else if (lVar10 != 0) {
          if (*(longlong *)(lVar10 + -8) <= lVar14) goto LAB_144d80c62;
          lVar10 = *plVar11;
          puVar12 = (uint *)(lVar10 + lVar14 * 4);
          goto LAB_144d80cc6;
        }
        uVar6 = 0;
LAB_144d80c66:
        FUN_144d5d680(&UNK_14592f428,&UNK_14592f0b8,0xd0,lVar14,uVar6,&UNK_14592f1f8,&UNK_14592f1f0,
                      &UNK_14592c57b,in_stack_ffffffffffffffa8 & 0xffffffffffffff00,1);
        FUN_144d5cf00();
        pcVar3 = (code *)swi(3);
        uVar7 = (*pcVar3)();
        return uVar7;
      }
      puVar12 = (uint *)&UNK_14592c4e8;
LAB_144d80cc6:
      uVar2 = *puVar12;
      if (uVar2 - 0x30 < 10) {
        if (0x12 < bVar15) {
          if (0xccccccccccccccc < uVar8) {
LAB_144d80d64:
            lStackX_20 = 0;
            if ((lVar10 == 0) || (lVar9 = *(longlong *)(lVar10 + -0x18), lVar9 == 0))
            goto LAB_144d80da3;
            goto LAB_144d80d80;
          }
          if (uVar8 == 0xccccccccccccccc) {
            if (bVar17) {
              bVar16 = uVar2 < 0x37;
              bVar18 = uVar2 == 0x37;
            }
            else {
              bVar16 = uVar2 < 0x38;
              bVar18 = uVar2 == 0x38;
            }
            if (!bVar16 && !bVar18) goto LAB_144d80d64;
          }
        }
        bVar15 = bVar15 + 1;
        uVar8 = (ulonglong)(uVar2 - 0x30) + uVar8 * 10;
      }
      else if ((uVar8 == 0) && (uVar2 == 0x2d)) {
        bVar17 = !bVar17;
      }
      iVar5 = iVar5 + 1;
    } while (iVar5 < (int)uVar7);
    if (!bVar17) {
      uVar8 = -uVar8;
    }
  }
  return uVar8;
  while (lVar9 != 0) {
LAB_144d80d80:
    lVar14 = lVar9 + 1;
    LOCK();
    lVar1 = *(longlong *)(lVar10 + -0x18);
    bVar16 = lVar9 == lVar1;
    if (bVar16) {
      *(longlong *)(lVar10 + -0x18) = lVar14;
    }
    else {
      lVar9 = lVar1;
    }
    UNLOCK();
    if (bVar16) {
      if (lVar14 != 0) {
        lStackX_20 = *plVar11;
      }
      break;
    }
  }
LAB_144d80da3:
  lStackX_18 = 0;
  FUN_14002e410(&lStackX_18,&UNK_148843f20);
  FUN_144d63520(&lStackX_18,&lStackX_20);
  lVar10 = 0;
  if (lStackX_18 != 0) {
    lVar10 = *(longlong *)(lStackX_18 + -0x18);
    do {
      if (lVar10 == 0) goto LAB_144d80e05;
      lVar9 = lVar10 + 1;
      LOCK();
      lVar14 = *(longlong *)(lStackX_18 + -0x18);
      bVar16 = lVar10 == lVar14;
      if (bVar16) {
        *(longlong *)(lStackX_18 + -0x18) = lVar9;
      }
      else {
        lVar10 = lVar14;
      }
      UNLOCK();
    } while (!bVar16);
    if (lVar9 == 0) {
LAB_144d80e05:
      lVar10 = 0;
    }
    else {
      lVar10 = lStackX_18;
    }
  }
  FUN_14002e410(auStack_44 + 0x4c,&UNK_148843f38);
  uStackX_10 = 0;
  if (lVar10 != 0) {
    lVar9 = *(longlong *)(lVar10 + -0x18);
    do {
      if (lVar9 == 0) goto LAB_144d80e45;
      lVar14 = lVar9 + 1;
      LOCK();
      lVar1 = *(longlong *)(lVar10 + -0x18);
      bVar16 = lVar9 == lVar1;
      if (bVar16) {
        *(longlong *)(lVar10 + -0x18) = lVar14;
      }
      else {
        lVar9 = lVar1;
      }
      UNLOCK();
    } while (!bVar16);
    if (lVar14 == 0) {
LAB_144d80e45:
      uStackX_10 = 0;
    }
    else {
      uStackX_10 = lVar10;
    }
  }
  puVar13 = &UNK_148843f80;
  if (bVar17) {
    puVar13 = &UNK_148843f70;
  }
  FUN_14002e410(&uStackX_10,puVar13);
  uVar8 = (ulonglong)uVar19 << 0x20;
  uVar7 = in_stack_ffffffffffffff90 & 0xffffffffffffff00;
  FUN_144d5d230(&UNK_148844780,&UNK_1488438f8,0x8ec,&UNK_148844710,&uStackX_10,uVar7,uVar8);
  if (uStackX_10 != 0) {
    LOCK();
    plVar11 = (longlong *)(uStackX_10 + -0x18);
    lVar9 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar9 == 1) {
      lVar9 = uStackX_10 + -0x18;
      uStackX_10 = 0;
      FUN_144d5e390(lVar9,0);
      if (uStackX_10 != 0) {
        uVar8 = uVar8 & 0xffffffff00000000;
        uVar7 = uVar7 & 0xffffffffffffff00;
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,uVar7,uVar8)
        ;
      }
    }
    else {
      uStackX_10 = 0;
    }
  }
  if (lVar10 != 0) {
    LOCK();
    plVar11 = (longlong *)(lVar10 + -0x18);
    lVar9 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar9 == 1) {
      FUN_144d5e390(lVar10 + -0x18,0);
    }
  }
  if (lStackX_18 != 0) {
    LOCK();
    plVar11 = (longlong *)(lStackX_18 + -0x18);
    lVar10 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar10 == 1) {
      lVar10 = lStackX_18 + -0x18;
      lStackX_18 = 0;
      FUN_144d5e390(lVar10,0);
      if (lStackX_18 != 0) {
        FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                      uVar7 & 0xffffffffffffff00,uVar8 & 0xffffffff00000000);
      }
    }
    else {
      lStackX_18 = 0;
    }
  }
  if (lStackX_20 != 0) {
    plVar11 = (longlong *)(lStackX_20 + -0x18);
    LOCK();
    lVar10 = *plVar11;
    *plVar11 = *plVar11 + -1;
    UNLOCK();
    if (lVar10 == 1) {
      FUN_144d5e390(plVar11,0);
    }
  }
  return 0x8000000000000000 - (ulonglong)bVar17;
}


