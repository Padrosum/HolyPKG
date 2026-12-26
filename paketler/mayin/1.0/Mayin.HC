// Mayın tarlası. Sol düğme: aç. Sağ düğme: bayrak. R: yeni oyun. Q ya da Esc: çık.
I64 MY_EN = 20, MY_BOY = 14, MY_KARE = 28, MY_SOL = 40, MY_UST = 48, MY_MAYIN = 40;

U8 MyMayin[280], MyAcik[280], MyBayrak[280], MySayi[280];
I64 MyYigin[280];
I64 MyKalan, MyBayrakSay, MyDurum;  // durum: 0 ilk tıklama bekleniyor, 1 oyun, 2 kazandı, 3 kaybetti
I64 MyRenk[9];
MyRenk[0] = 0; MyRenk[1] = 1; MyRenk[2] = 2; MyRenk[3] = 4; MyRenk[4] = 5;
MyRenk[5] = 6; MyRenk[6] = 3; MyRenk[7] = 0; MyRenk[8] = 8;

U8 *MyBaslik = "Mayın: %d", *MyKazan = "KAZANDIN!  R: yeniden", *MyKaybet = "MAYINA BASTIN  R: yeniden";
U8 *MyYardim = "Sol: aç   Sağ: bayrak   R: yeni oyun   Q: çık";
U8 *MyBicim = "%d", *MyB = "B", *MyYildiz = "*";

U0 MySifirla()
{
  MemSet(MyMayin, 0, 280);
  MemSet(MyAcik, 0, 280);
  MemSet(MyBayrak, 0, 280);
  MemSet(MySayi, 0, 280);
  MyKalan = MY_EN * MY_BOY - MY_MAYIN;
  MyBayrakSay = 0;
  MyDurum = 0;
}

// Mayınlar ilk tıklamadan sonra, tıklanan karenin çevresi boş kalacak biçimde dağıtılır.
U0 MyDagit(I64 tx, I64 ty)
{
  I64 n = 0, i, x, y, dx, dy;
  while (n < MY_MAYIN) {
    i = Rand % (MY_EN * MY_BOY);
    x = i % MY_EN - tx;
    y = i / MY_EN - ty;
    if (!MyMayin[i] && (x < -1 || x > 1 || y < -1 || y > 1)) {
      MyMayin[i] = 1;
      n++;
    }
  }
  for (y = 0; y < MY_BOY; y++)
    for (x = 0; x < MY_EN; x++) {
      n = 0;
      for (dy = -1; dy <= 1; dy++)
        for (dx = -1; dx <= 1; dx++)
          if (x + dx >= 0 && x + dx < MY_EN && y + dy >= 0 && y + dy < MY_BOY)
            n += MyMayin[(y + dy) * MY_EN + x + dx];
      MySayi[y * MY_EN + x] = n;
    }
}

U0 MyAc(I64 tx, I64 ty)
{
  I64 n = 0, i, x, y, dx, dy, k = ty * MY_EN + tx;
  if (MyBayrak[k] || MyAcik[k]) return;
  if (!MyDurum) {
    MyDagit(tx, ty);
    MyDurum = 1;
  }
  if (MyMayin[k]) {
    MyDurum = 3;
    Boom;
    return;
  }
  MyAcik[k] = 1;
  MyKalan--;
  MyYigin[n++] = k;
  // Çevresinde mayın olmayan kareden komşulara yayılır; her kare yığına bir kez girer.
  while (n) {
    i = MyYigin[--n];
    if (!MySayi[i])
      for (dy = -1; dy <= 1; dy++)
        for (dx = -1; dx <= 1; dx++) {
          x = i % MY_EN + dx;
          y = i / MY_EN + dy;
          k = y * MY_EN + x;
          if (x >= 0 && x < MY_EN && y >= 0 && y < MY_BOY && !MyAcik[k] && !MyBayrak[k]) {
            MyAcik[k] = 1;
            MyKalan--;
            MyYigin[n++] = k;
          }
        }
  }
  if (!MyKalan) {
    MyDurum = 2;
    Coin;
  }
}

U0 MyCiz()
{
  I64 x, y, k, px, py;
  U8 *s;
  GrRect(0, 0, 640, 480, 7);
  s = StrPrint(MyBaslik, MY_MAYIN - MyBayrakSay);
  GrPrint(MY_SOL, 20, s, 4);
  Free(s);
  if (MyDurum == 2) GrPrint(240, 20, MyKazan, 2);
  if (MyDurum == 3) GrPrint(240, 20, MyKaybet, 4);
  for (y = 0; y < MY_BOY; y++)
    for (x = 0; x < MY_EN; x++) {
      k = y * MY_EN + x;
      px = MY_SOL + x * MY_KARE;
      py = MY_UST + y * MY_KARE;
      if (MyAcik[k]) {
        GrRect(px, py, MY_KARE - 1, MY_KARE - 1, 15);
        if (MySayi[k]) {
          s = StrPrint(MyBicim, MySayi[k]);
          GrPrint(px + 10, py + 10, s, MyRenk[MySayi[k]]);
          Free(s);
        }
      } else {
        GrRect(px, py, MY_KARE - 1, MY_KARE - 1, 8);
        if (MyDurum == 3 && MyMayin[k]) {
          GrRect(px, py, MY_KARE - 1, MY_KARE - 1, 12);
          GrPrint(px + 10, py + 10, MyYildiz, 0);
        } else if (MyBayrak[k])
          GrPrint(px + 10, py + 10, MyB, 14);
      }
    }
  GrPrint(MY_SOL, 456, MyYardim, 0);
  GrFlip;
}

U0 Mayin()
{
  I64 c, x, y, b, eski = 0, k;
  WinMax(1);
  WinArea(640, 480);
  Seed(Now);
  MySifirla;
  while (TRUE) {
    c = KeyScan;
    if (c == 'q' || c == 'Q' || c == 27) break;
    if (c == 'r' || c == 'R') MySifirla;
    b = MsBtn;
    x = MsX - MY_SOL;
    y = MsY - MY_UST;
    if (MyDurum < 2 && x >= 0 && y >= 0 && x < MY_EN * MY_KARE && y < MY_BOY * MY_KARE) {
      x /= MY_KARE;
      y /= MY_KARE;
      k = y * MY_EN + x;
      if (b & 1 && !(eski & 1)) MyAc(x, y);
      else if (b & 2 && !(eski & 2) && !MyAcik[k]) {
        MyBayrak[k] = !MyBayrak[k];
        if (MyBayrak[k]) MyBayrakSay++;
        else MyBayrakSay--;
      }
    }
    eski = b;
    MyCiz;
    Sleep(20);
  }
  GrCls;
}

Mayin;
WinClose;
