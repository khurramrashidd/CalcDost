// Graphs: up to four curves; drag to move, pinch to zoom, tap to trace.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../engine/calc.dart';
import '../engine/tools.dart';
import '../kit/brand.dart';
import '../kit/share_kit.dart';
import '../kit/store.dart';
import '../kit/widgets.dart';

typedef Curve1 = double Function(double);

List<Color> graphColours(bool dark) => dark
    ? const <Color>[
        Color(0xFFFFC233),
        Color(0xFF8DBBF2),
        Color(0xFF2ED3B7),
        Color(0xFFFF9B8A),
      ]
    : const <Color>[
        kNavy,
        Color(0xFFC2410C),
        Color(0xFF0F766E),
        Color(0xFF7E22CE),
      ];

class GraphScreen extends StatefulWidget {
  const GraphScreen({super.key});
  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  final List<TextEditingController> _c = <TextEditingController>[];
  double _cx = 0, _cy = 0, _span = 20; // span = x units across the plot
  double _span0 = 20;
  double? _trace;

  @override
  void initState() {
    super.initState();
    final dynamic s = Store.json('graph', <String>['x^2 - 4', '2x + 1']);
    for (final dynamic f in s is List && s.isNotEmpty ? s : <String>['x^2']) {
      _c.add(TextEditingController(text: '$f'));
    }
  }

  @override
  void dispose() {
    for (final TextEditingController c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  List<(String, Curve1?, String?)> get _curves => <(String, Curve1?, String?)>[
    for (final TextEditingController c in _c) _compile(c.text),
  ];
  (String, Curve1?, String?) _compile(String t) {
    final String s = t
        .trim()
        .replaceFirst(RegExp(r'^(y|f\(x\))\s*='), '')
        .trim();
    if (s.isEmpty) return (s, null, null);
    try {
      return (s, compile(s), null);
    } on CalcError catch (e) {
      return (s, null, e.message);
    }
  }

  void _save() => Store.putJson('graph', <String>[
    for (final TextEditingController c in _c) c.text,
  ]);

  void _zoom(double k) => setState(() => _span = (_span * k).clamp(1e-4, 1e7));

  @override
  Widget build(BuildContext context) {
    final Brand b = Brand.of(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final List<Color> col = graphColours(dark);
    final List<(String, Curve1?, String?)> cs = _curves;
    final List<Curve1?> fs = <Curve1?>[for (final (_, Curve1? f, _) in cs) f];
    final List<ShareRow> facts = <ShareRow>[];
    for (final (String s, Curve1? f, _) in cs) {
      if (f == null) continue;
      final List<double> r = findRoots(f, _cx - _span / 2, _cx + _span / 2);
      facts.add(
        ShareRow(
          'y = $s',
          r.isEmpty
              ? 'no zero in view'
              : 'zero at x = ${r.map((double x) => formatNum(x, digits: 5)).join(', ')}',
        ),
      );
    }
    final List<Curve1> two = fs.whereType<Curve1>().take(2).toList();
    if (two.length == 2) {
      final List<double> r = findRoots(
        (double x) => two[0](x) - two[1](x),
        _cx - _span / 2,
        _cx + _span / 2,
      );
      if (r.isNotEmpty) {
        facts.add(
          ShareRow(
            'First two cross at',
            r
                .map(
                  (double x) =>
                      '(${formatNum(x, digits: 5)}, ${formatNum(two[0](x), digits: 5)})',
                )
                .join(' '),
          ),
        );
      }
    }
    CustomPaint plot(bool d, {double? trace}) => CustomPaint(
      painter: GraphPainter(
        fs: fs,
        cx: _cx,
        cy: _cy,
        span: _span,
        colours: graphColours(d),
        dark: d,
        trace: trace,
      ),
      size: Size.infinite,
    );
    return ToolPage(
      title: 'Graphs',
      scroll: false,
      onShare: facts.isEmpty
          ? null
          : () => showShare(
              context,
              ShareDoc(
                'Graph',
                facts,
                picture: SizedBox(
                  height: 300,
                  child: ClipRect(child: plot(false)),
                ),
              ),
            ),
      child: Column(
        children: <Widget>[
          Expanded(
            flex: 3,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final double k = _span / box.maxWidth;
                return Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: GestureDetector(
                        key: const Key('graph'),
                        onScaleStart: (_) => _span0 = _span,
                        onScaleUpdate: (ScaleUpdateDetails d) => setState(() {
                          if (d.pointerCount > 1) {
                            _span = (_span0 / d.scale).clamp(1e-4, 1e7);
                          }
                          _cx -= d.focalPointDelta.dx * k;
                          _cy += d.focalPointDelta.dy * k;
                        }),
                        onTapUp: (TapUpDetails d) => setState(
                          () => _trace =
                              _cx + (d.localPosition.dx - box.maxWidth / 2) * k,
                        ),
                        child: ClipRect(
                          child: ColoredBox(
                            color: b.card,
                            child: plot(dark, trace: _trace),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Material(
                        color: b.soft,
                        borderRadius: BorderRadius.circular(8),
                        child: Column(
                          children: <Widget>[
                            IconButton(
                              tooltip: 'Zoom in',
                              onPressed: () => _zoom(.6),
                              icon: const Icon(Icons.add),
                            ),
                            IconButton(
                              tooltip: 'Zoom out',
                              onPressed: () => _zoom(1 / .6),
                              icon: const Icon(Icons.remove),
                            ),
                            IconButton(
                              tooltip: 'Reset view',
                              onPressed: () => setState(() {
                                _cx = _cy = 0;
                                _span = 20;
                                _trace = null;
                              }),
                              icon: const Icon(
                                Icons.center_focus_strong_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_trace != null)
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: b.soft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'x = ${formatNum(_trace!, digits: 4)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              for (int i = 0; i < fs.length; i++)
                                if (fs[i] != null)
                                  Text(
                                    'y = ${_show(fs[i]!(_trace!))}',
                                    style: TextStyle(
                                      color: col[i],
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Expanded(
            flex: 2,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: <Widget>[
                for (int i = 0; i < _c.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      key: ValueKey<String>('fx-$i'),
                      controller: _c[i],
                      autocorrect: false,
                      enableSuggestions: false,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                      onChanged: (_) {
                        _save();
                        setState(() {});
                      },
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.circle, size: 14, color: col[i]),
                        prefixText: 'y = ',
                        errorText: cs[i].$3,
                        suffixIcon: _c.length == 1
                            ? null
                            : IconButton(
                                tooltip: 'Remove',
                                icon: const Icon(Icons.close, size: 20),
                                onPressed: () {
                                  setState(() => _c.removeAt(i));
                                  _save();
                                },
                              ),
                      ),
                    ),
                  ),
                if (_c.length < 4)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => _c.add(TextEditingController())),
                      icon: const Icon(Icons.add),
                      label: const Text('Add a curve'),
                    ),
                  ),
                for (final ShareRow r in facts) KeyValue(r.label, r.value),
                Text(
                  'Drag to move, pinch to zoom, tap the graph to read values. Angles are in radians.',
                  style: TextStyle(fontSize: 13, color: b.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _show(double v) =>
      v.isFinite ? formatNum(v, digits: 5) : 'not defined';
}

class GraphPainter extends CustomPainter {
  final List<Curve1?> fs;
  final double cx, cy, span;
  final List<Color> colours;
  final bool dark;
  final double? trace;
  const GraphPainter({
    required this.fs,
    required this.cx,
    required this.cy,
    required this.span,
    required this.colours,
    required this.dark,
    this.trace,
  });

  @override
  void paint(Canvas canvas, Size s) {
    final double k = s.width / span; // pixels per unit
    double px(double x) => s.width / 2 + (x - cx) * k;
    double py(double y) => s.height / 2 - (y - cy) * k;
    final Color ink = dark ? const Color(0xFFE8F0FA) : kInk;
    // Grid step 1, 2 or 5 times a power of ten, about 60 px apart.
    final double raw = 62 / k;
    final double p10 = math
        .pow(10, (math.log(raw) / math.ln10).floor())
        .toDouble();
    final double step =
        p10 *
        (raw / p10 < 2
            ? 2
            : raw / p10 < 5
            ? 5
            : 10);
    final Paint grid = Paint()..color = ink.withValues(alpha: .1);
    final Paint axis = Paint()
      ..color = ink.withValues(alpha: .55)
      ..strokeWidth = 1.4;
    void label(String t, Offset o) {
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: 'Figtree',
            fontSize: 11,
            color: ink.withValues(alpha: .7),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          o.dx.clamp(2, s.width - tp.width - 2),
          o.dy.clamp(2, s.height - tp.height - 2),
        ),
      );
      tp.dispose();
    }

    final double x0 = cx - span / 2, y0 = cy - s.height / 2 / k;
    for (int i = (x0 / step).floor(); i * step < x0 + span; i++) {
      final double x = px(i * step);
      canvas.drawLine(Offset(x, 0), Offset(x, s.height), i == 0 ? axis : grid);
      if (i != 0) {
        label(formatNum(i * step, digits: 6), Offset(x + 3, py(0) + 3));
      }
    }
    for (int i = (y0 / step).floor(); i * step < y0 + s.height / k; i++) {
      final double y = py(i * step);
      canvas.drawLine(Offset(0, y), Offset(s.width, y), i == 0 ? axis : grid);
      if (i != 0) {
        label(formatNum(i * step, digits: 6), Offset(px(0) + 4, y + 2));
      }
    }
    for (int i = 0; i < fs.length; i++) {
      final Curve1? f = fs[i];
      if (f == null) continue;
      final Path path = Path();
      bool pen = false;
      double last = 0;
      for (double sx = 0; sx <= s.width; sx += .75) {
        final double y = f(cx + (sx - s.width / 2) / k);
        if (!y.isFinite) {
          pen = false;
          continue;
        }
        final double sy = py(y).clamp(-4 * s.height, 5 * s.height);
        // Lift the pen across breaks such as tan(x) or 1/x.
        if (pen && (sy - last).abs() > s.height * 1.5) pen = false;
        pen ? path.lineTo(sx, sy) : path.moveTo(sx, sy);
        pen = true;
        last = sy;
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeJoin = StrokeJoin.round
          ..color = colours[i],
      );
      if (trace != null) {
        final double y = f(trace!);
        if (y.isFinite) {
          canvas.drawCircle(
            Offset(px(trace!), py(y)),
            5.5,
            Paint()..color = colours[i],
          );
        }
      }
    }
    if (trace != null) {
      canvas.drawLine(
        Offset(px(trace!), 0),
        Offset(px(trace!), s.height),
        Paint()..color = ink.withValues(alpha: .35),
      );
    }
  }

  @override
  bool shouldRepaint(GraphPainter o) => true;
}
