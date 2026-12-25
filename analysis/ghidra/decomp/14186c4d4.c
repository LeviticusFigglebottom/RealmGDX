
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 FUN_14186c4d4(void)

{
  longlong *plVar1;
  float fVar2;
  longlong lVar3;
  undefined8 uVar4;
  undefined4 uVar5;
  int iVar6;
  int iVar7;
  longlong unaff_RBP;
  int iVar8;
  ulonglong uVar9;
  int iVar10;
  int *unaff_RDI;
  ulonglong unaff_R12;
  int *unaff_R13;
  int unaff_R14D;
  int *unaff_R15;
  float fVar11;
  undefined4 uVar12;
  
  uVar5 = _DAT_145937014;
  do {
    uVar9 = unaff_R12 & 0xffffffff;
    if (0 < *unaff_R15) {
      lVar3 = *(longlong *)(unaff_RBP + -0x49);
      do {
        iVar8 = (int)uVar9;
        iVar7 = *unaff_RDI + iVar8;
        iVar10 = unaff_RDI[1] + unaff_R14D;
        iVar6 = FUN_141871ae0(*(undefined8 *)(unaff_RBP + 0x57),iVar7,iVar10);
        uVar12 = 0;
        fVar11 = (float)(iVar6 + 1);
        if ((((*(longlong *)(unaff_RBP + -0x41) <= *(longlong *)(unaff_RBP + 0x6f)) && (-1 < iVar7))
            && (-1 < iVar10)) &&
           (((iVar7 < *unaff_R13 && (iVar10 < unaff_R13[1])) &&
            ((fVar2 = *(float *)(*(longlong *)(unaff_RBP + -0x39) +
                                (longlong)(*unaff_R13 * iVar10 + iVar7) * 4), 0.0 <= fVar2 &&
             (fVar11 < fVar2)))))) {
          uVar12 = uVar5;
          fVar11 = fVar2;
        }
        unaff_RDI = *(int **)(unaff_RBP + 0x67);
        *(float *)(lVar3 + (longlong)((unaff_R14D * *unaff_R15 + iVar8) * 2) * 4) = fVar11;
        uVar9 = (ulonglong)(iVar8 + 1U);
        *(undefined4 *)(lVar3 + 4 + (longlong)((unaff_R14D * *unaff_R15 + iVar8) * 2) * 4) = uVar12;
      } while ((int)(iVar8 + 1U) < *unaff_R15);
      unaff_R12 = 0;
    }
    unaff_R14D = unaff_R14D + 1;
    unaff_RDI = *(int **)(unaff_RBP + 0x67);
  } while (unaff_R14D < unaff_R15[1]);
  uVar4 = *(undefined8 *)(unaff_RBP + 0x5f);
  FUN_144f59990(uVar4,*unaff_R15,unaff_R15[1],0,9);
  if (*(longlong *)(unaff_RBP + -0x29) != 0) {
    LOCK();
    plVar1 = (longlong *)(*(longlong *)(unaff_RBP + -0x29) + -0x18);
    lVar3 = *plVar1;
    *plVar1 = *plVar1 + -1;
    UNLOCK();
    if (lVar3 == 1) {
      lVar3 = *(longlong *)(unaff_RBP + -0x29);
      *(ulonglong *)(unaff_RBP + -0x29) = unaff_R12;
      FUN_144d5e390(lVar3 + -0x18,0);
      if (*(longlong *)(unaff_RBP + -0x29) != 0) {
        FUN_144d5cf20(&UNK_14592f5a0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530);
      }
    }
  }
  return uVar4;
}


