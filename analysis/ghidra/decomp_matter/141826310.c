
longlong FUN_141826310(longlong param_1,ulonglong param_2)

{
  if (*(longlong *)(param_1 + 0x1d98) != 0) {
    *(undefined4 *)(param_1 + 0x1d90) = 0;
    FUN_144d5e390(*(longlong *)(param_1 + 0x1d98),0);
    *(undefined8 *)(param_1 + 0x1d98) = 0;
    *(undefined4 *)(param_1 + 0x1d94) = 0;
  }
  if (*(longlong *)(param_1 + 0x1d88) != 0) {
    *(undefined4 *)(param_1 + 0x1d80) = 0;
    FUN_144d5e390(*(longlong *)(param_1 + 0x1d88),0);
    *(undefined8 *)(param_1 + 0x1d88) = 0;
    *(undefined4 *)(param_1 + 0x1d84) = 0;
  }
  if (*(longlong *)(param_1 + 0x168) != 0) {
    *(undefined4 *)(param_1 + 0x160) = 0;
    FUN_144d5e390(*(longlong *)(param_1 + 0x168),0);
    *(undefined8 *)(param_1 + 0x168) = 0;
    *(undefined4 *)(param_1 + 0x164) = 0;
  }
  FUN_144dc8500(param_1);
  if ((param_2 & 1) != 0) {
    func_0x00014588f8a8(param_1,0x1da0);
  }
  return param_1;
}


