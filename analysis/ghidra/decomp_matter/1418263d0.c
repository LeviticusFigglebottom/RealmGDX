
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_1418263d0(longlong param_1,longlong *param_2,char param_3)

{
  longlong lVar1;
  char cVar2;
  int iVar3;
  longlong lVar4;
  longlong *plVar5;
  undefined8 uVar6;
  undefined8 *puVar7;
  undefined4 *puVar8;
  longlong lVar9;
  uint uVar10;
  int *piVar11;
  longlong unaff_GS_OFFSET;
  longlong alStackX_18 [2];
  uint uStack_38;
  uint uStack_34;
  int *piStack_30;
  
  if (param_3 == '\0') {
    piStack_30 = (int *)&UNK_1418263ea;
    lVar4 = FUN_140033490();
    piStack_30 = (int *)&UNK_1418263f9;
    FUN_144dd05f0(param_1,param_2,lVar4 + 0x18);
    piStack_30 = (int *)&UNK_1418263fe;
    lVar4 = FUN_1418267d0();
  }
  else {
    piStack_30 = (int *)&UNK_141826405;
    lVar4 = FUN_1418267d0();
    piStack_30 = (int *)&UNK_141826414;
    FUN_144dd05f0(param_1,param_2,lVar4 + 0x18);
    piStack_30 = (int *)&UNK_141826419;
    lVar4 = FUN_140033490();
  }
  plVar5 = (longlong *)(lVar4 + 0x18);
  alStackX_18[0] = 0;
  lVar4 = 0x149551cc8;
  if (*plVar5 != 0) {
    lVar4 = *plVar5 + 8;
  }
  uVar6 = FUN_14009c250(&uStack_38,0,lVar4,0,lVar4,0x80,alStackX_18);
  FUN_1402054e0(param_2,uVar6);
  FUN_14009d2c0(&uStack_38);
  if (alStackX_18[0] != 0) {
    FUN_144d88270(alStackX_18);
  }
  alStackX_18[0] = CONCAT71(alStackX_18[0]._1_7_,1);
  piVar11 = (int *)(*(longlong *)
                     (*(longlong *)(unaff_GS_OFFSET + 0x58) + (ulonglong)__tls_index * 8) + 0x1008);
  uStack_34 = 0;
  iVar3 = *piVar11;
  piStack_30 = piVar11;
  if (iVar3 == 0) {
    uStack_34 = 1;
    *piVar11 = 1;
    func_0x000145892fac(0x1496d6ec0);
  }
  uVar10 = (uint)(iVar3 == 0);
  uStack_38 = 0;
  if ((_DAT_1492cdb68 != 0) && (_DAT_1492cdb8c != 0)) {
    if (*plVar5 == 0) {
      iVar3 = FUN_144d87d00();
    }
    else {
      iVar3 = *(int *)(*plVar5 + 0x14);
    }
    if (iVar3 == 0) {
      iVar3 = 1;
    }
    cVar2 = FUN_14009ed30(&DAT_1492cdb68,plVar5,iVar3,&uStack_38);
    if ((cVar2 != '\0') &&
       (lVar4 = *(longlong *)(_DAT_1492cdb68 + (ulonglong)uStack_38 * 8) + 0x18, lVar4 != 0)) {
      cVar2 = (char)alStackX_18[0];
      do {
        lVar9 = *(longlong *)(*(longlong *)(lVar4 + 0x18) + 0x90);
        lVar1 = lVar9 + (ulonglong)*(uint *)(*(longlong *)(lVar4 + 0x18) + 0x88) * 8;
        uVar10 = uStack_34;
        piVar11 = piStack_30;
        for (; uStack_34 = uVar10, piStack_30 = piVar11, lVar9 != lVar1; lVar9 = lVar9 + 8) {
          if (*param_2 == 0) {
            puVar7 = (undefined8 *)FUN_144d5e2b0(0x18,0);
            if (puVar7 == (undefined8 *)0x0) {
              puVar7 = (undefined8 *)0x0;
            }
            else {
              puVar7[1] = 0;
              *(undefined4 *)(puVar7 + 2) = 0;
            }
            *param_2 = (longlong)puVar7;
            *puVar7 = 0;
            *(undefined8 *)(*param_2 + 8) = 0;
            *(undefined4 *)(*param_2 + 0x10) = 0;
          }
          puVar8 = (undefined4 *)FUN_144d5e2b0(0x48,0);
          if (puVar8 == (undefined4 *)0x0) {
            puVar8 = (undefined4 *)0x0;
          }
          else {
            puVar8[10] = 6;
            *puVar8 = 0;
            *(undefined8 *)(puVar8 + 2) = 0;
            *(undefined8 *)(puVar8 + 4) = 0;
            puVar8[6] = 0;
            *(undefined8 *)(puVar8 + 8) = 0;
            *(undefined8 *)(puVar8 + 0xc) = 0;
            *(undefined8 *)(puVar8 + 0xe) = 0;
            *(undefined8 *)(puVar8 + 0x10) = 0;
          }
          FUN_1401b41a0(puVar8);
          *(undefined8 *)(puVar8 + 0xe) = *(undefined8 *)(*param_2 + 8);
          *(undefined8 *)(puVar8 + 0xc) = 0;
          *(longlong *)(puVar8 + 0x10) = *param_2;
          if (*(longlong *)(*param_2 + 8) != 0) {
            *(undefined4 **)(*(longlong *)(*param_2 + 8) + 0x30) = puVar8;
          }
          *(undefined4 **)(*param_2 + 8) = puVar8;
          if (*(longlong *)*param_2 == 0) {
            *(longlong *)*param_2 = (longlong)puVar8;
          }
          *(int *)(*param_2 + 0x10) = *(int *)(*param_2 + 0x10) + 1;
          if (param_1 != 0) {
            FUN_144de3e90(param_1);
          }
          uVar10 = uStack_34;
          piVar11 = piStack_30;
        }
      } while ((cVar2 == '\0') && (lVar4 = *(longlong *)(lVar4 + 8), lVar4 != 0));
    }
  }
  if (uVar10 == 1) {
    func_0x000145892fbc(0x1496d6ec0);
    *piVar11 = 0;
  }
  return;
}


