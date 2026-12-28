// Hava durumu: seçtiğin şehir için şu an ve altı günlük tahmin.
// Veri: Open-Meteo.com (CC BY 4.0), anahtar istemez. Yalnız şehir adı ve koordinatı gönderilir.
// Şehir /Home/Hava.txt dosyasında durur: ad, enlem, boylam.
// S: şehir değiştir   Y: yenile   Q ya da Esc: çık

I64 HV_YAZI = 16, HV_ZEMIN = 17, HV_BASLIK = 18, HV_VURGU = 19;
I64 HV_YOK = -9999;               // veri gelmedi
U8 *HV_DOSYA = "/Home/Hava.txt";

U8 *hv_gun[7];
hv_gun[0] = "Pazartesi"; hv_gun[1] = "Salı"; hv_gun[2] = "Çarşamba"; hv_gun[3] = "Perşembe";
hv_gun[4] = "Cuma"; hv_gun[5] = "Cumartesi"; hv_gun[6] = "Pazar";

U8 *hv_ad = NULL, *hv_enlem = NULL, *hv_boylam = NULL;   // seçili şehir
U8 *hv_veri = NULL;               // son yanıt
U8 *hv_mesaj = "";
U8 *hv_bul[9], *hv_bulenlem[9], *hv_bulboylam[9];        // arama sonuçları
I64 hv_say = 0;
U8 hv_girdi[100];

// ---- JSON

// `i`den sonra, `son`dan önce `ne`yi bulur, bitişinin yerini verir; yoksa -1.
I64 HvBul(U8 *s, I64 i, I64 son, U8 *ne)
{
  I64 k;
  while (i < son) {
    if (s[i] == ne[0]) {
      for (k = 1; ne[k] && s[i + k] == ne[k]; k++);
      if (!ne[k]) return i + k;
    }
    i++;
  }
  return -1;
}

// `i`den `bitis` harfine kadar olan parçanın kopyası.
U8 *HvParca(U8 *s, I64 i, U8 bitis)
{
  I64 n = 0;
  U8 *y;
  while (s[i + n] && s[i + n] != bitis && s[i + n] >= 32) n++;
  y = CAlloc(n + 1);
  MemCpy(y, s + i, n);
  return y;
}

// Sayıyı en yakın tam sayıya yuvarlar; null ise HV_YOK.
I64 HvTam(U8 *s, I64 i)
{
  I64 n = 0;
  Bool eksi = s[i] == '-';
  if (eksi) i++;
  if (s[i] < '0' || s[i] > '9') return HV_YOK;
  while (s[i] >= '0' && s[i] <= '9') n = n * 10 + s[i++] - '0';
  if (s[i] == '.' && s[i + 1] >= '5') n++;
  if (eksi) n = -n;
  return n;
}

// Bölümdeki ("current" ya da "daily") alanın sayısı; dizide `no`'uncu öğe.
I64 HvSayi(U8 *bolum, U8 *alan, I64 no = 0)
{
  I64 son = StrLen(hv_veri), i = HvBul(hv_veri, 0, son, bolum);
  if (i < 0) return HV_YOK;
  i = HvBul(hv_veri, i, son, alan);
  if (i < 0) return HV_YOK;
  if (hv_veri[i] == '[') i++;
  while (no > 0) {
    while (hv_veri[i] && hv_veri[i] != ',' && hv_veri[i] != ']') i++;
    if (hv_veri[i] != ',') return HV_YOK;
    i++;
    no--;
  }
  return HvTam(hv_veri, i);
}

I64 HvSimdi(U8 *alan) { return HvSayi("\"current\":{", alan); }
I64 HvGunluk(U8 *alan, I64 no) { return HvSayi("\"daily\":{", alan, no); }

// ---- İnternet

U0 HvBekle(U8 *yazi)
{
  GrRect(0, 440, 640, 40, HV_ZEMIN);
  GrPrint(24, 450, yazi, HV_VURGU);
  GrFlip;
}

// Yanıtı verir; olmazsa NULL ve hv_mesaj. Esc keser.
U8 *HvIste(U8 *adres)
{
  U8 *s = NULL;
  I64 h = HttpOpen(adres, "", "");
  if (h < 0) {
    hv_mesaj = "En çok 8 istek açık olabilir; biraz sonra dene";
    return NULL;
  }
  hv_mesaj = "";
  while (!HttpState(h)) {
    if (KeyScan == 27) {
      hv_mesaj = "Kesildi";
      break;
    }
    Sleep(10);
  }
  if (!hv_mesaj[0]) {
    if (HttpState(h) < 0) hv_mesaj = StrPrint("Bağlanılamadı: %s", HttpErr(h));
    else if (HttpStatus(h) != 200) hv_mesaj = StrPrint("Sunucu %d yanıtını verdi", HttpStatus(h));
    else s = HttpBody(h);
  }
  HttpClose(h);
  return s;
}

U0 HvYenile()
{
  U8 *s;
  if (!hv_ad) return;
  HvBekle("Hava durumu alınıyor...");
  s = HvIste(StrPrint("https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s&current=temperature_2m,apparent_temperature,relative_humidity_2m,is_day,weather_code,wind_speed_10m&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=auto&forecast_days=6", UrlEnc(hv_enlem), UrlEnc(hv_boylam)));
  if (!s) return;
  if (HvBul(s, 0, StrLen(s), "\"daily\":{") < 0) {
    hv_mesaj = "Yanıt anlaşılamadı";
    return;
  }
  if (hv_veri) Free(hv_veri);
  hv_veri = s;
}

// Şehri arar, sonuçları hv_bul dizisine koyar.
U0 HvAra()
{
  I64 i, son, boy, k;
  U8 *s, *il, *ulke;
  hv_say = 0;
  HvBekle("Aranıyor...");
  s = HvIste(StrPrint("https://geocoding-api.open-meteo.com/v1/search?count=9&language=tr&name=%s", UrlEnc(hv_girdi)));
  if (!s) return;
  boy = StrLen(s);
  i = HvBul(s, 0, boy, "{\"id\":");
  while (i >= 0 && hv_say < 9) {
    son = HvBul(s, i, boy, "{\"id\":");
    if (son < 0) son = boy;
    il = "";
    ulke = "";
    k = HvBul(s, i, son, "\"admin1\":\"");
    if (k >= 0) il = HvParca(s, k, '"');
    k = HvBul(s, i, son, "\"country\":\"");
    if (k >= 0) ulke = HvParca(s, k, '"');
    k = HvBul(s, i, son, "\"name\":\"");
    if (k >= 0 && HvBul(s, i, son, "\"latitude\":") >= 0 && HvBul(s, i, son, "\"longitude\":") >= 0) {
      hv_bul[hv_say] = StrPrint("%s, %s, %s", HvParca(s, k, '"'), il, ulke);
      hv_bulenlem[hv_say] = HvParca(s, HvBul(s, i, son, "\"latitude\":"), ',');
      hv_bulboylam[hv_say] = HvParca(s, HvBul(s, i, son, "\"longitude\":"), ',');
      hv_say++;
    }
    if (son == boy) i = -1;
    else i = son;
  }
  if (!hv_say) hv_mesaj = "Bulunamadı; adı kontrol et";
}

// ---- Ayar

U0 HvYukle()
{
  I64 i = 0, k;
  U8 *s, *p[3];
  if (!FileExists(HV_DOSYA)) return;
  s = FileRead(HV_DOSYA);
  for (k = 0; k < 3; k++) {
    p[k] = HvParca(s, i, '\n');
    while (s[i] && s[i] != '\n') i++;
    if (s[i]) i++;
  }
  if (p[0][0] && HvTam(p[1], 0) != HV_YOK && HvTam(p[2], 0) != HV_YOK) {
    hv_ad = p[0];
    hv_enlem = p[1];
    hv_boylam = p[2];
  }
}

U0 HvSec(I64 no)
{
  U8 *s;
  hv_ad = hv_bul[no];
  hv_enlem = hv_bulenlem[no];
  hv_boylam = hv_bulboylam[no];
  hv_veri = NULL;
  s = StrPrint("%s\n%s\n%s\n", hv_ad, hv_enlem, hv_boylam);
  HvYenile;
  if (FileWrite(HV_DOSYA, s, StrLen(s)) < 0) hv_mesaj = "Şehir kaydedilemedi: diske yazılamıyor";
}

// ---- Çizim

// WMO hava kodunun adı.
U8 *HvKod(I64 k)
{
  if (k == 0) return "Açık";
  if (k == 1) return "Az bulutlu";
  if (k == 2) return "Parçalı bulutlu";
  if (k == 3) return "Kapalı";
  if (k == 45 || k == 48) return "Sisli";
  if (k >= 51 && k <= 55) return "Çiseleme";
  if (k == 56 || k == 57 || k == 66 || k == 67) return "Donan yağmur";
  if (k == 61) return "Hafif yağmur";
  if (k == 63) return "Yağmur";
  if (k == 65) return "Kuvvetli yağmur";
  if (k >= 71 && k <= 77) return "Kar";
  if (k >= 80 && k <= 82) return "Sağanak";
  if (k == 85 || k == 86) return "Kar sağanağı";
  if (k == 95) return "Fırtına";
  if (k == 96 || k == 99) return "Dolulu fırtına";
  return "Bilinmiyor";
}

U0 HvDaire(I64 x, I64 y, I64 r, I64 renk)
{
  I64 d, w = 0;
  for (d = -r; d <= r; d++) {
    w = 0;
    while ((w + 1) * (w + 1) + d * d <= r * r) w++;
    GrRect(x - w, y + d, 2 * w + 1, 1, renk);
  }
}

U0 HvBulut(I64 x, I64 y, I64 b, I64 renk)
{
  HvDaire(x - 5 * b, y + b, 4 * b, renk);
  HvDaire(x, y - 2 * b, 5 * b, renk);
  HvDaire(x + 6 * b, y + b, 4 * b, renk);
  GrRect(x - 5 * b, y + b, 11 * b, 4 * b + 1, renk);
}

U0 HvGunes(I64 x, I64 y, I64 b)
{
  I64 i, c = 7 * b, d = 10 * b;
  HvDaire(x, y, 5 * b, 14);
  for (i = 0; i < b; i++) {
    GrLine(x + i, y - c, x + i, y - d, 14);
    GrLine(x + i, y + c, x + i, y + d, 14);
    GrLine(x - c, y + i, x - d, y + i, 14);
    GrLine(x + c, y + i, x + d, y + i, 14);
    GrLine(x - c * 7 / 10 + i, y - c * 7 / 10, x - d * 7 / 10 + i, y - d * 7 / 10, 14);
    GrLine(x + c * 7 / 10 + i, y - c * 7 / 10, x + d * 7 / 10 + i, y - d * 7 / 10, 14);
    GrLine(x - c * 7 / 10 + i, y + c * 7 / 10, x - d * 7 / 10 + i, y + d * 7 / 10, 14);
    GrLine(x + c * 7 / 10 + i, y + c * 7 / 10, x + d * 7 / 10 + i, y + d * 7 / 10, 14);
  }
}

// Hava simgesi; `b` büyüklüğü (1 küçük, 4 büyük).
U0 HvSimge(I64 x, I64 y, I64 b, I64 k, Bool gunduz)
{
  I64 i;
  if (k < 0) return;
  if (k <= 1) {
    if (gunduz) HvGunes(x, y, b);
    else {
      HvDaire(x, y, 7 * b, 14);
      HvDaire(x + 4 * b, y - 2 * b, 6 * b, HV_ZEMIN);
    }
    return;
  }
  if (k == 2) {
    if (gunduz) HvGunes(x + 5 * b, y - 5 * b, b);
    else HvDaire(x + 5 * b, y - 5 * b, 5 * b, 14);
    HvBulut(x - b, y + 2 * b, b, 7);
    return;
  }
  if (k == 45 || k == 48) {
    for (i = 0; i < 4; i++) GrRect(x - 9 * b + i % 2 * 2 * b, y - 5 * b + i * 4 * b, 16 * b, b + 1, 7);
    return;
  }
  if (k == 3) {
    HvBulut(x, y, b, 7);
    return;
  }
  HvBulut(x, y - 2 * b, b, 8);
  if (k >= 95) {
    for (i = 0; i < 2 * b; i++) {
      GrLine(x + b + i, y + 3 * b, x - 3 * b + i, y + 8 * b, 14);
      GrLine(x - 3 * b + i, y + 8 * b, x + b + i, y + 8 * b, 14);
      GrLine(x + b + i, y + 8 * b, x - 2 * b + i, y + 13 * b, 14);
    }
  } else if (k >= 71 && k <= 77 || k >= 85) {
    for (i = 0; i < 5; i++) HvDaire(x - 6 * b + i * 3 * b, y + 6 * b + i % 2 * 4 * b, b, 11);
  } else {
    for (i = 0; i < 4 * b; i++)
      GrLine(x - 5 * b + i / b * 4 * b + i % b, y + 5 * b, x - 7 * b + i / b * 4 * b + i % b, y + 10 * b, 9);
  }
}

// Yazıyı `kat` kat büyütür: önce sol üst köşeye çizer, noktalarını okur. Ekranın başında çağrılır.
U0 HvBuyuk(I64 x, I64 y, U8 *s, I64 kat, I64 renk)
{
  I64 i, j, en = 8 * StrLen(s);
  GrPrint(0, 0, s, renk);
  for (j = 0; j < 8; j++)
    for (i = 0; i < en; i++)
      if (GrPeek(i, j) == renk) GrRect(x + i * kat, y + j * kat, kat, kat, renk);
  GrRect(0, 0, en, 8, HV_ZEMIN);
}

U8 *HvDerece(I64 n)
{
  if (n == HV_YOK) return StrNew("-");
  return StrPrint("%d°", n);
}

U8 *HvYuzde(I64 n)
{
  if (n == HV_YOK) return StrNew("-");
  return StrPrint("%%%d", n);
}

// `no` gün sonraki günün adı; tarih yanıttaki ilk günden hesaplanır.
U8 *HvGunAdi(I64 no)
{
  I64 i, y, a, g;
  if (!no) return "Bugün";
  i = HvBul(hv_veri, 0, StrLen(hv_veri), "\"daily\":{\"time\":[\"");
  if (i < 0) return "";
  U8 *s = hv_veri + i;
  y = HvTam(s, 0);
  a = HvTam(s, 5) - 3;
  g = HvTam(s, 8) + no;
  if (a < 0) {
    a += 12;
    y--;
  }
  return hv_gun[(y * 365 + y / 4 - y / 100 + y / 400 + (a * 153 + 2) / 5 + g + 1) % 7];
}

// İletiyi en çok iki satıra böler.
U0 HvMesaj()
{
  I64 i = 0, n = 0;
  while (hv_mesaj[i] && (n < 74 || (hv_mesaj[i] & 0xC0) == 0x80)) {
    if ((hv_mesaj[i] & 0xC0) != 0x80) n++;
    i++;
  }
  U8 *s = CAlloc(i + 1);
  MemCpy(s, hv_mesaj, i);
  GrPrint(24, 420, s, HV_VURGU);
  Free(s);
  GrPrint(24, 432, hv_mesaj + i, HV_VURGU);
}

U0 HvCiz()
{
  I64 i, x, k;
  U8 *s;
  GrRect(0, 0, 640, 480, HV_ZEMIN);
  if (hv_veri) {
    s = StrPrint("%d", HvSimdi("\"temperature_2m\":"));
    if (HvSimdi("\"temperature_2m\":") == HV_YOK) s = "-";
    HvBuyuk(200, 84, s, 8, HV_YAZI);
    GrCircle(200 + StrLen(s) * 64 + 8, 90, 6, HV_YAZI);
    GrCircle(200 + StrLen(s) * 64 + 8, 90, 5, HV_YAZI);
    k = HvSimdi("\"weather_code\":");
    HvSimge(100, 120, 5, k, HvSimdi("\"is_day\":"));
    GrPrint(200, 164, HvKod(k), HV_VURGU);
    GrPrint(440, 92, "Hissedilen", HV_BASLIK);
    GrPrint(544, 92, HvDerece(HvSimdi("\"apparent_temperature\":")), HV_YAZI);
    GrPrint(440, 114, "Nem", HV_BASLIK);
    GrPrint(544, 114, HvYuzde(HvSimdi("\"relative_humidity_2m\":")), HV_YAZI);
    GrPrint(440, 136, "Rüzgar", HV_BASLIK);
    k = HvSimdi("\"wind_speed_10m\":");
    if (k != HV_YOK) GrPrint(544, 136, StrPrint("%d km/sa", k), HV_YAZI);
    i = HvBul(hv_veri, 0, StrLen(hv_veri), "\"current\":{\"time\":\"");
    if (i >= 0) {
      GrPrint(440, 158, "Ölçüm", HV_BASLIK);
      GrPrint(544, 158, HvParca(hv_veri, i + 11, '"'), HV_YAZI);
    }
    GrLine(24, 212, 616, 212, HV_BASLIK);
    for (i = 0; i < 6; i++) {
      x = 24 + i * 100;
      k = HvGunluk("\"weather_code\":", i);
      GrPrint(x, 230, HvGunAdi(i), HV_BASLIK);
      HvSimge(x + 40, 280, 2, k, TRUE);
      GrPrint(x, 326, HvDerece(HvGunluk("\"temperature_2m_max\":", i)), HV_YAZI);
      GrPrint(x + 40, 326, HvDerece(HvGunluk("\"temperature_2m_min\":", i)), HV_BASLIK);
      GrPrint(x, 346, StrPrint("Yağış %s", HvYuzde(HvGunluk("\"precipitation_probability_max\":", i))), HV_YAZI);
    }
    GrPrint(24, 380, "Günlerde ilk sayı en yüksek, ikincisi en düşük sıcaklık.", HV_YAZI);
    GrPrint(24, 396, "Veri: Open-Meteo.com", HV_YAZI);
  }
  if (hv_ad) GrPrint(24, 24, hv_ad, HV_BASLIK);
  HvMesaj;
  GrPrint(24, 450, "S: şehir değiştir   Y: yenile   Q: çık", HV_YAZI);
  GrFlip;
}

// Şehri sorar, arar, seçtirir. Vazgeçilirse FALSE.
Bool HvSehir()
{
  I64 c, i, n = 0;
  Bool ciz = TRUE;
  hv_girdi[0] = 0;
  hv_say = 0;
  hv_mesaj = "";
  while (TRUE) {
    if (ciz) {
      GrRect(0, 0, 640, 480, HV_ZEMIN);
      GrPrint(24, 24, "Hangi şehir?", HV_BASLIK);
      GrPrint(24, 48, StrPrint("> %s_", hv_girdi), HV_YAZI);
      for (i = 0; i < hv_say; i++) {
        GrPrint(24, 84 + i * 18, StrPrint("%d", i + 1), HV_VURGU);
        GrPrint(48, 84 + i * 18, hv_bul[i], HV_YAZI);
      }
      HvMesaj;
      if (hv_say) GrPrint(24, 450, "Numarasını yaz (Enter: ilki)   Esc: vazgeç", HV_YAZI);
      else GrPrint(24, 450, "Enter: ara   Esc: vazgeç", HV_YAZI);
      GrFlip;
    }
    c = KeyGet & 0x1FFFFF;
    ciz = TRUE;
    if (c == 27) {
      hv_mesaj = "";
      return FALSE;
    }
    if (hv_say && (c == 10 || c >= '1' && c < '1' + hv_say)) {
      i = 0;
      if (c != 10) i = c - '1';
      HvSec(i);
      return TRUE;
    }
    if (c == 10) {
      if (n) HvAra;
    } else if (c == 8) {
      while (n && (hv_girdi[n - 1] & 0xC0) == 0x80) n--;
      if (n) n--;
      hv_girdi[n] = 0;
      hv_say = 0;
    } else if (c >= 32 && c < 0x800 && c != 127 && n < 90) {
      if (c < 0x80) hv_girdi[n++] = c;
      else {
        hv_girdi[n++] = 0xC0 | c >> 6;
        hv_girdi[n++] = 0x80 | c & 63;
      }
      hv_girdi[n] = 0;
      hv_say = 0;
    }
  }
}

U0 Hava()
{
  I64 c;
  WinTitle("Hava");
  WinMax(1);
  WinArea(640, 480);
  GrRect(0, 0, 640, 480, HV_ZEMIN);
  HvYukle;
  if (hv_ad) HvYenile;
  else if (!HvSehir) {
    GrCls;
    return;
  }
  while (TRUE) {
    HvCiz;
    c = KeyGet & 0x1FFFFF;
    if (c == 'q' || c == 'Q' || c == 27) break;
    if (c == 's' || c == 'S') HvSehir;
    if (c == 'y' || c == 'Y') HvYenile;
  }
  GrCls;
}

Hava;
WinClose;
