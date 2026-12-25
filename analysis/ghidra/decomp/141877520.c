
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141877520(void)

{
  longlong *plVar1;
  char cVar2;
  int iVar3;
  undefined4 uVar4;
  undefined4 *puVar5;
  
  FUN_14187db30();
  func_0x00014187f1d0();
  func_0x00014187f1f0();
  plVar1 = plRam0000000149528698;
  if ((plRam0000000149528698 == (longlong *)0x0) ||
     (cVar2 = FUN_144dde600(plRam0000000149528698), cVar2 == '\0')) {
    return;
  }
  (**(code **)(*plVar1 + 0x148))(plVar1,0);
  if (plVar1 == (longlong *)0x0) {
    FUN_144d5d2d0(&UNK_14883d0a0,&UNK_14883d050,0xae,&UNK_14883d080,0,0);
    return;
  }
  LOCK();
  _DAT_149551cb0 = _DAT_149551cb0 - plVar1[-2];
  UNLOCK();
  if ((plVar1 + -2 != (longlong *)0x0) &&
     (iVar3 = HeapFree(_DAT_1496db6a8,0,plVar1 + -2), iVar3 == 0)) {
    uVar4 = GetLastError();
    uVar4 = FUN_1458a4c7c(uVar4);
    puVar5 = (undefined4 *)FUN_1458a4dbc();
    *puVar5 = uVar4;
  }
  return;
}


