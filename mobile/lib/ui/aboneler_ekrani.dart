import 'package:flutter/material.dart';

import '../data/hesap_servisi.dart';
import '../domain/abonelik.dart';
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
    if (i.kapatir) {
      final evet = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(i == AboneIslemi.iade ? 'İade edilip kapatılsın mı?' : 'Abonelik iptal edilsin mi?'),
          content: Text('${a.eposta} uygulamayı artık kullanamayacak.'
              '${i == AboneIslemi.iade ? ' Para iadesini ayrıca siz yapmalısınız.' : ''}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
            FilledButton(key: const Key('abone_onay'), onPressed: () => Navigator.pop(c, true), child: const Text('Kapat')),
          ],
        ),
      );
      if (evet != true || !mounted) return;
    }
    setState(() => _bekle = true);
    final h = await _dene(() => widget.o.aboneIslemi(a.id, i));
    if (h == null) await _yukle();
    if (!mounted) return;
    setState(() => _bekle = false);
    if (h != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(h)));
  }

  static String _tarih(DateTime t) {
    final y = t.toLocal();
    return '${y.day.toString().padLeft(2, '0')}.${y.month.toString().padLeft(2, '0')}.${y.year}';
  }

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
              if (a.durum == AbonelikDurumu.aktif || a.durum == AbonelikDurumu.bitti) 'bitiş ${_tarih(a.bitis!)}',
            ].join(' · '),
          ].join('\n')),
          trailing: PopupMenuButton<AboneIslemi>(
            key: Key('abone_${a.id}'),
            enabled: !_bekle,
            tooltip: 'Abonelik işlemleri',
            onSelected: (i) => _islem(a, i),
            itemBuilder: (_) => [
              for (final i in AboneIslemi.values)
                if (!i.kapatir || a.durum == AbonelikDurumu.aktif || (i == AboneIslemi.iade && a.durum == AbonelikDurumu.iptal))
                  PopupMenuItem(key: Key('islem_${i.name}'), value: i, child: Text(i.ad)),
            ],
          ),
        ),
      );
}
