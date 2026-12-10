# ADR-002: Tek hesap çekirdeği
Durum: Önerildi

Hesap hem cihazda (offline) hem sunucuda çalışmalı ve her platformda aynı sonucu vermeli.

Seçenekler:
1. **Rust çekirdek** (`rust_decimal`): Flutter'a FFI, .NET'e P/Invoke, gerekirse web'e WASM. Tek kod; ama derleme zinciri ağır (8 GB Windows'ta Rust + MSVC).
2. **Dart çekirdek + C# eşleniği**: iki kod, aynı golden test dosyalarını geçmek zorunda.

Karar yolu: önce `calculation-spec.md` ve `tests/golden/*.json` ortak test vektörleri. Sonra 2 ürün ailesiyle küçük Rust prototipi; derleme CI'da. Prototip başarılıysa 1, değilse 2. Next.js hesap yapmaz, API'yi çağırır.
