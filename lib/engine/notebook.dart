// A notebook is a list of lines. Each line sees the results above it.
import 'calc.dart';

class LineResult {
  final String text;
  final Quantity? value;
  final String? error; // shown quietly under the line
  final String? name;
  final Node? node;
  final List<int> uses; // indexes of earlier lines this one depends on
  final bool heading;
  const LineResult(
    this.text, {
    this.value,
    this.error,
    this.name,
    this.node,
    this.uses = const <int>[],
    this.heading = false,
  });
  String get answer => value?.toString() ?? '';
}

final RegExp _lineRef = RegExp(r'^line(\d+)$', caseSensitive: false);
const Set<String> _above = <String>{'sum', 'total', 'avg', 'average'};
const Set<String> _prev = <String>{'ans', 'prev'};

/// Works out every line from top to bottom.
List<LineResult> compute(List<String> lines) {
  final List<LineResult> out = <LineResult>[];
  final Map<String, int> names = <String, int>{};

  for (int i = 0; i < lines.length; i++) {
    final String raw = lines[i];
    String s = raw.trim();
    if (s.isEmpty) {
      out.add(LineResult(raw));
      continue;
    }
    if (s.startsWith('#')) {
      out.add(LineResult(raw, heading: true));
      continue;
    }
    if (s.startsWith('//')) {
      out.add(LineResult(raw));
      continue;
    }
    // "Lunch: 450" -> label, then the calculation.
    final int colon = s.indexOf(':');
    if (colon > 0 && RegExp('[A-Za-z]').hasMatch(s.substring(0, colon))) {
      s = s.substring(colon + 1).trim();
      if (s.isEmpty) {
        out.add(LineResult(raw, heading: true));
        continue;
      }
    }

    // Lines that "sum" and "avg" look at: everything up to a blank line,
    // heading, or an earlier total.
    final List<int> block = <int>[];
    for (int j = i - 1; j >= 0; j--) {
      final LineResult r = out[j];
      if (r.text.trim().isEmpty || r.heading) break;
      if (r.node is VarNode &&
          _above.contains((r.node! as VarNode).name.toLowerCase())) {
        break;
      }
      if (r.value != null) block.insert(0, j);
    }
    int? prev;
    for (int j = i - 1; j >= 0 && prev == null; j--) {
      if (out[j].value != null) prev = j;
    }

    bool known(String n) {
      final String k = n.toLowerCase();
      if (names.containsKey(k)) return true;
      if (_above.contains(k)) return block.isNotEmpty;
      if (_prev.contains(k)) return prev != null;
      final Match? m = _lineRef.firstMatch(k);
      if (m != null) {
        final int l = int.parse(m[1]!) - 1;
        return l >= 0 && l < i && out[l].value != null;
      }
      return false;
    }

    final Set<int> uses = <int>{};
    Quantity? look(String n) {
      final String k = n.toLowerCase();
      final int? at = names[k];
      if (at != null) {
        uses.add(at);
        return out[at].value;
      }
      if (_prev.contains(k) && prev != null) {
        uses.add(prev);
        return out[prev].value;
      }
      if (_above.contains(k) && block.isNotEmpty) {
        uses.addAll(block);
        final Quantity first = out[block.first].value!;
        double t = 0;
        for (final int j in block) {
          final Quantity q = out[j].value!;
          if (q.d != first.d) {
            throw const CalcError('The lines above use different units');
          }
          t += q.v;
        }
        if (k.startsWith('av')) t /= block.length;
        return Quantity(t, first.d, first.show);
      }
      final Match? m = _lineRef.firstMatch(k);
      if (m != null) {
        final int l = int.parse(m[1]!) - 1;
        if (l >= 0 && l < i) {
          uses.add(l);
          return out[l].value;
        }
      }
      return null;
    }

    try {
      final Parsed p = parseLine(s, known: known);
      final Quantity q = evalNode(p.node, look);
      out.add(
        LineResult(
          raw,
          value: q,
          name: p.name,
          node: p.node,
          uses: uses.toList()..sort(),
        ),
      );
      if (p.name != null) names[p.name!.toLowerCase()] = i;
    } on CalcError catch (e) {
      // Plain words are just a note, not a mistake.
      final bool note = !RegExp(r'[0-9=+*/×÷^%()]').hasMatch(s);
      out.add(LineResult(raw, error: note ? null : e.message));
    }
  }
  return out;
}

/// Working for one line, reading values from the lines above it.
List<String> stepsFor(List<LineResult> all, int i) {
  final LineResult r = all[i];
  if (r.node == null || r.node is NumNode) return const <String>[];
  // Recompute lookups against the finished results.
  final List<String> texts = <String>[for (int j = 0; j <= i; j++) all[j].text];
  final Map<String, Quantity> env = <String, Quantity>{};
  Quantity? prev;
  for (int j = 0; j < i; j++) {
    if (all[j].value == null) continue;
    if (all[j].name != null) env[all[j].name!.toLowerCase()] = all[j].value!;
    env['line${j + 1}'] = all[j].value!;
    prev = all[j].value;
  }
  if (prev != null) env['ans'] = env['prev'] = prev;
  for (final String w in _above) {
    try {
      texts[i] = w;
      final Quantity? q = compute(texts).last.value;
      if (q != null) env[w] = q;
    } catch (_) {}
  }
  try {
    final List<String> s = workingSteps(
      r.node!,
      (String n) => env[n.toLowerCase()],
    );
    return s.length <= 1 ? const <String>[] : s;
  } on CalcError {
    return const <String>[];
  }
}

class Notebook {
  String id, title, folder;
  List<String> lines;
  DateTime edited;
  Notebook({
    required this.id,
    required this.title,
    required this.lines,
    required this.edited,
    this.folder = '',
  });

  Map<String, Object> toJson() => <String, Object>{
    'id': id, 'title': title, 'folder': folder, 'lines': lines, //
    'at': edited.millisecondsSinceEpoch,
  };
  static Notebook? from(dynamic j) {
    if (j is! Map) return null;
    try {
      return Notebook(
        id: j['id'] as String,
        title: j['title'] as String,
        folder: j['folder'] as String? ?? '',
        lines: (j['lines'] as List<dynamic>).cast<String>().toList(),
        edited: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
      );
    } catch (_) {
      return null;
    }
  }
}

const Map<String, List<String>> kTemplates = <String, List<String>>{
  'Monthly budget': <String>[
    '# Income', 'salary = 45000', '', '# Spending', 'rent = 12000', //
    'food = 6500', 'travel = 2200', 'phone = 399', 'spent = sum', '',
    '# Left to save', 'left = salary - spent', 'left / salary * 100',
  ],
  'Trip split': <String>[
    'people = 4', '', '# Shared costs', 'hotel = 9600', 'cab = 3400', //
    'food = 5200', 'cost = sum', '', '# Each person pays', 'cost / people',
  ],
  'Shop bill with GST': <String>[
    '# Items', 'Notebook: 5 * 60', 'Pen: 10 * 12', 'Bag: 1 * 850', //
    'bill = sum', '', 'discounted = bill - 10%', 'final = discounted + 18%',
  ],
  'Lab record': <String>[
    '# Readings', 'mass = 250 g', 'volume = 200 ml', '', '# Density', //
    'mass / volume',
  ],
  'Marks and percentage': <String>[
    '# Marks', 'Maths: 86', 'Physics: 78', 'Chemistry: 81', 'got = sum', '', //
    'out = 300', 'got / out * 100',
  ],
};
