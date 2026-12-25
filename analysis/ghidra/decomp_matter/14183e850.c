
undefined4 *
FUN_14183e850(longlong param_1,undefined4 *param_2,longlong param_3,longlong *param_4,uint param_5,
             undefined8 *param_6)

{
  longlong *plVar1;
  code *pcVar2;
  bool bVar3;
  bool bVar4;
  char cVar5;
  int iVar6;
  ulonglong *puVar7;
  undefined8 uVar8;
  undefined4 *puVar9;
  longlong lVar10;
  longlong lVar11;
  ulonglong auStackX_18 [2];
  ulonglong in_stack_ffffffffffffff90;
  undefined8 in_stack_ffffffffffffff98;
  uint uVar13;
  ulonglong uVar12;
  undefined1 auStack_48 [8];
  undefined1 auStack_40 [8];
  undefined *puStack_38;
  undefined8 uStack_30;
  
  uVar13 = (uint)((ulonglong)in_stack_ffffffffffffff98 >> 0x20);
  bVar4 = false;
  auStackX_18[0] = auStackX_18[0] & 0xffffffff00000000;
  if (((param_3 == 0) || (*(longlong *)(param_3 + 8) == 0)) ||
     (*(char *)(*(longlong *)(param_3 + 8) + 0x2e) == '\0')) {
code_r0x00014183e8c9:
    bVar3 = false;
  }
  else {
    puVar7 = (ulonglong *)FUN_144ddb150(param_3);
    FUN_144d866f0(auStackX_18,param_1 + 0x18);
    bVar4 = true;
    if (*puVar7 != auStackX_18[0]) goto code_r0x00014183e8c9;
    bVar3 = true;
  }
  if ((bVar4) && (auStackX_18[0] != 0)) {
    FUN_144d88270(auStackX_18);
  }
  if (bVar3) {
    uVar8 = FUN_1450ecbc0(param_1,auStack_40);
    auStackX_18[0] = 0;
    uStack_30 = 0x35;
    puStack_38 = &UNK_145957c68;
    FUN_144d66330(auStackX_18,&puStack_38);
    uVar8 = FUN_14009abb0(auStack_48,auStackX_18,uVar8);
    uVar12 = (ulonglong)uVar13 << 0x20;
    in_stack_ffffffffffffff90 = in_stack_ffffffffffffff90 & 0xffffffffffffff00;
    FUN_144d5d230(&UNK_14619da18,&UNK_145957d20,0x50,&UNK_145958300,uVar8,in_stack_ffffffffffffff90,
                  uVar12);
    FUN_14002df10(auStack_48);
    if (auStackX_18[0] != 0) {
      LOCK();
      plVar1 = (longlong *)(auStackX_18[0] - 0x18);
      lVar10 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar10 == 1) {
        lVar10 = auStackX_18[0] - 0x18;
        auStackX_18[0] = 0;
        FUN_144d5e390(lVar10,0);
        if (auStackX_18[0] != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,
                        in_stack_ffffffffffffff90 & 0xffffffffffffff00,uVar12 & 0xffffffff00000000);
        }
      }
    }
    goto FUN_14183eb56;
  }
  pcVar2 = *(code **)(param_1 + 0x58);
  if (1 < param_5) {
    *(undefined4 *)param_6 = 3;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_14183eb56;
  }
  lVar10 = *(longlong *)(param_1 + 0x28);
  iVar6 = 0;
  if (lVar10 != 0) {
    iVar6 = (int)*(undefined8 *)(lVar10 + -8);
  }
  if (iVar6 < (int)(1 - param_5)) {
    *(undefined4 *)param_6 = 4;
    *(undefined4 *)(param_6 + 1) = 1;
    goto FUN_14183eb56;
  }
  if (0 < (int)param_5) {
    puVar9 = (undefined4 *)*param_4;
LAB_14183eb03:
    *(undefined4 *)param_6 = 0;
    cVar5 = func_0x000144db8840(*puVar9,0x1e);
    if (cVar5 == '\0') {
      *param_6 = 2;
      *(undefined4 *)(param_6 + 1) = 0x1e;
    }
    FUN_144db5cf0(puVar9,&puStack_38);
    (*pcVar2)(param_3,&puStack_38);
    FUN_14002db00(&uStack_30);
FUN_14183eb56:
    *param_2 = 0;
    *(undefined8 *)(param_2 + 2) = 0;
    *(undefined8 *)(param_2 + 4) = 0;
    return param_2;
  }
  lVar11 = (longlong)(iVar6 + -1);
  if (iVar6 + -1 < 0) {
LAB_14183ea94:
    if (lVar10 != 0) {
      uVar8 = *(undefined8 *)(lVar10 + -8);
      goto LAB_14183eaa2;
    }
  }
  else if (lVar10 != 0) {
    if (lVar11 < *(longlong *)(lVar10 + -8)) {
      puVar9 = (undefined4 *)(*(longlong *)(param_1 + 0x28) + lVar11 * 0x18);
      goto LAB_14183eb03;
    }
    goto LAB_14183ea94;
  }
  uVar8 = 0;
LAB_14183eaa2:
  FUN_144d5d680(&UNK_145936760,&UNK_14592f0b8,0xd0,lVar11,uVar8,&UNK_14592f1f8,&UNK_14592f1f0,
                &UNK_14592c57b,0,1);
  FUN_144d5cf00();
  pcVar2 = (code *)swi(3);
  puVar9 = (undefined4 *)(*pcVar2)();
  return puVar9;
}


