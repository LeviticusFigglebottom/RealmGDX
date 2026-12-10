
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

undefined8 * FUN_141825ba0(char param_1)

{
  undefined8 *puVar1;
  float fVar2;
  float fVar3;
  float fVar4;
  
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x1b8,0);
  if (puVar1 != (undefined8 *)0x0) {
    FUN_144de7cf0(puVar1);
    fVar4 = _DAT_145937014;
    *puVar1 = &UNK_14619a7e8;
    fVar2 = fVar4 / _DAT_145eceaac;
    *(undefined8 *)((longlong)puVar1 + 0x15c) = 8;
    puVar1[0x2a] = 0;
    *(undefined4 *)(puVar1 + 0x2b) = 0;
    *(undefined4 *)((longlong)puVar1 + 0x164) = 0;
    puVar1[0x2d] = 0;
    puVar1[0x2e] = 0;
    puVar1[0x2f] = 0;
    puVar1[0x30] = 0;
    puVar1[0x31] = 0;
    puVar1[0x32] = 0;
    puVar1[0x36] = 0;
    fVar3 = fVar4 / _UNK_14619abf8;
    fVar4 = fVar4 / _DAT_145fc0598;
    *(float *)(puVar1 + 0x33) = fVar2;
    *(float *)((longlong)puVar1 + 0x19c) = fVar3;
    *(float *)(puVar1 + 0x34) = fVar4;
  }
  FUN_144dd0c90(puVar1);
  if (param_1 != '\0') {
    FUN_144dd1220(puVar1);
  }
  return puVar1;
}


