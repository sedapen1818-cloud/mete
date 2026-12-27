import 'dart:math';

import 'package:flutter/material.dart';

import '../domain/el_cizimi.dart';
import 'tema.dart';

const cizimKoyu = Color(0xFF334155);
const cizimCam = Color(0xFFDCEEF8);

/// Kareli kâğıt zemini.
void kagitCiz(Canvas c, Size s) {
  c.drawRect(Offset.zero & s, Paint()..color = kart);
  final kare = Paint()..color = cizgi..strokeWidth = 0.6;
  for (var x = 0.0; x < s.width; x += 24) {
    c.drawLine(Offset(x, 0), Offset(x, s.height), kare);
  }
  for (var y = 0.0; y < s.height; y += 24) {
    c.drawLine(Offset(0, y), Offset(s.width, y), kare);
  }
}

/// Ustanın henüz düzeltilmemiş çizgileri.
void kalemCiz(Canvas c, Iterable<Cizgi> cizgiler) {
  final kalem = Paint()
    ..color = mavi
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  for (final z in cizgiler) {
    c.drawPath(Path()..addPolygon([for (final p in z) Offset(p.x, p.y)], false), kalem);
  }
}

/// Çizgi üstüne beyaz kutu içinde ölçü yazar.
void olcuYaz(Canvas c, String yazi, Offset yer, {double aci = 0}) {
  final tp = TextPainter(text: TextSpan(text: yazi, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))), textDirection: TextDirection.ltr)..layout();
  c.save();
  c.translate(yer.dx, yer.dy);
  c.rotate(aci);
  final kutu = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: tp.width + 10, height: tp.height + 2), const Radius.circular(6));
  c.drawRRect(kutu, Paint()..color = Colors.white);
  c.drawRRect(kutu, Paint()..color = cizgi..style = PaintingStyle.stroke);
  tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
  c.restore();
  tp.dispose();
}

const dikYazi = -pi / 2;

/// Kaydın yerini mm olarak sorar; [sil] / [parcaSil] de dönebilir.
class KayitPenceresi extends StatefulWidget {
  const KayitPenceresi({super.key, required this.baslik, required this.dikey, required this.mm, required this.alt, required this.ust, this.parcali = false});
  static const sil = -1, parcaSil = -2;
  final String baslik;
  final bool dikey, parcali;
  final int mm, alt, ust;

  @override
  State<KayitPenceresi> createState() => _KayitPenceresiState();
}

class _KayitPenceresiState extends State<KayitPenceresi> {
  late final _c = TextEditingController(text: '${widget.mm}');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = int.tryParse(_c.text);
    final gecerli = v != null && v >= widget.alt && v <= widget.ust;
    return AlertDialog(
      title: Text(widget.baslik),
      content: TextField(
        key: const Key('kayit_mm'),
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: widget.dikey ? 'Soldan (mm)' : 'Üstten (mm)', errorText: gecerli ? null : '${widget.alt}–${widget.ust} mm olmalı'),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(key: const Key('kayit_sil'), onPressed: () => Navigator.pop(context, KayitPenceresi.sil), child: const Text('Kaydı sil')),
        if (widget.parcali) TextButton(key: const Key('parca_sil'), onPressed: () => Navigator.pop(context, KayitPenceresi.parcaSil), child: const Text('Bu parçayı sil')),
        FilledButton(key: const Key('kayit_tamam'), onPressed: gecerli ? () => Navigator.pop(context, v) : null, child: const Text('Tamam')),
      ],
    );
  }
}
