import 'package:flutter/material.dart';

import '../domain/katalog.dart';
import '../state/uygulama.dart';
import 'kalem_ekrani.dart';
import 'tema.dart';

/// 2. adım: ürün grubu.
class UrunEkrani extends StatelessWidget {
  const UrunEkrani({super.key, required this.u, this.baslik, this.urunler});
  final Uygulama u;
  final String? baslik;
  final List<Urun>? urunler;

  @override
  Widget build(BuildContext context) {
    final p = u.proje;
    return Scaffold(
      appBar: AppBar(title: Text(baslik ?? p.ad)),
      body: LayoutBuilder(
        builder: (context, c) => GridView.count(
          padding: const EdgeInsets.all(16),
          crossAxisCount: c.maxWidth > 700 ? 4 : 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: [
            for (final urun in urunler ?? p.urunler)
              Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: Key('urun_${urun.id}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => urun.altUrunler.isEmpty
                          ? KalemEkrani(u: u, urun: urun)
                          : UrunEkrani(u: u, baslik: urun.ad, urunler: urun.altUrunler),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(urun.altUrunler.isEmpty ? Icons.window_outlined : Icons.folder_outlined, color: mavi),
                        Text(urun.ad, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(urun.aciklama, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: soluk)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
