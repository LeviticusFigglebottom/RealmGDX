
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141826f10(int param_1)

{
  longlong lVar1;
  undefined4 *puVar2;
  undefined1 auStackX_8 [32];
  
  if (param_1 == 2) {
    FUN_145089f60(auStackX_8,2);
    FUN_141826e40();
    lVar1 = FUN_141826ad0();
    puVar2 = (undefined4 *)FUN_1400a2cf0(&DAT_1492cdb68,lVar1 + 0x18);
    if (puVar2 == (undefined4 *)0x0) {
      FUN_144d5d2d0(&UNK_145955760,&UNK_145955740,0xf3,&UNK_145955728,0,0);
    }
    else {
      *(undefined1 *)((longlong)puVar2 + 0xd9) = 1;
      *(code **)(puVar2 + 0x38) = FUN_141825cf0;
      *(undefined8 *)(puVar2 + 4) = 0x14952852c;
      *(undefined1 *)((longlong)puVar2 + 0xdb) = 0;
      *puVar2 = _DAT_1496d6e90;
    }
    FUN_14508a480(auStackX_8);
    FUN_145089f60(auStackX_8,2);
    FUN_141826d70();
    lVar1 = FUN_1418269d0();
    puVar2 = (undefined4 *)FUN_1400a2cf0(&DAT_1492cdb68,lVar1 + 0x18);
    if (puVar2 == (undefined4 *)0x0) {
      FUN_144d5d2d0(&UNK_145955760,&UNK_145955740,0xf3,&UNK_145955728,0,0);
    }
    else {
      *(undefined1 *)((longlong)puVar2 + 0xd9) = 1;
      *(code **)(puVar2 + 0x38) = FUN_141825c90;
      *(undefined8 *)(puVar2 + 4) = 0x14952851c;
      *(undefined1 *)((longlong)puVar2 + 0xdb) = 0;
      *puVar2 = _DAT_1496d6e90;
    }
    FUN_14508a480(auStackX_8);
    FUN_145089f60(auStackX_8,2);
    FUN_141826ca0();
    lVar1 = FUN_1418268d0();
    puVar2 = (undefined4 *)FUN_1400a2cf0(&DAT_1492cdb68,lVar1 + 0x18);
    if (puVar2 == (undefined4 *)0x0) {
      FUN_144d5d2d0(&UNK_145955760,&UNK_145955740,0xf3,&UNK_145955728,0,0);
    }
    else {
      *(undefined1 *)((longlong)puVar2 + 0xd9) = 1;
      *(code **)(puVar2 + 0x38) = FUN_141825ba0;
      *(undefined8 *)(puVar2 + 4) = 0x14952850c;
      *(undefined1 *)((longlong)puVar2 + 0xdb) = 0;
      *puVar2 = _DAT_1496d6e90;
    }
    FUN_14508a480(auStackX_8);
    FUN_145089f60(auStackX_8,2);
    FUN_141826bd0();
    lVar1 = FUN_1418267d0();
    puVar2 = (undefined4 *)FUN_1400a2cf0(&DAT_1492cdb68,lVar1 + 0x18);
    if (puVar2 == (undefined4 *)0x0) {
      FUN_144d5d2d0(&UNK_145955760,&UNK_145955740,0xf3,&UNK_145955728,0,0);
      FUN_14508a480(auStackX_8);
      return;
    }
    *(undefined1 *)((longlong)puVar2 + 0xd9) = 1;
    *(code **)(puVar2 + 0x38) = FUN_141825b50;
    *(undefined1 *)((longlong)puVar2 + 0xdb) = 0;
    *(undefined8 *)(puVar2 + 4) = 0x1495284fc;
    *puVar2 = _DAT_1496d6e90;
    FUN_14508a480(auStackX_8);
  }
  return;
}


