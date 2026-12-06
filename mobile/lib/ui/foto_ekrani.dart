import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Ustanın çektiği fotoğrafın üstüne sistem çizimini 4 köşeden oturtur.
/// Kaydedilen görüntü teklif PDF'ine eklenir.
class FotoEkrani extends StatefulWidget {
  const FotoEkrani({super.key, required this.foto, required this.cizim});
  final Uint8List foto, cizim;

  @override
  State<FotoEkrani> createState() => _FotoEkraniState();
}

class _FotoEkraniState extends State<FotoEkrani> {
  final _sinir = GlobalKey();
  List<Offset>? _k; // sol üst, sağ üst, sağ alt, sol alt
  double _opaklik = 0.9;
  Size? _cizimBoyut;
  ui.Image? _temiz;
  bool _once = false;

  @override
  void initState() {
    super.initState();
    _hazirla();
  }

  /// Çizimin beyaz zeminini siler, camı yarı saydam yapar; böylece fotoğrafla kaynaşır.
  Future<void> _hazirla() async {
    final f = await (await ui.instantiateImageCodec(widget.cizim)).getNextFrame();
    final img = f.image;
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bd == null) return;
    final p = bd.buffer.asUint8List();
    for (var i = 0; i < p.length; i += 4) {
      final r = p[i], g = p[i + 1], b = p[i + 2];
      final enAz = [r, g, b].reduce((a, c) => a < c ? a : c);
      if (enAz > 236) {
        p[i + 3] = 0; // zemin
      } else if (b > r + 25 && b > 200) {
        p[i + 3] = 70; // cam: yansıma gibi hafif
      }
    }
    final buf = await ui.ImmutableBuffer.fromUint8List(p);
    final desc = ui.ImageDescriptor.raw(buf, width: img.width, height: img.height, pixelFormat: ui.PixelFormat.rgba8888);
    final yeni = (await (await desc.instantiateCodec()).getNextFrame()).image;
    if (mounted) {
      setState(() {
        _temiz = yeni;
        _cizimBoyut = Size(img.width.toDouble(), img.height.toDouble());
      });
    }
  }

  Future<void> _kaydet() async {
    final b = _sinir.currentContext?.findRenderObject();
    if (b is! RenderRepaintBoundary) return;
    final img = await b.toImage(pixelRatio: 2);
    final d = await img.toByteData(format: ui.ImageByteFormat.png);
    if (!mounted) return;
    Navigator.pop(context, d?.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fotoğrafta göster'), actions: [
        TextButton(key: const Key('foto_kaydet'), onPressed: _kaydet, child: const Text('Kaydet')),
      ]),
      body: Column(children: [
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Mavi noktaları sürükleyerek çizimi pencere/kapı boşluğunun köşelerine oturtun.', style: TextStyle(fontSize: 12)),
        ),
        Expanded(
          child: LayoutBuilder(builder: (context, c) {
            final s = Size(c.maxWidth, c.maxHeight);
            _k ??= [Offset(s.width * .25, s.height * .25), Offset(s.width * .75, s.height * .25), Offset(s.width * .75, s.height * .75), Offset(s.width * .25, s.height * .75)];
            final k = _k!;
            final cb = _cizimBoyut;
            return Stack(children: [
              RepaintBoundary(
                key: _sinir,
                child: SizedBox.fromSize(
                  size: s,
                  child: Stack(children: [
                    Positioned.fill(child: Image.memory(widget.foto, fit: BoxFit.cover)),
                    if (cb != null && _temiz != null && !_once)
                      Positioned(
                        left: 0,
                        top: 0,
                        child: Transform(
                          transform: _homografi(cb, k),
                          child: Opacity(
                            opacity: _opaklik,
                            child: Container(
                              decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(6, 8))]),
                              child: RawImage(image: _temiz, width: cb.width, height: cb.height, fit: BoxFit.fill),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
              if (!_once) IgnorePointer(child: CustomPaint(size: s, painter: _Cerceve(k))),
              for (var i = 0; i < 4; i++)
                if (!_once)
                Positioned(
                  left: k[i].dx - 16,
                  top: k[i].dy - 16,
                  child: GestureDetector(
                    onPanUpdate: (d) => setState(() => k[i] = Offset((k[i].dx + d.delta.dx).clamp(0, s.width), (k[i].dy + d.delta.dy).clamp(0, s.height))),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: const Color(0xAA0284C7), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                    ),
                  ),
                ),
            ]);
          }),
        ),
        Row(children: [
          const SizedBox(width: 12),
          const Text('Saydamlık', style: TextStyle(fontSize: 12)),
          Expanded(child: Slider(value: _opaklik, min: 0.3, max: 1, onChanged: (v) => setState(() => _opaklik = v))),
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: true, label: Text('Önce')), ButtonSegment(value: false, label: Text('Sonra'))],
            selected: {_once},
            onSelectionChanged: (v) => setState(() => _once = v.first),
          ),
          const SizedBox(width: 8),
        ]),
      ]),
    );
  }
}

class _Cerceve extends CustomPainter {
  _Cerceve(this.k);
  final List<Offset> k;
  @override
  void paint(Canvas c, Size s) {
    c.drawPath(Path()..addPolygon(k, true), Paint()..color = const Color(0xCC38BDF8)..style = PaintingStyle.stroke..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_Cerceve o) => true;
}

/// (0,0)-(w,h) dikdörtgenini verilen 4 köşeye taşıyan perspektif matrisi.
Matrix4 _homografi(Size src, List<Offset> q) {
  // Birim kareden dörtgene homografi (Heckbert).
  final x0 = q[0].dx, y0 = q[0].dy, x1 = q[1].dx, y1 = q[1].dy, x2 = q[2].dx, y2 = q[2].dy, x3 = q[3].dx, y3 = q[3].dy;
  final dx1 = x1 - x2, dx2 = x3 - x2, dy1 = y1 - y2, dy2 = y3 - y2;
  final sx = x0 - x1 + x2 - x3, sy = y0 - y1 + y2 - y3;
  final den = dx1 * dy2 - dx2 * dy1;
  final g = den == 0 ? 0.0 : (sx * dy2 - dx2 * sy) / den;
  final h = den == 0 ? 0.0 : (dx1 * sy - sx * dy1) / den;
  final a = x1 - x0 + g * x1, b = x3 - x0 + h * x3, c = x0;
  final d = y1 - y0 + g * y1, e = y3 - y0 + h * y3, f = y0;
  // Kaynak ölçek: (u,v) = (x/w, y/h).
  final w = src.width, hh = src.height;
  return Matrix4(
    a / w, d / w, 0, g / w,
    b / hh, e / hh, 0, h / hh,
    0, 0, 1, 0,
    c, f, 0, 1,
  );
}
