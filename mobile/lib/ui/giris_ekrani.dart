import 'package:flutter/material.dart';

import '../data/hesap_servisi.dart';
import '../domain/abonelik.dart';
import '../state/oturum.dart';
import 'tema.dart';

String? _epostaHatasi(String? v) =>
    RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim()) ? null : 'E-posta adresinizi yazın';

String? _yeniSifreHatasi(String? v) => (v ?? '').length < 8 ? 'En az 8 karakter olmalı' : null;

/// Giriş ve üyelik formu.
class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key, required this.o});
  final Oturum o;

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _form = GlobalKey<FormState>();
  final _ad = TextEditingController();
  final _eposta = TextEditingController();
  final _sifre = TextEditingController();
  bool _uye = false;
  bool _gizli = true;
  bool _bekle = false;
  String? _hata;
  String? _bilgi;

  @override
  void dispose() {
    _ad.dispose();
    _eposta.dispose();
    _sifre.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (_bekle || !_form.currentState!.validate()) return;
    setState(() {
      _bekle = true;
      _hata = _bilgi = null;
    });
    String? hata, bilgi;
    try {
      final eposta = _eposta.text.trim();
      if (!_uye) {
        await widget.o.giris(eposta, _sifre.text);
      } else if (!await widget.o.uyeOl(_ad.text.trim(), eposta, _sifre.text)) {
        bilgi = 'Hesabınız açıldı. E-postanıza gelen bağlantıyla onaylayıp giriş yapın.';
      }
    } on HesapHatasi catch (e) {
      hata = e.mesaj;
    } on BaglantiHatasi {
      hata = 'Sunucuya ulaşılamadı. İnternetinizi kontrol edin.';
    }
    if (!mounted) return;
    setState(() {
      _bekle = false;
      _hata = hata;
      _bilgi = bilgi;
      if (bilgi != null) _uye = false;
    });
  }

  @override
  Widget build(BuildContext context) => _Sayfa(
        baslik: _uye ? 'Üye ol' : 'Giriş yap',
        cocuklar: [
          Form(
            key: _form,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_uye) ...[
                    TextFormField(
                      key: const Key('uye_ad'),
                      controller: _ad,
                      maxLength: 120,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Ad soyad ya da firma', counterText: ''),
                      validator: (v) => (v ?? '').trim().isEmpty ? 'Adınızı yazın' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    key: const Key('giris_eposta'),
                    controller: _eposta,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'E-posta'),
                    validator: _epostaHatasi,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('giris_sifre'),
                    controller: _sifre,
                    obscureText: _gizli,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: [_uye ? AutofillHints.newPassword : AutofillHints.password],
                    onFieldSubmitted: (_) => _gonder(),
                    decoration: InputDecoration(
                      labelText: 'Şifre',
                      helperText: _uye ? 'En az 8 karakter' : null,
                      suffixIcon: IconButton(
                        tooltip: _gizli ? 'Şifreyi göster' : 'Şifreyi gizle',
                        icon: Icon(_gizli ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _gizli = !_gizli),
                      ),
                    ),
                    validator: (v) => _uye ? _yeniSifreHatasi(v) : ((v ?? '').isEmpty ? 'Şifrenizi yazın' : null),
                  ),
                ],
              ),
            ),
          ),
          if (_hata != null) _Not(_hata!, renk: Theme.of(context).colorScheme.error),
          if (_bilgi != null) _Not(_bilgi!, renk: mavi),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('giris_gonder'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _bekle ? null : _gonder,
            child: Text(_bekle ? 'Bekleyin…' : _uye ? 'Üye ol' : 'Giriş yap'),
          ),
          TextButton(
            key: const Key('giris_degistir'),
            onPressed: _bekle
                ? null
                : () => setState(() {
                      _uye = !_uye;
                      _hata = _bilgi = null;
                    }),
            child: Text(_uye ? 'Hesabım var, giriş yap' : 'Hesabım yok, üye ol'),
          ),
          if (!_uye)
            TextButton(
              key: const Key('sifre_unuttum'),
              onPressed: _bekle
                  ? null
                  : () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => SifreEkrani(o: widget.o, eposta: _eposta.text.trim()))),
              child: const Text('Şifremi unuttum'),
            ),
        ],
      );
}

/// Şifremi unuttum: e-postaya gelen kodla yeni şifre belirlenir.
class SifreEkrani extends StatefulWidget {
  const SifreEkrani({super.key, required this.o, this.eposta = ''});
  final Oturum o;
  final String eposta;

  @override
  State<SifreEkrani> createState() => _SifreEkraniState();
}

class _SifreEkraniState extends State<SifreEkrani> {
  final _form = GlobalKey<FormState>();
  late final _eposta = TextEditingController(text: widget.eposta);
  final _kod = TextEditingController();
  final _sifre = TextEditingController();
  bool _kodIstendi = false;
  bool _bekle = false;
  String? _hata;

  @override
  void dispose() {
    _eposta.dispose();
    _kod.dispose();
    _sifre.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (_bekle || !_form.currentState!.validate()) return;
    setState(() {
      _bekle = true;
      _hata = null;
    });
    final eposta = _eposta.text.trim();
    String? hata;
    try {
      if (_kodIstendi) {
        await widget.o.sifreYenile(eposta, _kod.text.trim(), _sifre.text);
        if (mounted) Navigator.pop(context);
        return;
      }
      await widget.o.kodGonder(eposta);
    } on HesapHatasi catch (e) {
      hata = e.mesaj;
    } on BaglantiHatasi {
      hata = 'Sunucuya ulaşılamadı. İnternetinizi kontrol edin.';
    }
    if (!mounted) return;
    setState(() {
      _bekle = false;
      _hata = hata;
      if (hata == null) _kodIstendi = true;
    });
  }

  @override
  Widget build(BuildContext context) => _Sayfa(
        baslik: 'Şifremi unuttum',
        cocuklar: [
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('sifre_eposta'),
                  controller: _eposta,
                  enabled: !_kodIstendi,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'E-posta'),
                  validator: _epostaHatasi,
                ),
                if (_kodIstendi) ...[
                  const SizedBox(height: 12),
                  const Text('Bu e-postayla bir hesap varsa kod gönderdik. Gelmediyse gereksiz klasörüne bakın.'),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('sifre_kod'),
                    controller: _kod,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: const InputDecoration(labelText: 'E-postadaki kod'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Kodu yazın' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('sifre_yeni'),
                    controller: _sifre,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: const InputDecoration(labelText: 'Yeni şifre', helperText: 'En az 8 karakter'),
                    validator: _yeniSifreHatasi,
                  ),
                ],
              ],
            ),
          ),
          if (_hata != null) _Not(_hata!, renk: Theme.of(context).colorScheme.error),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('sifre_gonder'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _bekle ? null : _gonder,
            child: Text(_bekle ? 'Bekleyin…' : _kodIstendi ? 'Şifreyi değiştir' : 'Kod gönder'),
          ),
          if (_kodIstendi)
            TextButton(
              key: const Key('sifre_yeniden'),
              onPressed: _bekle ? null : () => setState(() {
                _kodIstendi = false;
                _hata = null;
                _kod.clear();
              }),
              child: const Text('Yeni kod iste'),
            ),
          TextButton(onPressed: _bekle ? null : () => Navigator.pop(context), child: const Text('Girişe dön')),
        ],
      );
}

/// Ücretsiz denemeden önce telefon SMS koduyla doğrulanır.
class TelefonEkrani extends StatefulWidget {
  const TelefonEkrani({super.key, required this.o});
  final Oturum o;

  @override
  State<TelefonEkrani> createState() => _TelefonEkraniState();
}

class _TelefonEkraniState extends State<TelefonEkrani> {
  final _form = GlobalKey<FormState>();
  final _telefon = TextEditingController();
  final _kod = TextEditingController();
  bool _kodIstendi = false;
  bool _bekle = false;
  String? _hata;

  @override
  void dispose() {
    _telefon.dispose();
    _kod.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (_bekle || !_form.currentState!.validate()) return;
    setState(() {
      _bekle = true;
      _hata = null;
    });
    final telefon = telefonOku(_telefon.text)!;
    final kodVar = _kodIstendi;
    String? hata;
    try {
      kodVar ? await widget.o.telefonDogrula(telefon, _kod.text.trim()) : await widget.o.telefonKodu(telefon);
    } on HesapHatasi catch (e) {
      hata = e.mesaj;
    } on BaglantiHatasi {
      hata = 'İşlem tamamlanamadı. İnternetinizi kontrol edip biraz sonra tekrar deneyin.';
    } on OturumBitti {
      hata = 'Oturumunuz bitti. Çıkış yapıp yeniden girin.';
    }
    if (!mounted) return;
    setState(() {
      _bekle = false;
      _hata = hata;
      if (hata == null) _kodIstendi = !kodVar;
    });
  }

  @override
  Widget build(BuildContext context) => _Sayfa(
        baslik: 'Telefonunuzu doğrulayın',
        cocuklar: [
          Text(_kodIstendi
              ? '${_telefon.text.trim()} numarasına gelen kodu yazın.'
              : 'Ücretsiz deneme için cep telefonunuza SMS ile kod göndereceğiz. Kart istemiyoruz.'),
          const SizedBox(height: 16),
          Form(
            key: _form,
            child: _kodIstendi
                ? TextFormField(
                    key: const Key('telefon_kod'),
                    controller: _kod,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    onFieldSubmitted: (_) => _gonder(),
                    decoration: const InputDecoration(labelText: 'SMS kodu'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Kodu yazın' : null,
                  )
                : TextFormField(
                    key: const Key('telefon_no'),
                    controller: _telefon,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    onFieldSubmitted: (_) => _gonder(),
                    decoration: const InputDecoration(labelText: 'Cep telefonu', hintText: '05xx xxx xx xx'),
                    validator: (v) => telefonOku(v ?? '') == null ? 'Cep telefonu numaranızı yazın' : null,
                  ),
          ),
          if (_hata != null) _Not(_hata!, renk: Theme.of(context).colorScheme.error),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('telefon_gonder'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _bekle ? null : _gonder,
            child: Text(_bekle ? 'Bekleyin…' : _kodIstendi ? 'Denemeyi başlat' : 'Kod gönder'),
          ),
          if (_kodIstendi)
            TextButton(
              onPressed: _bekle
                  ? null
                  : () => setState(() {
                        _kodIstendi = false;
                        _hata = null;
                        _kod.clear();
                      }),
              child: const Text('Numarayı değiştir ya da yeni kod iste'),
            ),
          TextButton(onPressed: _bekle ? null : widget.o.cikis, child: const Text('Çıkış yap')),
        ],
      );
}

/// Giriş yapılmış ama abonelik kapalı.
class KilitEkrani extends StatefulWidget {
  const KilitEkrani({super.key, required this.o});
  final Oturum o;

  @override
  State<KilitEkrani> createState() => _KilitEkraniState();
}

class _KilitEkraniState extends State<KilitEkrani> {
  bool _bekle = false;

  Future<void> _dene() async {
    setState(() => _bekle = true);
    await widget.o.kontrol();
    if (mounted) setState(() => _bekle = false);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.o.bilgi;
    if (b != null && !b.acik && b.telefonGerekli) return TelefonEkrani(o: widget.o);
    // Son bilinen durum açıksa kilidin sebebi sunucuya ulaşılamamasıdır.
    final (baslik, metin) = b == null || b.acik
        ? ('İnternet gerekli', 'Aboneliğiniz kontrol edilemedi. İnternete bağlanıp tekrar deneyin.')
        : switch (b.durum) {
            AbonelikDurumu.iade => ('Ücretiniz iade edildi', 'İade sonrası aboneliğiniz kapandı. Kullanmak için yeniden abone olun.'),
            AbonelikDurumu.bitti => ('Kullanım süreniz doldu', 'Devam etmek için abone olun ya da aboneliğinizi yenileyin.'),
            _ when b.denemeRed => (
                'Ücretsiz deneme daha önce kullanılmış',
                'Bu cihaz ya da e-posta ile deneme yapılmış. Uygulamayı kullanmak için abone olun.'
              ),
            _ => ('Aboneliğiniz henüz açılmadı', 'Hesabınız hazır. Aboneliğiniz açılınca uygulamayı kullanabilirsiniz.'),
          };
    return _Sayfa(
      baslik: baslik,
      cocuklar: [
        Text(metin),
        const SizedBox(height: 8),
        const Text('Bu cihazdaki teklifleriniz ve fiyatlarınız silinmez.', style: TextStyle(color: soluk)),
        const SizedBox(height: 8),
        Text(widget.o.eposta, style: const TextStyle(color: soluk)),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('kilit_dene'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _bekle ? null : _dene,
          child: Text(_bekle ? 'Kontrol ediliyor…' : 'Tekrar kontrol et'),
        ),
        TextButton(key: const Key('kilit_cikis'), onPressed: widget.o.cikis, child: const Text('Çıkış yap')),
      ],
    );
  }
}

class _Not extends StatelessWidget {
  const _Not(this.metin, {required this.renk});
  final String metin;
  final Color renk;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Semantics(liveRegion: true, child: Text(metin, style: TextStyle(color: renk))),
      );
}

class _Sayfa extends StatelessWidget {
  const _Sayfa({required this.baslik, required this.cocuklar});
  final String baslik;
  final List<Widget> cocuklar;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text.rich(TextSpan(children: [
                      TextSpan(text: 'Alu', style: TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: 'Vizyon', style: TextStyle(fontWeight: FontWeight.w700, color: mavi)),
                      TextSpan(text: ' Pro'),
                    ])),
                    const SizedBox(height: 24),
                    Text(baslik, style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 16),
                    ...cocuklar,
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
