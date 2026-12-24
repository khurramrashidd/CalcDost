// CalcDost expression engine. Pure Dart, no Flutter.
//
// Understands: + - * / ^ ! mod, brackets, implicit multiplication (2pi, 3(4)),
// everyday percent (2500 + 18%, 18% of 2500, 20% off 900), lakh/crore,
// functions, variables, and units (5 km + 300 m, 60 km/h * 2 h, 5 ft to cm).
import 'dart:math' as math;

class CalcError implements Exception {
  final String message;
  const CalcError(this.message);
  @override
  String toString() => message;
}

enum Grouping { indian, international, none }

/// Display choices. The app keeps these in step with its settings.
class CalcFormat {
  int digits;
  Grouping grouping;
  CalcFormat({this.digits = 10, this.grouping = Grouping.indian});
}

final CalcFormat calcFormat = CalcFormat();
bool useDegrees = true;

// ---------------------------------------------------------------- numbers

String _group(String d, Grouping g) {
  if (g == Grouping.none || d.length <= 3) return d;
  final int step = g == Grouping.indian ? 2 : 3;
  final StringBuffer out = StringBuffer();
  final String head = d.substring(0, d.length - 3);
  for (int i = 0; i < head.length; i++) {
    if (i > 0 && (head.length - i) % step == 0) out.write(',');
    out.write(head[i]);
  }
  return '$out,${d.substring(d.length - 3)}';
}

const Map<String, String> _sup = <String, String>{
  '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', //
  '6': '⁶', '7': '⁷', '8': '⁸', '9': '⁹', '-': '⁻',
};
String superscript(int n) => '$n'.split('').map((String c) => _sup[c]!).join();

String formatNum(double v, {int? digits, Grouping? grouping}) {
  final int sig = digits ?? calcFormat.digits;
  if (v.isNaN) return 'undefined';
  if (v.isInfinite) return v > 0 ? '∞' : '-∞';
  if (v == 0) return '0';
  final double a = v.abs();
  if (a >= 1e15 || a < 1e-7) {
    final List<String> p = v
        .toStringAsExponential(math.min(sig, 10) - 1)
        .split('e');
    String m = p[0];
    if (m.contains('.')) m = m.replaceFirst(RegExp(r'\.?0+$'), '');
    return '$m × 10${superscript(int.parse(p[1]))}';
  }
  String s;
  if (v == v.truncateToDouble()) {
    s = v.toStringAsFixed(0); // whole numbers are always shown in full
  } else {
    final int whole = a < 1 ? 0 : a.truncate().toString().length;
    if (a < 1) {
      final int lead = -(math.log(a) / math.ln10).floor() - 1;
      s = v.toStringAsFixed(math.min(20, sig + lead));
    } else {
      s = v.toStringAsFixed((sig - whole).clamp(0, 20));
    }
    if (s.contains('.')) s = s.replaceFirst(RegExp(r'\.?0+$'), '');
  }
  if (s == '-0') return '0';
  final bool neg = s.startsWith('-');
  if (neg) s = s.substring(1);
  final int dot = s.indexOf('.');
  final String i = dot < 0 ? s : s.substring(0, dot);
  final String f = dot < 0 ? '' : s.substring(dot);
  return '${neg ? '-' : ''}${_group(i, grouping ?? calcFormat.grouping)}$f';
}

/// Money: two decimals only when there are paise.
String money(double v) {
  final double r = (v * 100).roundToDouble() / 100;
  final String whole = formatNum(r.abs().truncateToDouble());
  final int paise = ((r.abs() - r.abs().truncateToDouble()) * 100).round();
  return '${r < 0 ? '-' : ''}₹$whole${paise == 0 ? '' : '.${paise.toString().padLeft(2, '0')}'}';
}

// ------------------------------------------------------------------ units

/// Powers of length, mass, time, data.
typedef Dims = (int, int, int, int);
const Dims _none = (0, 0, 0, 0);

class CalcUnit {
  final String label;
  final double k;
  final Dims d;
  const CalcUnit(this.label, this.k, this.d);
}

const Dims _l = (1, 0, 0, 0), _m = (0, 1, 0, 0), _t = (0, 0, 1, 0);
const Dims _d = (0, 0, 0, 1), _v = (3, 0, 0, 0), _sp = (1, 0, -1, 0);
const Dims _a = (2, 0, 0, 0);

final Map<String, CalcUnit> calcUnits = () {
  final Map<String, CalcUnit> m = <String, CalcUnit>{};
  void u(String names, double k, Dims d) {
    final List<String> n = names.split(' ');
    for (final String s in n) {
      m[s] = CalcUnit(n.first, k, d);
    }
  }

  u('mm', .001, _l);
  u('cm', .01, _l);
  u('m metre metres meter meters', 1, _l);
  u('km kms', 1000, _l);
  u('in inch inches', .0254, _l);
  u('ft foot feet', .3048, _l);
  u('yd yard yards', .9144, _l);
  u('mi mile miles', 1609.344, _l);
  u('mg', 1e-6, _m);
  u('g gm gram grams', .001, _m);
  u('kg kgs kilo', 1, _m);
  u('quintal', 100, _m);
  u('tonne tonnes', 1000, _m);
  u('lb lbs pound pounds', .45359237, _m);
  u('oz ounce ounces', .028349523125, _m);
  u('tola tolas', .0116638038, _m);
  u('ms', .001, _t);
  u('s sec secs second seconds', 1, _t);
  u('min mins minute minutes', 60, _t);
  u('h hr hrs hour hours', 3600, _t);
  u('day days', 86400, _t);
  u('week weeks', 604800, _t);
  u('ml', 1e-6, _v);
  u('L l litre litres liter liters', .001, _v);
  u('B byte bytes', 1, _d);
  u('KB', 1e3, _d);
  u('MB', 1e6, _d);
  u('GB', 1e9, _d);
  u('TB', 1e12, _d);
  u('km/h kmph kph', 1 / 3.6, _sp);
  u('mph', .44704, _sp);
  u('sqm', 1, _a);
  u('sqft', .09290304, _a);
  u('acre acres', 4046.8564224, _a);
  u('hectare hectares', 1e4, _a);
  return m;
}();

const Map<String, double> _multipliers = <String, double>{
  'k': 1e3, 'hundred': 100, 'thousand': 1e3, 'lakh': 1e5, 'lakhs': 1e5, //
  'lac': 1e5, 'crore': 1e7, 'crores': 1e7, 'cr': 1e7, 'million': 1e6,
  'mn': 1e6, 'billion': 1e9, 'bn': 1e9,
};

/// A value, optionally with a unit. [v] is in SI base units.
class Quantity {
  final double v;
  final Dims d;
  final CalcUnit? show;
  const Quantity(this.v, [this.d = _none, this.show]);
  bool get plain => d == _none;

  @override
  String toString() {
    if (plain) return formatNum(v);
    final CalcUnit? s = show ?? _natural();
    if (s != null) return '${formatNum(v / s.k)} ${s.label}';
    final StringBuffer b = StringBuffer(formatNum(v));
    const List<String> n = <String>['m', 'kg', 's', 'B'];
    final List<int> p = <int>[d.$1, d.$2, d.$3, d.$4];
    for (int i = 0; i < 4; i++) {
      if (p[i] != 0) b.write(' ${n[i]}${p[i] == 1 ? '' : superscript(p[i])}');
    }
    return b.toString();
  }

  CalcUnit? _natural() {
    final double a = v.abs();
    String? n;
    if (d == _l) n = a >= 1000 ? 'km' : (a < .01 && a > 0 ? 'mm' : 'm');
    if (d == _m) n = a < 1 ? 'g' : 'kg';
    if (d == _t) n = a >= 3600 ? 'h' : (a >= 60 ? 'min' : 's');
    if (d == _v) n = 'L';
    if (d == _sp) n = 'km/h';
    if (d == _d) n = a >= 1e9 ? 'GB' : 'MB';
    if (d == _a) return const CalcUnit('m²', 1, _a);
    return n == null ? null : calcUnits[n];
  }
}

// ------------------------------------------------------------------ lexer

enum _K { num, id, op, end }

class _T {
  final _K k;
  final String s;
  final double v;
  final bool gap; // whitespace before this token
  const _T(this.k, this.s, {this.v = 0, this.gap = false});
}

final RegExp _numRe = RegExp(
  r'(?:\d{1,3}(?:,\d{2,3})*,\d{3}(?!\d)|\d+)?(?:\.\d+)?',
);
final RegExp _numPlain = RegExp(r'(?:\d+)?(?:\.\d+)?');
final RegExp _expRe = RegExp(r'[eE][+-]?\d+(?![A-Za-z0-9])');
final RegExp _idRe = RegExp(
  r'[A-Za-z_\u00C0-\u024F\u0370-\u03FF\u0900-\u097F][A-Za-z0-9_\u00C0-\u024F\u0370-\u03FF\u0900-\u097F]*',
);

List<_T> _lex(String src) {
  final String s = src
      .replaceAll('×', '*')
      .replaceAll('÷', '/')
      .replaceAll('−', '-')
      .replaceAll('–', '-')
      .replaceAll('²', '^2')
      .replaceAll('³', '^3')
      .replaceAll(
        RegExp(r'[₹$€£]|\bRs\.?(?=\s*\d)', caseSensitive: false),
        ' ',
      );
  final List<_T> out = <_T>[];
  final List<bool> call = <bool>[]; // is each open bracket a function call?
  int i = 0;
  bool gap = false;
  while (i < s.length) {
    final String c = s[i];
    if (c.trim().isEmpty) {
      gap = true;
      i++;
      continue;
    }
    final int u = c.codeUnitAt(0);
    if ((u >= 48 && u <= 57) || (c == '.' && i + 1 < s.length)) {
      final RegExp re = call.contains(true) ? _numPlain : _numRe;
      final Match? m = re.matchAsPrefix(s, i);
      String t = m?[0] ?? '';
      if (t.isEmpty) throw const CalcError('Check the number');
      i += t.length;
      final Match? e = _expRe.matchAsPrefix(s, i);
      if (e != null) {
        t += e[0]!;
        i += e[0]!.length;
      }
      if (i < s.length && s[i] == '.') {
        if (i + 1 < s.length && '0123456789.'.contains(s[i + 1])) {
          throw const CalcError('Two decimal points in one number');
        }
        i++; // "5." while typing
      }
      out.add(_T(_K.num, t, v: double.parse(t.replaceAll(',', '')), gap: gap));
    } else if (_idRe.matchAsPrefix(s, i) case final Match m) {
      out.add(_T(_K.id, m[0]!, gap: gap));
      i = m.end;
    } else if ('+-*/^()!%=,;√'.contains(c)) {
      if (c == '*' && i + 1 < s.length && s[i + 1] == '*') {
        out.add(_T(_K.op, '^', gap: gap));
        i += 2;
      } else if (c == '√') {
        out.add(_T(_K.id, 'sqrt', gap: gap));
        i++;
      } else {
        if (c == '(') {
          call.add(out.isNotEmpty && out.last.k == _K.id);
        } else if (c == ')' && call.isNotEmpty) {
          call.removeLast();
        }
        out.add(_T(_K.op, c == ';' ? ',' : c, gap: gap));
        i++;
      }
    } else {
      throw CalcError('"$c" is not understood here');
    }
    gap = false;
  }
  out.add(const _T(_K.end, ''));
  return out;
}

// -------------------------------------------------------------------- AST

sealed class Node {
  const Node();
}

class NumNode extends Node {
  final Quantity q;
  final String? text; // as typed, e.g. "2 lakh"
  const NumNode(this.q, [this.text]);
}

class VarNode extends Node {
  final String name;
  const VarNode(this.name);
}

class UnNode extends Node {
  final String op; // neg ! %
  final Node a;
  const UnNode(this.op, this.a);
}

class BinNode extends Node {
  final String op; // + - * / ^ mod of off on
  final Node a, b;
  const BinNode(this.op, this.a, this.b);
}

class FnNode extends Node {
  final String name;
  final List<Node> args;
  const FnNode(this.name, this.args);
}

class ToNode extends Node {
  final Node a;
  final CalcUnit unit;
  const ToNode(this.a, this.unit);
}

const Set<String> kFunctions = <String>{
  'sin', 'cos', 'tan', 'asin', 'acos', 'atan', 'sinh', 'cosh', 'tanh', 'ln', //
  'log', 'log2', 'sqrt', 'cbrt', 'root', 'abs', 'exp', 'floor', 'ceil',
  'round', 'min', 'max', 'sum', 'avg', 'mean', 'median', 'gcd', 'hcf', 'lcm',
  'ncr', 'npr', 'fact',
};
const Map<String, double> kConstants = <String, double>{
  'pi': math.pi, 'π': math.pi, 'e': math.e, 'tau': 2 * math.pi, //
  'phi': 1.618033988749895,
};
const Set<String> _reserved = <String>{
  'of', 'off', 'on', 'mod', 'to', 'in', 'as', 'into', //
};

/// A parsed line: optional variable name plus the expression.
class Parsed {
  final String? name;
  final Node node;
  final Set<String> uses;
  const Parsed(this.name, this.node, this.uses);
}

class _Parser {
  final List<_T> t;
  final bool Function(String) known;
  final Set<String> uses = <String>{};
  int p = 0;
  int depth = 0;
  _Parser(this.t, this.known);

  _T get cur => t[p];
  bool isOp(String s) => cur.k == _K.op && cur.s == s;
  bool isWord(String s) => cur.k == _K.id && cur.s.toLowerCase() == s;
  bool eat(String s) {
    if (isOp(s)) {
      p++;
      return true;
    }
    return false;
  }

  Parsed line() {
    String? name;
    if (cur.k == _K.id && t[p + 1].k == _K.op && t[p + 1].s == '=') {
      name = cur.s;
      if (kFunctions.contains(name.toLowerCase()) ||
          kConstants.containsKey(name.toLowerCase()) ||
          _reserved.contains(name.toLowerCase())) {
        throw CalcError(
          '"$name" is already used by CalcDost. Pick another name',
        );
      }
      p += 2;
    }
    if (cur.k == _K.end) throw const CalcError('');
    final Node n = convert();
    if (isOp('=')) {
      if (t[p + 1].k == _K.end) {
        p++;
      } else {
        throw const CalcError('Use the equation solver for equations');
      }
    }
    if (cur.k != _K.end) {
      throw CalcError(
        cur.s == ')'
            ? 'One bracket too many'
            : 'Not sure what "${cur.s}" means here',
      );
    }
    return Parsed(name, n, uses);
  }

  Node convert() {
    Node n = expr();
    while (isWord('to') || isWord('in') || isWord('as') || isWord('into')) {
      if (t[p + 1].k != _K.id) break;
      p++;
      final CalcUnit? u = unitExpr(force: true);
      if (u == null) throw CalcError('Unknown unit "${cur.s}"');
      n = ToNode(n, u);
    }
    return n;
  }

  Node expr() {
    if (++depth > 80) throw const CalcError('Too many brackets');
    Node a = term();
    while (isOp('+') || isOp('-')) {
      final String op = cur.s;
      p++;
      a = BinNode(op, a, term());
    }
    depth--;
    return a;
  }

  Node term() {
    Node a = unary();
    while (true) {
      if (isOp('*') || isOp('/')) {
        final String op = cur.s;
        p++;
        a = BinNode(op, a, unary());
      } else if (isWord('of') ||
          isWord('off') ||
          isWord('on') ||
          isWord('mod')) {
        final String op = cur.s.toLowerCase();
        p++;
        a = BinNode(op, a, unary());
      } else if (isOp('(') ||
          cur.k == _K.num ||
          (cur.k == _K.id && !_reserved.contains(cur.s.toLowerCase()))) {
        a = BinNode('*', a, power()); // 2pi, 3(4+1)
      } else {
        return a;
      }
    }
  }

  Node unary() {
    if (eat('-')) return UnNode('neg', unary());
    if (eat('+')) return unary();
    return power();
  }

  Node power() {
    final Node a = postfix();
    if (eat('^')) return BinNode('^', a, unary());
    return a;
  }

  Node postfix() {
    Node a = atom();
    while (true) {
      if (eat('!')) {
        a = UnNode('!', a);
      } else if (isOp('%')) {
        p++;
        a = UnNode('%', a);
      } else {
        return a;
      }
    }
  }

  CalcUnit? _unitAt(int i, {bool force = false}) {
    if (t[i].k != _K.id) return null;
    final String s = t[i].s;
    if (!force && known(s)) return null;
    return calcUnits[s] ??
        calcUnits[s.toLowerCase()] ??
        calcUnits[s.toUpperCase()];
  }

  /// km, km/h, m^2 ... directly after a number, or after "to".
  CalcUnit? unitExpr({bool force = false}) {
    CalcUnit? one() {
      final CalcUnit? u = _unitAt(p, force: force);
      if (u == null) return null;
      p++;
      if (isOp('^') && t[p + 1].k == _K.num && !force || isOp('^') && force) {
        final int n = t[p + 1].v.toInt();
        if (n >= 2 && n <= 3 && u.d == _l) {
          p += 2;
          return CalcUnit(
            '${u.label}${superscript(n)}',
            math.pow(u.k, n).toDouble(),
            (n, 0, 0, 0),
          );
        }
      }
      return u;
    }

    CalcUnit? a = one();
    if (a == null) return null;
    if (isOp('/') && _unitAt(p + 1, force: force) != null) {
      p++;
      final CalcUnit b = one()!;
      a = CalcUnit('${a.label}/${b.label}', a.k / b.k, _sub(a.d, b.d));
    }
    return a;
  }

  Node atom() {
    final _T c = cur;
    if (c.k == _K.num) {
      p++;
      double v = c.v;
      String text = c.s;
      while (cur.k == _K.id &&
          _multipliers.containsKey(cur.s.toLowerCase()) &&
          !known(cur.s)) {
        v *= _multipliers[cur.s.toLowerCase()]!;
        text += ' ${cur.s}';
        p++;
      }
      final int save = p;
      final bool isIn =
          isWord('in') &&
          (t[p + 1].k == _K.id && _unitAt(p + 1, force: true) != null);
      final CalcUnit? u = isIn ? null : unitExpr();
      if (u != null) {
        return NumNode(Quantity(v * u.k, u.d, u), '$text ${u.label}');
      }
      p = save;
      return NumNode(Quantity(v), text == c.s ? null : text);
    }
    if (eat('(')) {
      final Node n = convert();
      if (!eat(')') && cur.k != _K.end) {
        throw CalcError('Not sure what "${cur.s}" means here');
      }
      return n; // a missing last bracket is fine while typing
    }
    if (c.k == _K.id) {
      final String low = c.s.toLowerCase();
      p++;
      if (kFunctions.contains(low) &&
              !known(c.s) &&
              !(low == 'sum' || low == 'avg') ||
          ((low == 'sum' || low == 'avg') && isOp('('))) {
        if (eat('(')) {
          final List<Node> args = <Node>[];
          if (!isOp(')')) {
            args.add(convert());
            while (eat(',')) {
              args.add(convert());
            }
          }
          if (!eat(')') && cur.k != _K.end) {
            throw CalcError('Not sure what "${cur.s}" means here');
          }
          if (args.isEmpty) throw CalcError('$low needs a number');
          return FnNode(low, args);
        }
        if (cur.k == _K.end) throw CalcError('$low needs a number');
        return FnNode(low, <Node>[power()]); // sqrt 16, sin 30
      }
      if (known(c.s)) {
        uses.add(low);
        return VarNode(c.s);
      }
      if (kConstants.containsKey(low)) return VarNode(low);
      if (_multipliers.containsKey(low)) {
        return NumNode(Quantity(_multipliers[low]!), c.s);
      }
      final CalcUnit? u = _unitAt(p - 1);
      if (u != null) return NumNode(Quantity(u.k, u.d, u), '1 ${u.label}');
      throw CalcError('"${c.s}" has no value yet');
    }
    if (c.k == _K.end) throw const CalcError('Keep typing');
    throw CalcError('Something is missing before "${c.s}"');
  }
}

Dims _add(Dims a, Dims b) =>
    (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3, a.$4 + b.$4);
Dims _sub(Dims a, Dims b) =>
    (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3, a.$4 - b.$4);

Parsed parseLine(String src, {bool Function(String)? known}) =>
    _Parser(_lex(src), known ?? (_) => false).line();

// ------------------------------------------------------------- evaluation

typedef Lookup = Quantity? Function(String name);

double _whole(double x, String what) {
  if (x != x.truncateToDouble() || x.abs() > 9007199254740991) {
    throw CalcError('$what needs whole numbers');
  }
  return x;
}

double gcdD(double a, double b) {
  a = a.abs();
  b = b.abs();
  while (b != 0) {
    final double r = a % b;
    a = b;
    b = r;
  }
  return a;
}

double factorial(double n) {
  if (n < 0 || n != n.truncateToDouble()) {
    throw const CalcError('Factorial needs a whole number, 0 or more');
  }
  if (n > 170) throw const CalcError('Factorial is too large (limit 170)');
  double r = 1;
  for (int i = 2; i <= n; i++) {
    r *= i;
  }
  return r;
}

double nCr(double n, double r) {
  _whole(n, 'nCr');
  _whole(r, 'nCr');
  if (r < 0 || n < 0) throw const CalcError('nCr needs positive numbers');
  if (r > n) return 0;
  if (r > n - r) r = n - r;
  double x = 1;
  for (int i = 1; i <= r; i++) {
    x = x * (n - r + i) / i;
  }
  return x < 9e15 ? x.roundToDouble() : x;
}

/// Removes tiny rounding dust such as sin(180 deg) = 1.2e-16.
double _clean(double x) => x.abs() < 1e-15 ? 0 : x;

double _trig(String f, double x) {
  if (useDegrees) {
    final double r = x % 360;
    // Exact values at the angles students check first.
    if (f == 'tan' && (r == 90 || r == 270)) {
      throw const CalcError('tan is undefined at this angle');
    }
    if (f == 'sin' && r % 180 == 0) return 0;
    if (f == 'cos' && (r == 90 || r == 270)) return 0;
    if (f == 'sin' && (r == 30 || r == 150)) return .5;
    if (f == 'cos' && (r == 60 || r == 300)) return .5;
    if (f == 'tan' && r % 180 == 0) return 0;
    if (f == 'tan' && r % 180 == 45) return 1;
    if (f == 'tan' && r % 180 == 135) return -1;
    x = x * math.pi / 180;
  }
  return _clean(switch (f) {
    'sin' => math.sin(x),
    'cos' => math.cos(x),
    _ => math.tan(x),
  });
}

double applyFn(String f, List<double> a) {
  double x() {
    if (a.length != 1) throw CalcError('$f takes one number');
    return a[0];
  }

  double inv(double r) => useDegrees ? r * 180 / math.pi : r;
  switch (f) {
    case 'sin' || 'cos' || 'tan':
      return _trig(f, x());
    case 'asin' || 'acos':
      if (x().abs() > 1) throw CalcError('$f works only from -1 to 1');
      return inv(f == 'asin' ? math.asin(x()) : math.acos(x()));
    case 'atan':
      return inv(math.atan(x()));
    case 'sinh':
      return (math.exp(x()) - math.exp(-x())) / 2;
    case 'cosh':
      return (math.exp(x()) + math.exp(-x())) / 2;
    case 'tanh':
      final double e = math.exp(2 * x().clamp(-300, 300));
      return (e - 1) / (e + 1);
    case 'ln' || 'log' || 'log2':
      final double v = a[0];
      if (v <= 0) throw CalcError('$f needs a number above 0');
      if (f == 'log' && a.length == 2) {
        if (a[1] <= 0 || a[1] == 1) {
          throw const CalcError('That log base is not allowed');
        }
        return math.log(v) / math.log(a[1]);
      }
      x();
      final double r = f == 'ln'
          ? math.log(v)
          : math.log(v) / (f == 'log' ? math.ln10 : math.ln2);
      final double n = r.roundToDouble();
      return f != 'ln' && (r - n).abs() < 1e-13 ? n : r;
    case 'sqrt':
      if (x() < 0) {
        throw const CalcError('No real square root of a negative number');
      }
      return math.sqrt(x());
    case 'cbrt' || 'root':
      final double n = f == 'cbrt' ? 3 : (a.length == 2 ? a[1] : 2);
      final double v = a[0];
      if (n == 0) throw const CalcError('Root 0 is not defined');
      if (v < 0 && n % 2 != 1) {
        throw const CalcError('No real even root of a negative number');
      }
      final double r = math.pow(v.abs(), 1 / n).toDouble() * v.sign;
      final double w = r.roundToDouble();
      return math.pow(w, n) == v ? w : r;
    case 'abs':
      return x().abs();
    case 'exp':
      return math.exp(x());
    case 'floor':
      return x().floorToDouble();
    case 'ceil':
      return x().ceilToDouble();
    case 'round':
      if (a.length == 2) {
        final double p = math.pow(10, _whole(a[1], 'round')).toDouble();
        return (a[0] * p).roundToDouble() / p;
      }
      return x().roundToDouble();
    case 'min':
      return a.reduce(math.min);
    case 'max':
      return a.reduce(math.max);
    case 'sum':
      return a.fold(0, (double s, double v) => s + v);
    case 'avg' || 'mean':
      return a.fold<double>(0, (double s, double v) => s + v) / a.length;
    case 'median':
      final List<double> s = <double>[...a]..sort();
      final int m = s.length ~/ 2;
      return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / 2;
    case 'gcd' || 'hcf':
      return a.map((double v) => _whole(v, 'HCF')).reduce(gcdD).abs();
    case 'lcm':
      return a
          .map((double v) => _whole(v, 'LCM'))
          .reduce(
            (double p, double q) =>
                p == 0 || q == 0 ? 0 : (p / gcdD(p, q) * q).abs(),
          );
    case 'ncr' || 'npr':
      if (a.length != 2) throw CalcError('$f takes two numbers');
      return f == 'ncr'
          ? nCr(a[0], a[1])
          : (nCr(a[0], a[1]) * factorial(a[1])).roundToDouble();
    case 'fact':
      return factorial(x());
  }
  throw CalcError('Unknown function $f');
}

Quantity evalNode(Node n, Lookup vars) {
  switch (n) {
    case NumNode():
      return n.q;
    case VarNode():
      final Quantity? q = vars(n.name);
      if (q != null) return q;
      final double? c = kConstants[n.name.toLowerCase()];
      if (c != null) return Quantity(c);
      throw CalcError('"${n.name}" has no value yet');
    case ToNode():
      final Quantity q = evalNode(n.a, vars);
      if (q.plain) return Quantity(q.v * n.unit.k, n.unit.d, n.unit);
      if (q.d != n.unit.d) {
        throw CalcError('Cannot change this into ${n.unit.label}');
      }
      return Quantity(q.v, q.d, n.unit);
    case FnNode():
      final List<Quantity> q = n.args
          .map((Node a) => evalNode(a, vars))
          .toList();
      if (q.every((Quantity x) => x.plain)) {
        return Quantity(
          _ok(applyFn(n.name, q.map((Quantity x) => x.v).toList())),
        );
      }
      const Set<String> keep = <String>{
        'abs', 'min', 'max', 'sum', 'avg', 'mean', 'median', //
      };
      if (keep.contains(n.name) && q.every((Quantity x) => x.d == q.first.d)) {
        return Quantity(
          applyFn(n.name, q.map((Quantity x) => x.v).toList()),
          q.first.d,
          q.first.show,
        );
      }
      throw CalcError('${n.name} needs plain numbers');
    case UnNode():
      final Quantity a = evalNode(n.a, vars);
      if (n.op == 'neg') return Quantity(-a.v, a.d, a.show);
      if (!a.plain) throw CalcError('"${n.op}" needs a plain number');
      return Quantity(n.op == '%' ? a.v / 100 : factorial(a.v));
    case BinNode():
      final Quantity a = evalNode(n.a, vars), b = evalNode(n.b, vars);
      return _bin(n, a, b);
  }
}

double _ok(double v) {
  if (v.isNaN) throw const CalcError('This has no real answer');
  if (v.isInfinite) throw const CalcError('The answer is too large');
  return v;
}

Quantity _bin(BinNode n, Quantity a, Quantity b) {
  final bool pct = n.b is UnNode && (n.b as UnNode).op == '%';
  switch (n.op) {
    case '+' || '-':
      final double s = n.op == '+' ? 1 : -1;
      if (pct) return Quantity(_ok(a.v * (1 + s * b.v)), a.d, a.show);
      if (a.d != b.d) {
        throw CalcError(
          a.plain || b.plain
              ? 'One side has a unit and the other does not'
              : 'These units cannot be added',
        );
      }
      return Quantity(
        _ok(_tidy(a.v + s * b.v, a.v, b.v)),
        a.d,
        a.show ?? b.show,
      );
    case '*' || 'of':
      final Dims d = _add(a.d, b.d);
      return Quantity(
        _ok(a.v * b.v),
        d,
        a.plain ? b.show : (b.plain ? a.show : null),
      );
    case 'off':
      return Quantity(_ok(b.v * (1 - a.v)), b.d, b.show);
    case 'on':
      return Quantity(_ok(b.v * (1 + a.v)), b.d, b.show);
    case '/':
      if (b.v == 0) throw const CalcError('Cannot divide by zero');
      return Quantity(_ok(a.v / b.v), _sub(a.d, b.d), b.plain ? a.show : null);
    case 'mod':
      if (b.v == 0) throw const CalcError('Cannot divide by zero');
      return Quantity(a.v % b.v);
    case '^':
      if (!b.plain) throw const CalcError('A power must be a plain number');
      if (!a.plain) {
        final int p = b.v.toInt();
        if (p != b.v) throw const CalcError('Use a whole power with units');
        return Quantity(math.pow(a.v, p).toDouble(), (
          a.d.$1 * p,
          a.d.$2 * p,
          a.d.$3 * p,
          a.d.$4 * p,
        ));
      }
      if (a.v == 0 && b.v < 0) throw const CalcError('Cannot divide by zero');
      return Quantity(_ok(math.pow(a.v, b.v).toDouble()));
  }
  throw CalcError('Unknown sign ${n.op}');
}

/// 0.3 - 0.1 - 0.2 should be 0, not 2.7e-17.
double _tidy(double r, double a, double b) =>
    r.abs() < math.max(a.abs(), b.abs()) * 1e-15 ? 0 : r;

/// Quick one-off calculation used by the tools.
double evaluate(
  String src, {
  Map<String, double> vars = const <String, double>{},
}) {
  final Map<String, double> low = <String, double>{
    for (final MapEntry<String, double> e in vars.entries)
      e.key.toLowerCase(): e.value,
  };
  final Parsed p = parseLine(
    src,
    known: (String n) => low.containsKey(n.toLowerCase()),
  );
  final Quantity q = evalNode(p.node, (String n) {
    final double? v = low[n.toLowerCase()];
    return v == null ? null : Quantity(v);
  });
  if (!q.plain) throw const CalcError('Use plain numbers here');
  return q.v;
}

/// Compiles f(x) once so graphs can call it many times.
double Function(double) compile(String src, {String variable = 'x'}) {
  final Parsed p = parseLine(
    src,
    known: (String n) => n.toLowerCase() == variable,
  );
  final String v = variable;
  return (double x) {
    try {
      return evalNode(
        p.node,
        (String n) => n.toLowerCase() == v ? Quantity(x) : null,
      ).v;
    } on CalcError {
      return double.nan;
    }
  };
}

// ---------------------------------------------------------- working steps

int _prec(Node n) => switch (n) {
  BinNode(op: '+' || '-') => 1,
  BinNode(op: '^') => 4,
  BinNode() => 2,
  UnNode(op: 'neg') => 3,
  ToNode() => 0,
  _ => 5,
};

String showNode(Node n) {
  String wrap(Node c, int min) =>
      _prec(c) < min || (c is NumNode && c.q.v < 0 && min > 1)
      ? '(${showNode(c)})'
      : showNode(c);
  switch (n) {
    case NumNode():
      return n.text ?? n.q.toString();
    case VarNode():
      return n.name == 'pi' ? 'π' : n.name;
    case ToNode():
      return '${showNode(n.a)} to ${n.unit.label}';
    case FnNode():
      if (n.name == 'sqrt' && n.args.length == 1) {
        return '√(${showNode(n.args.first)})';
      }
      return '${n.name}(${n.args.map(showNode).join('; ')})';
    case UnNode():
      if (n.op == 'neg') return '-${wrap(n.a, 3)}';
      return '${wrap(n.a, 5)}${n.op}';
    case BinNode():
      final int p = _prec(n);
      final String op = switch (n.op) {
        '*' => '×',
        '/' => '÷',
        _ => n.op,
      };
      final String l = wrap(n.a, n.op == '^' ? 5 : p);
      final String r = wrap(
        n.b,
        n.op == '^' ? 3 : (n.op == '+' || n.op == '*' ? p : p + 1),
      );
      return n.op == '^' ? '$l^$r' : '$l $op $r';
  }
}

/// Shows the working, one operation at a time.
List<String> workingSteps(Node root, Lookup vars, {int limit = 16}) {
  final List<String> out = <String>[];
  bool subs = false;
  Node sub(Node n) {
    switch (n) {
      case VarNode():
        subs = true;
        return NumNode(evalNode(n, vars));
      case UnNode():
        return UnNode(n.op, sub(n.a));
      case BinNode():
        return BinNode(n.op, sub(n.a), sub(n.b));
      case FnNode():
        return FnNode(n.name, n.args.map(sub).toList());
      case ToNode():
        return ToNode(sub(n.a), n.unit);
      case NumNode():
        return n;
    }
  }

  Node cur = sub(root);
  if (subs) out.add(showNode(cur));
  while (cur is! NumNode && out.length < limit) {
    bool done = false;
    Node one(Node n) {
      if (done || n is NumNode) return n;
      switch (n) {
        case UnNode():
          final Node a = one(n.a);
          if (done) return UnNode(n.op, a);
        case BinNode():
          final Node a = one(n.a);
          if (done) return BinNode(n.op, a, n.b);
          // Keep "18%" whole: it only has meaning with its partner.
          if (!(n.b is UnNode &&
              (n.b as UnNode).op == '%' &&
              (n.b as UnNode).a is NumNode)) {
            final Node b = one(n.b);
            if (done) return BinNode(n.op, n.a, b);
          }
        case FnNode():
          for (int i = 0; i < n.args.length; i++) {
            final Node a = one(n.args[i]);
            if (done) {
              return FnNode(n.name, <Node>[
                ...n.args.take(i), a, ...n.args.skip(i + 1), //
              ]);
            }
          }
        case ToNode():
          final Node a = one(n.a);
          if (done) return ToNode(a, n.unit);
        default:
      }
      done = true;
      return NumNode(evalNode(n, vars));
    }

    // A percentage on the left of "of/off/on/×" also stays whole.
    Node guard(Node n) {
      if (n is BinNode &&
          n.a is UnNode &&
          (n.a as UnNode).op == '%' &&
          (n.a as UnNode).a is NumNode &&
          n.b is NumNode) {
        done = true;
        return NumNode(evalNode(n, vars));
      }
      return one(n);
    }

    cur = guard(cur);
    out.add('= ${showNode(cur)}');
  }
  return out;
}
