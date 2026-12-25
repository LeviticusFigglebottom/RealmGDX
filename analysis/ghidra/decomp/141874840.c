
/* WARNING: Globals starting with '_' overlap smaller symbols at the same address */

void FUN_141874840(longlong param_1,longlong param_2)

{
  undefined8 *puVar1;
  undefined8 *puVar2;
  undefined1 auVar3 [32];
  undefined1 auVar4 [32];
  undefined1 auVar5 [32];
  undefined1 auVar6 [32];
  undefined1 uVar7;
  undefined2 uVar8;
  undefined4 uVar9;
  undefined8 uVar10;
  undefined8 uVar11;
  undefined8 uVar12;
  undefined8 uVar13;
  undefined8 uVar14;
  undefined8 uVar15;
  undefined8 uVar16;
  undefined8 uVar17;
  undefined8 uVar18;
  undefined8 uVar19;
  undefined8 uVar20;
  undefined8 uVar21;
  undefined8 uVar22;
  uint uVar23;
  undefined1 (*pauVar24) [32];
  undefined1 (*pauVar25) [32];
  undefined8 *puVar26;
  undefined8 *puVar27;
  undefined1 (*pauVar28) [32];
  undefined1 (*pauVar29) [32];
  undefined8 *puVar30;
  ulonglong uVar31;
  ulonglong uVar32;
  longlong lVar33;
  undefined8 uVar34;
  undefined8 uVar35;
  
  puVar30 = *(undefined8 **)(param_2 + 8);
  if (puVar30 == (undefined8 *)0x0) {
    uVar23 = 0;
  }
  else {
    uVar23 = (uint)puVar30[-1];
  }
  uVar31 = (ulonglong)*(uint *)(param_1 + 0x160);
  if (uVar23 != *(uint *)(param_1 + 0x160)) {
    FUN_144d5cf20(&UNK_14619f988,&UNK_14619f470,0x268,&UNK_14619f948,&UNK_14619f910,0,0);
    return;
  }
  puVar26 = *(undefined8 **)(param_1 + 0x168);
  switch(uVar31) {
  case 0:
    return;
  case 1:
    *(undefined1 *)puVar26 = *(undefined1 *)puVar30;
    return;
  case 2:
    *(undefined2 *)puVar26 = *(undefined2 *)puVar30;
    return;
  case 3:
    uVar7 = *(undefined1 *)((longlong)puVar30 + 2);
    *(undefined2 *)puVar26 = *(undefined2 *)puVar30;
    *(undefined1 *)((longlong)puVar26 + 2) = uVar7;
    return;
  case 4:
    *(undefined4 *)puVar26 = *(undefined4 *)puVar30;
    return;
  case 5:
    uVar7 = *(undefined1 *)((longlong)puVar30 + 4);
    *(undefined4 *)puVar26 = *(undefined4 *)puVar30;
    *(undefined1 *)((longlong)puVar26 + 4) = uVar7;
    return;
  case 6:
    uVar8 = *(undefined2 *)((longlong)puVar30 + 4);
    *(undefined4 *)puVar26 = *(undefined4 *)puVar30;
    *(undefined2 *)((longlong)puVar26 + 4) = uVar8;
    return;
  case 7:
    uVar8 = *(undefined2 *)((longlong)puVar30 + 4);
    uVar7 = *(undefined1 *)((longlong)puVar30 + 6);
    *(undefined4 *)puVar26 = *(undefined4 *)puVar30;
    *(undefined2 *)((longlong)puVar26 + 4) = uVar8;
    *(undefined1 *)((longlong)puVar26 + 6) = uVar7;
    return;
  case 8:
    *puVar26 = *puVar30;
    return;
  case 9:
    uVar7 = *(undefined1 *)(puVar30 + 1);
    *puVar26 = *puVar30;
    *(undefined1 *)(puVar26 + 1) = uVar7;
    return;
  case 10:
    uVar8 = *(undefined2 *)(puVar30 + 1);
    *puVar26 = *puVar30;
    *(undefined2 *)(puVar26 + 1) = uVar8;
    return;
  case 0xb:
    uVar8 = *(undefined2 *)(puVar30 + 1);
    uVar7 = *(undefined1 *)((longlong)puVar30 + 10);
    *puVar26 = *puVar30;
    *(undefined2 *)(puVar26 + 1) = uVar8;
    *(undefined1 *)((longlong)puVar26 + 10) = uVar7;
    return;
  case 0xc:
    uVar9 = *(undefined4 *)(puVar30 + 1);
    *puVar26 = *puVar30;
    *(undefined4 *)(puVar26 + 1) = uVar9;
    return;
  case 0xd:
    uVar9 = *(undefined4 *)(puVar30 + 1);
    uVar7 = *(undefined1 *)((longlong)puVar30 + 0xc);
    *puVar26 = *puVar30;
    *(undefined4 *)(puVar26 + 1) = uVar9;
    *(undefined1 *)((longlong)puVar26 + 0xc) = uVar7;
    return;
  case 0xe:
    uVar9 = *(undefined4 *)(puVar30 + 1);
    uVar8 = *(undefined2 *)((longlong)puVar30 + 0xc);
    *puVar26 = *puVar30;
    *(undefined4 *)(puVar26 + 1) = uVar9;
    *(undefined2 *)((longlong)puVar26 + 0xc) = uVar8;
    return;
  case 0xf:
    uVar9 = *(undefined4 *)(puVar30 + 1);
    uVar8 = *(undefined2 *)((longlong)puVar30 + 0xc);
    uVar7 = *(undefined1 *)((longlong)puVar30 + 0xe);
    *puVar26 = *puVar30;
    *(undefined4 *)(puVar26 + 1) = uVar9;
    *(undefined2 *)((longlong)puVar26 + 0xc) = uVar8;
    *(undefined1 *)((longlong)puVar26 + 0xe) = uVar7;
    return;
  }
  if (uVar31 < 0x21) {
    uVar10 = puVar30[1];
    puVar27 = (undefined8 *)((longlong)puVar30 + (uVar31 - 0x10));
    uVar11 = *puVar27;
    uVar12 = puVar27[1];
    *puVar26 = *puVar30;
    puVar26[1] = uVar10;
    puVar26 = (undefined8 *)((longlong)puVar26 + (uVar31 - 0x10));
    *puVar26 = uVar11;
    puVar26[1] = uVar12;
    return;
  }
  puVar27 = (undefined8 *)((longlong)puVar30 + uVar31);
  if (puVar26 <= puVar30) {
    puVar27 = puVar26;
  }
  if (puVar26 < puVar27) {
    uVar10 = *puVar30;
    uVar11 = puVar30[1];
    lVar33 = (longlong)puVar30 - (longlong)puVar26;
    puVar30 = (undefined8 *)((longlong)puVar26 + lVar33 + (uVar31 - 0x10));
    uVar12 = *puVar30;
    uVar13 = puVar30[1];
    puVar27 = (undefined8 *)((longlong)puVar26 + (uVar31 - 0x10));
    uVar32 = uVar31 - 0x10;
    puVar30 = puVar27;
    uVar34 = uVar12;
    uVar35 = uVar13;
    if (((ulonglong)puVar27 & 0xf) != 0) {
      puVar30 = (undefined8 *)((ulonglong)puVar27 & 0xfffffffffffffff0);
      uVar34 = *(undefined8 *)((longlong)puVar30 + lVar33);
      uVar35 = ((undefined8 *)((longlong)puVar30 + lVar33))[1];
      *puVar27 = uVar12;
      *(undefined8 *)((longlong)puVar26 + (uVar31 - 8)) = uVar13;
      uVar32 = (longlong)puVar30 - (longlong)puVar26;
    }
    uVar31 = uVar32 >> 7;
    if (uVar31 != 0) {
      *puVar30 = uVar34;
      puVar30[1] = uVar35;
      puVar27 = puVar30;
      while( true ) {
        puVar1 = (undefined8 *)((longlong)puVar27 + lVar33 + -0x10);
        uVar12 = puVar1[1];
        puVar30 = (undefined8 *)((longlong)puVar27 + lVar33 + -0x20);
        uVar13 = *puVar30;
        uVar34 = puVar30[1];
        puVar30 = puVar27 + -0x10;
        puVar27[-2] = *puVar1;
        puVar27[-1] = uVar12;
        puVar27[-4] = uVar13;
        puVar27[-3] = uVar34;
        puVar1 = (undefined8 *)((longlong)puVar27 + lVar33 + -0x30);
        uVar12 = puVar1[1];
        puVar2 = (undefined8 *)((longlong)puVar27 + lVar33 + -0x40);
        uVar13 = *puVar2;
        uVar34 = puVar2[1];
        uVar31 = uVar31 - 1;
        puVar27[-6] = *puVar1;
        puVar27[-5] = uVar12;
        puVar27[-8] = uVar13;
        puVar27[-7] = uVar34;
        puVar1 = (undefined8 *)((longlong)puVar27 + lVar33 + -0x50);
        uVar12 = puVar1[1];
        puVar2 = (undefined8 *)((longlong)puVar27 + lVar33 + -0x60);
        uVar13 = *puVar2;
        uVar34 = puVar2[1];
        puVar27[-10] = *puVar1;
        puVar27[-9] = uVar12;
        puVar27[-0xc] = uVar13;
        puVar27[-0xb] = uVar34;
        puVar1 = (undefined8 *)((longlong)puVar27 + lVar33 + -0x70);
        uVar12 = *puVar1;
        uVar13 = puVar1[1];
        uVar34 = *(undefined8 *)((longlong)puVar30 + lVar33);
        uVar35 = ((undefined8 *)((longlong)puVar30 + lVar33))[1];
        if (uVar31 == 0) break;
        puVar27[-0xe] = uVar12;
        puVar27[-0xd] = uVar13;
        *puVar30 = uVar34;
        puVar27[-0xf] = uVar35;
        puVar27 = puVar30;
      }
      puVar27[-0xe] = uVar12;
      puVar27[-0xd] = uVar13;
      uVar32 = uVar32 & 0x7f;
    }
    for (uVar31 = uVar32 >> 4; uVar31 != 0; uVar31 = uVar31 - 1) {
      *puVar30 = uVar34;
      puVar30[1] = uVar35;
      puVar30 = puVar30 + -2;
      uVar34 = *(undefined8 *)((longlong)puVar30 + lVar33);
      uVar35 = ((undefined8 *)((longlong)puVar30 + lVar33))[1];
    }
    if ((uVar32 & 0xf) != 0) {
      *puVar26 = uVar10;
      puVar26[1] = uVar11;
    }
    *puVar30 = uVar34;
    puVar30[1] = uVar35;
    return;
  }
  if (_DAT_1492dbf58 < 3) {
    if ((uVar31 < 0x801) || ((DAT_1496da1a4 & 2) == 0)) {
      if (0x80 < uVar31) {
        lVar33 = ((ulonglong)puVar26 & 0xf) - 0x10;
        puVar26 = (undefined8 *)((longlong)puVar26 - lVar33);
        puVar30 = (undefined8 *)((longlong)puVar30 - lVar33);
        uVar31 = uVar31 + lVar33;
        if (0x80 < uVar31) {
          do {
            uVar10 = puVar30[1];
            uVar11 = puVar30[2];
            uVar12 = puVar30[3];
            uVar13 = puVar30[4];
            uVar34 = puVar30[5];
            uVar35 = puVar30[6];
            uVar14 = puVar30[7];
            *puVar26 = *puVar30;
            puVar26[1] = uVar10;
            puVar26[2] = uVar11;
            puVar26[3] = uVar12;
            puVar26[4] = uVar13;
            puVar26[5] = uVar34;
            puVar26[6] = uVar35;
            puVar26[7] = uVar14;
            uVar10 = puVar30[9];
            uVar11 = puVar30[10];
            uVar12 = puVar30[0xb];
            uVar13 = puVar30[0xc];
            uVar34 = puVar30[0xd];
            uVar35 = puVar30[0xe];
            uVar14 = puVar30[0xf];
            puVar26[8] = puVar30[8];
            puVar26[9] = uVar10;
            puVar26[10] = uVar11;
            puVar26[0xb] = uVar12;
            puVar26[0xc] = uVar13;
            puVar26[0xd] = uVar34;
            puVar26[0xe] = uVar35;
            puVar26[0xf] = uVar14;
            puVar26 = puVar26 + 0x10;
            puVar30 = puVar30 + 0x10;
            uVar31 = uVar31 - 0x80;
          } while (0x7f < uVar31);
        }
      }
                    /* WARNING: Could not recover jumptable at 0x0001458e1106. Too many branches */
                    /* WARNING: Treating indirect jump as call */
      (*(code *)(IMAGE_DOS_HEADER_140000000.e_magic +
                *(uint *)(&UNK_148a40528 + (uVar31 + 0xf >> 4) * 4)))();
      return;
    }
  }
  else if (((uVar31 < 0x2001) || (0x180000 < uVar31)) || ((DAT_1496da1a4 & 2) == 0)) {
    uVar10 = *puVar30;
    uVar11 = puVar30[1];
    uVar12 = puVar30[2];
    uVar13 = puVar30[3];
    puVar27 = (undefined8 *)((longlong)puVar30 + (uVar31 - 0x20));
    uVar34 = *puVar27;
    uVar35 = puVar27[1];
    uVar14 = puVar27[2];
    uVar15 = puVar27[3];
    if (0x100 < uVar31) {
      lVar33 = ((ulonglong)puVar26 & 0x1f) - 0x20;
      pauVar24 = (undefined1 (*) [32])((longlong)puVar26 - lVar33);
      pauVar28 = (undefined1 (*) [32])((longlong)puVar30 - lVar33);
      uVar31 = uVar31 + lVar33;
      if (0x100 < uVar31) {
        if (0x180000 < uVar31) {
          do {
            uVar32 = uVar31;
            pauVar29 = pauVar28;
            pauVar25 = pauVar24;
            auVar3 = pauVar29[1];
            auVar4 = pauVar29[2];
            auVar5 = pauVar29[3];
            auVar6 = vmovntdq_avx(*pauVar29);
            *pauVar25 = auVar6;
            auVar3 = vmovntdq_avx(auVar3);
            pauVar25[1] = auVar3;
            auVar3 = vmovntdq_avx(auVar4);
            pauVar25[2] = auVar3;
            auVar3 = vmovntdq_avx(auVar5);
            pauVar25[3] = auVar3;
            auVar3 = pauVar29[5];
            auVar4 = pauVar29[6];
            auVar5 = pauVar29[7];
            auVar6 = vmovntdq_avx(pauVar29[4]);
            pauVar25[4] = auVar6;
            auVar3 = vmovntdq_avx(auVar3);
            pauVar25[5] = auVar3;
            auVar3 = vmovntdq_avx(auVar4);
            pauVar25[6] = auVar3;
            auVar3 = vmovntdq_avx(auVar5);
            pauVar25[7] = auVar3;
            pauVar24 = pauVar25 + 8;
            pauVar28 = pauVar29 + 8;
            uVar31 = uVar32 - 0x100;
          } while (0xff < uVar32 - 0x100);
          uVar31 = uVar32 - 0xe1 & 0xffffffffffffffe0;
          switch(uVar32) {
          case 0x1e1:
          case 0x1e2:
          case 0x1e3:
          case 0x1e4:
          case 0x1e5:
          case 0x1e6:
          case 0x1e7:
          case 0x1e8:
          case 0x1e9:
          case 0x1ea:
          case 0x1eb:
          case 0x1ec:
          case 0x1ed:
          case 0x1ee:
          case 0x1ef:
          case 0x1f0:
          case 0x1f1:
          case 0x1f2:
          case 499:
          case 500:
          case 0x1f5:
          case 0x1f6:
          case 0x1f7:
          case 0x1f8:
          case 0x1f9:
          case 0x1fa:
          case 0x1fb:
          case 0x1fc:
          case 0x1fd:
          case 0x1fe:
          case 0x1ff:
            auVar3 = vmovntdq_avx(*(undefined1 (*) [32])(*pauVar29 + uVar31));
            *(undefined1 (*) [32])(*pauVar25 + uVar31) = auVar3;
          case 0x1c1:
          case 0x1c2:
          case 0x1c3:
          case 0x1c4:
          case 0x1c5:
          case 0x1c6:
          case 0x1c7:
          case 0x1c8:
          case 0x1c9:
          case 0x1ca:
          case 0x1cb:
          case 0x1cc:
          case 0x1cd:
          case 0x1ce:
          case 0x1cf:
          case 0x1d0:
          case 0x1d1:
          case 0x1d2:
          case 0x1d3:
          case 0x1d4:
          case 0x1d5:
          case 0x1d6:
          case 0x1d7:
          case 0x1d8:
          case 0x1d9:
          case 0x1da:
          case 0x1db:
          case 0x1dc:
          case 0x1dd:
          case 0x1de:
          case 0x1df:
          case 0x1e0:
            auVar3 = vmovntdq_avx(*(undefined1 (*) [32])(pauVar29[1] + uVar31));
            *(undefined1 (*) [32])(pauVar25[1] + uVar31) = auVar3;
          case 0x1a1:
          case 0x1a2:
          case 0x1a3:
          case 0x1a4:
          case 0x1a5:
          case 0x1a6:
          case 0x1a7:
          case 0x1a8:
          case 0x1a9:
          case 0x1aa:
          case 0x1ab:
          case 0x1ac:
          case 0x1ad:
          case 0x1ae:
          case 0x1af:
          case 0x1b0:
          case 0x1b1:
          case 0x1b2:
          case 0x1b3:
          case 0x1b4:
          case 0x1b5:
          case 0x1b6:
          case 0x1b7:
          case 0x1b8:
          case 0x1b9:
          case 0x1ba:
          case 0x1bb:
          case 0x1bc:
          case 0x1bd:
          case 0x1be:
          case 0x1bf:
          case 0x1c0:
            auVar3 = vmovntdq_avx(*(undefined1 (*) [32])(pauVar29[2] + uVar31));
            *(undefined1 (*) [32])(pauVar25[2] + uVar31) = auVar3;
          case 0x181:
          case 0x182:
          case 0x183:
          case 0x184:
          case 0x185:
          case 0x186:
          case 0x187:
          case 0x188:
          case 0x189:
          case 0x18a:
          case 0x18b:
          case 0x18c:
          case 0x18d:
          case 0x18e:
          case 399:
          case 400:
          case 0x191:
          case 0x192:
          case 0x193:
          case 0x194:
          case 0x195:
          case 0x196:
          case 0x197:
          case 0x198:
          case 0x199:
          case 0x19a:
          case 0x19b:
          case 0x19c:
          case 0x19d:
          case 0x19e:
          case 0x19f:
          case 0x1a0:
            auVar3 = vmovntdq_avx(*(undefined1 (*) [32])(pauVar29[3] + uVar31));
            *(undefined1 (*) [32])(pauVar25[3] + uVar31) = auVar3;
          case 0x161:
          case 0x162:
          case 0x163:
          case 0x164:
          case 0x165:
          case 0x166:
          case 0x167:
          case 0x168:
          case 0x169:
          case 0x16a:
          case 0x16b:
          case 0x16c:
          case 0x16d:
          case 0x16e:
          case 0x16f:
          case 0x170:
          case 0x171:
          case 0x172:
          case 0x173:
          case 0x174:
          case 0x175:
          case 0x176:
          case 0x177:
          case 0x178:
          case 0x179:
          case 0x17a:
          case 0x17b:
          case 0x17c:
          case 0x17d:
          case 0x17e:
          case 0x17f:
          case 0x180:
            auVar3 = vmovntdq_avx(*(undefined1 (*) [32])(pauVar29[4] + uVar31));
            *(undefined1 (*) [32])(pauVar25[4] + uVar31) = auVar3;
          case 0x141:
          case 0x142:
          case 0x143:
          case 0x144:
          case 0x145:
          case 0x146:
          case 0x147:
          case 0x148:
          case 0x149:
          case 0x14a:
          case 0x14b:
          case 0x14c:
          case 0x14d:
          case 0x14e:
          case 0x14f:
          case 0x150:
          case 0x151:
          case 0x152:
          case 0x153:
          case 0x154:
          case 0x155:
          case 0x156:
          case 0x157:
          case 0x158:
          case 0x159:
          case 0x15a:
          case 0x15b:
          case 0x15c:
          case 0x15d:
          case 0x15e:
          case 0x15f:
          case 0x160:
            auVar3 = vmovntdq_avx(*(undefined1 (*) [32])(pauVar29[5] + uVar31));
            *(undefined1 (*) [32])(pauVar25[5] + uVar31) = auVar3;
          case 0x121:
          case 0x122:
          case 0x123:
          case 0x124:
          case 0x125:
          case 0x126:
          case 0x127:
          case 0x128:
          case 0x129:
          case 0x12a:
          case 299:
          case 300:
          case 0x12d:
          case 0x12e:
          case 0x12f:
          case 0x130:
          case 0x131:
          case 0x132:
          case 0x133:
          case 0x134:
          case 0x135:
          case 0x136:
          case 0x137:
          case 0x138:
          case 0x139:
          case 0x13a:
          case 0x13b:
          case 0x13c:
          case 0x13d:
          case 0x13e:
          case 0x13f:
          case 0x140:
            auVar3 = vmovntdq_avx(*(undefined1 (*) [32])(pauVar29[6] + uVar31));
            *(undefined1 (*) [32])(pauVar25[6] + uVar31) = auVar3;
          default:
            puVar30 = (undefined8 *)(pauVar25[-1] + uVar32);
            *puVar30 = uVar34;
            puVar30[1] = uVar35;
            puVar30[2] = uVar14;
            puVar30[3] = uVar15;
          case 0x100:
            *puVar26 = uVar10;
            puVar26[1] = uVar11;
            puVar26[2] = uVar12;
            puVar26[3] = uVar13;
            return;
          }
        }
        do {
          uVar10 = *(undefined8 *)(*pauVar28 + 8);
          uVar11 = *(undefined8 *)(*pauVar28 + 0x10);
          uVar12 = *(undefined8 *)(*pauVar28 + 0x18);
          uVar13 = *(undefined8 *)pauVar28[1];
          uVar34 = *(undefined8 *)(pauVar28[1] + 8);
          uVar35 = *(undefined8 *)(pauVar28[1] + 0x10);
          uVar14 = *(undefined8 *)(pauVar28[1] + 0x18);
          uVar15 = *(undefined8 *)pauVar28[2];
          uVar16 = *(undefined8 *)(pauVar28[2] + 8);
          uVar17 = *(undefined8 *)(pauVar28[2] + 0x10);
          uVar18 = *(undefined8 *)(pauVar28[2] + 0x18);
          uVar19 = *(undefined8 *)pauVar28[3];
          uVar20 = *(undefined8 *)(pauVar28[3] + 8);
          uVar21 = *(undefined8 *)(pauVar28[3] + 0x10);
          uVar22 = *(undefined8 *)(pauVar28[3] + 0x18);
          *(undefined8 *)*pauVar24 = *(undefined8 *)*pauVar28;
          *(undefined8 *)(*pauVar24 + 8) = uVar10;
          *(undefined8 *)(*pauVar24 + 0x10) = uVar11;
          *(undefined8 *)(*pauVar24 + 0x18) = uVar12;
          *(undefined8 *)pauVar24[1] = uVar13;
          *(undefined8 *)(pauVar24[1] + 8) = uVar34;
          *(undefined8 *)(pauVar24[1] + 0x10) = uVar35;
          *(undefined8 *)(pauVar24[1] + 0x18) = uVar14;
          *(undefined8 *)pauVar24[2] = uVar15;
          *(undefined8 *)(pauVar24[2] + 8) = uVar16;
          *(undefined8 *)(pauVar24[2] + 0x10) = uVar17;
          *(undefined8 *)(pauVar24[2] + 0x18) = uVar18;
          *(undefined8 *)pauVar24[3] = uVar19;
          *(undefined8 *)(pauVar24[3] + 8) = uVar20;
          *(undefined8 *)(pauVar24[3] + 0x10) = uVar21;
          *(undefined8 *)(pauVar24[3] + 0x18) = uVar22;
          uVar10 = *(undefined8 *)(pauVar28[4] + 8);
          uVar11 = *(undefined8 *)(pauVar28[4] + 0x10);
          uVar12 = *(undefined8 *)(pauVar28[4] + 0x18);
          uVar13 = *(undefined8 *)pauVar28[5];
          uVar34 = *(undefined8 *)(pauVar28[5] + 8);
          uVar35 = *(undefined8 *)(pauVar28[5] + 0x10);
          uVar14 = *(undefined8 *)(pauVar28[5] + 0x18);
          uVar15 = *(undefined8 *)pauVar28[6];
          uVar16 = *(undefined8 *)(pauVar28[6] + 8);
          uVar17 = *(undefined8 *)(pauVar28[6] + 0x10);
          uVar18 = *(undefined8 *)(pauVar28[6] + 0x18);
          uVar19 = *(undefined8 *)pauVar28[7];
          uVar20 = *(undefined8 *)(pauVar28[7] + 8);
          uVar21 = *(undefined8 *)(pauVar28[7] + 0x10);
          uVar22 = *(undefined8 *)(pauVar28[7] + 0x18);
          *(undefined8 *)pauVar24[4] = *(undefined8 *)pauVar28[4];
          *(undefined8 *)(pauVar24[4] + 8) = uVar10;
          *(undefined8 *)(pauVar24[4] + 0x10) = uVar11;
          *(undefined8 *)(pauVar24[4] + 0x18) = uVar12;
          *(undefined8 *)pauVar24[5] = uVar13;
          *(undefined8 *)(pauVar24[5] + 8) = uVar34;
          *(undefined8 *)(pauVar24[5] + 0x10) = uVar35;
          *(undefined8 *)(pauVar24[5] + 0x18) = uVar14;
          *(undefined8 *)pauVar24[6] = uVar15;
          *(undefined8 *)(pauVar24[6] + 8) = uVar16;
          *(undefined8 *)(pauVar24[6] + 0x10) = uVar17;
          *(undefined8 *)(pauVar24[6] + 0x18) = uVar18;
          *(undefined8 *)pauVar24[7] = uVar19;
          *(undefined8 *)(pauVar24[7] + 8) = uVar20;
          *(undefined8 *)(pauVar24[7] + 0x10) = uVar21;
          *(undefined8 *)(pauVar24[7] + 0x18) = uVar22;
          pauVar24 = pauVar24 + 8;
          pauVar28 = pauVar28 + 8;
          uVar31 = uVar31 - 0x100;
        } while (0xff < uVar31);
      }
    }
                    /* WARNING: Could not recover jumptable at 0x0001458e0e62. Too many branches */
                    /* WARNING: Treating indirect jump as call */
    (*(code *)(IMAGE_DOS_HEADER_140000000.e_magic +
              *(uint *)(&UNK_148a404e0 + (uVar31 + 0x1f >> 5) * 4)))();
    return;
  }
  for (; uVar31 != 0; uVar31 = uVar31 - 1) {
    *(undefined1 *)puVar26 = *(undefined1 *)puVar30;
    puVar30 = (undefined8 *)((longlong)puVar30 + 1);
    puVar26 = (undefined8 *)((longlong)puVar26 + 1);
  }
  return;
}


