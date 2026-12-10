---
name: secure-code-review
description: Değişen kodu OWASP ASVS/MASVS'e göre güvenlik açısından incele. PR öncesi veya güvenlik incelemesi istendiğinde kullan.
---

# secure-code-review

1. `git diff main...HEAD --stat` ile değişen dosyaları belirle.
2. Kontrol et: gizli bilgi (anahtar, şifre, token) commit'i; `.env*` dosyası; SQL'de string birleştirme; yetki kontrolü eksik uç nokta; tenant_id filtresi; hassas veri loglama; mobilde düz metin token/müşteri verisi; dosya yükleme doğrulaması.
3. Her bulgu: önem (Kritik/Yüksek/Orta/Düşük), dosya:satır, senaryo, öneri.
4. Kanıtı olmayanı 'doğrulanmadı' diye ayır. Kod değiştirme; rapor döndür.
