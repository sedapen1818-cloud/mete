# Teknik çizim spesifikasyonu

- Çizim ve hesap aynı veri modelinden (mm geometri) beslenir; çizim kendi ölçüsünü üretmez.
- Bugün: Flutter `CustomPainter` ile ekran çizimi, 3D perspektif ve fotoğraf bindirme.
- Hedef sırası: (1) geometri modeli → (2) ölçekli SVG → (3) teknik PDF (ölçü çizgileri, kanat açılım yönleri, cam/kanat gösterimi, başlık bloğu, ölçek) → (4) DXF.
- Katalogda olmayan profil kesiti çizilmez; "kesit verisi yok" gösterilir.
- Doğrulama: her ölçü çizgisindeki değer modelden gelen mm ile birebir; toplam ölçüler alt ölçülerin toplamına eşit (test).
- Açılım sembolleri: sol/sağ açılır, çift açılım, vasistas (tepe yukarı), kapı, sürme, sabit.
