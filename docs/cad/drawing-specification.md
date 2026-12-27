# Teknik çizim spesifikasyonu

- Çizim ve hesap aynı veri modelinden (mm geometri) beslenir; çizim kendi ölçüsünü üretmez.
- Bugün: Flutter `CustomPainter` ile ekran çizimi, 3D perspektif ve fotoğraf bindirme.
- Hedef sırası: (1) geometri modeli → (2) ölçekli SVG → (3) teknik PDF (ölçü çizgileri, kanat açılım yönleri, cam/kanat gösterimi, başlık bloğu, ölçek) → (4) DXF.
- Katalogda olmayan profil kesiti çizilmez; "kesit verisi yok" gösterilir.
- Doğrulama: her ölçü çizgisindeki değer modelden gelen mm ile birebir; toplam ölçüler alt ölçülerin toplamına eşit (test).
- Açılım sembolleri: sol/sağ açılır, çift açılım, vasistas (tepe yukarı), kapı, sürme, sabit.

## Elle çizim (`mobile/lib/domain/el_cizimi.dart`)
- Çizimden yalnız şekil ve oran alınır; en/boy her zaman ustanın girdiği ölçüdür. Sonuç, usta "Kullan" demeden kaleme yazılmaz.
- Kayıtlar eşit aralığa ±%5 yakınsa eşit, simetrikse simetrik kabul edilir; değilse 10 mm'ye yuvarlanır. Ustanın yazdığı ya da sürüklediği mm değeri bir daha değiştirilmez.
- İşaretler: düz çizgi = kayıt, ◁ / ▷ = açılır (menteşe üçgenin ucunda), △ = vasistas, ok = sürme, yan açılım + △ = çift açılım.
- Her bölmenin kendi kanat tipi olabilir. Yarım kayıt en yakın kayda ya da kasaya dayanır; bölgeler hep dikdörtgendir (`izgara.dart`). Çizilenden belirgin uzadıysa ekranda uyarı çıkar.
- Sınırlar: kemerli, yuvarlak ve üçgen çerçeve tanınmaz; çizime yazılan rakam okunmaz.
