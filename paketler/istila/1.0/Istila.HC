// İstila. Sol, sağ ok ya da A, D: git. Boşluk: ateş. P: duraklat. R: yeniden. Q ya da Esc: çık.
I64 IS_EN = 11, IS_BOY = 5, IS_ADIM_X = 40, IS_ADIM_Y = 28;

U8 IsPx[1920];              // 5 resim * 24 * 16: üç uzaylı, gemi, ödül gemisi
U8 IsVar[55];               // yaşayan uzaylılar
U8 IsSiper[384];            // 4 siper * 12 * 8 parça, her parça 4 nokta
I64 IsX, IsY, IsYon;        // sürünün sol üst köşesi
I64 IsKalan, IsSonAdim;
I64 IsGemi, IsCan, IsPuan, IsRekor, IsDalga;
I64 IsMx, IsMy;             // mermi; yoksa y = -1
I64 IsBx[4], IsBy[4];       // bombalar; yoksa y = -1
I64 IsOdul, IsOdulPuan;     // ödül gemisinin x'i; yoksa -100
I64 IsVuruldu;              // vurulduktan sonraki dokunulmazlığın bitişi
I64 IsDurum;                // 0 oyun, 1 duraklatıldı, 2 bitti
I64 IsYx[60], IsYy[60];     // yıldızlar

U8 *IsYol = "/Home/Istila.skor";
U8 *IsMPuan = "PUAN %d", *IsMRekor = "REKOR %d", *IsMDalga = "DALGA %d", *IsMCan = "CAN %d";
U8 *IsMBitti = "OYUN BİTTİ", *IsMYeniden = "R: yeniden   Q: çık", *IsMDurak = "DURAKLATILDI - devam için P";

U0 IsSatir(I64 no, I64 y, U8 *s, I64 renk)
{
  I64 x, i, j;
  for (x = 0; x < 12; x++)
    for (j = 0; j < 2; j++)
      for (i = 0; i < 2; i++)
        IsPx[no * 384 + (y * 2 + j) * 24 + x * 2 + i] = s[x] == '#' ? renk : 255;
}
IsSatir(0, 0, "....####....", 13);
IsSatir(0, 1, "..########..", 13);
IsSatir(0, 2, ".##########.", 13);
IsSatir(0, 3, ".##..##..##.", 13);
IsSatir(0, 4, ".##########.", 13);
IsSatir(0, 5, "...#.##.#...", 13);
IsSatir(0, 6, "..#.#..#.#..", 13);
IsSatir(0, 7, ".#.#....#.#.", 13);
IsSatir(1, 0, "..#......#..", 11);
IsSatir(1, 1, "#..#....#..#", 11);
IsSatir(1, 2, "#.########.#", 11);
IsSatir(1, 3, "###.####.###", 11);
IsSatir(1, 4, "############", 11);
IsSatir(1, 5, "..########..", 11);
IsSatir(1, 6, "..#......#..", 11);
IsSatir(1, 7, ".#........#.", 11);
IsSatir(2, 0, "...######...", 10);
IsSatir(2, 1, ".##########.", 10);
IsSatir(2, 2, "############", 10);
IsSatir(2, 3, "##..####..##", 10);
IsSatir(2, 4, "############", 10);
IsSatir(2, 5, "..###..###..", 10);
IsSatir(2, 6, ".##..##..##.", 10);
IsSatir(2, 7, "..##....##..", 10);
IsSatir(3, 0, ".....##.....", 15);
IsSatir(3, 1, ".....##.....", 15);
IsSatir(3, 2, "....####....", 15);
IsSatir(3, 3, "...######...", 15);
IsSatir(3, 4, ".##########.", 15);
IsSatir(3, 5, "############", 15);
IsSatir(3, 6, "############", 15);
IsSatir(3, 7, "##.##..##.##", 15);
IsSatir(4, 0, "............", 12);
IsSatir(4, 1, "....####....", 12);
IsSatir(4, 2, "..########..", 12);
IsSatir(4, 3, ".#.##.##.##.", 12);
IsSatir(4, 4, "############", 12);
IsSatir(4, 5, "..##.##.##..", 12);
IsSatir(4, 6, "...#....#...", 12);
IsSatir(4, 7, "............", 12);

I64 IsRekorOku()
{
  I64 i, v = 0;
  if (!FileExists(IsYol)) return 0;
  U8 *s = FileRead(IsYol);
  for (i = 0; i < 12 && s[i] >= '0' && s[i] <= '9'; i++) v = v * 10 + s[i] - '0';
  Free(s);
  return v;
}

U0 IsRekorYaz()
{
  U8 *s;
  if (IsPuan <= IsRekor) return;
  IsRekor = IsPuan;
  s = StrPrint("%d", IsRekor);
  FileWrite(IsYol, s, StrLen(s));
  Free(s);
}

U0 IsDalgaKur()
{
  I64 i, x, y;
  for (i = 0; i < 55; i++) IsVar[i] = 1;
  IsKalan = 55;
  IsX = 40;
  IsY = 60 + (IsDalga > 5 ? 5 : IsDalga) * 16;
  IsYon = 1;
  IsMy = -1;
  for (i = 0; i < 4; i++) IsBy[i] = -1;
  IsOdul = -100;
  for (i = 0; i < 4; i++)
    for (y = 0; y < 8; y++)
      for (x = 0; x < 12; x++)
        IsSiper[i * 96 + y * 12 + x] = !(y >= 5 && x >= 3 && x < 9) && !(y == 0 && (x < 2 || x > 9)) && !(y == 1 && (x < 1 || x > 10));
  IsSonAdim = Ticks;
}

U0 IsYeni()
{
  IsRekorYaz;
  IsPuan = 0;
  IsCan = 3;
  IsDalga = 0;
  IsGemi = 308;
  IsVuruldu = 0;
  IsDurum = 0;
  IsDalgaKur;
}

// Nokta sipere denk geliyorsa parçayı koparır.
Bool IsSiperVur(I64 x, I64 y)
{
  I64 i, sx, sy = y - 370;
  if (sy < 0 || sy >= 32) return FALSE;
  for (i = 0; i < 4; i++) {
    sx = x - 92 - i * 136;
    if (sx >= 0 && sx < 48 && IsSiper[i * 96 + sy / 4 * 12 + sx / 4]) {
      IsSiper[i * 96 + sy / 4 * 12 + sx / 4] = 0;
      return TRUE;
    }
  }
  return FALSE;
}

U0 IsBitir()
{
  IsDurum = 2;
  IsRekorYaz;
}

U0 IsCanGit()
{
  if (Ticks < IsVuruldu) return;
  IsCan--;
  IsVuruldu = Ticks + 1500;
  Boom;
  if (IsCan <= 0) IsBitir;
}

// Sürü bir adım yürür; kenara varınca iner ve döner.
U0 IsYuru()
{
  I64 i, x, y, sol = 999, sag = -1, alt = 0;
  for (i = 0; i < 55; i++)
    if (IsVar[i]) {
      x = i % IS_EN;
      y = i / IS_EN;
      if (x < sol) sol = x;
      if (x > sag) sag = x;
      if (y > alt) alt = y;
    }
  if (IsX + sag * IS_ADIM_X + 24 + 6 * IsYon > 632 || IsX + sol * IS_ADIM_X + 6 * IsYon < 8) {
    IsYon = -IsYon;
    IsY += 12;
  } else
    IsX += 6 * IsYon;
  if (IsY + alt * IS_ADIM_Y + 16 >= 424) {
    IsCan = 0;
    Boom;
    IsBitir;
    return;
  }
  // Rastgele bir sütunun en alttaki uzaylısı bomba atar.
  if (Rand % 100 < 22 + IsDalga * 6) {
    x = Rand % IS_EN;
    for (y = IS_BOY - 1; y >= 0 && !IsVar[y * IS_EN + x]; y--);
    if (y >= 0)
      for (i = 0; i < 4; i++)
        if (IsBy[i] < 0) {
          IsBx[i] = IsX + x * IS_ADIM_X + 12;
          IsBy[i] = IsY + y * IS_ADIM_Y + 16;
          break;
        }
  }
}

U0 IsMermi()
{
  I64 n, x, y, k;
  for (n = 0; n < 2 && IsMy >= 0; n++) {
    IsMy -= 4;
    if (IsMy < 24) IsMy = -1;
    else if (IsSiperVur(IsMx, IsMy)) IsMy = -1;
    else if (IsOdul > -100 && IsMy < 44 && IsMx >= IsOdul && IsMx < IsOdul + 24) {
      IsPuan += IsOdulPuan;
      IsOdul = -100;
      IsMy = -1;
      Coin;
    } else {
      x = IsMx - IsX;
      y = IsMy - IsY;
      if (x >= 0 && y >= 0 && x % IS_ADIM_X < 24 && y % IS_ADIM_Y < 16) {
        x /= IS_ADIM_X;
        y /= IS_ADIM_Y;
        k = y * IS_EN + x;
        if (x < IS_EN && y < IS_BOY && IsVar[k]) {
          IsVar[k] = 0;
          IsKalan--;
          IsPuan += y == 0 ? 30 : y < 3 ? 20 : 10;
          IsMy = -1;
          Sweep(400, 120, 60);
        }
      }
    }
  }
}

U0 IsAdim()
{
  I64 i, bekle;
  if (KeyDown(203) || KeyDown(30)) IsGemi -= 4;
  if (KeyDown(205) || KeyDown(32)) IsGemi += 4;
  if (IsGemi < 8) IsGemi = 8;
  if (IsGemi > 608) IsGemi = 608;
  if (KeyDown(57) && IsMy < 0) {
    IsMx = IsGemi + 12;
    IsMy = 424;
    Sweep(1200, 500, 60);
  }
  IsMermi;
  for (i = 0; i < 4; i++)
    if (IsBy[i] >= 0) {
      IsBy[i] += 3;
      if (IsSiperVur(IsBx[i], IsBy[i] + 6)) IsBy[i] = -1;
      else if (IsBy[i] + 8 >= 428 && IsBy[i] < 444 && IsBx[i] >= IsGemi && IsBx[i] < IsGemi + 24) {
        IsBy[i] = -1;
        IsCanGit;
      } else if (IsBy[i] > 450) IsBy[i] = -1;
    }
  if (IsOdul > -100) {
    IsOdul += 2;
    if (IsOdul > 640) IsOdul = -100;
  } else if (Rand % 1200 == 0) {
    IsOdul = -24;
    IsOdulPuan = 50 * (1 + Rand % 4);
  }
  if (!IsKalan) {
    IsDalga++;
    IsPuan += 100;
    Jump;
    IsDalgaKur;
  }
  // Uzaylı azaldıkça hızlanır.
  bekle = 30 + IsKalan * 11 - IsDalga * 20;
  if (bekle < 25) bekle = 25;
  if (Ticks - IsSonAdim >= bekle) {
    IsSonAdim = Ticks;
    IsYuru;
  }
}

U0 IsYaz(I64 x, I64 y, U8 *bicim, I64 n)
{
  U8 *s = StrPrint(bicim, n);
  GrPrint(x, y, s, 15);
  Free(s);
}

U0 IsCiz()
{
  I64 i, x, y;
  GrRect(0, 0, 640, 480, 0);
  for (i = 0; i < 60; i++) GrPlot(IsYx[i], IsYy[i], i % 3 ? 8 : 7);
  IsYaz(8, 8, IsMPuan, IsPuan);
  IsYaz(200, 8, IsMRekor, IsPuan > IsRekor ? IsPuan : IsRekor);
  IsYaz(400, 8, IsMDalga, IsDalga + 1);
  IsYaz(560, 8, IsMCan, IsCan);
  if (IsOdul > -100) GrSprite(IsOdul, 28, 24, 16, IsPx + 1536, 0);
  for (i = 0; i < 55; i++)
    if (IsVar[i]) {
      y = i / IS_EN;
      GrSprite(IsX + i % IS_EN * IS_ADIM_X, IsY + y * IS_ADIM_Y, 24, 16, IsPx + (y == 0 ? 0 : y < 3 ? 384 : 768), 0);
    }
  for (i = 0; i < 4; i++)
    for (y = 0; y < 8; y++)
      for (x = 0; x < 12; x++)
        if (IsSiper[i * 96 + y * 12 + x]) GrRect(92 + i * 136 + x * 4, 370 + y * 4, 4, 4, 2);
  if (IsCan > 0 && (Ticks >= IsVuruldu || Ticks / 100 % 2)) GrSprite(IsGemi, 428, 24, 16, IsPx + 1152, 0);
  if (IsMy >= 0) GrRect(IsMx - 1, IsMy, 2, 8, 14);
  for (i = 0; i < 4; i++)
    if (IsBy[i] >= 0) GrRect(IsBx[i] - 1, IsBy[i], 3, 8, 12);
  GrRect(0, 456, 640, 2, 2);
  if (IsDurum == 1) GrPrint(212, 236, IsMDurak, 14);
  if (IsDurum == 2) {
    GrRect(216, 216, 208, 56, 4);
    GrPrint(280, 228, IsMBitti, 15);
    GrPrint(244, 248, IsMYeniden, 14);
  }
  GrFlip;
}

U0 Istila()
{
  I64 c, i, t;
  WinMax(1);
  WinArea(640, 480);
  Seed(Now);
  for (i = 0; i < 60; i++) {
    IsYx[i] = Rand % 640;
    IsYy[i] = 24 + Rand % 420;
  }
  IsPuan = 0;
  IsRekor = IsRekorOku;
  IsYeni;
  t = Ticks;
  while (TRUE) {
    c = KeyScan;
    if (c == 'q' || c == 'Q' || c == 27) break;
    if (c == 'r' || c == 'R') IsYeni;
    if ((c == 'p' || c == 'P') && IsDurum < 2) IsDurum = !IsDurum;
    // Çizim gecikse de oyun aynı hızda aksın.
    for (i = 0; i < 4 && Ticks - t >= 16; i++) {
      t += 16;
      if (!IsDurum) IsAdim;
    }
    if (Ticks - t > 100) t = Ticks;
    IsCiz;
    Sleep(8);
  }
  IsRekorYaz;
  while (KeyScan) {}
  GrCls;
}

Istila;
WinClose;
