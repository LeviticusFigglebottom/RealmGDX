
void FUN_14182b4e8(void)

{
  longlong *plVar1;
  char cVar2;
  longlong *in_RAX;
  longlong *unaff_RBX;
  longlong *unaff_RDI;
  
  if (in_RAX != (longlong *)0x0) {
    cVar2 = (**(code **)(*in_RAX + 0x68))();
    if (cVar2 != '\0') goto LAB_14182b508;
  }
  unaff_RDI = (longlong *)0x0;
LAB_14182b508:
  plVar1 = (longlong *)*unaff_RBX;
  if (unaff_RDI != plVar1) {
    *unaff_RBX = (longlong)unaff_RDI;
    if (unaff_RDI != (longlong *)0x0) {
      cVar2 = FUN_144de8c60(unaff_RDI);
      if (cVar2 == '\0') {
        *unaff_RBX = 0;
      }
    }
    if (plVar1 != (longlong *)0x0) {
      cVar2 = FUN_144de8da0(plVar1);
      if (cVar2 != '\0') {
        cVar2 = FUN_144dde600(plVar1);
        if (cVar2 != '\0') {
          (**(code **)(*plVar1 + 0x148))(plVar1,0);
          FUN_144d5e390(plVar1,0);
        }
      }
    }
  }
  return;
}


