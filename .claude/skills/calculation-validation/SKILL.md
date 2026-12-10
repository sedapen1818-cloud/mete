---
name: calculation-validation
description: Hesap motoru değişikliğini spesifikasyon ve golden testlerle doğrula. Hesap kodu değiştiğinde kullan.
---

# calculation-validation

1. `docs/domain/calculation-spec.md`'yi oku; değişiklik sırayı veya yuvarlamayı etkiliyor mu? Etkiliyorsa iş sahibi onayı gerekir.
2. Para `double` ile hesaplanıyor mu kontrol et (yeni kodda yasak).
3. `cd mobile && flutter test test/hesap_test.dart test/kesim_test.dart` (ve `test/golden/` varsa) çalıştır.
4. Fiyat değişince kayıtlı teklifin değişmediğini doğrulayan test var mı?
5. Rapor: geçen/kalan testler, fark görülen değerler, TEMSİLİ işaretli olmayan test verisi.
