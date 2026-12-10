
void FUN_141849120(longlong param_1,longlong param_2,longlong *param_3)

{
  longlong lVar1;
  code *pcVar2;
  bool bVar3;
  bool bVar4;
  char cVar5;
  ulonglong *puVar6;
  undefined8 uVar7;
  longlong *plVar8;
  longlong *plStackX_10;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  bVar4 = false;
  plStackX_10 = (longlong *)((ulonglong)plStackX_10 & 0xffffffff00000000);
  if (((param_2 == 0) || (*(longlong *)(param_2 + 8) == 0)) ||
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) == '\0')) {
code_r0x000141849194:
    bVar3 = false;
  }
  else {
    puVar6 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&plStackX_10,param_1 + 0x18);
    bVar4 = true;
    if ((longlong *)*puVar6 != plStackX_10) goto code_r0x000141849194;
    bVar3 = true;
  }
  if ((bVar4) && (plStackX_10 != (longlong *)0x0)) {
    FUN_144d88270(&plStackX_10);
  }
  if (bVar3) {
    uVar7 = FUN_1450ecbc0(param_1,auStack_30);
    plStackX_10 = (longlong *)0x0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&plStackX_10,&puStack_28);
    uVar7 = FUN_14009abb0(auStack_38,&plStackX_10,uVar7);
    FUN_144d5d230(&UNK_14619d840,&UNK_145957d20,0x67,&UNK_145957ca0,uVar7,0,0);
    FUN_14002df10(auStack_38);
    if (plStackX_10 == (longlong *)0x0) {
      return;
    }
    LOCK();
    plVar8 = plStackX_10 + -3;
    lVar1 = *plVar8;
    *plVar8 = *plVar8 + -1;
    UNLOCK();
    if (lVar1 != 1) {
      return;
    }
    plVar8 = plStackX_10 + -3;
    plStackX_10 = (longlong *)0x0;
    FUN_144d5e390(plVar8,0);
    if (plStackX_10 == (longlong *)0x0) {
      return;
    }
    FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
    return;
  }
  pcVar2 = *(code **)(param_1 + 0x58);
  lVar1 = param_3[1];
  if ((longlong *)*param_3 != (longlong *)0x0) {
    plVar8 = *(longlong **)*param_3;
    plStackX_10 = (longlong *)0x0;
    if ((plVar8 == (longlong *)0x0) ||
       (plStackX_10 = plVar8, cVar5 = FUN_144de8880(), cVar5 != '\0')) goto code_r0x000141849307;
  }
  plStackX_10 = (longlong *)0x0;
code_r0x000141849307:
  (*pcVar2)(param_2,&plStackX_10,lVar1);
  if ((((plStackX_10 != (longlong *)0x0) &&
       (cVar5 = FUN_144de8da0(), plVar8 = plStackX_10, cVar5 != '\0')) &&
      (plStackX_10 != (longlong *)0x0)) && (cVar5 = FUN_144dde600(plStackX_10), cVar5 != '\0')) {
    (**(code **)(*plVar8 + 0x148))(plVar8,0);
    FUN_144d5e390(plVar8,0);
  }
  return;
}


