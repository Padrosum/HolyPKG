// Zar atar ve toplamı yazar. Kendi programında kullanmak için:
//   #include "/Home/Paket/zar/Zar.HC"
I64 Zar(I64 kac = 2)
{
  I64 i, z, toplam = 0;
  for (i = 0; i < kac; i++) {
    z = Rand % 6;
    if (z < 0) z = -z;
    z++;
    "[%d] ", z;
    toplam += z;
  }
  "= %d\n", toplam;
  return toplam;
}

Seed(Now);
Zar(2);
"Yeniden atmak için:  Zar(3);\n";
