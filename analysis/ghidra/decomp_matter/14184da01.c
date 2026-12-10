
void FUN_14184da01(void)

{
  char cVar1;
  longlong lVar2;
  longlong lVar3;
  int in_EAX;
  int iVar4;
  undefined8 *puVar5;
  char *pcVar6;
  ulonglong uVar7;
  ulonglong uVar8;
  longlong *plVar9;
  ulonglong uVar10;
  ulonglong uVar11;
  ulonglong unaff_R12;
  longlong unaff_R13;
  longlong unaff_R14;
  int iVar12;
  
  uVar11 = unaff_R12 & 0xffffffff;
  if (0 < in_EAX) {
    do {
      iVar12 = (int)uVar11;
      pcVar6 = (char *)((longlong)iVar12 + *(longlong *)(unaff_R14 + 0xd340));
      LOCK();
      cVar1 = *pcVar6;
      *pcVar6 = (char)unaff_R12;
      UNLOCK();
      if (cVar1 == '\0') goto LAB_14184dc21;
      lVar2 = *(longlong *)(unaff_R13 + 8);
      if (lVar2 == 0) {
        uVar11 = 1;
        uVar7 = unaff_R12;
        uVar10 = unaff_R12;
LAB_14184da6e:
        uVar8 = uVar7 + (uVar7 + 1 >> 1);
        if (uVar8 < 2) {
          uVar8 = 2;
        }
        uVar7 = uVar11;
        if (uVar11 < uVar8) {
          uVar7 = uVar8;
        }
        if (lVar2 != 0) goto LAB_14184daa8;
        iVar4 = FUN_14004a240(unaff_R13 + 8,uVar7);
        if (iVar4 != 0) goto LAB_14184dc21;
LAB_14184dbf0:
        lVar2 = *(longlong *)(unaff_R13 + 8);
        uVar11 = unaff_R12;
        if (lVar2 != 0) {
          uVar11 = *(ulonglong *)(lVar2 + -8);
        }
        *(int *)(lVar2 + uVar11 * 4) = iVar12;
        lVar2 = *(longlong *)(unaff_R13 + 8);
        uVar11 = unaff_R12;
        if (lVar2 != 0) {
          uVar11 = *(ulonglong *)(lVar2 + -8);
        }
        *(ulonglong *)(lVar2 + -8) = uVar11 + 1;
      }
      else {
        uVar10 = *(ulonglong *)(lVar2 + -8);
        uVar7 = *(ulonglong *)(lVar2 + -0x10);
        uVar11 = uVar10 + 1;
        if (uVar7 < uVar11) goto LAB_14184da6e;
LAB_14184daa8:
        if (*(longlong *)(lVar2 + -0x18) == 1) {
          if (*(longlong *)(unaff_R13 + 8) == 0) {
            uVar11 = unaff_R12;
          }
          else {
            uVar11 = *(ulonglong *)(*(longlong *)(unaff_R13 + 8) + -0x10);
          }
          if ((uVar7 <= uVar11) || (iVar4 = FUN_140055230(unaff_R13 + 8,uVar7), iVar4 == 0)) {
            lVar2 = *(longlong *)(unaff_R13 + 8);
            uVar11 = unaff_R12;
            if (lVar2 != 0) {
              uVar11 = *(ulonglong *)(lVar2 + -8);
            }
            if (uVar10 != uVar11) {
              uVar11 = unaff_R12;
              if (lVar2 != 0) {
                uVar11 = *(ulonglong *)(lVar2 + -8);
              }
              lVar2 = lVar2 + uVar10 * 4;
              FUN_1458e0bf0(lVar2 + 4,lVar2,(uVar11 - uVar10) * 4);
            }
            goto LAB_14184dbf0;
          }
        }
        else {
          puVar5 = (undefined8 *)FUN_144d5e2b0(uVar7 * 4 + 0x18,0);
          if (puVar5 != (undefined8 *)0x0) {
            *puVar5 = 1;
            puVar5[2] = unaff_R12;
            puVar5[1] = uVar7;
            lVar2 = uVar10 * 4;
            FUN_1458e0bf0(puVar5 + 3,*(undefined8 *)(unaff_R13 + 8),lVar2);
            lVar3 = *(longlong *)(unaff_R13 + 8);
            uVar11 = unaff_R12;
            if (lVar3 != 0) {
              uVar11 = *(ulonglong *)(lVar3 + -8);
            }
            FUN_1458e0bf0((longlong)puVar5 + lVar2 + 0x1c,lVar3 + lVar2,(uVar11 - uVar10) * 4);
            if (*(longlong *)(unaff_R13 + 8) == 0) {
              uVar11 = unaff_R12;
            }
            else {
              uVar11 = *(ulonglong *)(*(longlong *)(unaff_R13 + 8) + -8);
            }
            puVar5[2] = uVar11;
            lVar2 = *(longlong *)(unaff_R13 + 8);
            *(undefined8 **)(unaff_R13 + 8) = puVar5 + 3;
            if (lVar2 != 0) {
              plVar9 = (longlong *)(lVar2 + -0x18);
              LOCK();
              lVar2 = *plVar9;
              *plVar9 = *plVar9 + -1;
              UNLOCK();
              if (lVar2 == 1) {
                FUN_144d5e390(plVar9,0);
              }
            }
            goto LAB_14184dbf0;
          }
          FUN_144d5d2d0(&UNK_145936d18,&UNK_14592f0b8,0x1e0,&UNK_14592fc40);
        }
      }
LAB_14184dc21:
      uVar11 = (ulonglong)(iVar12 + 1U);
    } while ((int)(iVar12 + 1U) < *(int *)(unaff_R14 + 0xd330) * *(int *)(unaff_R14 + 0xd32c));
  }
  return;
}


