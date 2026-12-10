# ADR-003: Para ve ölçü birimleri
Durum: Kabul

- Para: Dart `decimal` paketi, C# `decimal`, PostgreSQL `numeric(18,4)`. `double` ile para hesabı yok.
- Ölçü: tam sayı mm. m = mm/1000, m² = (en×boy)/1.000.000, Decimal ile.
- Yuvarlama yalnız `calculation-spec.md`'de tanımlı noktalarda.
- Para birimi her tutarla birlikte saklanır (TRY, EUR, USD...).

## Uygulama (2026-12-10)
`decimal` 3.2.7 paketi iş sahibi onayıyla eklendi (bağımlılık: `rational`, `intl`). Mobil: `mobile/lib/domain/para.dart` (`yuzdeKurus`, `kurusCarp`).
