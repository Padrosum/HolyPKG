// Akrepli yelkovanlı saat. Bir tuşa basınca kapanır.
F64 SA_TUR = 6.283185307179586;
I64 SA_X = 320, SA_Y = 224;
U8 *SaBicim = "%02d:%02d:%02d", *SaRakam = "%d", *SaYardim = "Çıkmak için bir tuşa bas";

// Merkezden `aci` yönünde (0 yukarı, saat yönünde) kalın bir kol çizer.
U0 SaKol(F64 aci, I64 boy, I64 kalin, I64 renk)
{
  I64 i, x, y;
  F64 s = Sin(aci), c = Cos(aci);
  for (i = -16; i <= boy; i++) {
    x = SA_X + ToI64(Round(s * i));
    y = SA_Y - ToI64(Round(c * i));
    GrRect(x - kalin / 2, y - kalin / 2, kalin, kalin, renk);
  }
}

U0 SaCiz(I64 t)
{
  I64 i, x, y, sn = t % 60, dk = t / 60 % 60, sa = t / 3600 % 24;
  F64 a;
  U8 *s;
  GrRect(0, 0, 640, 480, 0);
  for (i = 200; i < 205; i++) GrCircle(SA_X, SA_Y, i, 4);
  for (i = 0; i < 60; i++) {
    a = SA_TUR * i / 60.0;
    x = SA_X + ToI64(Round(Sin(a) * 188.0));
    y = SA_Y - ToI64(Round(Cos(a) * 188.0));
    if (i % 5) GrRect(x - 1, y - 1, 2, 2, 7);
    else {
      GrRect(x - 3, y - 3, 6, 6, 15);
      s = StrPrint(SaRakam, i ? i / 5 : 12);
      GrPrint(SA_X + ToI64(Round(Sin(a) * 166.0)) - StrLen(s) * 4, SA_Y - ToI64(Round(Cos(a) * 166.0)) - 4, s, 14);
      Free(s);
    }
  }
  SaKol(SA_TUR * (sa % 12 * 60 + dk) / 720.0, 95, 8, 15);
  SaKol(SA_TUR * (dk * 60 + sn) / 3600.0, 140, 5, 15);
  SaKol(SA_TUR * sn / 60.0, 160, 2, 12);
  GrRect(SA_X - 6, SA_Y - 6, 12, 12, 12);
  s = StrPrint(SaBicim, sa, dk, sn);
  GrPrint(288, 440, s, 15);
  Free(s);
  GrPrint(224, 460, SaYardim, 8);
  GrFlip;
}

U0 Saat()
{
  I64 t, son = -1;
  WinMax(1);
  WinArea(640, 480);
  while (KeyScan) {}
  while (!KeyScan) {
    t = Now / 1000;
    if (t != son) {
      son = t;
      SaCiz(t);
    }
    Sleep(30);
  }
  GrCls;
}

Saat;
WinClose;
