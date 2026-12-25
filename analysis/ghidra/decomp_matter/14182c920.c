
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_14182c920(void)

{
  undefined8 *puVar1;
  longlong lVar2;
  undefined8 uVar3;
  undefined1 auStack_108 [32];
  undefined8 ****ppppuStack_e8;
  undefined4 uStack_e0;
  undefined8 ****ppppuStack_d8;
  undefined8 *puStack_d0;
  undefined *puStack_c8;
  undefined *puStack_c0;
  undefined8 uStack_b8;
  undefined8 ****ppppuStack_b0;
  undefined ***pppuStack_a8;
  undefined *puStack_a0;
  undefined *puStack_98;
  undefined *puStack_90;
  undefined8 uStack_88;
  undefined8 ****ppppuStack_80;
  undefined8 ***pppuStack_78;
  undefined **ppuStack_70;
  undefined **ppuStack_68;
  undefined **ppuStack_60;
  undefined8 uStack_58;
  int aiStack_50 [2];
  undefined8 uStack_48;
  undefined8 uStack_40;
  ulonglong uStack_38;
  
  uStack_38 = _DAT_1492dbf00 ^ (ulonglong)auStack_108;
  ppppuStack_d8 = (undefined8 ****)&UNK_14593f3cc;
  puStack_c8 = (undefined *)0x0;
  puStack_d0 = (undefined8 *)&UNK_14619b668;
  ppppuStack_80 = &ppppuStack_d8;
  pppuStack_78 = (undefined8 ***)&puStack_d0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_1460e09e4,&ppppuStack_80,2);
  FUN_141827460(&ppppuStack_b0,FUN_141841ea0);
  FUN_14508cdd0(&ppppuStack_80,&UNK_145dc5fc8,0,0);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619bbc0;
    puVar1[0xb] = &UNK_141845300;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,0);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 0;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_80);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_80);
  pppuStack_78 = (undefined8 ***)0x0;
  ppppuStack_80 = (undefined8 ****)&UNK_14619b678;
  ppppuStack_d8 = &ppppuStack_80;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b680,&ppppuStack_d8,1);
  FUN_141827560(&ppppuStack_b0,&UNK_14184cdf0);
  FUN_14508cdd0(&ppppuStack_80,&UNK_14619b690,0,0);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619bc60;
    puVar1[0xb] = &UNK_141843e00;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,0);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 0;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_80);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_80);
  pppuStack_78 = (undefined8 ***)0x0;
  ppppuStack_80 = (undefined8 ****)&UNK_145f116e0;
  ppppuStack_d8 = &ppppuStack_80;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b6a0,&ppppuStack_d8,1);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619bcb0;
    puVar1[0xb] = FUN_141842630;
    func_0x0001450ec1b0(puVar1,1);
    FUN_1450ec0d0(puVar1,1);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 1;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b6b0,0,0);
  FUN_141827660(&ppppuStack_b0,FUN_1418461d0);
  pppuStack_78 = (undefined8 ***)0x0;
  ppppuStack_80 = (undefined8 ****)&UNK_145930e60;
  ppppuStack_d8 = &ppppuStack_80;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b6c0,&ppppuStack_d8,1);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619bd50;
    puVar1[0xb] = FUN_1418451e0;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,1);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 1;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  ppppuStack_d8 = &ppppuStack_80;
  pppuStack_78 = (undefined8 ***)0x0;
  ppppuStack_80 = (undefined8 ****)&UNK_14593c7dc;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b6d0,&ppppuStack_d8,1);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619bda0;
    puVar1[0xb] = FUN_141845210;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,1);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 1;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b6e8,0,0);
  FUN_141827970(&ppppuStack_b0,&UNK_1418451d0);
  ppppuStack_d8 = &ppppuStack_80;
  ppppuStack_80 = (undefined8 ****)&UNK_14593c7dc;
  pppuStack_78 = (undefined8 ***)0x0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_145ef9188,&ppppuStack_d8,1);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619be40;
    puVar1[0xb] = FUN_1418450b0;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,1);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 1;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  pppuStack_78 = (undefined8 ***)0x0;
  ppppuStack_80 = (undefined8 ****)&UNK_14619b700;
  ppppuStack_d8 = &ppppuStack_80;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b710,&ppppuStack_d8,1);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619be90;
    puVar1[0xb] = &UNK_14184d010;
    FUN_1450ec0d0(puVar1,1);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 1;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  puStack_c8 = (undefined *)0x0;
  puStack_d0 = (undefined8 *)&UNK_14619b720;
  ppppuStack_b0 = &ppppuStack_d8;
  ppppuStack_d8 = (undefined8 ****)&UNK_145da133c;
  pppuStack_a8 = (undefined ***)&puStack_d0;
  FUN_14508cdd0(&ppppuStack_80,&UNK_14619b738,&ppppuStack_b0,2);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619bee0;
    puVar1[0xb] = FUN_141845960;
    FUN_1450ec0d0(puVar1,2);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 2;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_80);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_80);
  ppppuStack_d8 = (undefined8 ****)&UNK_145da133c;
  puStack_d0 = (undefined8 *)&UNK_14619b748;
  ppppuStack_b0 = &ppppuStack_d8;
  puStack_c8 = (undefined *)0x0;
  pppuStack_a8 = (undefined ***)&puStack_d0;
  FUN_14508cdd0(&ppppuStack_80,&UNK_14619b750,&ppppuStack_b0,2);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619bf30;
    puVar1[0xb] = FUN_14184d0a0;
    FUN_1450ec0d0(puVar1,2);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 2;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_80);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_80);
  uStack_88 = 0;
  pppuStack_a8 = (undefined ***)&UNK_145dc44a8;
  ppppuStack_b0 = (undefined8 ****)&UNK_14619b770;
  puStack_98 = &UNK_14619b760;
  ppppuStack_80 = &ppppuStack_b0;
  puStack_a0 = &UNK_145d9eb20;
  pppuStack_78 = &pppuStack_a8;
  puStack_90 = &UNK_145f00548;
  ppuStack_70 = &puStack_a0;
  ppuStack_68 = &puStack_98;
  ppuStack_60 = &puStack_90;
  FUN_14508cdd0(&ppppuStack_d8,&UNK_14619b778,&ppppuStack_80,5);
  func_0x000144db4ab0(&ppppuStack_80,0);
  func_0x000144db4ab0(&ppuStack_68,0);
  ppppuStack_b0 = &ppppuStack_80;
  aiStack_50[0] = 0;
  pppuStack_a8 = &ppuStack_68;
  uStack_48 = 0;
  uStack_40 = 0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619bf80;
    puVar1[0xb] = FUN_141846980;
    FUN_1450ec0d0(puVar1,5);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 5;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  ppppuStack_e8 = &ppppuStack_b0;
  uStack_e0 = 2;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_d8);
  if ((&UNK_14592c548)[aiStack_50[0]] != '\0') {
    FUN_144db7760(aiStack_50);
  }
  if ((&UNK_14592c548)[(int)ppuStack_68] != '\0') {
    FUN_144db7760(&ppuStack_68);
  }
  if ((&UNK_14592c548)[(int)ppppuStack_80] != '\0') {
    FUN_144db7760(&ppppuStack_80);
  }
  FUN_1400cb770(&ppppuStack_d8);
  puStack_c8 = &UNK_145d9eb20;
  ppppuStack_d8 = (undefined8 ****)&UNK_146148014;
  puStack_c0 = &UNK_145f00548;
  puStack_d0 = (undefined8 *)&UNK_145fbfc24;
  ppppuStack_80 = &ppppuStack_d8;
  uStack_b8 = 0;
  pppuStack_78 = (undefined8 ***)&puStack_d0;
  ppuStack_70 = &puStack_c8;
  ppuStack_68 = &puStack_c0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b780,&ppppuStack_80,4);
  func_0x000144db4ab0(&ppppuStack_80,1);
  ppuStack_68 = (undefined **)((ulonglong)ppuStack_68 & 0xffffffff00000000);
  ppppuStack_d8 = &ppppuStack_80;
  ppuStack_60 = (undefined **)0x0;
  uStack_58 = 0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619bfd0;
    puVar1[0xb] = FUN_141846ea0;
    FUN_1450ec0d0(puVar1,4);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 4;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  ppppuStack_e8 = &ppppuStack_d8;
  uStack_e0 = 1;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppuStack_68] != '\0') {
    FUN_144db7760(&ppuStack_68);
  }
  if ((&UNK_14592c548)[(int)ppppuStack_80] != '\0') {
    FUN_144db7760(&ppppuStack_80);
  }
  FUN_1400cb770(&ppppuStack_b0);
  ppppuStack_80 = &ppppuStack_d8;
  puStack_d0 = (undefined8 *)&UNK_145d9eb20;
  pppuStack_78 = (undefined8 ***)&puStack_d0;
  ppppuStack_d8 = (undefined8 ****)&UNK_14619b78c;
  ppuStack_70 = &puStack_c8;
  puStack_c8 = &UNK_145f00548;
  puStack_c0 = (undefined *)0x0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_1460f06e8,&ppppuStack_80,3);
  func_0x000144db4ab0(&ppppuStack_80,1);
  ppuStack_68 = (undefined **)((ulonglong)ppuStack_68 & 0xffffffff00000000);
  ppppuStack_d8 = &ppppuStack_80;
  ppuStack_60 = (undefined **)0x0;
  uStack_58 = 0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c020;
    puVar1[0xb] = FUN_14184ce00;
    FUN_1450ec0d0(puVar1,3);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 3;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  ppppuStack_e8 = &ppppuStack_d8;
  uStack_e0 = 1;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppuStack_68] != '\0') {
    FUN_144db7760(&ppuStack_68);
  }
  if ((&UNK_14592c548)[(int)ppppuStack_80] != '\0') {
    FUN_144db7760(&ppppuStack_80);
  }
  FUN_1400cb770(&ppppuStack_b0);
  ppppuStack_d8 = &ppppuStack_80;
  ppppuStack_80 = (undefined8 ****)&UNK_14619b78c;
  pppuStack_78 = (undefined8 ***)0x0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b798,&ppppuStack_d8,1);
  FUN_141827860(&ppppuStack_b0,FUN_1418446a0);
  ppppuStack_d8 = (undefined8 ****)&UNK_14619b770;
  puStack_c8 = &UNK_145ef9788;
  ppppuStack_80 = &ppppuStack_d8;
  puStack_d0 = (undefined8 *)&UNK_145dc44a8;
  pppuStack_78 = (undefined8 ***)&puStack_d0;
  puStack_c0 = (undefined *)0x0;
  ppuStack_70 = &puStack_c8;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b7a8,&ppppuStack_80,3);
  FUN_141827360(&ppppuStack_b0,FUN_1418395f0);
  ppppuStack_d8 = (undefined8 ****)&UNK_14619b78c;
  puStack_d0 = (undefined8 *)&UNK_14619b678;
  ppppuStack_b0 = &ppppuStack_d8;
  puStack_c8 = (undefined *)0x0;
  pppuStack_a8 = (undefined ***)&puStack_d0;
  FUN_14508cdd0(&ppppuStack_80,&UNK_14619b7b8,&ppppuStack_b0,2);
  FUN_141827460(&ppppuStack_80,FUN_14184d420);
  ppppuStack_d8 = (undefined8 ****)&UNK_14619b770;
  puStack_d0 = (undefined8 *)&UNK_146157f50;
  puStack_c0 = (undefined *)0x0;
  puStack_c8 = &UNK_145e62e58;
  ppppuStack_80 = &ppppuStack_d8;
  pppuStack_78 = (undefined8 ***)&puStack_d0;
  ppuStack_70 = &puStack_c8;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b7c8,&ppppuStack_80,3);
  FUN_141827360(&ppppuStack_b0,FUN_141843cb0);
  ppppuStack_d8 = &ppppuStack_80;
  ppppuStack_80 = (undefined8 ****)&UNK_14619b78c;
  pppuStack_78 = (undefined8 ***)0x0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b7d8,&ppppuStack_d8,1);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c110;
    puVar1[0xb] = FUN_141845650;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,1);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 1;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  ppppuStack_d8 = &ppppuStack_80;
  ppppuStack_80 = (undefined8 ****)&UNK_14619b78c;
  pppuStack_78 = (undefined8 ***)0x0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b7e8,&ppppuStack_d8,1);
  FUN_141827860(&ppppuStack_b0,FUN_1418447b0);
  ppppuStack_b0 = &ppppuStack_d8;
  ppppuStack_d8 = (undefined8 ****)&UNK_14619b770;
  pppuStack_a8 = (undefined ***)&puStack_d0;
  puStack_d0 = (undefined8 *)&UNK_145dc44a8;
  puStack_c8 = (undefined *)0x0;
  FUN_14508cdd0(&ppppuStack_80,&UNK_145f418ac,&ppppuStack_b0,2);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c160;
    puVar1[0xb] = FUN_14184c360;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,2);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 2;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_80);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_80);
  ppppuStack_d8 = &ppppuStack_80;
  ppppuStack_80 = (undefined8 ****)&UNK_14619b78c;
  pppuStack_78 = (undefined8 ***)0x0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b7f4,&ppppuStack_d8,1);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c1b0;
    puVar1[0xb] = FUN_141847320;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,1);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 1;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  ppppuStack_b0 = &ppppuStack_d8;
  ppppuStack_d8 = (undefined8 ****)&UNK_14619b770;
  pppuStack_a8 = (undefined ***)&puStack_d0;
  puStack_d0 = (undefined8 *)&UNK_145dc44a8;
  puStack_c8 = (undefined *)0x0;
  FUN_14508cdd0(&ppppuStack_80,&UNK_14619b800,&ppppuStack_b0,2);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c200;
    puVar1[0xb] = &UNK_14184cff0;
    FUN_1450ec0d0(puVar1,2);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 2;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_80);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_80);
  pppuStack_78 = (undefined8 ***)0x0;
  ppppuStack_80 = (undefined8 ****)&UNK_14619b80c;
  ppppuStack_d8 = &ppppuStack_80;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b810,&ppppuStack_d8,1);
  FUN_141827560(&ppppuStack_b0,&UNK_14184d080);
  ppppuStack_d8 = &ppppuStack_80;
  pppuStack_78 = (undefined8 ***)0x0;
  ppppuStack_80 = (undefined8 ****)&UNK_14613b250;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_145f1e724,&ppppuStack_d8,1);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c250;
    puVar1[0xb] = FUN_14184d660;
    func_0x0001450ec1b0(puVar1,1);
    FUN_1450ec0d0(puVar1,1);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 1;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b820,0,0);
  FUN_141827660(&ppppuStack_b0,FUN_14184d6b0);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b830,0,0);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c2a0;
    puVar1[0xb] = FUN_141845340;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,0);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 0;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b840,0,0);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c2f0;
    puVar1[0xb] = FUN_141844370;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,0);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 0;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  ppppuStack_d8 = &ppppuStack_80;
  ppppuStack_80 = (undefined8 ****)&UNK_14613b250;
  pppuStack_78 = (undefined8 ***)0x0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b850,&ppppuStack_d8,1);
  FUN_141827560(&ppppuStack_b0,FUN_14184d590);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b860,0,0);
  FUN_141827970(&ppppuStack_b0,FUN_141843dc0);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b870,0,0);
  FUN_141827260(&ppppuStack_b0,FUN_14184d6f0);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b888,0,0);
  FUN_141827260(&ppppuStack_b0,FUN_14184d9b0);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b8a0,0,0);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c390;
    puVar1[0xb] = &UNK_1418448c0;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,0);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 0;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  ppppuStack_80 = &ppppuStack_d8;
  puStack_c0 = (undefined *)0x0;
  pppuStack_78 = (undefined8 ***)&puStack_d0;
  ppppuStack_d8 = (undefined8 ****)&UNK_14619b748;
  ppuStack_70 = &puStack_c8;
  puStack_d0 = (undefined8 *)&UNK_145dad674;
  puStack_c8 = &UNK_145dacda8;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b8b0,&ppppuStack_80,3);
  FUN_141827750(&ppppuStack_b0,FUN_14183c9f0);
  ppppuStack_80 = &ppppuStack_d8;
  ppppuStack_d8 = (undefined8 ****)&UNK_14619b748;
  pppuStack_78 = (undefined8 ***)&puStack_d0;
  puStack_d0 = (undefined8 *)&UNK_145dad674;
  ppuStack_70 = &puStack_c8;
  puStack_c8 = &UNK_145dacda8;
  puStack_c0 = (undefined *)0x0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b8c8,&ppppuStack_80,3);
  FUN_141827750(&ppppuStack_b0,FUN_14183baa0);
  ppppuStack_d8 = (undefined8 ****)&UNK_14619b748;
  puStack_d0 = (undefined8 *)&UNK_14619b654;
  ppppuStack_80 = &ppppuStack_d8;
  puStack_c8 = &UNK_145dad674;
  pppuStack_78 = (undefined8 ***)&puStack_d0;
  puStack_c0 = &UNK_145dacda8;
  ppuStack_70 = &puStack_c8;
  uStack_b8 = 0;
  ppuStack_68 = &puStack_c0;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b8d8,&ppppuStack_80,4);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c430;
    puVar1[0xb] = FUN_14183ab60;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,4);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 4;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  FUN_14508cdd0(&ppppuStack_b0,&UNK_14619b8f0,0,0);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c480;
    puVar1[0xb] = FUN_141843e10;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,0);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 0;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  pppuStack_78 = (undefined8 ***)0x0;
  ppppuStack_80 = (undefined8 ****)&UNK_145dbd738;
  ppppuStack_d8 = &ppppuStack_80;
  FUN_14508cdd0(&ppppuStack_b0,&UNK_145da50d0,&ppppuStack_d8,1);
  ppppuStack_d8 = (undefined8 ****)((ulonglong)ppppuStack_d8 & 0xffffffff00000000);
  puStack_d0 = (undefined8 *)0x0;
  puStack_c8 = (undefined *)0x0;
  puVar1 = (undefined8 *)FUN_144d5e2b0(0x60,0);
  if (puVar1 == (undefined8 *)0x0) {
    puVar1 = (undefined8 *)0x0;
  }
  else {
    func_0x0001450ebfa0(puVar1);
    *puVar1 = &UNK_14619c4d0;
    puVar1[0xb] = FUN_1418448d0;
    func_0x0001450ec1b0(puVar1,1);
    func_0x0001450ec1a0(puVar1,1);
    FUN_1450ec0d0(puVar1,1);
    *(undefined4 *)((longlong)puVar1 + 0x34) = 1;
  }
  lVar2 = FUN_1418267d0();
  FUN_144d86e70(puVar1 + 3,lVar2 + 0x18);
  uStack_e0 = 0;
  ppppuStack_e8 = (undefined8 ****)0x0;
  FUN_145093cf0(1,puVar1,0,&ppppuStack_b0);
  if ((&UNK_14592c548)[(int)ppppuStack_d8] != '\0') {
    FUN_144db7760(&ppppuStack_d8);
  }
  FUN_1400cb770(&ppppuStack_b0);
  uVar3 = FUN_1418267d0();
  ppppuStack_e8 = (undefined8 ****)((ulonglong)ppppuStack_e8 & 0xffffffffffffff00);
  FUN_144dc1990(uVar3,&UNK_14619add8,&UNK_14619b900,0);
  uVar3 = FUN_1418267d0();
  ppppuStack_e8 = (undefined8 ****)((ulonglong)ppppuStack_e8 & 0xffffffffffffff00);
  FUN_144dc1990(uVar3,&UNK_14619add8,&UNK_14619b910,1);
  uVar3 = FUN_1418267d0();
  ppppuStack_e8 = (undefined8 ****)((ulonglong)ppppuStack_e8 & 0xffffffffffffff00);
  FUN_144dc1990(uVar3,&UNK_14619add8,&UNK_14619b920,2);
  uVar3 = FUN_1418267d0();
  ppppuStack_e8 = (undefined8 ****)((ulonglong)ppppuStack_e8 & 0xffffffffffffff00);
  FUN_144dc1990(uVar3,&UNK_14619add8,&UNK_14619b930,3);
  uVar3 = FUN_1418267d0();
  ppppuStack_e8 = (undefined8 ****)((ulonglong)ppppuStack_e8 & 0xffffffffffffff00);
  FUN_144dc1990(uVar3,&UNK_14619adf0,&UNK_14619b940,0);
  uVar3 = FUN_1418267d0();
  ppppuStack_e8 = (undefined8 ****)((ulonglong)ppppuStack_e8 & 0xffffffffffffff00);
  FUN_144dc1990(uVar3,&UNK_14619adf0,&UNK_14619b958,1);
  uVar3 = FUN_1418267d0();
  ppppuStack_e8 = (undefined8 ****)((ulonglong)ppppuStack_e8 & 0xffffffffffffff00);
  FUN_144dc1990(uVar3,&UNK_14619adf0,&UNK_14619b968,2);
  uVar3 = FUN_1418267d0();
  ppppuStack_e8 = (undefined8 ****)((ulonglong)ppppuStack_e8 & 0xffffffffffffff00);
  FUN_144dc1990(uVar3,&UNK_14619adf0,&UNK_14619b978,3);
  uVar3 = FUN_1418267d0();
  ppppuStack_e8 = (undefined8 ****)((ulonglong)ppppuStack_e8 & 0xffffffffffffff00);
  FUN_144dc1990(uVar3,&UNK_14619adf0,&UNK_14619b988,4);
  FUN_14588fce0(uStack_38 ^ (ulonglong)auStack_108);
  return;
}


