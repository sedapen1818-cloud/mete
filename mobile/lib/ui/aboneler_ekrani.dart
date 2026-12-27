import 'package:flutter/material.dart';

import '../data/hesap_servisi.dart';
import '../domain/abonelik.dart';
import '../domain/fiyat_tablosu.dart';
import '../domain/hesap.dart';
import '../state/oturum.dart';
import 'tema.dart';

/// Yönetici: aboneleri görür, açar, uzatır, iptal ya da iade eder. Yetkiyi
/// sunucu denetler; bu ekranı görmek tek başına yetki vermez.
class AbonelerEkrani extends StatefulWidget {
  const AbonelerEkrani({super.key, required this.o});
  final Oturum o;

  @override
  State<AbonelerEkrani> createState() => _AbonelerEkraniState();
}

class _AbonelerEkraniState extends State<AbonelerEkrani> {
  List<Abone>? _liste;
  String? _hata;
  String _ara = '';
  bool _bekle = false;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  /// Sunucu işini yapar; hata olursa kullanıcıya gösterilecek metni döner.
  Future<String?> _dene(Future<void> Function() is_) async {
    try {
      await is_();
      return null;
    } on HesapHatasi catch (e) {
      return e.mesaj;
    } on BaglantiHatasi {
      return 'Sunucuya ulaşılamadı. İnternetinizi kontrol edin.';
    } on OturumBitti {
      return 'Oturumunuz bitti. Yeniden giriş yapın.';
    }
  }

  Future<void> _yukle() async {
    List<Abone>? l;
    final h = await _dene(() async => l = await widget.o.aboneler());
    if (!mounted) return;
    setState(() {
      _hata = h;
      _liste = l ?? _liste;
    });
  }

  Future<void> _islem(Abone a, AboneIslemi i) async {
    int? kurus;
    if (i.odemeli) {
      kurus = await showDialog<int>(context: context, builder: (_) => _OdemeFormu(abone: a, islem: i));
      if (kurus == null) return;
    } else {
      int? iade;
      if (i == AboneIslemi.iade) {
        setState(() => _bekle = true);
        final h = await _dene(() async => iade = await widget.o.iadeKurus(a.id));
        if (!mounted) return;
        setState(() => _bekle = false);
        if (h != null) return _bildir(h);
      }
      final evet = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(iade == null ? 'Abonelik iptal edilsin mi?' : 'İade edilsin mi?'),
          content: Text(iade == null
              ? '${a.eposta} ${tarihYaz(a.bitis!)} tarihine kadar kullanmaya devam eder, sonra kapanır.'
              : 'Kullanılmayan günlerin karşılığı: ${paraYaz(iade!)}\n\n'
                  '${a.eposta} uygulamayı hemen kullanamaz olur. Parayı siz göndermelisiniz.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
            FilledButton(key: const Key('abone_onay'), onPressed: () => Navigator.pop(c, true), child: Text(iade == null ? 'İptal et' : 'İade et')),
          ],
        ),
      );
      if (evet != true) return;
    }
    if (!mounted) return;
    setState(() => _bekle = true);
    int? sonuc;
    final h = await _dene(() async => sonuc = await widget.o.aboneIslemi(a.id, i, kurus: kurus));
    if (h == null) await _yukle();
    if (!mounted) return;
    setState(() => _bekle = false);
    if (h != null) return _bildir(h);
    if (sonuc != null) _bildir('Abonelik kapandı. Gönderilecek iade: ${paraYaz(sonuc!)}');
  }

  void _bildir(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final ara = _ara.trim().toLowerCase();
    final l = _liste?.where((a) => a.eposta.toLowerCase().contains(ara) || a.ad.toLowerCase().contains(ara)).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aboneler'),
        actions: [IconButton(tooltip: 'Yenile', onPressed: _bekle ? null : _yukle, icon: const Icon(Icons.refresh))],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              key: const Key('abone_ara'),
              decoration: const InputDecoration(labelText: 'Ad ya da e-posta ara', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _ara = v),
            ),
          ),
          if (_hata != null) Padding(padding: const EdgeInsets.all(16), child: Text(_hata!)),
          Expanded(
            child: l == null
                ? (_hata == null ? const Center(child: CircularProgressIndicator()) : const SizedBox())
                : l.isEmpty
                    ? const Center(child: Text('Abone bulunamadı', style: TextStyle(color: soluk)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: l.length,
                        itemBuilder: (_, n) => _satir(l[n]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _satir(Abone a) => Card(
        child: ListTile(
          title: Text(a.ad.isEmpty ? a.eposta : a.ad, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text([
            if (a.ad.isNotEmpty) a.eposta,
            [
              a.durum.ad,
              if (a.bitis != null && a.durum != AbonelikDurumu.iade) 'bitiş ${tarihYaz(a.bitis!)}',
            ].join(' · '),
            if (a.ayniIp > 0) 'Aynı internetten ${a.ayniIp} deneme daha var',
          ].join('\n')),
          trailing: PopupMenuButton<AboneIslemi>(
            key: Key('abone_${a.id}'),
            enabled: !_bekle,
            tooltip: 'Abonelik işlemleri',
            onSelected: (i) => _islem(a, i),
            itemBuilder: (_) => [
              for (final i in AboneIslemi.values)
                if (i.uygun(a.durum))
                  PopupMenuItem(key: Key('islem_${i.name}'), value: i, child: Text(i.ad)),
            ],
          ),
        ),
      );
}

/// Alınan ödeme sorulur; iade tutarı buradan hesaplanır.
class _OdemeFormu extends StatefulWidget {
  const _OdemeFormu({required this.abone, required this.islem});
  final Abone abone;
  final AboneIslemi islem;

  @override
  State<_OdemeFormu> createState() => _OdemeFormuState();
}

class _OdemeFormuState extends State<_OdemeFormu> {
  int? _kurus;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.islem.ad),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.abone.eposta),
            const SizedBox(height: 12),
            TextField(
              key: const Key('odeme_tutar'),
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Alınan ödeme', suffixText: '₺', helperText: 'Ücretsizse 0 yazın'),
              onChanged: (v) => setState(() => _kurus = fiyatOku(v)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
          FilledButton(
            key: const Key('odeme_kaydet'),
            onPressed: _kurus == null ? null : () => Navigator.pop(context, _kurus),
            child: const Text('Kaydet'),
          ),
        ],
      );
}
