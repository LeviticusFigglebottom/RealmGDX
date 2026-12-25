
void FUN_141849380(longlong param_1,longlong param_2,longlong *param_3)

{
  longlong lVar1;
  undefined4 uVar2;
  code *pcVar3;
  bool bVar4;
  bool bVar5;
  char cVar6;
  ulonglong *puVar7;
  undefined8 uVar8;
  longlong *plVar9;
  longlong *plStackX_10;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  bVar5 = false;
  plStackX_10 = (longlong *)((ulonglong)plStackX_10 & 0xffffffff00000000);
  if (((param_2 == 0) || (*(longlong *)(param_2 + 8) == 0)) ||
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) == '\0')) {
code_r0x0001418493f4:
    bVar4 = false;
  }
  else {
    puVar7 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&plStackX_10,param_1 + 0x18);
    bVar5 = true;
    if ((longlong *)*puVar7 != plStackX_10) goto code_r0x0001418493f4;
    bVar4 = true;
  }
  if ((bVar5) && (plStackX_10 != (longlong *)0x0)) {
    FUN_144d88270(&plStackX_10);
  }
  if (bVar4) {
    uVar8 = FUN_1450ecbc0(param_1,auStack_30);
    plStackX_10 = (longlong *)0x0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&plStackX_10,&puStack_28);
    uVar8 = FUN_14009abb0(auStack_38,&plStackX_10,uVar8);
    FUN_144d5d230(&UNK_14619d740,&UNK_145957d20,0x67,&UNK_145957ca0,uVar8,0,0);
    FUN_14002df10(auStack_38);
    if (plStackX_10 == (longlong *)0x0) {
      return;
    }
    LOCK();
    plVar9 = plStackX_10 + -3;
    lVar1 = *plVar9;
    *plVar9 = *plVar9 + -1;
    UNLOCK();
    if (lVar1 != 1) {
      return;
    }
    plVar9 = plStackX_10 + -3;
    plStackX_10 = (longlong *)0x0;
    FUN_144d5e390(plVar9,0);
    if (plStackX_10 == (longlong *)0x0) {
      return;
    }
    FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
    return;
  }
  pcVar3 = *(code **)(param_1 + 0x58);
  uVar2 = *(undefined4 *)param_3[1];
  if ((longlong *)*param_3 != (longlong *)0x0) {
    plVar9 = *(longlong **)*param_3;
    plStackX_10 = (longlong *)0x0;
    if ((plVar9 == (longlong *)0x0) ||
       (plStackX_10 = plVar9, cVar6 = FUN_144de8880(), cVar6 != '\0')) goto code_r0x000141849569;
  }
  plStackX_10 = (longlong *)0x0;
code_r0x000141849569:
  (*pcVar3)(param_2,&plStackX_10,uVar2);
  if ((((plStackX_10 != (longlong *)0x0) &&
       (cVar6 = FUN_144de8da0(), plVar9 = plStackX_10, cVar6 != '\0')) &&
      (plStackX_10 != (longlong *)0x0)) && (cVar6 = FUN_144dde600(plStackX_10), cVar6 != '\0')) {
    (**(code **)(*plVar9 + 0x148))(plVar9,0);
    FUN_144d5e390(plVar9,0);
  }
  return;
}


