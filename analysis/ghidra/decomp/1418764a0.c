
void FUN_1418764a0(longlong param_1,longlong param_2,longlong *param_3,longlong param_4)

{
  longlong *plVar1;
  bool bVar2;
  bool bVar3;
  int iVar4;
  ulonglong *puVar5;
  undefined8 uVar6;
  longlong lVar7;
  ulonglong uStackX_10;
  undefined1 auStack_38 [8];
  undefined1 auStack_30 [8];
  undefined *puStack_28;
  undefined8 uStack_20;
  
  bVar3 = false;
  uStackX_10 = uStackX_10 & 0xffffffff00000000;
  if (((param_2 != 0) && (*(longlong *)(param_2 + 8) != 0)) &&
     (*(char *)(*(longlong *)(param_2 + 8) + 0x2e) != '\0')) {
    puVar5 = (ulonglong *)FUN_144ddb150(param_2);
    FUN_144d866f0(&uStackX_10,param_1 + 0x18);
    bVar3 = true;
    if (*puVar5 == uStackX_10) {
      bVar2 = true;
      goto code_r0x000141876521;
    }
  }
  bVar2 = false;
code_r0x000141876521:
  if ((bVar3) && (uStackX_10 != 0)) {
    FUN_144d88270(&uStackX_10);
  }
  if (bVar2) {
    uVar6 = FUN_1450ecbc0(param_1,auStack_30);
    uStackX_10 = 0;
    uStack_20 = 0x35;
    puStack_28 = &UNK_145957c68;
    FUN_144d66330(&uStackX_10,&puStack_28);
    uVar6 = FUN_14009abb0(auStack_38,&uStackX_10,uVar6);
    FUN_144d5d230(&UNK_1461a1680,&UNK_145957d20,0x16d,&UNK_145957ca0,uVar6,0,0);
    FUN_14002df10(auStack_38);
    if (uStackX_10 != 0) {
      LOCK();
      plVar1 = (longlong *)(uStackX_10 - 0x18);
      lVar7 = *plVar1;
      *plVar1 = *plVar1 + -1;
      UNLOCK();
      if (lVar7 == 1) {
        lVar7 = uStackX_10 - 0x18;
        uStackX_10 = 0;
        FUN_144d5e390(lVar7,0);
        if (uStackX_10 != 0) {
          FUN_144d5cf20(&UNK_14592f5c0,&UNK_14592f0b8,0x11b,&UNK_14592f578,&UNK_14592f530,0,0);
        }
      }
    }
  }
  else {
    iVar4 = (**(code **)(param_1 + 0x58))
                      (param_2,*(undefined4 *)(*param_3 + 8),*(undefined4 *)(param_3[1] + 8),
                       *(undefined4 *)(param_3[2] + 8));
    *(longlong *)(param_4 + 8) = (longlong)iVar4;
  }
  return;
}


