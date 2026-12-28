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

### Diğer sistemler (`mobile/lib/domain/sistem_cizimi.dart`)
- Cam balkon, sürme, giyotin: üstten plan (düz / L / U). 2. ve 3. cephe eni, 1. cepheye oranla önerilir ve ekranda "ölçüp düzelt" uyarısı çıkar. Cepheyi kesen kısa çizgi cam adedini artırır (giyotin hariç).
- Küpeşte: 12 dereceden dik hat merdiven sayılır. Rüzgar kırıcı her zaman düzdür.
- Kış bahçesi: ön cephede dik çizgi = ara kutu profil, dikdörtgen = ön kapı.
- Kepenk: üst yatay çizgi = kutu. Seksiyonel: iç dikdörtgen = yaya kapısı. Kompozit: üstte dikdörtgen = kapı üstü tabela, boydan çizgi = cephe bandı. Sineklik: üçgen / yatay ok / dik ok / zikzak = menteşeli / sürme / stor / plise.
- Zip perde, tavan zip, otomatik geçiş: yalnız dış çerçeve.

## Teklif PDF'i (`mobile/lib/data/teklif_pdf.dart`, `mobile/lib/ui/urun_cizimi.dart`)
- Sıra: teklif sırasıyla ölçülü çizimler, her pozun görünüm ve detayı, fiyat tablosu (KDV'siz toplam, KDV, KDV dahil toplam), en altta malzeme kalitesi ve teknik değerler.
- Çizimler PDF hazırlanırken kalemden üretilir, ekran görüntüsü kullanılmaz. Uygulama yeniden açılsa da, arşivden de aynı çizim çıkar.
- Ölçü çizgileri kalemdeki mm değerini yazar. Yazı çizgiye sığmazsa çizimde atlanır; kayıt yerleri detay listesindedir.
- Malzeme bölümü yöneticinin panelde (Firma) yazdığı fabrika verisidir. Boşsa bölüm çıkmaz, uygulama değer uydurmaz. Arşivdeki teklif kendi metnini saklar.
