
undefined8 FUN_141825b50(char param_1)

{
  longlong lVar1;
  undefined8 uVar2;
  
  lVar1 = FUN_144d5e2b0(0xd3d8,0);
  if (lVar1 == 0) {
    uVar2 = 0;
  }
  else {
    uVar2 = FUN_141825dd0(lVar1);
  }
  FUN_144dd0c90(uVar2);
  if (param_1 != '\0') {
    FUN_144dd1220(uVar2);
  }
  return uVar2;
}


