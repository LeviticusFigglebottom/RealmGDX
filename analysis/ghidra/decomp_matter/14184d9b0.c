
longlong FUN_14184d9b0(longlong param_1,longlong param_2)

{
  char cVar1;
  longlong lVar2;
  int iVar3;
  undefined8 *puVar4;
  undefined8 uVar5;
  char *pcVar6;
  ulonglong uVar7;
  ulonglong uVar8;
  longlong lVar9;
  longlong *plVar10;
  longlong lVar11;
  ulonglong uVar12;
  longlong lVar13;
  int iVar14;
  
  if (*(char *)(param_1 + 0xd3b8) != '\0') {
    FUN_144dc2fb0(param_1 + 0xd3a0);
    *(undefined1 *)(param_1 + 0xd3b8) = 0;
  }
  *(undefined8 *)(param_2 + 8) = 0;
  if (*(longlong *)(param_1 + 0xd340) == 0) {
    return param_2;
  }
  iVar14 = 0;
  if (0 < *(int *)(param_1 + 0xd32c) * *(int *)(param_1 + 0xd330)) {
    do {
      pcVar6 = (char *)((longlong)iVar14 + *(longlong *)(param_1 + 0xd340));
      LOCK();
      cVar1 = *pcVar6;
      *pcVar6 = '\0';
      UNLOCK();
      if (cVar1 == '\0') goto LAB_14184dc21;
      lVar2 = *(longlong *)(param_2 + 8);
      if (lVar2 == 0) {
        lVar11 = 0;
        uVar12 = 1;
        uVar7 = 0;
LAB_14184da6e:
        uVar8 = uVar7 + (uVar7 + 1 >> 1);
        if (uVar8 < 2) {
          uVar8 = 2;
        }
        uVar7 = uVar12;
        if (uVar12 < uVar8) {
          uVar7 = uVar8;
        }
        if (lVar2 != 0) goto LAB_14184daa8;
        iVar3 = FUN_14004a240(param_2 + 8,uVar7);
        if (iVar3 != 0) goto LAB_14184dc21;
LAB_14184dbf0:
        lVar2 = *(longlong *)(param_2 + 8);
        lVar11 = 0;
        if (lVar2 != 0) {
          lVar11 = *(longlong *)(lVar2 + -8);
        }
        *(int *)(lVar2 + lVar11 * 4) = iVar14;
        lVar11 = 0;
        lVar2 = *(longlong *)(param_2 + 8);
        if (lVar2 != 0) {
          lVar11 = *(longlong *)(lVar2 + -8);
        }
        *(longlong *)(lVar2 + -8) = lVar11 + 1;
      }
      else {
        lVar11 = *(longlong *)(lVar2 + -8);
        uVar7 = *(ulonglong *)(lVar2 + -0x10);
        uVar12 = lVar11 + 1;
        if (uVar7 < uVar12) goto LAB_14184da6e;
LAB_14184daa8:
        if (*(longlong *)(lVar2 + -0x18) == 1) {
          if (*(longlong *)(param_2 + 8) == 0) {
            uVar12 = 0;
          }
          else {
            uVar12 = *(ulonglong *)(*(longlong *)(param_2 + 8) + -0x10);
          }
          if ((uVar7 <= uVar12) || (iVar3 = FUN_140055230(param_2 + 8,uVar7), iVar3 == 0)) {
            lVar2 = *(longlong *)(param_2 + 8);
            lVar9 = 0;
            if (lVar2 != 0) {
              lVar9 = *(longlong *)(lVar2 + -8);
            }
            if (lVar11 != lVar9) {
              lVar9 = 0;
              if (lVar2 != 0) {
                lVar9 = *(longlong *)(lVar2 + -8);
              }
              lVar2 = lVar2 + lVar11 * 4;
              FUN_1458e0bf0(lVar2 + 4,lVar2,(lVar9 - lVar11) * 4);
            }
            goto LAB_14184dbf0;
          }
        }
        else {
          puVar4 = (undefined8 *)FUN_144d5e2b0(uVar7 * 4 + 0x18,0);
          if (puVar4 != (undefined8 *)0x0) {
            *puVar4 = 1;
            puVar4[2] = 0;
            puVar4[1] = uVar7;
            lVar2 = lVar11 * 4;
            FUN_1458e0bf0(puVar4 + 3,*(undefined8 *)(param_2 + 8),lVar2);
            lVar9 = *(longlong *)(param_2 + 8);
            lVar13 = 0;
            if (lVar9 != 0) {
              lVar13 = *(longlong *)(lVar9 + -8);
            }
            FUN_1458e0bf0((longlong)puVar4 + lVar2 + 0x1c,lVar9 + lVar2,(lVar13 - lVar11) * 4);
            if (*(longlong *)(param_2 + 8) == 0) {
              uVar5 = 0;
            }
            else {
              uVar5 = *(undefined8 *)(*(longlong *)(param_2 + 8) + -8);
            }
            puVar4[2] = uVar5;
            lVar2 = *(longlong *)(param_2 + 8);
            *(undefined8 **)(param_2 + 8) = puVar4 + 3;
            if (lVar2 != 0) {
              plVar10 = (longlong *)(lVar2 + -0x18);
              LOCK();
              lVar2 = *plVar10;
              *plVar10 = *plVar10 + -1;
              UNLOCK();
              if (lVar2 == 1) {
                FUN_144d5e390(plVar10,0);
              }
            }
            goto LAB_14184dbf0;
          }
          FUN_144d5d2d0(&UNK_145936d18,&UNK_14592f0b8,0x1e0,&UNK_14592fc40,0,0);
        }
      }
LAB_14184dc21:
      iVar14 = iVar14 + 1;
    } while (iVar14 < *(int *)(param_1 + 0xd330) * *(int *)(param_1 + 0xd32c));
  }
  return param_2;
}


