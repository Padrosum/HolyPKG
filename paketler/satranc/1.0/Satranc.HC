// Satranç. Taşa, sonra gideceği kareye tıkla.
// 1 2 3: zorluk   T: taraf değiştir   U: geri al   R: yeni oyun   Q ya da Esc: çık
// Piyon son sıraya varınca vezir olur.

// ---- Tahta: 0x88. Kare = sıra * 16 + sütun; (kare & 0x88) doluysa tahta dışıdır.
// Taş: 1 piyon, 2 at, 3 fil, 4 kale, 5 vezir, 6 şah; siyahta 8 fazlası.
U8 SnT[128];
I64 SnSira;            // hamle sırası: 0 beyaz, 8 siyah
I64 SnRok;             // 1 beyaz kısa, 2 beyaz uzun, 4 siyah kısa, 8 siyah uzun
I64 SnGecer;           // geçerken alınabilecek kare, yoksa -1
I64 SnYarim;           // piyon sürülmeden, taş alınmadan geçen yarım hamle
I64 SnSah[9];          // şahların yeri: [0] beyaz, [8] siyah
I64 SnPuan;            // beyazın gözünden taş ve yer değeri
I64 SnDeger[2048];     // taş * 128 + kare

// Oynanan hamleler: arama da oyun da aynı yığını kullanır.
I64 SnN;
I64 SnYHamle[1200], SnYAlinan[1200], SnYRok[1200], SnYGecer[1200], SnYYarim[1200], SnYPuan[1200];

// Hamle = nereden | nereye << 7 | tür << 14. Tür: 0 düz, 1 çift adım, 2 geçerken, 3 rok;
// piyon çıkmasında 10 at, 11 fil, 12 kale, 13 vezir.
I64 SnH[10240], SnHPuan[10240];   // derinlik * 256 + sıra
I64 SnAtlar[8], SnYonler[8];
SnAtlar[0] = 33; SnAtlar[1] = 31; SnAtlar[2] = 18; SnAtlar[3] = 14;
SnAtlar[4] = -33; SnAtlar[5] = -31; SnAtlar[6] = -18; SnAtlar[7] = -14;
SnYonler[0] = 1; SnYonler[1] = -1; SnYonler[2] = 16; SnYonler[3] = -16;
SnYonler[4] = 17; SnYonler[5] = 15; SnYonler[6] = -17; SnYonler[7] = -15;

I64 SnMutlak(I64 a) { return a < 0 ? -a : a; }

// Taşların değeri ve durduğu yere göre artısı. Az taş kalınca şah ortaya çağrılır.
U0 SnDegerKur(Bool oyunSonu)
{
  I64 t, k, s, r, orta, d;
  for (k = 0; k < 128; k++)
    if (!(k & 0x88)) {
      s = k & 7;
      r = k >> 4;
      orta = SnMutlak(2 * s - 7);
      if (SnMutlak(2 * r - 7) > orta) orta = SnMutlak(2 * r - 7);
      for (t = 1; t < 7; t++) {
        if (t == 1) {
          d = 100 + (r - 1) * (oyunSonu ? 12 : 4);
          if (s == 3 || s == 4) d += r == 1 ? -15 : 10;
        } else if (t == 2) d = 320 + (4 - orta) * 8;
        else if (t == 3) d = 330 + (4 - orta) * 4 - (r ? 0 : 8);
        else if (t == 4) d = 500 + (r == 6 ? 20 : 0) + (s == 3 || s == 4 ? 6 : 0);
        else if (t == 5) d = 900 + (4 - orta) * 2;
        else if (oyunSonu) d = (4 - orta) * 10;
        else d = -20 * r + (!r && (s == 6 || s == 2 || s == 1) ? 30 : 0);
        SnDeger[t * 128 + k] = d;
        SnDeger[(t + 8) * 128 + (k ^ 0x70)] = -d;
      }
    }
}

U0 SnPuanla()
{
  I64 k, n = 0;
  for (k = 0; k < 128; k++)
    if (!(k & 0x88) && SnT[k] && (SnT[k] & 7) > 1 && (SnT[k] & 7) < 6) n += SnT[k] & 7;
  SnDegerKur(n <= 14);
  SnPuan = 0;
  for (k = 0; k < 128; k++)
    if (!(k & 0x88) && SnT[k]) SnPuan += SnDeger[SnT[k] * 128 + k];
}

// FEN'in ilk dört alanını okur.
U0 SnKur(U8 *fen)
{
  U8 *harf = " PNBRQK  pnbrqk";
  I64 i = 0, r = 7, s = 0, t;
  MemSet(SnT, 0, 128);
  while (fen[i] != ' ') {
    if (fen[i] == '/') {
      r--;
      s = 0;
    } else if (fen[i] >= '1' && fen[i] <= '8') s += fen[i] - '0';
    else {
      for (t = 1; t < 15; t++)
        if (harf[t] == fen[i] && fen[i] != ' ') {
          SnT[r * 16 + s] = t;
          if ((t & 7) == 6) SnSah[t & 8] = r * 16 + s;
        }
      s++;
    }
    i++;
  }
  i++;
  SnSira = fen[i] == 'w' ? 0 : 8;
  i += 2;
  SnRok = 0;
  while (fen[i] != ' ') {
    if (fen[i] == 'K') SnRok |= 1;
    if (fen[i] == 'Q') SnRok |= 2;
    if (fen[i] == 'k') SnRok |= 4;
    if (fen[i] == 'q') SnRok |= 8;
    i++;
  }
  i++;
  SnGecer = -1;
  if (fen[i] != '-') SnGecer = (fen[i + 1] - '1') * 16 + fen[i] - 'a';
  SnYarim = 0;
  SnN = 0;
  SnPuanla;
}

// `kim` (0 ya da 8) bu kareyi tehdit ediyor mu?
Bool SnTehdit(I64 k, I64 kim)
{
  I64 i, y, h, t;
  if (kim) y = 16;
  else y = -16;
  h = k + y - 1;
  if (!(h & 0x88) && SnT[h] == kim + 1) return TRUE;
  h = k + y + 1;
  if (!(h & 0x88) && SnT[h] == kim + 1) return TRUE;
  for (i = 0; i < 8; i++) {
    h = k + SnAtlar[i];
    if (!(h & 0x88) && SnT[h] == kim + 2) return TRUE;
    y = SnYonler[i];
    h = k + y;
    if (!(h & 0x88) && SnT[h] == kim + 6) return TRUE;
    while (!(h & 0x88) && !SnT[h]) h += y;
    if (!(h & 0x88)) {
      t = SnT[h];
      if (t == kim + 5 || t == (i < 4 ? kim + 4 : kim + 3)) return TRUE;
    }
  }
  return FALSE;
}

I64 SnEkle(I64 n, I64 a, I64 b, I64 tur)
{
  I64 alinan = SnT[b] & 7;
  SnH[n] = a | b << 7 | tur << 14;
  if (alinan) SnHPuan[n] = 1000 + alinan * 16 - (SnT[a] & 7);
  else SnHPuan[n] = (SnDeger[SnT[a] * 128 + b] - SnDeger[SnT[a] * 128 + a]) * (SnSira ? -1 : 1);
  if (tur > 8) SnHPuan[n] += 100 * (tur - 8);
  return n + 1;
}

I64 SnPiyon(I64 n, I64 a, I64 b, I64 tur)
{
  I64 i;
  if (b >> 4 == 0 || b >> 4 == 7) {
    for (i = 13; i > 9; i--) n = SnEkle(n, a, b, i);
    return n;
  }
  return SnEkle(n, a, b, tur);
}

// Sıradakinin hamlelerini `d` bölümüne yazar; şahı açıkta bırakanlar da vardır. Bitişi döndürür.
I64 SnUret(I64 d, Bool yalnizAlma)
{
  I64 n = d * 256, k, t, i, h, y, ben = SnSira;
  for (k = 0; k < 128; k++) {
    if (k & 8) k += 8;
    if (k < 128 && SnT[k] && (SnT[k] & 8) == ben) {
      t = SnT[k] & 7;
      if (t == 1) {
        y = ben ? -16 : 16;
        h = k + y;
        if (!SnT[h] && (!yalnizAlma || h >> 4 == 0 || h >> 4 == 7)) {
          n = SnPiyon(n, k, h, 0);
          if (k >> 4 == (ben ? 6 : 1) && !SnT[h + y]) n = SnEkle(n, k, h + y, 1);
        }
        for (i = -1; i <= 1; i += 2) {
          h = k + y + i;
          if (!(h & 0x88)) {
            if (SnT[h] && (SnT[h] & 8) != ben) n = SnPiyon(n, k, h, 0);
            else if (h == SnGecer) n = SnEkle(n, k, h, 2);
          }
        }
      } else if (t == 2 || t == 6) {
        for (i = 0; i < 8; i++) {
          h = k + (t == 2 ? SnAtlar[i] : SnYonler[i]);
          if (!(h & 0x88))
            if (SnT[h] ? (SnT[h] & 8) != ben : !yalnizAlma) n = SnEkle(n, k, h, 0);
        }
        if (t == 6 && !yalnizAlma) {
          i = ben ? SnRok >> 2 : SnRok;
          if (i & 3 && !SnTehdit(k, 8 - ben)) {
            if (i & 1 && !SnT[k + 1] && !SnT[k + 2] && !SnTehdit(k + 1, 8 - ben)) n = SnEkle(n, k, k + 2, 3);
            if (i & 2 && !SnT[k - 1] && !SnT[k - 2] && !SnT[k - 3] && !SnTehdit(k - 1, 8 - ben))
              n = SnEkle(n, k, k - 2, 3);
          }
        }
      } else {
        for (i = t == 3 ? 4 : 0; i < (t == 4 ? 4 : 8); i++) {
          y = SnYonler[i];
          h = k + y;
          while (!(h & 0x88) && !SnT[h]) {
            if (!yalnizAlma) n = SnEkle(n, k, h, 0);
            h += y;
          }
          if (!(h & 0x88) && (SnT[h] & 8) != ben) n = SnEkle(n, k, h, 0);
        }
      }
    }
  }
  return n;
}

U0 SnGeri()
{
  I64 h, a, b, tur, t;
  SnN--;
  h = SnYHamle[SnN];
  a = h & 127;
  b = h >> 7 & 127;
  tur = h >> 14;
  SnSira = 8 - SnSira;
  t = SnT[b];
  if (tur > 8) t = SnSira + 1;
  SnT[a] = t;
  SnT[b] = SnYAlinan[SnN];
  if ((t & 7) == 6) SnSah[SnSira] = a;
  if (tur == 2) {
    SnT[b] = 0;
    SnT[SnSira ? b + 16 : b - 16] = 9 - SnSira;
  } else if (tur == 3) {
    if (b > a) {
      SnT[b + 1] = SnT[a + 1];
      SnT[a + 1] = 0;
    } else {
      SnT[b - 2] = SnT[a - 1];
      SnT[a - 1] = 0;
    }
  }
  SnRok = SnYRok[SnN];
  SnGecer = SnYGecer[SnN];
  SnYarim = SnYYarim[SnN];
  SnPuan = SnYPuan[SnN];
}

// Şah ya da kale yerinden oynayınca, kale alınınca o yöndeki rok hakkı biter.
I64 SnRokMaske(I64 k)
{
  if (k == 4) return 12;
  if (k == 0x74) return 3;
  if (k == 7) return 14;
  if (k == 0) return 13;
  if (k == 0x77) return 11;
  if (k == 0x70) return 7;
  return 15;
}

// Oynar; şahı tehditte bırakıyorsa geri alır ve FALSE döner.
Bool SnOyna(I64 h)
{
  I64 a = h & 127, b = h >> 7 & 127, tur = h >> 14, t = SnT[a], x;
  SnYHamle[SnN] = h;
  SnYAlinan[SnN] = SnT[b];
  SnYRok[SnN] = SnRok;
  SnYGecer[SnN] = SnGecer;
  SnYYarim[SnN] = SnYarim;
  SnYPuan[SnN] = SnPuan;
  SnN++;
  SnPuan -= SnDeger[t * 128 + a];
  if (SnT[b]) SnPuan -= SnDeger[SnT[b] * 128 + b];
  if (SnT[b] || (t & 7) == 1) SnYarim = 0;
  else SnYarim++;
  SnT[a] = 0;
  if (tur > 8) t = SnSira + tur - 8;
  SnT[b] = t;
  SnPuan += SnDeger[t * 128 + b];
  SnGecer = -1;
  if ((t & 7) == 6) SnSah[SnSira] = b;
  if (tur == 1) SnGecer = (a + b) / 2;
  else if (tur == 2) {
    x = SnSira ? b + 16 : b - 16;
    SnPuan -= SnDeger[SnT[x] * 128 + x];
    SnT[x] = 0;
  } else if (tur == 3) {
    if (b > a) {
      SnT[a + 1] = SnT[b + 1];
      SnT[b + 1] = 0;
      SnPuan += SnDeger[SnT[a + 1] * 128 + a + 1] - SnDeger[SnT[a + 1] * 128 + b + 1];
    } else {
      SnT[a - 1] = SnT[b - 2];
      SnT[b - 2] = 0;
      SnPuan += SnDeger[SnT[a - 1] * 128 + a - 1] - SnDeger[SnT[a - 1] * 128 + b - 2];
    }
  }
  if (SnRok) SnRok &= SnRokMaske(a) & SnRokMaske(b);
  SnSira = 8 - SnSira;
  if (SnTehdit(SnSah[8 - SnSira], SnSira)) {
    SnGeri;
    return FALSE;
  }
  return TRUE;
}

// Hamle üretimini denetlemek için: `d` derinlikteki konum sayısı.
I64 SnSay(I64 d)
{
  I64 i, son, n = 0;
  if (!d) return 1;
  son = SnUret(d, FALSE);
  for (i = d * 256; i < son; i++)
    if (SnOyna(SnH[i])) {
      n += SnSay(d - 1);
      SnGeri;
    }
  return n;
}

// ---- Bilgisayarın düşünmesi: alfa-beta, derinliği adım adım artırarak

I64 SnBitis, SnDugum, SnEnIyi;
Bool SnDur;

// En yüksek puanlı kalan hamleyi `i` sırasına getirir.
U0 SnSec(I64 i, I64 son)
{
  I64 j, e = i, t;
  for (j = i + 1; j < son; j++)
    if (SnHPuan[j] > SnHPuan[e]) e = j;
  if (e != i) {
    t = SnH[i];
    SnH[i] = SnH[e];
    SnH[e] = t;
    t = SnHPuan[i];
    SnHPuan[i] = SnHPuan[e];
    SnHPuan[e] = t;
  }
}

// Yalnız taş alışverişlerini sonuna dek götürür.
I64 SnDurul(I64 alfa, I64 beta, I64 d)
{
  I64 i, son, p = SnSira ? -SnPuan : SnPuan;
  if (++SnDugum % 32 == 0 && Ticks > SnBitis) SnDur = TRUE;
  if (p >= beta || SnDur || d > 36) return p;
  if (p > alfa) alfa = p;
  son = SnUret(d, TRUE);
  for (i = d * 256; i < son; i++) {
    SnSec(i, son);
    if (SnOyna(SnH[i])) {
      p = -SnDurul(-beta, -alfa, d + 1);
      SnGeri;
      if (SnDur) return alfa;
      if (p >= beta) return p;
      if (p > alfa) alfa = p;
    }
  }
  return alfa;
}

I64 SnAra(I64 kalan, I64 alfa, I64 beta, I64 d)
{
  I64 i, son, p, yasal = 0;
  Bool sah = SnTehdit(SnSah[SnSira], 8 - SnSira);
  if (sah) kalan++;
  if (kalan <= 0) return SnDurul(alfa, beta, d);
  if (++SnDugum % 32 == 0 && Ticks > SnBitis) SnDur = TRUE;
  if (SnDur || d > 30) return alfa;
  if (SnYarim >= 100) return 0;
  son = SnUret(d, FALSE);
  for (i = d * 256; i < son; i++) {
    SnSec(i, son);
    if (SnOyna(SnH[i])) {
      yasal++;
      p = -SnAra(kalan - 1, -beta, -alfa, d + 1);
      SnGeri;
      if (SnDur) return alfa;
      if (p >= beta) return p;
      if (p > alfa) alfa = p;
    }
  }
  if (!yasal) return sah ? -30000 + d : 0;
  return alfa;
}

// ---- Oyun

U8 SnGecmis[76800];   // her konumun 64 karesi: üç kez tekrar beraberliktir

U0 SnKonumYaz()
{
  I64 k, i = SnN * 64;
  for (k = 0; k < 64; k++) SnGecmis[i + k] = SnT[(k >> 3) * 16 + (k & 7)];
}

// Şimdiki konum daha önce kaç kez görüldü?
I64 SnTekrar()
{
  I64 k, n, say = 0, ilk = SnN - SnYarim;
  if (ilk < 0) ilk = 0;
  for (n = SnN - 2; n >= ilk; n -= 2) {
    for (k = 0; k < 64 && SnGecmis[n * 64 + k] == SnT[(k >> 3) * 16 + (k & 7)]; k++);
    if (k == 64) say++;
  }
  return say;
}

// Süre dolana dek düşünür; oynanacak hamleyi, yoksa -1 döndürür.
I64 SnDusun(I64 ms)
{
  I64 d, i, n = 0, son, p, alfa, iyi = -1, tur;
  SnPuanla;
  son = SnUret(0, FALSE);
  // Yasal olanlar öne alınır. Eşit hamleler hep aynı oynanmasın.
  for (i = 0; i < son; i++)
    if (SnOyna(SnH[i])) {
      SnGeri;
      SnH[n] = SnH[i];
      SnHPuan[n] = SnHPuan[i] + Rand % 12;
      n++;
    }
  if (!n) return -1;
  for (i = 0; i < n; i++) SnSec(i, n);
  iyi = SnH[0];
  if (n == 1) return iyi;
  SnBitis = Ticks + ms;
  SnDur = FALSE;
  SnDugum = 0;
  for (d = 1; d < 12 && !SnDur; d++) {
    alfa = -31000;
    for (i = 0; i < n && !SnDur; i++) {
      tur = SnH[i];
      SnOyna(tur);
      if (SnTekrar) p = 0;
      else p = -SnAra(d - 1, -31000, -alfa, 1);
      SnGeri;
      if (!SnDur && p > alfa) {
        alfa = p;
        iyi = tur;
        SnEnIyi = p;
        // En iyi hamle sonraki turda ilk denensin.
        for (p = i; p > 0; p--) SnH[p] = SnH[p - 1];
        SnH[0] = tur;
      }
    }
    if (alfa > 29000 || alfa < -29000) SnDur = TRUE;
  }
  return iyi;
}

// 0 sürüyor, 1 mat, 2 pat, 3 elli hamle, 4 üç tekrar, 5 yetersiz taş
I64 SnSonuc()
{
  I64 i, son = SnUret(0, FALSE), n = 0;
  for (i = 0; i < son; i++)
    if (SnOyna(SnH[i])) {
      SnGeri;
      n++;
    }
  if (!n) return SnTehdit(SnSah[SnSira], 8 - SnSira) ? 1 : 2;
  if (SnYarim >= 100) return 3;
  if (SnTekrar >= 2) return 4;
  n = 0;
  for (i = 0; i < 128; i++)
    if (!(i & 0x88) && SnT[i] && (SnT[i] & 7) != 6) n += (SnT[i] & 7) == 2 || (SnT[i] & 7) == 3 ? 1 : 2;
  return n < 2 ? 5 : 0;
}

// ---- Çizim

U8 SnPx[36864];   // 16 taş numarası * 48 * 48
U0 SnSatir(I64 t, I64 y, U8 *s)
{
  I64 x, i, j, a, b;
  for (x = 0; x < 16; x++) {
    a = 255;
    b = 255;
    if (s[x] == '#') { a = 0; b = 0; }
    if (s[x] == 'o') { a = 15; b = 0; }
    if (s[x] == 'x') { a = 0; b = 15; }
    for (j = 0; j < 3; j++)
      for (i = 0; i < 3; i++) {
        SnPx[t * 2304 + (y * 3 + j) * 48 + x * 3 + i] = a;
        SnPx[(t + 8) * 2304 + (y * 3 + j) * 48 + x * 3 + i] = b;
      }
  }
}
// Piyon
SnSatir(1, 0, "................");
SnSatir(1, 1, "................");
SnSatir(1, 2, ".......##.......");
SnSatir(1, 3, "......#oo#......");
SnSatir(1, 4, ".....#oooo#.....");
SnSatir(1, 5, ".....#oooo#.....");
SnSatir(1, 6, "......#oo#......");
SnSatir(1, 7, ".....#oooo#.....");
SnSatir(1, 8, "......#oo#......");
SnSatir(1, 9, "......#oo#......");
SnSatir(1, 10, ".....#oooo#.....");
SnSatir(1, 11, "....#oooooo#....");
SnSatir(1, 12, "...#oooooooo#...");
SnSatir(1, 13, "...xxxxxxxxxx...");
SnSatir(1, 14, "...#oooooooo#...");
SnSatir(1, 15, "...##########...");
// At
SnSatir(2, 0, "................");
SnSatir(2, 1, ".......#.#......");
SnSatir(2, 2, "......#o#o##....");
SnSatir(2, 3, ".....#oooooo#...");
SnSatir(2, 4, "....#oxooooo#...");
SnSatir(2, 5, "...#oooooooo#...");
SnSatir(2, 6, "..#oooooooooo#..");
SnSatir(2, 7, "..#ooo##ooooo#..");
SnSatir(2, 8, "...###.#ooooo#..");
SnSatir(2, 9, "......#oooooo#..");
SnSatir(2, 10, ".....#oooooo#...");
SnSatir(2, 11, "....#ooooooo#...");
SnSatir(2, 12, "...#oooooooo#...");
SnSatir(2, 13, "...xxxxxxxxxx...");
SnSatir(2, 14, "...#oooooooo#...");
SnSatir(2, 15, "...##########...");
// Fil
SnSatir(3, 0, ".......##.......");
SnSatir(3, 1, "......#oo#......");
SnSatir(3, 2, ".......##.......");
SnSatir(3, 3, "......#oo#......");
SnSatir(3, 4, ".....#oxoo#.....");
SnSatir(3, 5, "....#ooxooo#....");
SnSatir(3, 6, "....#oxxxoo#....");
SnSatir(3, 7, "....#ooxooo#....");
SnSatir(3, 8, ".....#oooo#.....");
SnSatir(3, 9, "......#oo#......");
SnSatir(3, 10, ".....xxxxxx.....");
SnSatir(3, 11, "......#oo#......");
SnSatir(3, 12, ".....#oooo#.....");
SnSatir(3, 13, "...#oooooooo#...");
SnSatir(3, 14, "..#oooooooooo#..");
SnSatir(3, 15, "..############..");
// Kale
SnSatir(4, 0, "................");
SnSatir(4, 1, "...##..##..##...");
SnSatir(4, 2, "..#oo##oo##oo#..");
SnSatir(4, 3, "..#oooooooooo#..");
SnSatir(4, 4, "..xxxxxxxxxxxx..");
SnSatir(4, 5, "...#oooooooo#...");
SnSatir(4, 6, "....#oooooo#....");
SnSatir(4, 7, "....#oooooo#....");
SnSatir(4, 8, "....#oooooo#....");
SnSatir(4, 9, "....#oooooo#....");
SnSatir(4, 10, "....#oooooo#....");
SnSatir(4, 11, "...xxxxxxxxxx...");
SnSatir(4, 12, "...#oooooooo#...");
SnSatir(4, 13, "..#oooooooooo#..");
SnSatir(4, 14, "..#oooooooooo#..");
SnSatir(4, 15, "..############..");
// Vezir
SnSatir(5, 0, "................");
SnSatir(5, 1, "..#...#..#...#..");
SnSatir(5, 2, ".#o#.#o##o#.#o#.");
SnSatir(5, 3, "..#..#o##o#..#..");
SnSatir(5, 4, "..##.#oooo#.##..");
SnSatir(5, 5, "..#o##oooo##o#..");
SnSatir(5, 6, "..#oooooooooo#..");
SnSatir(5, 7, "...#oooooooo#...");
SnSatir(5, 8, "...#oooooooo#...");
SnSatir(5, 9, "....#oooooo#....");
SnSatir(5, 10, "....xxxxxxxx....");
SnSatir(5, 11, "....#oooooo#....");
SnSatir(5, 12, "...#oooooooo#...");
SnSatir(5, 13, "...xxxxxxxxxx...");
SnSatir(5, 14, "..#oooooooooo#..");
SnSatir(5, 15, "..############..");
// Şah
SnSatir(6, 0, ".......##.......");
SnSatir(6, 1, ".....######.....");
SnSatir(6, 2, ".......##.......");
SnSatir(6, 3, "..###.#oo#.###..");
SnSatir(6, 4, ".#ooo##oo##ooo#.");
SnSatir(6, 5, ".#oooo#oo#oooo#.");
SnSatir(6, 6, ".#ooooo##ooooo#.");
SnSatir(6, 7, ".#oooooooooooo#.");
SnSatir(6, 8, "..#oooooooooo#..");
SnSatir(6, 9, "...#oooooooo#...");
SnSatir(6, 10, "...xxxxxxxxxx...");
SnSatir(6, 11, "...#oooooooo#...");
SnSatir(6, 12, "...#oooooooo#...");
SnSatir(6, 13, "..xxxxxxxxxxxx..");
SnSatir(6, 14, "..#oooooooooo#..");
SnSatir(6, 15, "..############..");

I64 SN_SOL = 24, SN_UST = 20, SN_KARE = 54;
I64 SnBen, SnZorluk = 2, SnSecili, SnDurum;
U8 *SnMAd = "SATRANÇ", *SnMSen = "Sıra sende", *SnMDusun = "Düşünüyor...", *SnMSah = "ŞAH!";
U8 *SnMMatK = "MAT! Kazandın", *SnMMatB = "MAT! Kaybettin", *SnMPat = "PAT: berabere", *SnMElli = "50 hamle: berabere";
U8 *SnMTekrar = "3 tekrar: berabere", *SnMAz = "Yetersiz taş", *SnMZor = "Zorluk: %d", *SnMSon = "Son: %c%c-%c%c";
U8 *SnY1 = "1 2 3  zorluk", *SnY2 = "T  taraf değiştir", *SnY3 = "U  geri al", *SnY4 = "R  yeni oyun", *SnY5 = "Q  çık";
U8 *SnHarf = "%c";

// Ekrandaki kare: siyah oynarken tahta döner.
I64 SnEkran(I64 k) { return SnBen ? 0x77 - k : k; }

U0 SnCiz(Bool dusun)
{
  I64 k, e, x, y, renk, i, son = 0;
  I64 a = -1, b = -1;
  U8 *s;
  if (SnN) {
    a = SnYHamle[SnN - 1] & 127;
    b = SnYHamle[SnN - 1] >> 7 & 127;
  }
  GrRect(0, 0, 640, 480, 0);
  GrRect(SN_SOL - 4, SN_UST - 4, SN_KARE * 8 + 8, SN_KARE * 8 + 8, 8);
  for (k = 0; k < 128; k++)
    if (!(k & 0x88)) {
      e = SnEkran(k);
      x = SN_SOL + (e & 7) * SN_KARE;
      y = SN_UST + (7 - (e >> 4)) * SN_KARE;
      renk = (k + (k >> 4)) & 1 ? 7 : 6;
      if (k == a || k == b) renk = 3;
      if (k == SnSecili) renk = 2;
      if (SnT[k] == SnSira + 6 && SnTehdit(k, 8 - SnSira)) renk = 12;
      GrRect(x, y, SN_KARE, SN_KARE, renk);
      if (SnT[k]) GrSprite(x + 3, y + 3, 48, 48, SnPx + SnT[k] * 2304, 0);
    }
  if (SnSecili >= 0) {
    son = SnUret(0, FALSE);
    for (i = 0; i < son; i++)
      if ((SnH[i] & 127) == SnSecili && SnOyna(SnH[i])) {
        SnGeri;
        e = SnEkran(SnH[i] >> 7 & 127);
        GrRect(SN_SOL + (e & 7) * SN_KARE + 22, SN_UST + (7 - (e >> 4)) * SN_KARE + 22, 10, 10, 10);
      }
  }
  for (i = 0; i < 8; i++) {
    s = StrPrint(SnHarf, 'a' + (SnBen ? 7 - i : i));
    GrPrint(SN_SOL + i * SN_KARE + 23, 460, s, 7);
    Free(s);
    s = StrPrint(SnHarf, '1' + (SnBen ? 7 - i : i));
    GrPrint(8, SN_UST + (7 - i) * SN_KARE + 23, s, 7);
    Free(s);
  }
  GrPrint(476, 24, SnMAd, 14);
  if (SnDurum == 1) GrPrint(476, 60, SnSira == SnBen ? SnMMatB : SnMMatK, 12);
  else if (SnDurum == 2) GrPrint(476, 60, SnMPat, 11);
  else if (SnDurum == 3) GrPrint(476, 60, SnMElli, 11);
  else if (SnDurum == 4) GrPrint(476, 60, SnMTekrar, 11);
  else if (SnDurum == 5) GrPrint(476, 60, SnMAz, 11);
  else GrPrint(476, 60, dusun ? SnMDusun : SnMSen, 15);
  if (!SnDurum && SnTehdit(SnSah[SnSira], 8 - SnSira)) GrPrint(476, 76, SnMSah, 12);
  s = StrPrint(SnMZor, SnZorluk);
  GrPrint(476, 110, s, 15);
  Free(s);
  if (SnN) {
    s = StrPrint(SnMSon, 'a' + (a & 7), '1' + (a >> 4), 'a' + (b & 7), '1' + (b >> 4));
    GrPrint(476, 126, s, 15);
    Free(s);
  }
  GrPrint(476, 380, SnY1, 7);
  GrPrint(476, 396, SnY2, 7);
  GrPrint(476, 412, SnY3, 7);
  GrPrint(476, 428, SnY4, 7);
  GrPrint(476, 444, SnY5, 7);
  GrFlip;
}

U0 SnYeni()
{
  SnKur("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1");
  SnSecili = -1;
  SnDurum = 0;
  SnKonumYaz;
}

U0 SnHamle(I64 h)
{
  if (h < 0 || !SnOyna(h)) return;
  SnKonumYaz;
  SnSecili = -1;
  SnDurum = SnSonuc;
  if (!SnDurum && SnN > 1100) SnDurum = 3;
  if (SnDurum) Coin;
  else Sweep(500, 380, 40);
}

U0 SnTikla(I64 k)
{
  I64 i, son;
  if (SnSecili >= 0) {
    son = SnUret(0, FALSE);
    // Vezir çıkma listede öteki çıkmalardan öncedir.
    for (i = 0; i < son; i++)
      if ((SnH[i] & 0x3FFF) == (SnSecili | k << 7) && SnOyna(SnH[i])) {
        SnGeri;
        SnHamle(SnH[i]);
        return;
      }
  }
  if (SnT[k] && (SnT[k] & 8) == SnBen) SnSecili = k;
  else SnSecili = -1;
}

U0 Satranc()
{
  I64 c, b, eski = 0, x, y, k;
  WinMax(1);
  WinArea(640, 480);
  Seed(Now);
  SnBen = 0;
  SnYeni;
  while (TRUE) {
    c = KeyScan;
    if (c == 'q' || c == 'Q' || c == 27) break;
    if (c >= '1' && c <= '3') SnZorluk = c - '0';
    if (c == 'r' || c == 'R') SnYeni;
    if (c == 't' || c == 'T') {
      SnBen = 8 - SnBen;
      SnYeni;
    }
    if ((c == 'u' || c == 'U') && SnN) {
      SnGeri;
      if (SnSira != SnBen && SnN) SnGeri;
      SnSecili = -1;
      SnDurum = 0;
    }
    b = MsBtn & 1;
    if (b && !eski && !SnDurum && SnSira == SnBen) {
      x = MsX - SN_SOL;
      y = MsY - SN_UST;
      if (x >= 0 && y >= 0 && x < SN_KARE * 8 && y < SN_KARE * 8) {
        k = (7 - y / SN_KARE) * 16 + x / SN_KARE;
        SnTikla(SnEkran(k));
      }
    }
    eski = b;
    if (!SnDurum && SnSira != SnBen) {
      SnCiz(TRUE);
      SnHamle(SnDusun(SnZorluk == 1 ? 300 : SnZorluk == 2 ? 2000 : 6000));
    }
    SnCiz(FALSE);
    Sleep(30);
  }
  GrCls;
}

Satranc;
WinClose;
