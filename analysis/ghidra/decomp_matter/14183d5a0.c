
undefined4 *
FUN_14183d5a0(longlong param_1,undefined4 *param_2,longlong param_3,undefined8 param_4,int param_5,
             undefined4 *param_6)

{
  longlong *plVar1;
  code *pcVar2;
  bool bVar3;
  bool bVar4;
  ulonglong *puVar5;
  undefined8 uVar6;
  int iVar7;
  longlong lVar8;
  ulonglong auStackX_18 [2];
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  bVar4 = false;
  auStackX_18[0] = auStackX_18[0] & 0xffffffff00000000;
  if (((param_3 != 0) && (*(longlong *)(param_3 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_3 + 8) + 0x2e) != '\0')) {
    puVar5 = (ulonglong *)FUN_144ddb150(param_3);
    FUN_144d866f0(auStackX_18,param_1 + 0x18);
    bVar4 = true;
    if (*puVar5 == auStackX_18[0]) {
      bVar3 = true;
      goto code_r0x00014183d616;
    }
  }
  bVar3 = false;
code_r0x00014183d616:
  if ((bVar4) && (auStackX_18[0] != 0)) {
    FUN_144d88270(auStackX_18);
  }
  if (bVar3) {
    uVar6 = FUN_1450ecbc0(param_1,auStack_30);
    auStackX_18[0] = 0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(auStackX_18,&puStack_28);
    uVar6 = FUN_14009abb0(auStack_38,auStackX_18,uVar6);
    FUN_144d5d230(&UNK_14619ddb0,&UNK_145957d20,0x50,&UNK_145958300,uVar6,0,0);
    FUN_14002df10(auStack_38);
    if (auStackX_18[0] != 0) {
      LOCK();
      plVar1 = (longlong *)(auStackX_18[0] - 0x18);
      lVar8 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar8 == 1) {
        lVar8 = auStackX_18[0] - 0x18;
        auStackX_18[0] = 0;
        FUN_144d5e390(lVar8,0);
        if (auStackX_18[0] != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
        }
      }
    }
  }
  else {
    pcVar2 = *(code **)(param_1 + 0x58);
    if (param_5 == 0) {
      if (*(longlong *)(param_1 + 0x28) == 0) {
        iVar7 = 0;
      }
      else {
        iVar7 = (int)*(undefined8 *)(*(longlong *)(param_1 + 0x28) + -8);
      }
      if (iVar7 < 0) {
        *param_6 = 4;
        param_6[2] = 0;
      }
      else {
        *param_6 = 0;
        (*pcVar2)(param_3);
      }
    }
    else {
      *param_6 = 3;
      param_6[2] = 0;
    }
  }
  *param_2 = 0;
  *(undefined8 *)(param_2 + 2) = 0;
  *(undefined8 *)(param_2 + 4) = 0;
  return param_2;
}


