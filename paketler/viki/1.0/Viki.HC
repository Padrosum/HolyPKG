// Vikipedi: ara, numarasını yaz, özetini oku.
// Başka dilde aramak için başına dilini yaz:  en: aristotle

U8 VkDil[4];

// `s` içinde `i`den sonra `ne`yi bulur, bitişinin yerini döndürür; yoksa -1.
I64 VkBul(U8 *s, I64 i, U8 *ne)
{
  I64 k;
  while (s[i]) {
    if (s[i] == ne[0]) {
      for (k = 1; ne[k] && s[i + k] == ne[k]; k++);
      if (!ne[k]) return i + k;
    }
    i++;
  }
  return -1;
}

I64 VkOnalti(U8 *s, I64 i)
{
  I64 n = 0, k, c;
  for (k = 0; k < 4; k++) {
    c = s[i + k];
    if (c >= '0' && c <= '9') c -= '0';
    else if (c >= 'a' && c <= 'f') c -= 'a' - 10;
    else if (c >= 'A' && c <= 'F') c -= 'A' - 10;
    else return '?';
    n = n * 16 + c;
  }
  return n;
}

// JSON yazısını, açılış tırnağından sonraki `i`den başlayarak düz UTF-8 yazıya çevirir.
U8 *VkYazi(U8 *s, I64 i)
{
  I64 n = i, k = 0, c;
  while (s[n] && s[n] != '"') {
    if (s[n] == '\\' && s[n + 1]) n++;
    n++;
  }
  U8 *y = MAlloc(n - i + 1);
  while (i < n) {
    if (s[i] != '\\') y[k++] = s[i++];
    else {
      c = s[i + 1];
      i += 2;
      if (c == 'u' && i + 4 <= n) {
        c = VkOnalti(s, i);
        i += 4;
        if (c < 32) c = ' ';
        if (c >= 0xD800 && c < 0xE000) c = '?';
        if (c < 0x80) y[k++] = c;
        else if (c < 0x800) {
          y[k++] = 0xC0 | c >> 6;
          y[k++] = 0x80 | c & 63;
        } else {
          y[k++] = 0xE0 | c >> 12;
          y[k++] = 0x80 | c >> 6 & 63;
          y[k++] = 0x80 | c & 63;
        }
      } else if (c == 'n') y[k++] = '\n';
      else if (c == 't' || c == 'r' || c == 'b' || c == 'f') y[k++] = ' ';
      else y[k++] = c;
    }
  }
  y[k] = 0;
  // Yazı tipinde olmayan kıvrık tırnak, uzun tire ve üç nokta (E2 80 ..) sade karşılığına çevrilir.
  n = k;
  k = 0;
  for (i = 0; i < n; i++) {
    if (y[i] == 0xE2 && y[i + 1] == 0x80) {
      c = y[i + 2];
      i += 2;
      if (c == 0x98 || c == 0x99) y[k++] = '\'';
      else if (c == 0x9C || c == 0x9D || c == 0x9E) y[k++] = '"';
      else if (c >= 0x90 && c <= 0x95) y[k++] = '-';
      else if (c == 0xA6) y[k++] = '.';
      else if (c < 0x8B || c == 0xAF) y[k++] = ' ';
    } else
      y[k++] = y[i];
  }
  y[k] = 0;
  return y;
}

// Yazıyı pencereye sözcük bölmeden sığdırır; ekran dolunca Enter bekler.
U0 VkGoster(U8 *s)
{
  U8 soz[260];
  I64 i = 0, k, en, sutun = 0, satir = 0, cok = WinW / 8 - 2, boy = WinH / 8 - 4;
  while (s[i]) {
    k = 0;
    en = 0;
    while (s[i] && s[i] != ' ' && s[i] != '\n' && k < 250) {
      if ((s[i] & 0xC0) != 0x80) en++;
      if (s[i] == '$') soz[k++] = '$';   // tek $ renk kodu sayılır
      soz[k++] = s[i++];
    }
    soz[k] = 0;
    if (sutun && sutun + en >= cok) {
      "\n";
      sutun = 0;
      satir++;
    }
    if (satir >= boy) {
      "$FG,8$-- devamı için Enter --$FG$";
      GetS;
      satir = 0;
    }
    if (k) {
      "%s", soz;
      sutun += en;
    }
    if (s[i] == '\n') {
      "\n";
      sutun = 0;
      satir++;
      i++;
    } else if (s[i] == ' ') {
      if (sutun) {
        " ";
        sutun++;
      }
      i++;
    }
  }
  "\n";
}

U8 *VkIste(U8 *sorgu)
{
  U8 *s = NULL;
  I64 h = HttpOpen(StrPrint("https://%s.wikipedia.org/w/api.php?action=query&format=json&formatversion=2&utf8=1&%s", VkDil, sorgu), "", "");
  if (h < 0) {
    "En çok 8 istek açık olabilir.\n";
    return NULL;
  }
  while (!HttpState(h)) Sleep(10);
  if (HttpState(h) < 0) "Bağlanılamadı: %s\n", HttpErr(h);
  else if (HttpStatus(h) != 200) "Vikipedi %d yanıtını verdi.\n", HttpStatus(h);
  else s = HttpBody(h);
  HttpClose(h);
  return s;
}

U0 VkMadde(U8 *ad)
{
  I64 i;
  U8 *ozet;
  U8 *cevap;
  U8 *s = VkIste(StrPrint("prop=extracts&exintro=1&explaintext=1&redirects=1&titles=%s", UrlEnc(ad)));
  if (!s) return;
  "\n$FG,18$";
  VkGoster(ad);
  "$FG$\n";
  i = VkBul(s, 0, "\"extract\":\"");
  if (i < 0) ozet = "";
  else ozet = VkYazi(s, i);
  if (ozet[0]) VkGoster(ozet);
  else "Bu maddenin özeti yok.\n";
  "\n$FG,19$t$FG$ tarayıcıda aç, Enter aramaya dön: ";
  cevap = GetS;
  if (cevap && (cevap[0] == 't' || cevap[0] == 'T')) {
    U8 *yol = StrNew(ad);
    for (i = 0; yol[i]; i++)
      if (yol[i] == ' ') yol[i] = '_';
    Web(StrPrint("https://%s.wikipedia.org/wiki/%s", VkDil, UrlEnc(yol)));
  }
}

U0 VkArama(U8 *soz)
{
  U8 *ad[9];
  U8 *cevap;
  I64 i = 0, n = 0;
  VkDil[0] = 't';
  VkDil[1] = 'r';
  VkDil[2] = 0;
  if (soz[0] >= 'a' && soz[0] <= 'z' && soz[1] >= 'a' && soz[1] <= 'z' && soz[2] == ':') {
    VkDil[0] = soz[0];
    VkDil[1] = soz[1];
    soz += 3;
  }
  U8 *s = VkIste(StrPrint("list=search&srlimit=9&srprop=&srinfo=&srsearch=%s", UrlEnc(soz)));
  if (!s) return;
  while (n < 9 && i >= 0) {
    i = VkBul(s, i, "\"title\":\"");
    if (i >= 0) {
      ad[n] = VkYazi(s, i);
      n++;
      "$FG,19$%d$FG$ ", n;
      VkGoster(ad[n - 1]);
    }
  }
  if (!n) {
    "Bulunamadı.\n";
    return;
  }
  "Numara (boş: yeni arama): ";
  cevap = GetS;
  if (cevap && cevap[0] >= '1' && cevap[0] < '1' + n) VkMadde(ad[cevap[0] - '1']);
}

U0 Viki()
{
  U8 *soz;
  WinTitle("Vikipedi");
  WinMax(1);
  "$FG,18$VİKİPEDİ$FG$  ara, numarasını yaz, özetini oku\n";
  "Başka dil için başına yaz:  en: aristotle     Boş Enter: çık\n";
  while (TRUE) {
    "\n$FG,18$Ara:$FG$ ";
    soz = GetS;
    if (!soz || !soz[0]) break;
    VkArama(soz);
  }
}

Viki;
WinClose;
