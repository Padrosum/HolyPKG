// Piyano. A S D F G H J K: beyaz tuşlar. W E T Y U: siyah tuşlar. Z, X: oktav. Q ya da Esc: çık.
// Hoparlör aynı anda tek ses verir; son basılan tuş duyulur.
I64 PiTara[13];   // yarım ses sırasıyla klavye tarama numaraları, do'dan do'ya
PiTara[0] = 30; PiTara[1] = 17; PiTara[2] = 31; PiTara[3] = 18; PiTara[4] = 32; PiTara[5] = 33; PiTara[6] = 20;
PiTara[7] = 34; PiTara[8] = 21; PiTara[9] = 35; PiTara[10] = 22; PiTara[11] = 36; PiTara[12] = 37;
I64 PiYer[13];    // beyaz tuşun sırası; siyahlar için -1 - soldaki beyazın sırası
PiYer[0] = 0; PiYer[1] = -1; PiYer[2] = 1; PiYer[3] = -2; PiYer[4] = 2; PiYer[5] = 3; PiYer[6] = -4;
PiYer[7] = 4; PiYer[8] = -5; PiYer[9] = 5; PiYer[10] = -6; PiYer[11] = 6; PiYer[12] = 7;
F64 PiHz[13];     // 4. oktav
PiHz[0] = 261.63; PiHz[1] = 277.18; PiHz[2] = 293.66; PiHz[3] = 311.13; PiHz[4] = 329.63; PiHz[5] = 349.23;
PiHz[6] = 369.99; PiHz[7] = 392.0; PiHz[8] = 415.3; PiHz[9] = 440.0; PiHz[10] = 466.16; PiHz[11] = 493.88; PiHz[12] = 523.25;

U8 *PiHarf = "AWSEDFTGYHUJK";
U8 *PiAd = "PİYANO", *PiOktav = "Oktav: %d", *PiYardim = "Harflerle çal   Z / X: oktav   Q: çık";
U8 PiYazi[2];

U0 PiTus(I64 i, I64 calan)
{
  I64 x;
  PiYazi[0] = PiHarf[i];
  PiYazi[1] = 0;
  if (PiYer[i] >= 0) {
    x = 80 + PiYer[i] * 60;
    GrRect(x, 120, 58, 240, i == calan ? 14 : 15);
    GrPrint(x + 25, 336, PiYazi, 0);
  } else {
    x = 80 - PiYer[i] * 60 - 19;
    GrRect(x, 120, 36, 150, i == calan ? 12 : 8);
    GrPrint(x + 14, 246, PiYazi, 15);
  }
}

U0 PiCiz(I64 calan, I64 oktav)
{
  I64 i;
  U8 *s = StrPrint(PiOktav, oktav);
  GrRect(0, 0, 640, 480, 0);
  GrPrint(80, 60, PiAd, 14);
  GrPrint(80, 84, s, 15);
  Free(s);
  for (i = 0; i < 13; i++)
    if (PiYer[i] >= 0) PiTus(i, calan);
  for (i = 0; i < 13; i++)
    if (PiYer[i] < 0) PiTus(i, calan);
  GrPrint(80, 400, PiYardim, 7);
  GrFlip;
}

U0 Piyano()
{
  I64 i, c, calan = -1, oktav = 4, eskiOktav = 0, eskiCalan = -2;
  Bool basili[13];
  F64 hz;
  for (i = 0; i < 13; i++) basili[i] = FALSE;
  WinMax(1);
  WinArea(640, 480);
  while (TRUE) {
    c = KeyScan;
    if (c == 'q' || c == 'Q' || c == 27) break;
    if ((c == 'z' || c == 'Z') && oktav > 2) oktav--;
    if ((c == 'x' || c == 'X') && oktav < 7) oktav++;
    for (i = 0; i < 13; i++) {
      if (KeyDown(PiTara[i])) {
        if (!basili[i]) calan = i;
        basili[i] = TRUE;
      } else
        basili[i] = FALSE;
    }
    if (calan >= 0 && !basili[calan]) {
      calan = -1;
      for (i = 0; i < 13; i++)
        if (basili[i]) calan = i;
    }
    if (calan != eskiCalan || oktav != eskiOktav) {
      if (calan < 0) Snd(0);
      else {
        hz = PiHz[calan];
        for (i = 4; i < oktav; i++) hz *= 2.0;
        for (i = oktav; i < 4; i++) hz /= 2.0;
        Snd(ToI64(hz));
      }
      eskiCalan = calan;
      eskiOktav = oktav;
      PiCiz(calan, oktav);
    }
    Sleep(5);
  }
  Snd(0);
  while (KeyScan) {}
  GrCls;
}

Piyano;
WinClose;
