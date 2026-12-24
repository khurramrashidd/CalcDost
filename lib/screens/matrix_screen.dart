// Matrices, and simultaneous equations (which are matrices underneath).
import 'package:flutter/material.dart';

import '../engine/calc.dart';
import '../engine/tools.dart';
import '../kit/brand.dart';
import '../kit/form_tool.dart';
import '../kit/share_kit.dart';
import '../kit/widgets.dart';

class _Grid {
  final List<List<TextEditingController>> c =
      List<List<TextEditingController>>.generate(
        5,
        (_) => List<TextEditingController>.generate(
          5,
          (_) => TextEditingController(),
        ),
      );
  void fill(List<List<num>> v) {
    for (int i = 0; i < v.length; i++) {
      for (int j = 0; j < v[i].length; j++) {
        c[i][j].text = '${v[i][j]}';
      }
    }
  }

  /// Boxes accept fractions and sums such as 1/3. Empty means 0.
  Matrix read(int rows, int cols) => <List<double>>[
    for (int i = 0; i < rows; i++)
      <double>[
        for (int j = 0; j < cols; j++)
          c[i][j].text.trim().isEmpty ? 0 : evaluate(c[i][j].text),
      ],
  ];
  void dispose() {
    for (final List<TextEditingController> r in c) {
      for (final TextEditingController x in r) {
        x.dispose();
      }
    }
  }
}

Widget _cell(TextEditingController c, VoidCallback f, Key key) => TextField(
  key: key,
  controller: c,
  textAlign: TextAlign.center,
  autocorrect: false,
  keyboardType: TextInputType.datetime, // digits plus - and /
  onChanged: (_) => f(),
  style: const TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    fontFeatures: kTabular,
  ),
  decoration: const InputDecoration(
    isDense: true,
    contentPadding: EdgeInsets.symmetric(vertical: 13),
    hintText: '0',
  ),
);

String matText(Matrix m) => m
    .map(
      (List<double> r) =>
          r.map((double x) => formatNum(x, digits: 6)).join('   '),
    )
    .join('\n');

class MatrixView extends StatelessWidget {
  final Matrix m;
  const MatrixView(this.m, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: Border.symmetric(
        vertical: BorderSide(width: 2.4, color: Brand.of(context).accentText),
      ),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        children: <TableRow>[
          for (final List<double> r in m)
            TableRow(
              children: <Widget>[
                for (final double x in r)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    child: Text(
                      formatNum(x, digits: 6),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFeatures: kTabular,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    ),
  );
}

class MatrixScreen extends StatefulWidget {
  const MatrixScreen({super.key});
  @override
  State<MatrixScreen> createState() => _MatrixScreenState();
}

class _MatrixScreenState extends State<MatrixScreen> {
  final _Grid _a = _Grid()
    ..fill(<List<num>>[
      <num>[2, 1],
      <num>[5, 3],
    ]);
  final _Grid _b = _Grid()
    ..fill(<List<num>>[
      <num>[1, 0],
      <num>[4, 2],
    ]);
  int _ar = 2, _ac = 2, _br = 2, _bc = 2;
  String _op = 'mul';
  static const Map<String, String> _ops = <String, String>{
    'mul': 'A × B',
    'add': 'A + B',
    'sub': 'A - B',
    'det': 'Determinant of A',
    'inv': 'Inverse of A',
    'tr': 'Transpose of A',
    'rank': 'Rank of A',
    'ref': 'Row reduce A',
    'sq': 'A × A',
  };
  bool get _two => _op == 'mul' || _op == 'add' || _op == 'sub';

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  Widget _size(int v, ValueChanged<int> f) => DropdownButton<int>(
    value: v,
    underline: const SizedBox.shrink(),
    items: <DropdownMenuItem<int>>[
      for (int i = 1; i <= 5; i++)
        DropdownMenuItem<int>(value: i, child: Text('$i')),
    ],
    onChanged: (int? x) => setState(() => f(x!)),
  );

  Widget _edit(
    String n,
    _Grid g,
    int r,
    int c,
    ValueChanged<int> fr,
    ValueChanged<int> fc,
  ) => Column(
    children: <Widget>[
      SectionTitle(
        'Matrix $n',
        trailing: Row(
          children: <Widget>[
            _size(r, fr),
            const Text(' rows  '),
            _size(c, fc),
            const Text(' columns'),
          ],
        ),
      ),
      for (int i = 0; i < r; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: <Widget>[
              for (int j = 0; j < c; j++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: _cell(
                      g.c[i][j],
                      () => setState(() {}),
                      ValueKey<String>('$n$i$j'),
                    ),
                  ),
                ),
            ],
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    Matrix? out;
    String? word, err;
    try {
      final Matrix a = _a.read(_ar, _ac);
      switch (_op) {
        case 'mul':
          out = matMul(a, _b.read(_br, _bc));
        case 'add':
          out = matAdd(a, _b.read(_br, _bc));
        case 'sub':
          out = matAdd(a, _b.read(_br, _bc), -1);
        case 'det':
          word = formatNum(determinant(a));
        case 'inv':
          out = inverse(a);
        case 'tr':
          out = transpose(a);
        case 'rank':
          word = '${rowReduce(a).rank}';
        case 'ref':
          out = rowReduce(a).m;
        default:
          out = matMul(a, a);
      }
    } on CalcError catch (e) {
      err = e.message;
    }
    return ToolPage(
      title: 'Matrices',
      onShare: err != null
          ? null
          : () => showShare(
              context,
              ShareDoc('Matrices', <ShareRow>[
                ShareRow('A', matText(_a.read(_ar, _ac))),
                if (_two) ShareRow('B', matText(_b.read(_br, _bc))),
                ShareRow(_ops[_op]!, word ?? matText(out!), strong: true),
              ]),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DropdownButtonFormField<String>(
            key: const Key('mat-op'),
            initialValue: _op,
            decoration: const InputDecoration(labelText: 'Work out'),
            items: <DropdownMenuItem<String>>[
              for (final MapEntry<String, String> o in _ops.entries)
                DropdownMenuItem<String>(value: o.key, child: Text(o.value)),
            ],
            onChanged: (String? v) => setState(() => _op = v!),
          ),
          _edit('A', _a, _ar, _ac, (int v) => _ar = v, (int v) => _ac = v),
          if (_two)
            _edit('B', _b, _br, _bc, (int v) => _br = v, (int v) => _bc = v),
          SectionTitle(_ops[_op]!),
          if (err != null)
            Text(err, style: const TextStyle(fontSize: 16))
          else if (word != null)
            Text(
              word,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
            )
          else
            Align(alignment: Alignment.centerLeft, child: MatrixView(out!)),
        ],
      ),
    );
  }
}

class SystemScreen extends StatefulWidget {
  const SystemScreen({super.key});
  @override
  State<SystemScreen> createState() => _SystemScreenState();
}

class _SystemScreenState extends State<SystemScreen> {
  final _Grid _g = _Grid()
    ..fill(<List<num>>[
      <num>[2, 3, 13],
      <num>[1, -1, -1],
    ]);
  int _n = 2;
  static const List<String> _v = <String>['x', 'y', 'z', 'w'];

  @override
  void dispose() {
    _g.dispose();
    super.dispose();
  }

  void _resize(int n) => setState(() {
    // Totals live in the last column, so move them along.
    for (int i = 0; i < 4; i++) {
      final String t = _g.c[i][_n].text;
      _g.c[i][_n].text = '';
      _g.c[i][n].text = t;
    }
    _n = n;
  });

  String _eq(List<double> r) {
    final StringBuffer s = StringBuffer();
    for (int j = 0; j < _n; j++) {
      if (r[j] == 0) continue;
      final String k = r[j].abs() == 1 ? '' : formatNum(r[j].abs());
      s.write(s.isEmpty ? (r[j] < 0 ? '-' : '') : (r[j] < 0 ? ' - ' : ' + '));
      s.write('$k${_v[j]}');
    }
    return '${s.isEmpty ? '0' : s} = ${formatNum(r[_n])}';
  }

  @override
  Widget build(BuildContext context) {
    List<double>? ans;
    Matrix? m;
    String? err;
    try {
      m = _g.read(_n, _n + 1);
      ans = <double>[
        for (final double x in solveSystem(m))
          (x - x.roundToDouble()).abs() < 1e-10 ? x.roundToDouble() : x,
      ];
    } on CalcError catch (e) {
      err = e.message;
    }
    // Put the answers back in, so they can be checked by hand.
    final List<String> check = <String>[
      if (ans != null)
        for (final List<double> r in m!)
          '${_eq(r)}   check: ${formatNum(<double>[for (int j = 0; j < _n; j++) r[j] * ans[j]].reduce((double a, double b) => a + b), digits: 9)}',
    ];
    return ToolPage(
      title: 'Simultaneous equations',
      onShare: ans == null
          ? null
          : () => showShare(
              context,
              ShareDoc('Simultaneous equations', <ShareRow>[
                for (final List<double> r in m!) ShareRow(_eq(r), ''),
                for (int i = 0; i < _n; i++)
                  ShareRow(_v[i], formatNum(ans![i]), strong: true),
              ]),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Pick<int>(
            value: _n,
            options: const <int, String>{
              2: '2 unknowns',
              3: '3 unknowns',
              4: '4 unknowns',
            },
            onChanged: _resize,
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < _n; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: <Widget>[
                  for (int j = 0; j <= _n; j++) ...<Widget>[
                    if (j == _n)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('=', style: TextStyle(fontSize: 18)),
                      ),
                    Expanded(
                      child: _cell(
                        _g.c[i][j],
                        () => setState(() {}),
                        ValueKey<String>('s$i$j'),
                      ),
                    ),
                    if (j < _n)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Text(
                          _v[j],
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (err != null)
            Text(
              err,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            )
          else ...<Widget>[
            Panel(
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < _n; i++)
                    KeyValue(_v[i], formatNum(ans![i]), strong: true),
                ],
              ),
            ),
            const SectionTitle('Put back in the equations'),
            Steps(check),
          ],
        ],
      ),
    );
  }
}
