import 'package:flutter/material.dart';

import '../domain/ayarlar.dart';
import '../domain/katalog.dart';
import 'tema.dart';

/// Seçim sonucu: yönetici serisi ya da ürünün hazır seri seçeneği.
class SeriSecimi {
  const SeriSecimi({this.seri, this.hazir});
  final ProfilSeri? seri;
  final int? hazir;
}

/// PVC, alüminyum ve vitrinde aynı görünen tek satırlık seri kutusu.
class SeriKutusu extends StatelessWidget {
  const SeriKutusu({super.key, required this.ad, required this.dokun});
  final String ad;
  final VoidCallback dokun;

  @override
  Widget build(BuildContext context) => InkWell(
        key: const Key('seri_kutusu'),
        onTap: dokun,
        borderRadius: BorderRadius.circular(10),
        child: InputDecorator(
          decoration: const InputDecoration(labelText: 'Seri', suffixIcon: Icon(Icons.expand_more)),
          child: Text(ad, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
}

/// Seri listesini açar. Yöneticinin serileri varsa yalnız onlar ve genel fiyat
/// görünür; yoksa ürünün hazır seçenekleri çıkar.
Future<SeriSecimi?> seriSec(
  BuildContext context, {
  required List<ProfilSeri> seriler,
  required SecenekGrubu grup,
  required String? seciliSeri,
  required int seciliHazir,
}) =>
    showModalBottomSheet<SeriSecimi>(
      context: context,
      isScrollControlled: true,
      backgroundColor: lacivert,
      builder: (_) => _SeriListesi(seriler: seriler, grup: grup, seciliSeri: seciliSeri, seciliHazir: seciliHazir),
    );

class _SeriListesi extends StatefulWidget {
  const _SeriListesi({required this.seriler, required this.grup, required this.seciliSeri, required this.seciliHazir});
  final List<ProfilSeri> seriler;
  final SecenekGrubu grup;
  final String? seciliSeri;
  final int seciliHazir;

  @override
  State<_SeriListesi> createState() => _SeriListesiState();
}

class _SeriListesiState extends State<_SeriListesi> {
  String _ara = '';

  @override
  Widget build(BuildContext context) {
    final gorunen = [for (final s in widget.seriler) if (adAnahtari(s.ad).contains(adAnahtari(_ara))) s];
    // Genel fiyat: katsayısı 1 olan hazır seçenek.
    final genel = widget.grup.secenekler.indexWhere((x) => x.katsayi == 1.0);
    Widget satir(String ad, bool secili, SeriSecimi s, Key key) => ListTile(
          key: key,
          title: Text(ad),
          trailing: secili ? const Icon(Icons.check, color: mavi) : null,
          onTap: () => Navigator.pop(context, s),
        );
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Padding(padding: EdgeInsets.all(14), child: Text('Seri seç', style: TextStyle(fontWeight: FontWeight.w600))),
            if (widget.seriler.length > 8)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  key: const Key('seri_ara'),
                  decoration: const InputDecoration(labelText: 'Seri ara', prefixIcon: Icon(Icons.search)),
                  onChanged: (v) => setState(() => _ara = v),
                ),
              ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                if (widget.seriler.isEmpty)
                  for (final (i, x) in widget.grup.secenekler.indexed)
                    satir(x.ad, widget.seciliSeri == null && widget.seciliHazir == i, SeriSecimi(hazir: i), Key('seri_hazir_$i'))
                else ...[
                  for (final s in gorunen) satir(s.ad, s.id == widget.seciliSeri, SeriSecimi(seri: s), Key('seri_${s.id}')),
                  if (_ara.isEmpty && genel >= 0)
                    satir('Genel fiyat (serisiz)', widget.seciliSeri == null && widget.seciliHazir == genel, SeriSecimi(hazir: genel), const Key('seri_genel')),
                ],
                if (_ara.isNotEmpty && gorunen.isEmpty)
                  const Padding(padding: EdgeInsets.all(20), child: Text('Bu adla seri yok.', textAlign: TextAlign.center, style: TextStyle(color: soluk))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
