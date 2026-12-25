
void FUN_141877500(void)

{
  code *pcVar1;
  int iVar2;
  undefined8 uVar3;
  undefined8 uVar4;
  longlong lVar5;
  undefined4 *puVar6;
  undefined8 *puVar7;
  longlong lStackX_8;
  longlong lStackX_10;
  ulonglong in_stack_ffffffffffffffb8;
  uint in_stack_ffffffffffffffc0;
  longlong alStack_28 [2];
  longlong alStack_18 [2];
  
  FUN_14187d7e0();
  func_0x00014187f1c0();
  func_0x00014187f1e0();
  FUN_145089f60(&lStackX_8,2);
  if (cRam00000001495286b1 == '\0') {
    iVar2 = func_0x000145890af0(0x149289f00);
    if (iVar2 != 0) {
code_r0x00014188571b:
      FUN_145890e98(5);
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    if (iRam0000000149289f4c == 0x7fffffff) {
      iRam0000000149289f4c = 0x7ffffffe;
code_r0x000141885730:
      FUN_145890e98(6);
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    if (cRam00000001495286b1 == '\0') {
      if (cRam0000000149464f81 == '\0') {
        iVar2 = func_0x000145890af0(0x14925a0b0);
        if (iVar2 != 0) goto code_r0x00014188571b;
        if (iRam000000014925a0fc == 0x7fffffff) {
          iRam000000014925a0fc = 0x7ffffffe;
          goto code_r0x000141885730;
        }
        if (cRam0000000149464f81 == '\0') {
          FUN_144ddde20();
          uVar3 = FUN_1400331c0();
          uVar4 = FUN_140033490();
          func_0x000144dca030(uVar4,uVar3);
          uVar3 = FUN_140033490();
          FUN_144dc2290(uVar3);
          FUN_144de7e10();
          cRam0000000149464f81 = '\x01';
        }
        FUN_145890b1c(0x14925a0b0);
      }
      uVar3 = FUN_140033490();
      uVar4 = FUN_141883dd0();
      func_0x000144dca030(uVar4,uVar3);
      uVar3 = FUN_141883dd0();
      FUN_144dc2290(uVar3);
      cRam00000001495286b1 = '\x01';
    }
    FUN_145890b1c(0x149289f00);
  }
  lVar5 = FUN_141883dd0();
  puVar6 = (undefined4 *)FUN_1400a2cf0(0x1492cdb68,lVar5 + 0x18);
  if (puVar6 == (undefined4 *)0x0) {
    in_stack_ffffffffffffffc0 = 0;
    in_stack_ffffffffffffffb8 = in_stack_ffffffffffffffb8 & 0xffffffffffffff00;
    FUN_144d5d2d0(&UNK_145ef7340,&UNK_145955740,0x102,&UNK_145955728,in_stack_ffffffffffffffb8,0);
  }
  else {
    *(undefined1 *)((longlong)puVar6 + 0xd9) = 1;
    *(undefined8 *)(puVar6 + 4) = 0x1495286a0;
    *puVar6 = uRam00000001496d6e90;
  }
  FUN_14508a480(&lStackX_8);
  FUN_145089f60(&lStackX_8,2);
  FUN_141883ee0();
  lVar5 = FUN_141883cd0();
  puVar6 = (undefined4 *)FUN_1400a2cf0(0x1492cdb68,lVar5 + 0x18);
  if (puVar6 == (undefined4 *)0x0) {
    in_stack_ffffffffffffffc0 = 0;
    FUN_144d5d2d0(&UNK_145ef7340,&UNK_145955740,0x102,&UNK_145955728,
                  in_stack_ffffffffffffffb8 & 0xffffffffffffff00,0);
  }
  else {
    *(undefined1 *)((longlong)puVar6 + 0xd9) = 1;
    *(undefined8 *)(puVar6 + 4) = 0x1495286b4;
    *puVar6 = uRam00000001496d6e90;
  }
  FUN_14508a480(&lStackX_8);
  puVar7 = (undefined8 *)FUN_144d5e2b0(0x140,0);
  if (puVar7 == (undefined8 *)0x0) {
    puVar7 = (undefined8 *)0x0;
  }
  else {
    FUN_144dc8190(puVar7);
    *puVar7 = &UNK_1461a2e60;
    if (puRam0000000149528690 == (undefined8 *)0x0) {
      puRam0000000149528690 = puVar7;
    }
    else {
      FUN_144d5cf20(&UNK_1461a3018,&UNK_1461a2ff8,0x3a,&UNK_145dc8c58,&UNK_1461a2fc8,
                    in_stack_ffffffffffffffc0 & 0xffffff00,0);
    }
  }
  FUN_144dde580(puVar7);
  puRam0000000149528698 = puVar7;
  uVar3 = func_0x000144deb9c0();
  puVar7 = puRam0000000149528698;
  lStackX_10 = 0;
  FUN_144d86a00(&lStackX_8,&UNK_1461a2fb0,0);
  uVar4 = FUN_144de93b0(alStack_28,&lStackX_8,puVar7,&lStackX_10);
  FUN_144de9ac0(uVar3,uVar4);
  if (alStack_18[0] != 0) {
    FUN_144d88270(alStack_18);
  }
  if (alStack_28[0] != 0) {
    FUN_144d88270(alStack_28);
  }
  if (lStackX_8 != 0) {
    FUN_144d88270(&lStackX_8);
  }
  if (lStackX_10 != 0) {
    FUN_144d88270(&lStackX_10);
  }
  return;
}


