import 'package:flutter/material.dart';

import '../domain/abonelik.dart';
import '../domain/hesap.dart';
import '../domain/katalog.dart';
import '../state/oturum.dart';
import '../state/uygulama.dart';
import 'aboneler_ekrani.dart';
import 'arsiv_ekrani.dart';
import 'panel_ekrani.dart';
import 'teklif_ekrani.dart';
import 'tema.dart';
import 'urun_ekrani.dart';

/// 1. adım: proje türü.
class AnaEkran extends StatelessWidget {
  const AnaEkran({super.key, required this.u, this.o});
  final Uygulama u;
  final Oturum? o;

  /// Kullanıcı ne zamana kadar kullanabileceğini görsün.
  static String? _sure(AbonelikBilgisi? b) =>
      b == null || b.yonetici || b.bitis == null ? null : '${b.durum.ad} · ${tarihYaz(b.bitis!)} tarihine kadar';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: u,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text.rich(TextSpan(children: [
            TextSpan(text: 'Alu', style: TextStyle(fontWeight: FontWeight.w700)),
            TextSpan(text: 'Vizyon', style: TextStyle(fontWeight: FontWeight.w700, color: mavi)),
            TextSpan(text: ' Pro'),
          ])),
          actions: [
            IconButton(
              key: const Key('arsiv'),
              tooltip: 'Teklif arşivi',
              icon: const Icon(Icons.inventory_2_outlined),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ArsivEkrani(u: u))),
            ),
            IconButton(
              tooltip: 'Yönetici paneli',
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PanelEkrani(u: u))),
            ),
            if (o case final o?)
              PopupMenuButton<VoidCallback>(
                key: const Key('hesap'),
                tooltip: 'Hesabım',
                icon: const Icon(Icons.account_circle_outlined),
                onSelected: (f) => f(),
                itemBuilder: (_) => [
                  PopupMenuItem(enabled: false, child: Text([o.eposta, ?_sure(o.bilgi)].join('\n'))),
                  if (o.yonetici)
                    PopupMenuItem(
                      key: const Key('aboneler'),
                      value: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AbonelerEkrani(o: o))),
                      child: const Text('Aboneler'),
                    ),
                  PopupMenuItem(key: const Key('cikis'), value: o.cikis, child: const Text('Çıkış yap')),
                ],
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Proje türü', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            const Text('Seçime göre ürün grupları değişir.', style: TextStyle(color: soluk)),
            const SizedBox(height: 12),
            for (final p in projeTurleri)
              Card(
                child: ListTile(
                  key: Key('proje_${p.id}'),
                  title: Text(p.ad, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(p.aciklama, style: const TextStyle(color: soluk)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    u.projeSec(p);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => UrunEkrani(u: u)));
                  },
                ),
              ),
          ],
        ),
        bottomNavigationBar: u.kalemler.isEmpty
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton(
                    key: const Key('teklife_git'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TeklifEkrani(u: u))),
                    child: Text('Teklif (${u.kalemler.length} kalem) · ${paraYaz(u.sonuc.toplam, u.ayarlar.paraBirimi)}'),
                  ),
                ),
              ),
      ),
    );
  }
}
