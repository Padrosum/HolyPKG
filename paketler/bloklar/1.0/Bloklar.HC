// Düşen bloklar. Sol, sağ: kaydır. Yukarı: döndür. Aşağı: hızlandır. Boşluk: bırak.
// P: duraklat. R: yeniden. Q ya da Esc: çık.
I64 BL_EN = 10, BL_BOY = 20, BL_KARE = 21, BL_SOL = 215, BL_UST = 30;
I64 BL_YUKARI = 0x1F0048, BL_SAG = 0x1F004D, BL_ASAGI = 0x1F0050, BL_SOLA = 0x1F004B;

U8 BlAlan[200];       // 0 boş, yoksa renk
I64 BlSekil[56];      // 7 şekil, 4 kare, x ve y; (0,0) dönme merkezi
I64 BlRenk[7];
I64 BlX[4], BlY[4];   // düşen parçanın kareleri, merkeze göre
I64 BlPx, BlPy, BlTur, BlSonraki;
I64 BlPuan, BlSatir, BlBitti, BlDurak;

U8 *BlAd = "BLOKLAR", *BlMPuan = "Puan   %d", *BlMSatir = "Satır  %d", *BlMSeviye = "Seviye %d";
U8 *BlMSonraki = "Sonraki", *BlMBitti = "OYUN BİTTİ", *BlMYeniden = "R: yeniden", *BlMDurak = "DURAKLATILDI";
U8 *BlY1 = "Oklar: kaydır, döndür", *BlY2 = "Boşluk: bırak", *BlY3 = "P: duraklat", *BlY4 = "Q: çık";

U0 BlKoy(I64 t, I64 renk, I64 x0, I64 y0, I64 x1, I64 y1, I64 x2, I64 y2, I64 x3, I64 y3)
{
  I64 i = t * 8;
  BlRenk[t] = renk;
  BlSekil[i] = x0;     BlSekil[i + 1] = y0;
  BlSekil[i + 2] = x1; BlSekil[i + 3] = y1;
  BlSekil[i + 4] = x2; BlSekil[i + 5] = y2;
  BlSekil[i + 6] = x3; BlSekil[i + 7] = y3;
}
BlKoy(0, 11, -1, 0, 0, 0, 1, 0, 2, 0);
BlKoy(1, 14, 0, 0, 1, 0, 0, 1, 1, 1);
BlKoy(2, 13, -1, 0, 0, 0, 1, 0, 0, 1);
BlKoy(3, 10, 0, 0, 1, 0, -1, 1, 0, 1);
BlKoy(4, 12, -1, 0, 0, 0, 0, 1, 1, 1);
BlKoy(5, 9, -1, 0, 0, 0, 1, 0, 1, 1);
BlKoy(6, 6, -1, 0, 0, 0, 1, 0, -1, 1);

Bool BlSigar(I64 px, I64 py)
{
  I64 i, x, y;
  for (i = 0; i < 4; i++) {
    x = px + BlX[i];
    y = py + BlY[i];
    if (x < 0 || x >= BL_EN || y >= BL_BOY) return FALSE;
    if (y >= 0 && BlAlan[y * BL_EN + x]) return FALSE;
  }
  return TRUE;
}

U0 BlYeni()
{
  I64 i;
  BlTur = BlSonraki;
  BlSonraki = Rand % 7;
  for (i = 0; i < 4; i++) {
    BlX[i] = BlSekil[BlTur * 8 + i * 2];
    BlY[i] = BlSekil[BlTur * 8 + i * 2 + 1];
  }
  BlPx = 4;
  BlPy = 0;
  if (!BlSigar(BlPx, BlPy)) {
    BlBitti = TRUE;
    Boom;
  }
}

U0 BlSifirla()
{
  MemSet(BlAlan, 0, 200);
  BlPuan = 0;
  BlSatir = 0;
  BlBitti = FALSE;
  BlDurak = FALSE;
  BlSonraki = Rand % 7;
  BlYeni;
}

// Saat yönünde döndürür; duvara sıkışırsa bir kare yana kaymayı dener.
U0 BlDondur()
{
  I64 i, t;
  if (BlTur == 1) return;
  for (i = 0; i < 4; i++) {
    t = BlX[i];
    BlX[i] = -BlY[i];
    BlY[i] = t;
  }
  if (BlSigar(BlPx, BlPy)) return;
  if (BlSigar(BlPx - 1, BlPy)) {
    BlPx--;
    return;
  }
  if (BlSigar(BlPx + 1, BlPy)) {
    BlPx++;
    return;
  }
  for (i = 0; i < 4; i++) {
    t = BlX[i];
    BlX[i] = BlY[i];
    BlY[i] = -t;
  }
}

U0 BlYerlestir()
{
  I64 i, x, y, k, n = 0;
  Bool dolu;
  for (i = 0; i < 4; i++) {
    y = BlPy + BlY[i];
    if (y >= 0) BlAlan[y * BL_EN + BlPx + BlX[i]] = BlRenk[BlTur];
  }
  y = BL_BOY - 1;
  while (y >= 0) {
    dolu = TRUE;
    for (x = 0; x < BL_EN; x++)
      if (!BlAlan[y * BL_EN + x]) dolu = FALSE;
    if (dolu) {
      for (k = y * BL_EN + BL_EN - 1; k >= BL_EN; k--) BlAlan[k] = BlAlan[k - BL_EN];
      for (k = 0; k < BL_EN; k++) BlAlan[k] = 0;
      n++;
    } else
      y--;
  }
  if (n) {
    BlSatir += n;
    BlPuan += n * n * 100;
    Coin;
  }
  BlYeni;
}

U0 BlKareCiz(I64 x, I64 y, I64 renk) { GrRect(x, y, BL_KARE - 1, BL_KARE - 1, renk); }

U0 BlSayi(I64 x, I64 y, U8 *bicim, I64 n)
{
  U8 *s = StrPrint(bicim, n);
  GrPrint(x, y, s, 15);
  Free(s);
}

U0 BlCiz()
{
  I64 i, x, y;
  GrRect(0, 0, 640, 480, 0);
  GrRect(BL_SOL - 4, BL_UST - 4, BL_EN * BL_KARE + 7, BL_BOY * BL_KARE + 7, 7);
  GrRect(BL_SOL - 1, BL_UST - 1, BL_EN * BL_KARE + 1, BL_BOY * BL_KARE + 1, 0);
  for (y = 0; y < BL_BOY; y++)
    for (x = 0; x < BL_EN; x++)
      if (BlAlan[y * BL_EN + x]) BlKareCiz(BL_SOL + x * BL_KARE, BL_UST + y * BL_KARE, BlAlan[y * BL_EN + x]);
  if (!BlBitti)
    for (i = 0; i < 4; i++)
      if (BlPy + BlY[i] >= 0)
        BlKareCiz(BL_SOL + (BlPx + BlX[i]) * BL_KARE, BL_UST + (BlPy + BlY[i]) * BL_KARE, BlRenk[BlTur]);
  GrPrint(40, 34, BlAd, 14);
  BlSayi(40, 70, BlMPuan, BlPuan);
  BlSayi(40, 90, BlMSatir, BlSatir);
  BlSayi(40, 110, BlMSeviye, BlSatir / 10 + 1);
  GrPrint(460, 34, BlMSonraki, 15);
  for (i = 0; i < 4; i++)
    BlKareCiz(490 + BlSekil[BlSonraki * 8 + i * 2] * BL_KARE, 60 + BlSekil[BlSonraki * 8 + i * 2 + 1] * BL_KARE, BlRenk[BlSonraki]);
  GrPrint(24, 380, BlY1, 7);
  GrPrint(24, 396, BlY2, 7);
  GrPrint(24, 412, BlY3, 7);
  GrPrint(24, 428, BlY4, 7);
  if (BlDurak) GrPrint(460, 200, BlMDurak, 14);
  if (BlBitti) {
    GrPrint(460, 200, BlMBitti, 12);
    GrPrint(460, 220, BlMYeniden, 15);
  }
  GrFlip;
}

U0 Bloklar()
{
  I64 c, son, bekle;
  WinMax(1);
  WinArea(640, 480);
  Seed(Now);
  BlSifirla;
  son = Ticks;
  while (TRUE) {
    c = KeyScan & 0x1FFFFF;
    if (c == 'q' || c == 'Q' || c == 27) break;
    if (c == 'r' || c == 'R') BlSifirla;
    if (c == 'p' || c == 'P') BlDurak = !BlDurak;
    if (!BlBitti && !BlDurak) {
      if (c == BL_SOLA && BlSigar(BlPx - 1, BlPy)) BlPx--;
      if (c == BL_SAG && BlSigar(BlPx + 1, BlPy)) BlPx++;
      if (c == BL_YUKARI) BlDondur;
      if (c == BL_ASAGI && BlSigar(BlPx, BlPy + 1)) {
        BlPy++;
        son = Ticks;
      }
      if (c == ' ') {
        while (BlSigar(BlPx, BlPy + 1)) BlPy++;
        BlYerlestir;
        son = Ticks;
      }
      bekle = 600 - BlSatir / 10 * 60;
      if (bekle < 80) bekle = 80;
      if (!BlBitti && Ticks - son >= bekle) {
        son = Ticks;
        if (BlSigar(BlPx, BlPy + 1)) BlPy++;
        else BlYerlestir;
      }
    }
    BlCiz;
    Sleep(15);
  }
  GrCls;
}

Bloklar;
WinClose;
