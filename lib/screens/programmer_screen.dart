import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/tools.dart';
import '../kit/brand.dart';
import '../kit/share_kit.dart';
import '../kit/store.dart';
import '../kit/widgets.dart';

BigInt? parseBase(String s, int base) =>
    BigInt.tryParse(s.replaceAll(RegExp(r'[\s,_]'), ''), radix: base);

class BasesScreen extends StatefulWidget {
  const BasesScreen({super.key});
  @override
  State<BasesScreen> createState() => _BasesScreenState();
}

class _BasesScreenState extends State<BasesScreen> {
  static const Map<int, String> _names = <int, String>{
    10: 'Decimal', 2: 'Binary', 8: 'Octal', 16: 'Hexadecimal', //
  };
  late final Map<int, TextEditingController> _c = <int, TextEditingController>{
    for (final int b in _names.keys) b: TextEditingController(),
  };
  int? _bad;
  int _bits = 32;
  BigInt _v = BigInt.from(2026);

  @override
  void initState() {
    super.initState();
    _fill(null);
  }

  @override
  void dispose() {
    for (final TextEditingController c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _show(int base) {
    final BigInt v = base == 10 || !_v.isNegative ? _v : wrapBits(_v, _bits);
    final String s = v.toRadixString(base).toUpperCase();
    return base == 2 || base == 16 ? groupEvery(s, 4) : s;
  }

  void _fill(int? except) {
    for (final int b in _names.keys) {
      if (b != except) _c[b]!.text = _show(b);
    }
  }

  @override
  Widget build(BuildContext context) => ToolPage(
    title: 'Number bases',
    onShare: _bad != null
        ? null
        : () => showShare(
            context,
            ShareDoc('Number bases', <ShareRow>[
              for (final MapEntry<int, String> e in _names.entries)
                ShareRow(e.value, _show(e.key)),
            ]),
          ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Type in any box. The others follow.',
          style: TextStyle(fontSize: 15, color: Brand.of(context).muted),
        ),
        const SizedBox(height: 14),
        for (final MapEntry<int, String> e in _names.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: TextField(
              key: ValueKey<String>('base-${e.key}'),
              controller: _c[e.key],
              autocorrect: false,
              enableSuggestions: false,
              minLines: 1,
              maxLines: 4,
              keyboardType: e.key == 16
                  ? TextInputType.text
                  : const TextInputType.numberWithOptions(signed: true),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                fontFeatures: kTabular,
              ),
              decoration: InputDecoration(
                labelText: e.value,
                errorText: _bad == e.key
                    ? 'Not a ${e.value.toLowerCase()} number'
                    : null,
                suffixIcon: IconButton(
                  tooltip: 'Copy',
                  icon: const Icon(Icons.copy_rounded, size: 20),
                  onPressed: () {
                    tick();
                    Clipboard.setData(
                      ClipboardData(text: _c[e.key]!.text.replaceAll(' ', '')),
                    );
                    toast(context, 'Copied');
                  },
                ),
              ),
              onChanged: (String s) => setState(() {
                final BigInt? v = s.trim().isEmpty
                    ? BigInt.zero
                    : parseBase(s, e.key);
                _bad = v == null ? e.key : null;
                if (v != null) {
                  _v = v;
                  _fill(e.key);
                }
              }),
            ),
          ),
        const SectionTitle('Size for negative numbers'),
        Pick<int>(
          value: _bits,
          options: const <int, String>{
            8: '8-bit',
            16: '16-bit',
            32: '32-bit',
            64: '64-bit',
          },
          onChanged: (int b) => setState(() {
            _bits = b;
            _fill(null);
          }),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            children: <Widget>[
              KeyValue('Bits needed', '${_v.bitLength}'),
              KeyValue(
                'Bits set to 1',
                '${wrapBits(_v, _v.isNegative ? _bits : _v.bitLength + 1).toRadixString(2).split('').where((String c) => c == '1').length}',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class BitwiseScreen extends StatefulWidget {
  const BitwiseScreen({super.key});
  @override
  State<BitwiseScreen> createState() => _BitwiseScreenState();
}

class _BitwiseScreenState extends State<BitwiseScreen> {
  final TextEditingController _a = TextEditingController(text: '12');
  final TextEditingController _b = TextEditingController(text: '10');
  int _bits = 8;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  BigInt? _read(TextEditingController c) {
    final String s = c.text.trim().toLowerCase();
    if (s.startsWith('0x')) return parseBase(s.substring(2), 16);
    if (s.startsWith('0b')) return parseBase(s.substring(2), 2);
    return parseBase(s, 10);
  }

  @override
  Widget build(BuildContext context) {
    final BigInt? a = _read(_a), b = _read(_b);
    final List<(String, BigInt)> rows = <(String, BigInt)>[
      if (a != null && b != null) ...<(String, BigInt)>[
        ('A', a),
        ('B', b),
        ('A AND B', a & b),
        ('A OR B', a | b),
        ('A XOR B', a ^ b), //
        ('NOT A', ~a),
        if (b >= BigInt.zero && b < BigInt.from(_bits)) ...<(String, BigInt)>[
          ('A << B', a << b.toInt()), ('A >> B', a >> b.toInt()), //
        ],
      ],
    ];
    String bin(BigInt v) =>
        groupEvery(wrapBits(v, _bits).toRadixString(2).padLeft(_bits, '0'), 4);
    return ToolPage(
      title: 'Bitwise',
      onShare: rows.isEmpty
          ? null
          : () => showShare(
              context,
              ShareDoc('Bitwise, $_bits-bit', <ShareRow>[
                for (final (String n, BigInt v) in rows)
                  ShareRow(n, '${v.toSigned(_bits)}', steps: <String>[bin(v)]),
              ]),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final (TextEditingController c, String l)
              in <(TextEditingController, String)>[(_a, 'A'), (_b, 'B')])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: c,
                autocorrect: false,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  labelText: l,
                  helperText: l == 'A'
                      ? 'Use 0x for hex or 0b for binary'
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          Pick<int>(
            value: _bits,
            options: const <int, String>{
              8: '8-bit',
              16: '16-bit',
              32: '32-bit',
              64: '64-bit',
            },
            onChanged: (int v) => setState(() => _bits = v),
          ),
          const SizedBox(height: 16),
          if (rows.isEmpty)
            const Text('Type two whole numbers')
          else
            for (final (String n, BigInt v) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              n,
                              style: const TextStyle(fontSize: 15.5),
                            ),
                          ),
                          Text(
                            '${v.toSigned(_bits)}',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              fontFeatures: kTabular,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        bin(v),
                        style: TextStyle(
                          fontSize: 14,
                          color: Brand.of(context).muted,
                          fontFeatures: kTabular,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
