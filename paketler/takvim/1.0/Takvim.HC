// Takvim: ay görünümü, günlere not, yaklaşanlar.
// Notlar /Home/Takvim.txt dosyasında durur; her satır bir nottur:  2026-12-31 Akşam yemeği
// Oklar: gün   PgUp, PgDn: ay   E: ekle   S: sil   B: bugün   Q ya da Esc: çık   Fare: gün seç

I64 TK_YAZI = 16, TK_ZEMIN = 17, TK_BASLIK = 18, TK_VURGU = 19;
I64 TK_SOL = 16, TK_UST = 60, TK_EN = 54, TK_BOY = 34;   // gün kareleri
I64 TK_PANEL = 408;                                      // yaklaşanlar
I64 TK_GIRDI = 160;                                      // notun en büyük boyu, bayt
U8 *TK_DOSYA = "/Home/Takvim.txt";

U8 *tk_ay[13], *tk_gun[7], *tk_kisa[7];
tk_ay[1] = "Ocak"; tk_ay[2] = "Şubat"; tk_ay[3] = "Mart"; tk_ay[4] = "Nisan";
tk_ay[5] = "Mayıs"; tk_ay[6] = "Haziran"; tk_ay[7] = "Temmuz"; tk_ay[8] = "Ağustos";
tk_ay[9] = "Eylül"; tk_ay[10] = "Ekim"; tk_ay[11] = "Kasım"; tk_ay[12] = "Aralık";
tk_gun[0] = "Pazartesi"; tk_gun[1] = "Salı"; tk_gun[2] = "Çarşamba"; tk_gun[3] = "Perşembe";
tk_gun[4] = "Cuma"; tk_gun[5] = "Cumartesi"; tk_gun[6] = "Pazar";
tk_kisa[0] = "Pzt"; tk_kisa[1] = "Sal"; tk_kisa[2] = "Çar"; tk_kisa[3] = "Per";
tk_kisa[4] = "Cum"; tk_kisa[5] = "Cmt"; tk_kisa[6] = "Paz";

U8 *tk_metin = NULL;          // dosyanın içi
I64 tk_sec;                   // seçili gün: 1 Mart 0000'dan beri gün sayısı
I64 tk_y, tk_a, tk_g;         // TkCoz'un verdiği yıl, ay, gün
I64 tk_kip = 0;               // 0 gezme, 1 not yazma, 2 silinecek numarayı sorma
U8 tk_girdi[200];
I64 tk_n = 0;
U8 *tk_mesaj = "";

// ---- Tarih

I64 TkSayi(I64 y, I64 a, I64 g)
{
  a -= 3;
  if (a < 0) {
    a += 12;
    y--;
  }
  return y * 365 + y / 4 - y / 100 + y / 400 + (a * 153 + 2) / 5 + g - 1;
}

U0 TkCoz(I64 n)
{
  I64 y = n * 400 / 146097, a;
  while (TkSayi(y + 1, 3, 1) <= n) y++;
  while (TkSayi(y, 3, 1) > n) y--;
  n -= TkSayi(y, 3, 1);
  a = (n * 5 + 2) / 153;
  tk_g = n - (a * 153 + 2) / 5 + 1;
  a += 3;
  if (a > 12) {
    a -= 12;
    y++;
  }
  tk_a = a;
  tk_y = y;
}

I64 TkAyBoy(I64 y, I64 a)
{
  if (a == 12) return 31;
  return TkSayi(y, a + 1, 1) - TkSayi(y, a, 1);
}

I64 TkHafta(I64 n) { return (n + 2) % 7; }   // 0 pazartesi
I64 TkBugun() { return TkSayi(TimeGet(0), TimeGet(1), TimeGet(2)); }

U0 TkSec(I64 n)
{
  if (n >= TkSayi(1900, 1, 1) && n <= TkSayi(2999, 12, 31)) tk_sec = n;
}

// Aynı günde kalarak ay değiştirir; 31'i olmayan ayda son güne gider.
U0 TkAyGit(I64 fark)
{
  I64 g;
  TkCoz(tk_sec);
  g = tk_g;
  tk_a += fark;
  if (tk_a < 1) {
    tk_a = 12;
    tk_y--;
  }
  if (tk_a > 12) {
    tk_a = 1;
    tk_y++;
  }
  if (g > TkAyBoy(tk_y, tk_a)) g = TkAyBoy(tk_y, tk_a);
  TkSec(TkSayi(tk_y, tk_a, g));
}

// ---- Dosya

U0 TkOku()
{
  if (tk_metin) Free(tk_metin);
  if (FileExists(TK_DOSYA)) tk_metin = FileRead(TK_DOSYA);
  else tk_metin = StrNew("");
}

I64 TkSonra(I64 i)
{
  while (tk_metin[i] && tk_metin[i] != '\n') i++;
  if (tk_metin[i]) i++;
  return i;
}

// `i`de başlayan satırın günü; satır not değilse -1.
I64 TkGunu(I64 i)
{
  I64 k, c, d[3];
  U8 *s = tk_metin + i;
  d[0] = 0; d[1] = 0; d[2] = 0;
  for (k = 0; k < 10; k++) {
    c = s[k];
    if (k == 4 || k == 7) {
      if (c != '-') return -1;
    } else {
      if (c < '0' || c > '9') return -1;
      if (k < 4) d[0] = d[0] * 10 + c - '0';
      else if (k < 7) d[1] = d[1] * 10 + c - '0';
      else d[2] = d[2] * 10 + c - '0';
    }
  }
  if (s[10] != ' ' || d[1] < 1 || d[1] > 12 || d[2] < 1 || d[2] > TkAyBoy(d[0], d[1])) return -1;
  return TkSayi(d[0], d[1], d[2]);
}

// Günün `no`'uncu notunun yeri (0'dan sayar); yoksa -1.
I64 TkNot(I64 gun, I64 no)
{
  I64 i = 0;
  while (tk_metin[i]) {
    if (TkGunu(i) == gun) {
      if (!no) return i;
      no--;
    }
    i = TkSonra(i);
  }
  return -1;
}

I64 TkNotSay(I64 gun)
{
  I64 i = 0, n = 0;
  while (tk_metin[i]) {
    if (TkGunu(i) == gun) n++;
    i = TkSonra(i);
  }
  return n;
}

U0 TkEkle()
{
  U8 *ara = "", *yeni;
  I64 n;
  TkOku;
  n = StrLen(tk_metin);
  if (n && tk_metin[n - 1] != '\n') ara = "\n";
  TkCoz(tk_sec);
  yeni = StrPrint("%s%s%04d-%02d-%02d %s\n", tk_metin, ara, tk_y, tk_a, tk_g, tk_girdi);
  if (FileWrite(TK_DOSYA, yeni, StrLen(yeni)) < 0) tk_mesaj = "Kaydedilemedi: disk dolu ya da yazılamıyor";
  else tk_mesaj = "Eklendi";
  Free(yeni);
  TkOku;
}

U0 TkSil(I64 no)
{
  I64 bas = TkNot(tk_sec, no), son, n, k;
  U8 *yeni;
  if (bas < 0) {
    tk_mesaj = "Bu numarada not yok";
    return;
  }
  son = TkSonra(bas);
  n = StrLen(tk_metin);
  yeni = MAlloc(n + 1);
  for (k = 0; k < bas; k++) yeni[k] = tk_metin[k];
  for (k = son; k <= n; k++) yeni[bas + k - son] = tk_metin[k];
  if (FileWrite(TK_DOSYA, yeni, n - (son - bas)) < 0) tk_mesaj = "Silinemedi: dosyaya yazılamıyor";
  else tk_mesaj = "Silindi";
  Free(yeni);
  TkOku;
}

// ---- Çizim

// Satır sonuna kadar, en çok `en` harf yazar; sığmazsa .. koyar.
U0 TkYaz(I64 x, I64 y, U8 *s, I64 en, I64 renk)
{
  I64 i = 0, k = 0, harf = 0, kes = 0;
  U8 *t = MAlloc(en * 4 + 8);
  while (s[i] && s[i] != '\n' && s[i] != '\r') {
    if ((s[i] & 0xC0) != 0x80) {
      if (harf == en - 2) kes = k;
      harf++;
      if (harf > en) break;
    }
    if (s[i] < 32) t[k++] = ' ';
    else t[k++] = s[i];
    i++;
  }
  if (harf > en) {
    k = kes;
    t[k++] = '.';
    t[k++] = '.';
  }
  t[k] = 0;
  GrPrint(x, y, t, renk);
  Free(t);
}

U0 TkAyCiz()
{
  I64 y, a, ilk, boy, g, i, x, ky, renk, bugun = TkBugun, n;
  U8 *s;
  U8 var[32];
  TkCoz(tk_sec);
  y = tk_y;
  a = tk_a;
  ilk = TkSayi(y, a, 1);
  boy = TkAyBoy(y, a);
  MemSet(var, 0, 32);
  i = 0;
  while (tk_metin[i]) {
    n = TkGunu(i) - ilk;
    if (n >= 0 && n < boy) var[n] = 1;
    i = TkSonra(i);
  }
  s = StrPrint("%s %d", tk_ay[a], y);
  GrPrint(TK_SOL, 20, s, TK_BASLIK);
  Free(s);
  for (i = 0; i < 7; i++) GrPrint(TK_SOL + i * TK_EN + 14, TK_UST - 14, tk_kisa[i], TK_BASLIK);
  for (g = 0; g < boy; g++) {
    n = TkHafta(ilk) + g;
    x = TK_SOL + n % 7 * TK_EN;
    ky = TK_UST + n / 7 * TK_BOY;
    renk = TK_YAZI;
    if (ilk + g == tk_sec) {
      GrRect(x, ky, TK_EN - 2, TK_BOY - 2, TK_VURGU);
      renk = TK_ZEMIN;
    }
    if (ilk + g == bugun) {
      GrLine(x, ky, x + TK_EN - 3, ky, renk);
      GrLine(x, ky + TK_BOY - 3, x + TK_EN - 3, ky + TK_BOY - 3, renk);
      GrLine(x, ky, x, ky + TK_BOY - 3, renk);
      GrLine(x + TK_EN - 3, ky, x + TK_EN - 3, ky + TK_BOY - 3, renk);
    }
    s = StrPrint("%2d", g + 1);
    GrPrint(x + 18, ky + 8, s, renk);
    Free(s);
    if (var[g]) GrRect(x + 14, ky + 22, 24, 3, renk);   // notu olan gün
  }
}

// Bugünden başlayarak tarih sırasıyla ilk notlar.
U0 TkYaklasan()
{
  I64 bugun = TkBugun, son = bugun - 1, sonyer = -1, i, g, eng, enyer, n = 0;
  U8 *s;
  GrPrint(TK_PANEL, 20, "Yaklaşanlar", TK_BASLIK);
  while (n < 15) {
    enyer = -1;
    eng = 0;
    i = 0;
    while (tk_metin[i]) {
      g = TkGunu(i);
      if ((g > son || g == son && i > sonyer) && g >= bugun && (enyer < 0 || g < eng)) {
        eng = g;
        enyer = i;
      }
      i = TkSonra(i);
    }
    if (enyer < 0) break;
    TkCoz(eng);
    if (eng == bugun) s = StrNew("Bugün");
    else if (eng == bugun + 1) s = StrNew("Yarın");
    else s = StrPrint("%02d.%02d", tk_g, tk_a);
    GrPrint(TK_PANEL, 46 + n * 15, s, TK_VURGU);
    Free(s);
    TkYaz(TK_PANEL + 48, 46 + n * 15, tk_metin + enyer + 11, 22, TK_YAZI);
    son = eng;
    sonyer = enyer;
    n++;
  }
  if (!n) GrPrint(TK_PANEL, 46, "Not yok", TK_YAZI);
}

U0 TkCiz()
{
  I64 i, n = TkNotSay(tk_sec);
  U8 *s;
  GrRect(0, 0, 640, 480, TK_ZEMIN);
  TkAyCiz;
  TkYaklasan;
  GrLine(TK_SOL, 272, 624, 272, TK_BASLIK);
  TkCoz(tk_sec);
  s = StrPrint("%d %s %d, %s", tk_g, tk_ay[tk_a], tk_y, tk_gun[TkHafta(tk_sec)]);
  GrPrint(TK_SOL, 284, s, TK_BASLIK);
  Free(s);
  for (i = 0; i < n && i < 9; i++) {
    s = StrPrint("%d", i + 1);
    GrPrint(TK_SOL, 304 + i * 13, s, TK_VURGU);
    Free(s);
    TkYaz(TK_SOL + 20, 304 + i * 13, tk_metin + TkNot(tk_sec, i) + 11, 72, TK_YAZI);
  }
  if (n > 9) {
    s = StrPrint("ve %d not daha; hepsi /Home/Takvim.txt dosyasında", n - 9);
    GrPrint(TK_SOL + 20, 304 + 9 * 13, s, TK_YAZI);
    Free(s);
  }
  if (!n) GrPrint(TK_SOL, 304, "Bu güne not yok.", TK_YAZI);
  if (tk_kip == 1) {
    // Uzun yazının sonu görünür.
    i = 0;
    n = 0;
    while (tk_girdi[i]) {
      if ((tk_girdi[i] & 0xC0) != 0x80) n++;
      i++;
    }
    i = 0;
    while (n > 66) {
      i++;
      while ((tk_girdi[i] & 0xC0) == 0x80) i++;
      n--;
    }
    s = StrPrint("Not: %s_", tk_girdi + i);
    GrPrint(TK_SOL, 440, s, TK_VURGU);
    Free(s);
    GrPrint(TK_SOL, 460, "Enter: kaydet   Esc: vazgeç", TK_YAZI);
  } else if (tk_kip == 2) {
    GrPrint(TK_SOL, 440, "Silinecek notun numarası?", TK_VURGU);
    GrPrint(TK_SOL, 460, "Esc: vazgeç", TK_YAZI);
  } else {
    GrPrint(TK_SOL, 440, tk_mesaj, TK_VURGU);
    GrPrint(TK_SOL, 460, "Oklar: gün  PgUp/PgDn: ay  E: ekle  S: sil  B: bugün  Q: çık", TK_YAZI);
  }
  GrFlip;
}

// ---- Tuşlar

U0 TkYazTus(I64 c)
{
  if (c == 27) tk_kip = 0;
  else if (c == 10) {
    tk_kip = 0;
    if (tk_n) TkEkle;
  } else if (c == 8) {
    while (tk_n && (tk_girdi[tk_n - 1] & 0xC0) == 0x80) tk_n--;
    if (tk_n) tk_n--;
    tk_girdi[tk_n] = 0;
  } else if (c >= 32 && c < 0x800 && c != 127 && tk_n < TK_GIRDI && (tk_n || c != 32)) {
    if (c < 0x80) tk_girdi[tk_n++] = c;
    else {
      tk_girdi[tk_n++] = 0xC0 | c >> 6;
      tk_girdi[tk_n++] = 0x80 | c & 63;
    }
    tk_girdi[tk_n] = 0;
  }
}

U0 TkFare(I64 x, I64 y)
{
  I64 g;
  x -= TK_SOL;
  y -= TK_UST;
  if (x < 0 || y < 0 || x >= 7 * TK_EN || y >= 6 * TK_BOY) return;
  TkCoz(tk_sec);
  g = y / TK_BOY * 7 + x / TK_EN - TkHafta(TkSayi(tk_y, tk_a, 1)) + 1;
  if (g >= 1 && g <= TkAyBoy(tk_y, tk_a)) TkSec(TkSayi(tk_y, tk_a, g));
}

U0 Takvim()
{
  I64 c, b, eski = 0, gun;
  Bool ciz = TRUE;
  WinTitle("Takvim");
  WinMax(1);
  WinArea(640, 480);
  TkOku;
  gun = TkBugun;
  tk_sec = gun;
  while (TRUE) {
    c = KeyScan;
    if (c) {
      ciz = TRUE;
      if (tk_kip == 1) TkYazTus(c & 0x1FFFFF);
      else if (tk_kip == 2) {
        c &= 0x1FFFFF;
        if (c == 27) tk_kip = 0;
        else if (c >= '1' && c <= '9') {
          tk_kip = 0;
          TkSil(c - '1');
        }
      } else {
        c &= 0x1FFFFF;
        tk_mesaj = "";
        if (c == 'q' || c == 'Q' || c == 27) break;
        else if (c == 0x1F004B) TkSec(tk_sec - 1);
        else if (c == 0x1F004D) TkSec(tk_sec + 1);
        else if (c == 0x1F0048) TkSec(tk_sec - 7);
        else if (c == 0x1F0050) TkSec(tk_sec + 7);
        else if (c == 0x1F0049) TkAyGit(-1);
        else if (c == 0x1F0051) TkAyGit(1);
        else if (c == 'b' || c == 'B') TkSec(TkBugun);
        else if (c == 'e' || c == 'E') {
          tk_kip = 1;
          tk_n = 0;
          tk_girdi[0] = 0;
        } else if (c == 's' || c == 'S') {
          if (TkNotSay(tk_sec)) tk_kip = 2;
          else tk_mesaj = "Bu günde silinecek not yok";
        }
      }
    }
    b = MsBtn;
    if (b & 1 && !(eski & 1) && !tk_kip) {
      TkFare(MsX, MsY);
      ciz = TRUE;
    }
    eski = b;
    if (TkBugun != gun) {   // gece yarısı geçti
      gun = TkBugun;
      ciz = TRUE;
    }
    if (ciz) TkCiz;
    ciz = FALSE;
    if (!c) Sleep(20);
  }
  GrCls;
}

Takvim;
WinClose;
