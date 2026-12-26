# Araç sınaması: geçici klasörde çalışır, depoya dokunmaz.
require "open3"
require "tmpdir"
require "fileutils"

# minitest her Ruby kurulumunda gelmediği için gereken kadarı burada.
class Sinama
  def assert(x, m = "beklenen olmadı") = x ? true : raise(m)
  def refute(x, m = "olmamalıydı") = assert(!x, m)
  def assert_equal(a, b) = assert(a == b, "beklenen #{a.inspect}, gelen #{b.inspect}")
  def assert_includes(s, x) = assert(s.include?(x), "#{x.inspect} yok: #{s}")
  def assert_match(r, s) = assert(s.match?(r), "#{r.inspect} uymadı: #{s}")

  def self.calistir
    hata = instance_methods(false).grep(/\Atest_/).map do |ad|
      Thread.new do
        t = new
        t.setup
        t.send(ad)
        puts "tamam  #{ad}"
        nil
      rescue StandardError => e
        puts "HATA   #{ad}: #{e.message}"
        ad
      ensure
        t&.teardown
      end
    end.map(&:value).compact
    puts "HATA SAYISI: #{hata.size}"
    exit hata.empty?
  end
end

class PaketTest < Sinama
  BILGI = { "ad" => "dene", "sürüm" => "1.0", "yazar" => "A", "lisans" => "MIT", "açıklama" => "x", "aç" => "A.HC" }.freeze

  def setup = @kok = Dir.mktmpdir("holypkg-")
  def teardown = FileUtils.rm_r(@kok)

  def calis(*arg, cevap: "e\n")
    Open3.capture2e({ "HOLYPKG_KOK" => @kok }, "ruby", File.join(__dir__, "paket.rb"), *arg, stdin_data: cevap)
  end

  def proje(bilgi = {}, dosyalar = { "A.HC" => "\"a\\n\";\n" })
    d = Dir.mktmpdir("gelen-", @kok)
    File.write(File.join(d, "paket.txt"), BILGI.merge(bilgi).compact.map { |k, v| "#{k}: #{v}\n" }.join)
    dosyalar.each { |a, v| File.binwrite(File.join(d, a), v) }
    d
  end

  def liste = File.read(File.join(@kok, "liste.txt"))

  def reddet(mesaj, d)
    out, s = calis("ekle", d)
    refute s.success?, out
    assert_includes out, mesaj
    refute Dir.exist?(File.join(@kok, "paketler/dene"))
  end

  def test_ekle_guncelle_sil
    out, s = calis("ekle", proje)
    assert s.success?, out
    assert_match(/^P\tdene\t1\.0\tA\tMIT\tx\tA\.HC\t$/, liste)
    refute calis("ekle", proje)[1].success?, "aynı sürüm"
    refute calis("ekle", proje({ "sürüm" => "0.9" }))[1].success?, "eski sürüm"
    assert calis("ekle", proje({ "sürüm" => "1.10" }))[1].success?
    assert calis("ekle", proje({ "ad" => "ust", "gerek" => "dene" }))[1].success?
    assert_includes liste, "dene\t1.10"
    refute calis("sil", "dene")[1].success?, "gerekli paket"
    assert calis("sil", "ust")[1].success?
    assert calis("sil", "dene")[1].success?
    assert_equal "HolyPKG\t1\n", liste
  end

  def test_hayir = (calis("ekle", proje, cevap: "h\n"); refute Dir.exist?(File.join(@kok, "paketler/dene")))
  def test_dikkat = assert_includes(calis("bak", proje({}, "A.HC" => "Del(\"/Home/x\");\n"))[0], "A.HC:1  [siler ya da taşır]")
  def test_arkheos
    out, s = calis("ekle", proje({ "aç" => "A.motorice" }, "A.motorice" => "sil \"/Home/x\"\nyaz \"silgi\"\n$ ls\n"))
    assert s.success?, out
    assert_includes out, "A.motorice:1  [siler ya da taşır]"
    assert_includes out, "A.motorice:3  [kabuk komutu]"
    refute out.include?("A.motorice:2"), out
    assert_match(/^P\tdene\t1\.0\tA\tMIT\tx\tA\.motorice\t$/, liste)
  end

  def test_ac_belge = reddet("pakette yok", proje({ "aç" => "A.TXT" }, "A.TXT" => "x"))
  def test_ad = reddet("ad:", proje({ "ad" => "../x" }))
  def test_eksik = reddet("lisans eksik", proje({ "lisans" => nil }))
  def test_sekme = reddet("sekme", proje({ "açıklama" => "a\tb" }))
  def test_gerek_yok = reddet("listede yok", proje({ "gerek" => "yokki" }))
  def test_uzanti = reddet("B.EXE", proje({}, "A.HC" => "1;", "B.EXE" => "x"))
  def test_ikili = reddet("metin olmayan", proje({}, "A.HC" => "1;\0"))
  def test_gorunmeyen = reddet("görünmeyen", proje({}, "A.HC" => "1; // \u202E x"))
  def test_buyuk = reddet("büyük", proje({}, "A.HC" => "1;" * 200_000))
  def test_ac_yok = reddet("pakette yok", proje({ "aç" => "B.HC" }))

  def test_baglanti
    d = proje
    File.symlink("/etc/passwd", File.join(d, "B.TXT"))
    reddet("düz dosya", d)
  end
end

PaketTest.calistir
