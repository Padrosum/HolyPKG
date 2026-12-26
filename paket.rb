#!/usr/bin/env ruby
# HolyPKG bakım aracı.
#   ruby paket.rb bak  KLASÖR   gelen projeyi denetler, dikkat edilecek satırları gösterir
#   ruby paket.rb ekle KLASÖR   denetler, onayınla paketler/ altına koyar, listeyi yeniler
#   ruby paket.rb sil  AD       paketi bütün sürümleriyle kaldırır
#   ruby paket.rb liste         liste.txt dosyasını yeniden üretir
require "digest"
require "fileutils"

KOK = File.expand_path(ENV["HOLYPKG_KOK"] || __dir__)
PAKETLER = File.join(KOK, "paketler")
ALANLAR = { "ad" => true, "sürüm" => true, "yazar" => true, "lisans" => true, "açıklama" => true, "aç" => false, "gerek" => false }.freeze
AD = /\A[a-z0-9][a-z0-9-]{0,23}\z/
SURUM = /\A[0-9]+(\.[0-9]+){0,3}\z/
DOSYA = /\A(?=.{4,40}\z)[A-Za-z0-9_-][A-Za-z0-9._-]*\.(HC|motorice|DD|TXT)\z/
DOSYA_BOY = 256 * 1024
EN_COK = 32
# İşlev adı => neden bakmalı. Engel değildir; son karar okuyanındır.
DIKKAT = {
  /\b(Http\w+|Wget|Web|UrlJoin)\b/ => "internet",
  /\b(Del|Rm|RmDir|Move|Mv|FileReset)\b/ => "siler ya da taşır",
  /\b(FileWrite|Write|Append|Copy|Cp|SysOpen|SysWrite|MkDir|NewDir)\b/ => "dosya yazar",
  /\b(FileRead|SysRead|Dir|Find|Type|Tree)\b/ => "dosya okur",
  /\b(Wifi\w+|CfgSet)\b/ => "ayar ya da Wi-Fi",
  /\b(WinOpen|Spawn|Kill|ShutDown|Reboot|ExePutS|StreamPrint)\b|#exe/ => "başka kod ya da pencere",
  /#include/ => "başka dosya",
  /(?<!\p{L})(indir)(?!\p{L})/ => "internet",
  /(?<!\p{L})(sil|taşı)(?!\p{L})/ => "siler ya da taşır",
  /(?<!\p{L})(kaydet|sonuna_ekle|kopyala|klasör_aç)(?!\p{L})/ => "dosya yazar",
  /(?<!\p{L})(oku|dosyalar|tüm_dosyalar)(?!\p{L})/ => "dosya okur",
  /^\s*\$|\$\(/ => "kabuk komutu",
  /(?<!\p{L})kullan(?!\p{L})/ => "başka dosya",
  /Adam\.HC|Pkg\.HC|PkAdres/ => "SİSTEM DOSYASI"
}.freeze

class Hata < StandardError; end

def metin(yol)
  s = File.binread(yol).force_encoding("UTF-8")
  raise Hata, "#{yol}: UTF-8 değil" unless s.valid_encoding?
  raise Hata, "#{yol}: başında BOM var" if s.start_with?("\uFEFF")
  raise Hata, "#{yol}: metin olmayan karakter var" if s.match?(/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/)
  # Yön değiştiren ve görünmeyen karakterler kodu okuyandan gizleyebilir.
  raise Hata, "#{yol}: görünmeyen karakter var" if s.match?(/[\u200B-\u200F\u202A-\u202E\u2060-\u2069]/)
  s
end

def bilgi_oku(klasor)
  yol = File.join(klasor, "paket.txt")
  raise Hata, "paket.txt yok: #{klasor}" unless File.file?(yol)
  b = {}
  metin(yol).each_line(chomp: true).with_index(1) do |l, i|
    next if l.strip.empty?
    k, v = l.split(":", 2).map(&:strip)
    raise Hata, "paket.txt, satır #{i}: anlaşılmadı: #{l}" unless v && ALANLAR.key?(k)
    raise Hata, "paket.txt: #{k} iki kez yazılmış" if b.key?(k)
    raise Hata, "paket.txt: #{k} içinde sekme ya da $ olamaz" if v.match?(/[\t$]/)
    raise Hata, "paket.txt: #{k} 100 karakterden uzun" if v.length > 100
    b[k] = v
  end
  ALANLAR.each { |k, zorunlu| raise Hata, "paket.txt: #{k} eksik" if zorunlu && b[k].to_s.empty? }
  raise Hata, "ad: küçük harf, rakam ve tire; en çok 24 (#{b["ad"]})" unless b["ad"].match?(AD)
  raise Hata, "sürüm 1.0 gibi olmalı (#{b["sürüm"]})" unless b["sürüm"].match?(SURUM)
  b["gerek"] = b["gerek"].to_s.split(",").map(&:strip).reject(&:empty?)
  b["gerek"].each { |g| raise Hata, "gerek: geçersiz ad #{g}" if !g.match?(AD) || g == b["ad"] }
  b
end

def oku(klasor)
  klasor = klasor.chomp("/")
  raise Hata, "Klasör yok: #{klasor}" unless File.directory?(klasor)
  b = bilgi_oku(klasor)
  adlar = Dir.children(klasor).sort - ["paket.txt"]
  raise Hata, "Pakette dosya yok" if adlar.empty?
  raise Hata, "En çok #{EN_COK} dosya olabilir" if adlar.size > EN_COK
  adlar.each do |a|
    yol = File.join(klasor, a)
    raise Hata, "#{a}: yalnız düz dosya olabilir, klasör ya da bağlantı olmaz" if File.symlink?(yol) || !File.file?(yol)
    raise Hata, "#{a}: ad Türkçe harf ve boşluk içermemeli, .HC .motorice .DD ya da .TXT ile bitmeli" unless a.match?(DOSYA)
    raise Hata, "#{a}: #{DOSYA_BOY / 1024} KB'den büyük" if File.size(yol) > DOSYA_BOY
    raise Hata, "#{a}: boş" if File.zero?(yol)
    metin(yol)
  end
  raise Hata, "Yalnız harf boyu farklı iki dosya var" if adlar.map(&:downcase).uniq.size != adlar.size
  raise Hata, "aç: #{b["aç"]} pakette yok" if b["aç"] && !(adlar.include?(b["aç"]) && b["aç"].end_with?(".HC", ".motorice"))
  [b, adlar]
end

def bak(klasor)
  b, adlar = oku(klasor)
  puts "#{b["ad"]} #{b["sürüm"]}  #{b["yazar"]}, #{b["lisans"]}", "  #{b["açıklama"]}"
  puts "  gerekli: #{b["gerek"].join(", ")}" unless b["gerek"].empty?
  adlar.each { |a| puts "  #{a} (#{File.size(File.join(klasor, a))} bayt)" }
  bulgu = adlar.flat_map do |a|
    metin(File.join(klasor, a)).each_line(chomp: true).with_index(1).flat_map do |l, i|
      DIKKAT.select { |r, _| l.match?(r) }.map { |_, ne| "  #{a}:#{i}  [#{ne}]  #{l.strip[0, 100]}" }
    end
  end
  puts "", bulgu.empty? ? "Dikkat çeken satır yok." : "Dikkat edilecek satırlar:", bulgu
  puts "", "Bu tarama yalnız yardımcıdır, zararlı kodu garanti yakalamaz. Kaynağı baştan sona oku."
  [b, adlar]
end

def surumler(ad)
  Dir.children(File.join(PAKETLER, ad)).select { |s| s.match?(SURUM) }.sort_by { |s| Gem::Version.new(s) }
end

def liste_metni
  bilgiler = Dir.children(PAKETLER).sort.select { |a| File.directory?(File.join(PAKETLER, a)) }.map do |ad|
    klasor = File.join(PAKETLER, ad, surumler(ad).last || raise(Hata, "#{ad}: sürüm yok"))
    b, adlar = oku(klasor)
    raise Hata, "#{klasor}: ad ya da sürüm klasörle uyuşmuyor" unless klasor.end_with?("/#{b["ad"]}/#{b["sürüm"]}")
    [b, adlar, klasor]
  end
  var = bilgiler.map { |b, *| b["ad"] }
  satir = ["HolyPKG\t1"]
  bilgiler.each do |b, adlar, klasor|
    eksik = b["gerek"] - var
    raise Hata, "#{b["ad"]}: gerekli paket listede yok: #{eksik.join(", ")}" unless eksik.empty?
    satir << ["P", b["ad"], b["sürüm"], b["yazar"], b["lisans"], b["açıklama"], b["aç"].to_s, b["gerek"].join(",")].join("\t")
    adlar.each do |a|
      v = File.binread(File.join(klasor, a))
      satir << ["D", a, v.bytesize, Digest::SHA256.hexdigest(v)].join("\t")
    end
  end
  "#{satir.join("\n")}\n"
end

def liste
  FileUtils.mkdir_p(PAKETLER)
  s = liste_metni
  File.binwrite(File.join(KOK, "liste.txt"), s)
  puts "liste.txt: #{s.lines.count { |l| l.start_with?("P\t") }} paket"
end

def sor(soru)
  print "#{soru} (e/h) "
  $stdin.gets.to_s.strip.downcase == "e"
end

def ekle(klasor)
  b, adlar = bak(klasor)
  ad, surum = b.values_at("ad", "sürüm")
  hedef = File.join(PAKETLER, ad, surum)
  raise Hata, "#{ad} #{surum} zaten yayımda; değişiklik için sürümü artır" if File.exist?(hedef)
  son = File.directory?(File.join(PAKETLER, ad)) ? surumler(ad).last : nil
  raise Hata, "#{surum}, yayımdaki #{son} sürümünden yeni değil" if son && Gem::Version.new(surum) <= Gem::Version.new(son)
  return puts("Eklenmedi.") unless sor("\nKaynağı okudun mu, eklensin mi?")
  FileUtils.mkdir_p(hedef)
  begin
    (adlar + ["paket.txt"]).each { |a| File.binwrite(File.join(hedef, a), File.binread(File.join(klasor, a))) }
    liste
  rescue StandardError
    FileUtils.rm_r(hedef)
    FileUtils.rmdir(File.dirname(hedef)) if Dir.empty?(File.dirname(hedef))
    raise
  end
  puts "", "Yayımlamak için:", "  git add paketler liste.txt && git commit -m \"#{ad} #{surum}\" && git push"
end

def sil(ad)
  raise Hata, "Geçersiz ad: #{ad}" unless ad.match?(AD)
  yol = File.join(PAKETLER, ad)
  raise Hata, "Paket yok: #{ad}" unless File.directory?(yol)
  gereken = Dir.children(PAKETLER).reject { |a| a == ad }.select { |a| bilgi_oku(File.join(PAKETLER, a, surumler(a).last))["gerek"].include?(ad) }
  raise Hata, "Buna gerek duyan var: #{gereken.join(", ")}" unless gereken.empty?
  return puts("Silinmedi.") unless sor("#{ad} (#{surumler(ad).join(", ")}) silinsin mi?")
  FileUtils.rm_r(yol)
  liste
end

if $PROGRAM_NAME == __FILE__
  begin
    is, arg = ARGV
    case is
    when "bak", "ekle", "sil"
      raise Hata, "Kullanım: ruby paket.rb #{is} #{is == "sil" ? "AD" : "KLASÖR"}" unless arg
      send(is, arg)
    when "liste" then liste
    else puts File.readlines(__FILE__)[1..5].map { |l| l.delete_prefix("# ") }
    end
  rescue Hata => e
    abort "Hata: #{e.message}"
  end
end
