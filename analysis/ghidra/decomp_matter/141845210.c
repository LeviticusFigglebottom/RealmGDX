
undefined8 * FUN_141845210(longlong param_1,undefined8 *param_2,int param_3)

{
  longlong lVar1;
  longlong lVar2;
  longlong lVar3;
  longlong lVar4;
  bool bVar5;
  
  if ((param_3 < 0) || (*(int *)(param_1 + 0xd178) <= param_3)) {
    FUN_144d5d680(&UNK_14619b1d0,&UNK_14619ae60,0x113,(longlong)param_3,
                  (longlong)*(int *)(param_1 + 0xd178),&UNK_145fa30b4,&UNK_14619b1c0,&UNK_14592c57b,
                  0,0);
  }
  else {
    *param_2 = 0;
    param_1 = (longlong)param_3 * 0xd0 + param_1;
    lVar3 = *(longlong *)(param_1 + 0x178);
    if (lVar3 == 0) {
      return param_2;
    }
    lVar4 = *(longlong *)(lVar3 + -0x18);
    if (lVar4 != 0) {
      while( true ) {
        lVar1 = lVar4 + 1;
        LOCK();
        lVar2 = *(longlong *)(lVar3 + -0x18);
        bVar5 = lVar4 == lVar2;
        if (bVar5) {
          *(longlong *)(lVar3 + -0x18) = lVar1;
        }
        else {
          lVar4 = lVar2;
        }
        UNLOCK();
        if (bVar5) break;
        if (lVar4 == 0) {
          *param_2 = 0;
          return param_2;
        }
      }
      if (lVar1 != 0) {
        *param_2 = *(undefined8 *)(param_1 + 0x178);
        return param_2;
      }
    }
  }
  *param_2 = 0;
  return param_2;
}


