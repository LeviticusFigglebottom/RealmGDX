
undefined8 * FUN_141825c90(char param_1)

{
  undefined8 *puVar1;
  
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x150,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    FUN_144de7cf0(puVar1);
    *puVar1 = &UNK_14619a950;
  }
  FUN_144dd0c90(puVar1);
  if (param_1 != '\0') {
    FUN_144dd1220(puVar1);
  }
  return puVar1;
}


