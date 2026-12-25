
void FUN_141874960(longlong param_1,uint param_2,int param_3)

{
  if (param_2 < 0x100) {
    *(float *)(((longlong)(int)param_2 + 0xe) * 0x1c + param_1) = (float)param_3;
    return;
  }
  FUN_144d5d680(&UNK_14619f5f0,&UNK_14619f470,0x87,(longlong)(int)param_2,0x100,&UNK_145fa30b4,
                &UNK_14619f5c0,&UNK_14592c57b,0,0);
  return;
}


