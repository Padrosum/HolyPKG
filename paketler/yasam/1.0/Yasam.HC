// Conway'in Yaşam Oyunu. Fare: hücre koy. Boşluk: durdur. R: rastgele. C: temizle. Q: çık.
I64 YS_EN = 80;
I64 YS_BOY = 56;
I64 YS_KARE = 8;

// Yazılar bir kez oluşturulur: döngüdeki "..." her karede bellek ayırır.
U8 *YsNesil = "Nesil %d%s", *YsDurdu = "  (durdu)", *YsBos = "";
U8 *YsYardim = "Fare: ekle  Boşluk: dur  R: rastgele  C: temizle  Q: çık";
U8 YsA[4480];  // YS_EN * YS_BOY
U8 YsB[4480];

U0 YsRastgele()
{
  I64 i;
  for (i = 0; i < YS_EN * YS_BOY; i++) YsA[i] = Rand % 4 == 0;
}

// Kenarlar karşı kenara bağlıdır.
U0 YsAdim()
{
  I64 x, y, n, ust, alt, sol, sag;
  for (y = 0; y < YS_BOY; y++) {
    ust = (y + YS_BOY - 1) % YS_BOY * YS_EN;
    alt = (y + 1) % YS_BOY * YS_EN;
    for (x = 0; x < YS_EN; x++) {
      sol = (x + YS_EN - 1) % YS_EN;
      sag = (x + 1) % YS_EN;
      n = YsA[ust + sol] + YsA[ust + x] + YsA[ust + sag]
        + YsA[y * YS_EN + sol] + YsA[y * YS_EN + sag]
        + YsA[alt + sol] + YsA[alt + x] + YsA[alt + sag];
      YsB[y * YS_EN + x] = n == 3 || n == 2 && YsA[y * YS_EN + x];
    }
  }
  MemCpy(YsA, YsB, YS_EN * YS_BOY);
}

U0 YsCiz(I64 nesil, Bool dur)
{
  I64 x, y;
  GrRect(0, 0, 640, 480, 0);
  for (y = 0; y < YS_BOY; y++)
    for (x = 0; x < YS_EN; x++)
      if (YsA[y * YS_EN + x]) GrRect(x * YS_KARE, y * YS_KARE, YS_KARE - 1, YS_KARE - 1, 10);
  U8 *yazi = StrPrint(YsNesil, nesil, dur ? YsDurdu : YsBos);
  GrPrint(8, 456, yazi, 15);
  Free(yazi);
  GrPrint(180, 456, YsYardim, 7);
  GrFlip;
}

U0 Yasam()
{
  I64 c, x, y, nesil = 0;
  Bool dur = FALSE;
  WinMax(1);
  WinArea(640, 480);
  Seed(Now);
  YsRastgele;
  while (TRUE) {
    c = KeyScan;
    if (c == 'q' || c == 'Q' || c == 27) break;
    if (c == ' ') dur = !dur;
    if (c == 'r' || c == 'R') { YsRastgele; nesil = 0; }
    if (c == 'c' || c == 'C') { MemSet(YsA, 0, YS_EN * YS_BOY); nesil = 0; }
    x = MsX / YS_KARE;
    y = MsY / YS_KARE;
    if (MsBtn & 1 && x >= 0 && x < YS_EN && y >= 0 && y < YS_BOY) YsA[y * YS_EN + x] = 1;
    if (!dur) {
      YsAdim;
      nesil++;
    }
    YsCiz(nesil, dur);
    Sleep(30);
  }
  GrCls;
}

Yasam;
WinClose;
