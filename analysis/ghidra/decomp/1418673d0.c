
void FUN_1418673d0(undefined8 param_1,uint param_2,int *param_3)

{
  code *pcVar1;
  uint uVar2;
  int iStackX_18;
  int iStackX_1c;
  int iStackX_20;
  int iStackX_24;
  
  iStackX_1c = *param_3;
  iStackX_24 = iStackX_1c * (param_2 / (uint)param_3[1]);
  iStackX_20 = iStackX_1c * (param_2 % (uint)param_3[1]);
  iStackX_18 = iStackX_20 + iStackX_1c;
  iStackX_1c = iStackX_24 + iStackX_1c;
  uVar2 = param_2 * 3;
  if ((uint)param_3[8] <= uVar2) {
    FUN_144d5d680(&UNK_14619fc00,&UNK_14592f2a8,0xf2,uVar2,param_3[8],&UNK_14592f1f8,&UNK_14592f2a0,
                  &UNK_14592c57b,0,1);
    FUN_144d5cf00();
    pcVar1 = (code *)swi(3);
    (*pcVar1)();
    return;
  }
  FUN_1418684d0(param_1,&iStackX_20,&iStackX_18,param_3[2],param_3 + 3,
                (ulonglong)uVar2 * 0x60 + *(longlong *)(param_3 + 10));
  if ((char)param_3[6] != '\0') {
    if ((uint)param_3[0xc] <= param_2) {
      FUN_144d5d680(&UNK_14619fba0,&UNK_14592f2a8,0xf2,(ulonglong)param_2,param_3[0xc],
                    &UNK_14592f1f8,&UNK_14592f2a0,&UNK_14592c57b,0,1);
      FUN_144d5cf00();
      pcVar1 = (code *)swi(3);
      (*pcVar1)();
      return;
    }
    FUN_1418675e0(param_1,&iStackX_20,&iStackX_18,param_3[2],param_3 + 3,
                  (ulonglong)param_2 * 0x10 + *(longlong *)(param_3 + 0xe));
  }
  return;
}


