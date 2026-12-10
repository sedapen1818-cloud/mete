# ADR-001: .NET 8 → .NET 10 LTS
Durum: Kabul (2026-12-10)

.NET 8 LTS desteği 10 Kasım 2026'da bitti; güvenlik yaması gelmiyor. .NET 10 LTS Kasım 2028'e kadar destekli. Backend yalnızca `/health` içerdiği için geçiş maliyeti düşük: `TargetFramework=net10.0`, CI `dotnet-version: 10.0.x`.
