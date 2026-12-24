// Timed maths drills with best scores.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../engine/calc.dart';
import '../kit/brand.dart';
import '../kit/share_kit.dart';
import '../kit/store.dart';
import '../kit/widgets.dart';

class Question {
  final String text;
  final int answer;
  const Question(this.text, this.answer);
}

Question makeQuestion(String kind, int level, math.Random r) {
  int n(int lo, int hi) => lo + r.nextInt(hi - lo + 1);
  final int top = <int>[20, 100, 999][level];
  final int tab = <int>[10, 20, 40][level];
  switch (kind) {
    case 'add':
      final int a = n(2, top), b = n(2, top);
      if (r.nextBool()) return Question('$a + $b', a + b);
      return Question('${math.max(a, b)} - ${math.min(a, b)}', (a - b).abs());
    case 'mul':
      final int a = n(2, tab), b = n(2, level == 2 ? 20 : 10);
      if (r.nextBool()) return Question('$a × $b', a * b);
      return Question('${a * b} ÷ $b', a);
    case 'sq':
      final int a = n(2, <int>[12, 25, 50][level]);
      if (r.nextBool()) return Question('$a²', a * a);
      return Question('Square root of ${a * a}', a);
    case 'pct':
      final int p = <List<int>>[
        <int>[10, 20, 25, 50],
        <int>[5, 10, 15, 20, 30, 40, 60, 75],
        <int>[4, 8, 12, 18, 28, 35, 45], //
      ][level][r.nextInt(<int>[4, 8, 7][level])];
      final int g = p.gcd(100), unit = 100 ~/ g;
      final int b = unit * n(1, math.max(2, (level + 1) * 200 ~/ unit));
      return Question('$p% of $b', p * b ~/ 100);
    default:
      return makeQuestion(
        <String>['add', 'mul', 'sq', 'pct'][r.nextInt(4)],
        level,
        r,
      );
  }
}

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  static const Map<String, String> _kinds = <String, String>{
    'add': 'Add and subtract',
    'mul': 'Tables and division',
    'sq': 'Squares and roots',
    'pct': 'Percentages',
    'mix': 'A mix of everything',
  };
  final math.Random _rnd = math.Random();
  String _kind = 'mul';
  int _level = 0, _secs = 60;
  Timer? _t;
  DateTime? _end;
  Question? _q;
  String _typed = '';
  int _right = 0;
  final List<(Question, String)> _wrong = <(Question, String)>[];
  bool _done = false;

  String get _key => 'best.$_kind.$_level.$_secs';

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _right = 0;
      _wrong.clear();
      _typed = '';
      _done = false;
      _q = makeQuestion(_kind, _level, _rnd);
      _end = DateTime.now().add(Duration(seconds: _secs));
    });
    _t?.cancel();
    _t = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (DateTime.now().isAfter(_end!)) {
        _t!.cancel();
        if (_right > (Store.integer(_key) ?? 0)) Store.put(_key, _right);
        setState(() {
          _done = true;
          _q = null;
        });
      } else {
        setState(() {});
      }
    });
  }

  void _press(String k) {
    tick();
    if (k == 'del') {
      if (_typed.isNotEmpty) {
        setState(() => _typed = _typed.substring(0, _typed.length - 1));
      }
      return;
    }
    if (k == 'skip') {
      _next(false);
      return;
    }
    if (_typed.length > 6) return;
    setState(() => _typed += k);
    if (_typed == '${_q!.answer}') {
      _next(true);
    } else if (_typed.length >= '${_q!.answer}'.length) {
      _next(false);
    }
  }

  void _next(bool ok) => setState(() {
    if (ok) {
      _right++;
    } else {
      _wrong.add((_q!, _typed));
    }
    _typed = '';
    _q = makeQuestion(_kind, _level, _rnd);
  });

  @override
  Widget build(BuildContext context) => ToolPage(
    title: 'Practice',
    scroll: _q == null,
    child: _q != null ? _play(context) : _setup(context),
  );

  Widget _setup(BuildContext context) {
    final int best = Store.integer(_key) ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_done) ...<Widget>[
          Text(
            '$_right correct',
            style: const TextStyle(
              fontSize: 38,
              height: 1.1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _right == 0
                ? 'Have another go, or pick an easier level.'
                : _right >= best
                ? 'That is your best score for this drill.'
                : 'Your best is $best.',
            style: TextStyle(fontSize: 16, color: Brand.of(context).muted),
          ),
          if (_wrong.isNotEmpty) ...<Widget>[
            const SectionTitle('To learn'),
            Panel(
              child: Column(
                children: <Widget>[
                  for (final (Question q, String t) in _wrong.take(12))
                    KeyValue(
                      t.isEmpty
                          ? '${q.text} (skipped)'
                          : '${q.text} (you put $t)',
                      '${q.answer}',
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.share_outlined),
            label: const Text('Share score'),
            onPressed: () => showShare(
              context,
              ShareDoc('Maths practice', <ShareRow>[
                ShareRow(
                  _kinds[_kind]!,
                  <String>['Easy', 'Medium', 'Hard'][_level],
                ),
                ShareRow('Correct in $_secs seconds', '$_right', strong: true),
                ShareRow('Missed', '${_wrong.length}'),
              ]),
            ),
          ),
          const Divider(height: 36),
        ],
        DropdownButtonFormField<String>(
          initialValue: _kind,
          decoration: const InputDecoration(labelText: 'Practise'),
          items: <DropdownMenuItem<String>>[
            for (final MapEntry<String, String> k in _kinds.entries)
              DropdownMenuItem<String>(value: k.key, child: Text(k.value)),
          ],
          onChanged: (String? v) => setState(() => _kind = v!),
        ),
        const SectionTitle('Level'),
        Pick<int>(
          value: _level,
          options: const <int, String>{0: 'Easy', 1: 'Medium', 2: 'Hard'},
          onChanged: (int v) => setState(() => _level = v),
        ),
        const SectionTitle('Time'),
        Pick<int>(
          value: _secs,
          options: const <int, String>{
            30: '30 seconds',
            60: '1 minute',
            180: '3 minutes',
          },
          onChanged: (int v) => setState(() => _secs = v),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('practice-start'),
          onPressed: _start,
          child: Text(_done ? 'Go again' : 'Start'),
        ),
        const SizedBox(height: 12),
        if (best > 0 && !_done)
          Text('Your best: ${formatNum(best.toDouble())}'),
      ],
    );
  }

  Widget _play(BuildContext context) {
    final Brand b = Brand.of(context);
    final double left =
        _end!.difference(DateTime.now()).inMilliseconds / (_secs * 1000);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: <Widget>[
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: CustomPaint(
                painter: OpenRing(
                  value: left.clamp(0, 1),
                  width: 9,
                  track: b.line,
                  color: Theme.of(context).colorScheme.primary,
                  node: b.accent,
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(44),
                    child: FittedBox(
                      child: Column(
                        children: <Widget>[
                          Text(
                            _q!.text,
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _typed.isEmpty ? '?' : _typed,
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: _typed.isEmpty ? b.muted : b.accentText,
                            ),
                          ),
                          Text(
                            '$_right correct',
                            style: TextStyle(fontSize: 15, color: b.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          for (final List<String> r in const <List<String>>[
            <String>['1', '2', '3'],
            <String>['4', '5', '6'],
            <String>['7', '8', '9'],
            <String>['skip', '0', 'del'], //
          ])
            Row(
              children: <Widget>[
                for (final String k in r)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: OutlinedButton(
                        key: ValueKey<String>('p-$k'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 54),
                        ),
                        onPressed: () => _press(k),
                        child: k == 'del'
                            ? const Icon(
                                Icons.backspace_outlined,
                                semanticLabel: 'Delete',
                              )
                            : Text(
                                k == 'skip' ? 'Skip' : k,
                                style: TextStyle(
                                  fontSize: k == 'skip' ? 16 : 23,
                                ),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
