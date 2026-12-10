
undefined8 * FUN_141825cf0(char param_1)

{
  undefined8 *puVar1;
  undefined8 *puVar2;
  longlong lVar3;
  
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x1da0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    FUN_144de7cf0(puVar1);
    *puVar1 = &UNK_14619aaa8;
    lVar3 = 0x100;
    puVar1[0x2a] = 0;
    puVar2 = puVar1 + 0x2e;
    *(undefined4 *)(puVar1 + 0x2b) = 0;
    puVar1[0x2c] = 0;
    puVar1[0x2d] = 0;
    do {
      *(undefined4 *)puVar2 = 0x3f800000;
      *(undefined4 *)((longlong)puVar2 + 4) = 0x3f800000;
      *(undefined4 *)(puVar2 + 1) = 0x3f800000;
      *(undefined8 *)((longlong)puVar2 + 0xc) = 0x3f800000;
      *(undefined1 *)((longlong)puVar2 + 0x14) = 0;
      *(undefined4 *)(puVar2 + 3) = 0;
      puVar2 = (undefined8 *)((longlong)puVar2 + 0x1c);
      lVar3 = lVar3 + -1;
    } while (lVar3 != 0);
    puVar1[0x3ae] = 0;
    *(undefined4 *)(puVar1 + 0x3af) = 0;
    puVar1[0x3b0] = 0;
    puVar1[0x3b1] = 0;
    puVar1[0x3b2] = 0;
    puVar1[0x3b3] = 0;
  }
  FUN_144dd0c90(puVar1);
  if (param_1 != '\0') {
    FUN_144dd1220(puVar1);
  }
  return puVar1;
}


