# HolyPKG

[KatharsisOS](https://github.com/Padrosum/KatharsisOS) için paketler. KatharsisOS'un kabuğunda:

```
pkg ara            paketleri listeler
pkg kur yasam      kurar
pkg ac yasam       açar
pkg guncelle       yeni sürümleri kurar
pkg sil yasam      kaldırır
pkg liste          kurulu olanlar
```

## Programını eklemek

Paketleri yalnız Alihan (Padros) ekler. Projeni bir klasörde zip'leyip ona e-postayla gönder;
incelenip uygun bulunursa senin adınla yayımlanır. Gönderim adresi: [adrianpadros@proton.me](mailto:adrianpadros@proton.me). Klasörde şunlar olsun:

- Programın: `.HC` (HolyP) ya da `.motorice` (Arkheos), istersen `.DD` belge ve `.TXT` metin. Alt klasör olmaz; dosya adlarında Türkçe harf
  ve boşluk olmaz. En çok 32 dosya, her biri en çok 256 KB, UTF-8.
- `paket.txt`:

```
ad: yasam
sürüm: 1.0
yazar: Adın ya da takma adın
lisans: GPL-3.0-or-later
açıklama: Tek satırda ne yaptığı
aç: Yasam.HC
gerek: zar
```

`aç`, `pkg ac` ile çalışacak dosyadır; kitaplıklarda yazılmaz. `gerek`, önce kurulması gereken paketlerdir
(virgülle); yoksa yazılmaz. `yazar` ve `lisans` herkese görünür.

Kurallar: kaynak kodu okunur olsun, program ne yaptığını saklamasın, kodun sana ait olsun ya da lisansı
dağıtmaya izin versin. Güncelleme için sürümü artırıp yeniden gönder.

## Güvenlik

Her paket eklenmeden önce okunur, ama KatharsisOS programları birbirinden yalıtmaz: açtığın paket dosyalarını
okuyabilir ve internete bağlanabilir. İnen dosyaların SHA-256 özeti `liste.txt` ile karşılaştırılır.

## Bakım

```
ruby paket.rb bak  gelen/proje    denetler, dikkat edilecek satırları gösterir
ruby paket.rb ekle gelen/proje    ekler ve liste.txt dosyasını yeniler
ruby paket.rb sil  ad             kaldırır
```

`gelen/` klasörü Git'e girmez; gelen zip'leri orada aç. `liste.txt` elle düzenlenmez. Yayımlanmış bir sürüm
değiştirilmez, sürüm artırılır. Sınama: `ruby paket_test.rb`.

Araç ve belgeler GPL-3.0-or-later; her paketin lisansı kendi `paket.txt` dosyasındadır.
