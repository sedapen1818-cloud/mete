---
name: flutter-ar-development
description: Flutter kamera/AR/ölçüm özelliği geliştirirken izlenecek kurallar. AR veya kamera işinde kullan.
---

# flutter-ar-development

1. `docs/ar/measurement-specification.md`'yi oku.
2. Her ölçüde kaynak, güven puanı, belirsizlik ve kullanıcı onayı alanı olmalı.
3. Onaysız ölçü kesim listesine aktarılmamalı; bunu test et.
4. Kamera izni gerekçeli istenir; görüntü varsayılan kaydedilmez.
5. Yeni paket gerekiyorsa bakım durumu, lisans, izinler ile öner; kendin ekleme.
6. `flutter analyze` ve `flutter test`.
