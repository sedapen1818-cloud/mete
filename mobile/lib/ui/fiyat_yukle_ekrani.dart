import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/excel.dart';
import '../domain/ayarlar.dart';
import '../domain/fiyat_tablosu.dart';
import 'tema.dart';

/// Excel'den fiyat yükleme: liste al → düzenle → yükle → değişiklikleri gör → uygula.
/// Uygulanınca yeni ayarları geri döndürür; kaydetme panelde yapılır.
class FiyatYukleEkrani extends StatefulWidget {
  const FiyatYukleEkrani({super.key, required this.ayarlar, this.dosyaSec = fiyatDosyasiSec});
  final FiyatAyarlari ayarlar;
  final Future<Uint8List?> Function() dosyaSec;

  @override
  State<FiyatYukleEkrani> createState() => _FiyatYukleEkraniState();
}

class _FiyatYukleEkraniState extends State<FiyatYukleEkrani> {
  final _yapistir = TextEditingController();
  FiyatYukleme? _y;
  String? _hata;

  @override
  void dispose() {
    _yapistir.dispose();
    super.dispose();
  }

  void _oku(List<List<String>> Function() tablo) => setState(() {
        _y = null;
        _hata = null;
        try {
          _y = tabloOku(tablo(), widget.ayarlar);
        } on ExcelHatasi catch (e) {
          _hata = e.mesaj;
        }
      });

  Future<void> _dosya() async {
    try {
      final b = await widget.dosyaSec();
      if (b == null || !mounted) return;
      _oku(() => dosyaOku(b));
    } on ExcelHatasi catch (e) {
      if (mounted) setState(() => _hata = e.mesaj);
    } catch (_) {
      if (mounted) setState(() => _hata = 'Dosya açılamadı. Yeniden deneyin ya da listeyi kopyalayıp yapıştırın.');
    }
  }

  Future<void> _paylas() async {
    try {
      await fiyatDosyasiPaylas(fiyatTablosu(widget.ayarlar));
    } catch (_) {
      if (mounted) setState(() => _hata = 'Dosya paylaşılamadı. Aşağıdan listeyi kopyalayabilirsiniz.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final y = _y;
    final kirmizi = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Excel ile fiyat yükle')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const Text('Listeyi alın, Excel\'de fiyatları değiştirin veya yeni seri satırı ekleyin, sonra dosyayı seçin. '
              'PVC ve alüminyum serileri aynı sütunlara yazılır.', style: TextStyle(color: soluk)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            key: const Key('excel_al'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: _paylas,
            icon: const Icon(Icons.download),
            label: const Text('1. Güncel listeyi Excel olarak al'),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const Key('excel_sec'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: _dosya,
            icon: const Icon(Icons.upload_file),
            label: const Text('2. Excel dosyası seç'),
          ),
          ExpansionTile(
            key: const Key('yapistir_ac'),
            tilePadding: EdgeInsets.zero,
            title: const Text('Dosya yerine kopyala-yapıştır', style: TextStyle(fontSize: 14)),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: tabloMetni(fiyatTablosu(widget.ayarlar))));
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Liste kopyalandı. Excel\'e yapıştırın.')));
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Güncel listeyi kopyala'),
                ),
              ),
              TextField(
                key: const Key('yapistir'),
                controller: _yapistir,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(labelText: 'Excel\'den kopyaladığınız satırlar (başlıkla birlikte)'),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(key: const Key('yapistir_oku'), onPressed: () => _oku(() => metniAyir(_yapistir.text)), child: const Text('Satırları oku')),
              const SizedBox(height: 8),
            ],
          ),
          if (_hata != null) Text(_hata!, key: const Key('excel_hata'), style: TextStyle(color: kirmizi)),
          if (y != null) ...[
            const SizedBox(height: 8),
            Text(
              '${y.degisiklikler.length} fiyat değişecek, ${y.ayni} fiyat aynı, ${y.hatalar.length} satır atlanacak.',
              key: const Key('excel_ozet'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            for (final (satir, neden) in y.hatalar)
              Padding(padding: const EdgeInsets.only(top: 6), child: Text('Satır $satir: $neden', style: TextStyle(color: kirmizi, fontSize: 13))),
            for (final d in y.degisiklikler)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(d.ad),
                subtitle: Text('${d.tur} · ${d.eski == null ? 'yeni:' : '${d.eski} →'} ${d.yeni}'),
              ),
          ],
        ],
      ),
      bottomNavigationBar: y == null || y.degisiklikler.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  key: const Key('excel_uygula'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: () => Navigator.pop(context, y.sonuc),
                  child: Text('${y.degisiklikler.length} fiyatı uygula'),
                ),
              ),
            ),
    );
  }
}
