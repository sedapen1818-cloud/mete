# Eklenti ve MCP envanteri

Kurulu eklenti: **yok**. Kurulu proje MCP'si: **yok**. Kurulum yalnız iş sahibinin açık onayıyla.

| Aday | Yayıncı | Değerlendirme | Öneri |
|---|---|---|---|
| security-guidance | Anthropic, resmi katalog, açık kaynak | Dosya düzenlemelerinde hook ile güvenlik uyarısı. Hook tam kullanıcı yetkisiyle çalışır. | Kaynak incelemesinden sonra kur |
| code-review | Anthropic | Claude Code'da yerleşik `/code-review` var | Kurma |
| claude-code-setup | Anthropic | Yalnız öneri üretir | Gerek yok |
| claude-security | Resmi katalogda bu adla doğrulanamadı | Yerleşik `/security-review` var; benzer adlı üçüncü taraf kopyalar mevcut | Kurma |

## MCP
- Başlangıçta yok. GitHub işleri `gh` ile.
- İleride: Dart/Flutter MCP (resmi, yerel), PostgreSQL salt okunur (yalnız yerel geliştirme DB'si).
- Canlı DB, hosting, e-posta, dosya paylaşımına yazma yetkili MCP verilmez.

## Kurulum öncesi kontrol listesi
Yayıncı ve kaynak, kaynak kodu, istenen izinler, çalıştırdığı komutlar, hook/monitor, MCP bağlantıları, ağ ve dosya erişimi, gizli veri riski, bağımlılık ve lisans, otomatik güncelleme.
