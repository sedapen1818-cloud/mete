import 'package:flutter/material.dart';

import '../data/taslak_deposu.dart';
import '../domain/fiyat.dart';
import '../domain/olcu.dart';

class OlcuEkrani extends StatefulWidget {
  const OlcuEkrani({super.key, this.depo});
  final TaslakDeposu? depo;

  @override
  State<OlcuEkrani> createState() => _OlcuEkraniState();
}

class _OlcuEkraniState extends State<OlcuEkrani> {
  late final TaslakDeposu _depo = widget.depo ?? TaslakDeposu();
  final _etiket = TextEditingController();
  final _genislik = TextEditingController();
  final _yukseklik = TextEditingController();
  final _adet = TextEditingController(text: '1');
  UrunAilesi _aile = UrunAilesi.pvcPencere;
  List<OlcuKaydi> _liste = [];
  String? _hata;

  @override
  void initState() {
    super.initState();
    _depo.hepsi().then((l) => setState(() => _liste = l));
  }

  Future<void> _ekle() async {
    final g = int.tryParse(_genislik.text);
    final y = int.tryParse(_yukseklik.text);
    final a = int.tryParse(_adet.text);
    final hata = olcuHatasi(g, y, a);
    setState(() => _hata = hata);
    if (hata != null) return;
    final kayit = OlcuKaydi(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      etiket: _etiket.text.trim().isEmpty
          ? 'Poz ${_liste.length + 1}'
          : _etiket.text.trim(),
      aile: _aile,
      genislikMm: g!,
      yukseklikMm: y!,
      adet: a!,
    );
    setState(() => _liste = [..._liste, kayit]);
    await _depo.kaydet(_liste);
    _etiket.clear();
    _genislik.clear();
    _yukseklik.clear();
    _adet.text = '1';
  }

  Future<void> _sil(OlcuKaydi k) async {
    setState(() => _liste = _liste.where((e) => e.id != k.id).toList());
    await _depo.kaydet(_liste);
  }

  @override
  Widget build(BuildContext context) {
    final toplam =
        _liste.fold<int>(0, (s, k) => s + fiyatHesapla(k).toplamKurus);
    return Scaffold(
      appBar: AppBar(title: const Text('AluVizyon Pro – Ölçü')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<UrunAilesi>(
            initialValue: _aile,
            decoration: const InputDecoration(labelText: 'Ürün ailesi'),
            items: [
              for (final u in UrunAilesi.values)
                DropdownMenuItem(value: u, child: Text(u.etiket)),
            ],
            onChanged: (u) => setState(() => _aile = u!),
          ),
          TextField(
            key: const Key('etiket'),
            controller: _etiket,
            decoration: const InputDecoration(labelText: 'Etiket (ör. Salon)'),
          ),
          TextField(
            key: const Key('genislik'),
            controller: _genislik,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Genişlik (mm)'),
          ),
          TextField(
            key: const Key('yukseklik'),
            controller: _yukseklik,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Yükseklik (mm)'),
          ),
          TextField(
            key: const Key('adet'),
            controller: _adet,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Adet'),
          ),
          if (_hata != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_hata!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('ekle'),
            onPressed: _ekle,
            child: const Text('Ölçüyü ekle'),
          ),
          const Divider(height: 32),
          for (final k in _liste)
            ListTile(
              title: Text('${k.etiket} · ${k.aile.etiket}'),
              subtitle: Text(
                  '${k.genislikMm} × ${k.yukseklikMm} mm · ${k.adet} adet'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(tlYaz(fiyatHesapla(k).toplamKurus)),
                IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _sil(k)),
              ]),
            ),
          if (_liste.isNotEmpty)
            ListTile(
              title: const Text('Toplam (KDV dahil)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              trailing: Text(tlYaz(toplam),
                  key: const Key('toplam'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }
}
