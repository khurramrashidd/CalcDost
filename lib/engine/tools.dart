// Maths behind the CalcDost tools. Pure Dart.
import 'dart:math' as math;

import 'calc.dart';

// -------------------------------------------------------------- fractions
class Fraction {
  final BigInt n, d;
  const Fraction._(this.n, this.d);
  factory Fraction(BigInt n, BigInt d) {
    if (d == BigInt.zero) {
      throw const CalcError('The bottom number cannot be 0');
    }
    final BigInt g = n.gcd(d);
    final BigInt s = d.isNegative ? -BigInt.one : BigInt.one;
    return Fraction._(n ~/ g * s, d ~/ g * s);
  }

  /// Accepts "3/4", "1 3/4", "0.75" and "5".
  factory Fraction.parse(String t) {
    final String s = t.trim().replaceAll(',', '');
    final Match? mixed = RegExp(
      r'^(-?)(\d+)\s+(\d+)\s*/\s*(\d+)$',
    ).firstMatch(s);
    if (mixed != null) {
      final BigInt d = BigInt.parse(mixed[4]!);
      final BigInt n = BigInt.parse(mixed[2]!) * d + BigInt.parse(mixed[3]!);
      return Fraction(mixed[1] == '-' ? -n : n, d);
    }
    final Match? f = RegExp(r'^(-?\d+)\s*/\s*(-?\d+)$').firstMatch(s);
    if (f != null) return Fraction(BigInt.parse(f[1]!), BigInt.parse(f[2]!));
    final Match? dec = RegExp(r'^(-?)(\d*)(?:\.(\d+))?$').firstMatch(s);
    if (dec != null && ('${dec[2]}${dec[3] ?? ''}').isNotEmpty) {
      final String frac = dec[3] ?? '';
      final BigInt n = BigInt.parse('${dec[2]}$frac');
      return Fraction(dec[1] == '-' ? -n : n, BigInt.from(10).pow(frac.length));
    }
    throw const CalcError('Type a fraction like 3/4 or 1 3/4');
  }
  Fraction operator +(Fraction o) => Fraction(n * o.d + o.n * d, d * o.d);
  Fraction operator -(Fraction o) => Fraction(n * o.d - o.n * d, d * o.d);
  Fraction operator *(Fraction o) => Fraction(n * o.n, d * o.d);
  Fraction operator /(Fraction o) {
    if (o.n == BigInt.zero) throw const CalcError('Cannot divide by zero');
    return Fraction(n * o.d, d * o.n);
  }

  double get value => n / d;
  @override
  String toString() => d == BigInt.one ? '$n' : '$n/$d';
  String get mixed {
    if (n.abs() < d || d == BigInt.one) return toString();
    return '${n ~/ d} ${n.abs() % d}/$d';
  }
}

List<String> fractionSteps(Fraction a, Fraction b, String op) {
  final BigInt l = a.d * b.d ~/ a.d.gcd(b.d);
  switch (op) {
    case '+' || '-':
      final BigInt x = a.n * (l ~/ a.d), y = b.n * (l ~/ b.d);
      final BigInt r = op == '+' ? x + y : x - y;
      return <String>[
        'LCM of ${a.d} and ${b.d} is $l',
        '$a = $x/$l and $b = $y/$l',
        '$x/$l $op $y/$l = $r/$l',
        if (Fraction(r, l).toString() != '$r/$l') 'Simplify: ${Fraction(r, l)}',
      ];
    case '×':
      return <String>[
        'Multiply the tops and the bottoms',
        '(${a.n} × ${b.n}) / (${a.d} × ${b.d}) = ${a.n * b.n}/${a.d * b.d}',
        'Simplify: ${a * b}',
      ];
    default:
      return <String>[
        'Turn the second fraction upside down: ${b.d}/${b.n}',
        '(${a.n} × ${b.d}) / (${a.d} × ${b.n}) = ${a.n * b.d}/${a.d * b.n}',
        'Simplify: ${a / b}',
      ];
  }
}

// ---------------------------------------------------------------- numbers
List<int> primeFactors(int n) {
  final List<int> out = <int>[];
  n = n.abs();
  for (int p = 2; p * p <= n; p += p == 2 ? 1 : 2) {
    while (n % p == 0) {
      out.add(p);
      n ~/= p;
    }
  }
  if (n > 1) out.add(n);
  return out;
}

String factorText(int n) {
  final List<int> f = primeFactors(n);
  if (f.isEmpty) return '$n';
  final Map<int, int> c = <int, int>{};
  for (final int p in f) {
    c[p] = (c[p] ?? 0) + 1;
  }
  return c.entries
      .map(
        (MapEntry<int, int> e) =>
            e.value == 1 ? '${e.key}' : '${e.key}${superscript(e.value)}',
      )
      .join(' × ');
}

// -------------------------------------------------------------- equations
class Solution {
  final List<String> answers, steps;
  const Solution(this.answers, this.steps);
}

String _n(double v) => formatNum(v);
String _signed(double v, String tail) =>
    v < 0 ? '- ${_n(-v)}$tail' : '+ ${_n(v)}$tail';

/// Solves an equation in x typed the normal way, e.g. "2x + 3 = 11" or
/// "x^2 - 5x + 6 = 0". Anything up to a quadratic is solved exactly;
/// other equations are solved numerically.
Solution solveEquation(String text) {
  final List<String> side = text.split('=');
  if (side.length != 2 || side.any((String s) => s.trim().isEmpty)) {
    throw const CalcError(
      'Type an equation with one "=" sign, like 2x + 3 = 11',
    );
  }
  final double Function(double) l = compile(side[0]), r = compile(side[1]);
  double f(double x) => l(x) - r(x);
  final double c = f(0), p = f(1), m = f(-1);
  final double a = (p + m) / 2 - c, b = (p - m) / 2;
  bool poly = !(c.isNaN || p.isNaN || m.isNaN);
  for (final double x in <double>[2, -3, 5.5, 10]) {
    final double want = a * x * x + b * x + c, got = f(x);
    if (got.isNaN || (want - got).abs() > 1e-7 * (1 + want.abs())) poly = false;
  }
  if (poly) {
    double z(double v) =>
        v.abs() < 1e-11 ? 0 : (v * 1e10).roundToDouble() / 1e10;
    return z(a) == 0 ? linear(z(b), z(c)) : quadratic(z(a), z(b), z(c));
  }
  final List<double> roots = findRoots(f, -100, 100);
  if (roots.isEmpty) {
    throw const CalcError('No answer found between -100 and 100');
  }
  return Solution(
    <String>[for (final double x in roots) 'x ≈ ${formatNum(x, digits: 8)}'],
    <String>[
      'This is not a linear or quadratic equation',
      'Searched from -100 to 100 for places where both sides are equal',
    ],
  );
}

Solution linear(double b, double c) {
  if (b == 0) {
    return Solution(
      <String>[c == 0 ? 'True for every x' : 'No solution'],
      <String>['x cancels out, leaving ${_n(c)} = 0'],
    );
  }
  final double x = -c / b;
  return Solution(
    <String>['x = ${_n(x)}'],
    <String>[
      'Bring everything to one side: ${b == 1
          ? ''
          : b == -1
          ? '-'
          : _n(b)}x ${_signed(c, '')} = 0',
      '${b == 1
          ? ''
          : b == -1
          ? '-'
          : _n(b)}x = ${_n(-c)}',
      if (b != 1) 'x = ${_n(-c)} ÷ ${b < 0 ? '(${_n(b)})' : _n(b)}',
      'x = ${_n(x)}',
    ],
  );
}

Solution quadratic(double a, double b, double c) {
  if (a == 0) return linear(b, c);
  final double d = b * b - 4 * a * c;
  final List<String> steps = <String>[
    'Standard form: ${a == 1
        ? ''
        : a == -1
        ? '-'
        : _n(a)}x² ${_signed(b, 'x')} ${_signed(c, '')} = 0',
    'a = ${_n(a)}, b = ${_n(b)}, c = ${_n(c)}',
    'D = b² - 4ac = ${_n(b * b)} - ${_n(4 * a * c)} = ${_n(d)}'.replaceAll(
      '- -',
      '+ ',
    ),
  ];
  if (d < 0) {
    final double re = -b / (2 * a), im = math.sqrt(-d) / (2 * a).abs();
    return Solution(
      <String>[
        'x = ${Complex(re == 0 ? 0 : re, im)}',
        'x = ${Complex(re == 0 ? 0 : re, -im)}',
      ],
      <String>[
        ...steps,
        'D is negative, so there are no real roots, only complex ones',
        'x = (-b ± √D) ÷ 2a',
      ],
    );
  }
  final double q = -.5 * (b + (b < 0 ? -1 : 1) * math.sqrt(d));
  final double x1 = q / a, x2 = q == 0 ? 0 : c / q;
  final List<double> x = <double>[x1, x2]..sort();
  return Solution(
    d == 0
        ? <String>['x = ${_n(x[0])} (both roots)']
        : <String>['x = ${_n(x[1])}', 'x = ${_n(x[0])}'],
    <String>[
      ...steps,
      'x = (-b ± √D) ÷ 2a',
      'x = (${_n(-b == 0 ? 0 : -b)} ± ${_n(math.sqrt(d))}) ÷ ${_n(2 * a)}',
    ],
  );
}

List<double> findRoots(double Function(double) f, double lo, double hi) {
  final List<double> out = <double>[];
  void add(double x) {
    if (x.abs() < 1e-10) x = 0;
    if (!out.any((double o) => (o - x).abs() < 1e-6)) out.add(x);
  }

  const int n = 8000;
  double px = lo, py = f(lo);
  if (py == 0) add(px);
  for (int i = 1; i <= n && out.length < 12; i++) {
    final double x = lo + (hi - lo) * i / n, y = f(x);
    if (y == 0) {
      add(x);
    } else if (py.isFinite && y.isFinite && py != 0 && py.sign != y.sign) {
      double a = px, b = x, fa = py;
      for (int k = 0; k < 80; k++) {
        final double m = (a + b) / 2, fm = f(m);
        if (fm == 0) {
          a = b = m;
          break;
        }
        if (fm.sign == fa.sign) {
          a = m;
          fa = fm;
        } else {
          b = m;
        }
      }
      final double r = (a + b) / 2;
      // A sign change at a break in the curve (like 1/x) is not a root.
      if (f(r).abs() < 1e-5 * (1 + py.abs() + y.abs())) add(r);
    }
    px = x;
    py = y;
  }
  return out;
}

// --------------------------------------------------------------- matrices
typedef Matrix = List<List<double>>;

Matrix matMul(Matrix a, Matrix b) {
  if (a[0].length != b.length) {
    throw const CalcError('Columns of A must equal rows of B');
  }
  return <List<double>>[
    for (int i = 0; i < a.length; i++)
      <double>[
        for (int j = 0; j < b[0].length; j++)
          <double>[
            for (int k = 0; k < b.length; k++) a[i][k] * b[k][j],
          ].reduce((double x, double y) => x + y),
      ],
  ];
}

Matrix matAdd(Matrix a, Matrix b, [double s = 1]) {
  if (a.length != b.length || a[0].length != b[0].length) {
    throw const CalcError('Both matrices must be the same size');
  }
  return <List<double>>[
    for (int i = 0; i < a.length; i++)
      <double>[for (int j = 0; j < a[0].length; j++) a[i][j] + s * b[i][j]],
  ];
}

Matrix transpose(Matrix a) => <List<double>>[
  for (int j = 0; j < a[0].length; j++)
    <double>[for (int i = 0; i < a.length; i++) a[i][j]],
];

/// Row-reduces a copy; returns the reduced matrix, determinant and rank.
({Matrix m, double det, int rank}) rowReduce(Matrix src, {int? pivotCols}) {
  final Matrix a = <List<double>>[
    for (final List<double> r in src) <double>[...r],
  ];
  final int rows = a.length, cols = a[0].length, lim = pivotCols ?? cols;
  double det = 1;
  int r = 0;
  for (int c = 0; c < lim && r < rows; c++) {
    int p = r;
    for (int i = r + 1; i < rows; i++) {
      if (a[i][c].abs() > a[p][c].abs()) p = i;
    }
    if (a[p][c].abs() < 1e-11) {
      det = 0;
      continue;
    }
    if (p != r) {
      final List<double> t = a[p];
      a[p] = a[r];
      a[r] = t;
      det = -det;
    }
    final double pv = a[r][c];
    det *= pv;
    for (int j = 0; j < cols; j++) {
      a[r][j] /= pv;
    }
    for (int i = 0; i < rows; i++) {
      if (i == r) continue;
      final double f = a[i][c];
      if (f == 0) continue;
      for (int j = 0; j < cols; j++) {
        a[i][j] -= f * a[r][j];
        if (a[i][j].abs() < 1e-12) a[i][j] = 0;
      }
    }
    r++;
  }
  return (m: a, det: r < rows ? 0 : det, rank: r);
}

double determinant(Matrix a) {
  if (a.length != a[0].length) {
    throw const CalcError('Only a square matrix has a determinant');
  }
  final double d = rowReduce(a).det;
  final double n = d.roundToDouble();
  return (d - n).abs() < 1e-9 * (1 + d.abs()) ? n : d;
}

Matrix inverse(Matrix a) {
  if (determinant(a) == 0) {
    throw const CalcError('The determinant is 0, so there is no inverse');
  }
  final int n = a.length;
  final Matrix w = <List<double>>[
    for (int i = 0; i < n; i++)
      <double>[...a[i], for (int j = 0; j < n; j++) i == j ? 1 : 0],
  ];
  return <List<double>>[
    for (final List<double> r in rowReduce(w, pivotCols: n).m) r.sublist(n),
  ];
}

/// Solves n equations in n unknowns; each row is coefficients then the total.
List<double> solveSystem(Matrix rows) {
  final int n = rows.length;
  final ({Matrix m, double det, int rank}) r = rowReduce(rows, pivotCols: n);
  if (r.rank < n) {
    final bool clash = r.m.any(
      (List<double> x) =>
          x.take(n).every((double v) => v.abs() < 1e-9) && x[n].abs() > 1e-9,
    );
    throw CalcError(
      clash
          ? 'These equations contradict each other, so there is no answer'
          : 'These equations have endless answers',
    );
  }
  return <double>[for (final List<double> x in r.m) x[n]];
}

// ---------------------------------------------------------------- complex
class Complex {
  final double re, im;
  const Complex(this.re, this.im);
  Complex operator +(Complex o) => Complex(re + o.re, im + o.im);
  Complex operator -(Complex o) => Complex(re - o.re, im - o.im);
  Complex operator *(Complex o) =>
      Complex(re * o.re - im * o.im, re * o.im + im * o.re);
  Complex operator /(Complex o) {
    final double d = o.re * o.re + o.im * o.im;
    if (d == 0) throw const CalcError('Cannot divide by zero');
    return Complex((re * o.re + im * o.im) / d, (im * o.re - re * o.im) / d);
  }

  double get modulus => math.sqrt(re * re + im * im);
  double get degrees => math.atan2(im, re) * 180 / math.pi;
  @override
  String toString() {
    if (im == 0) return formatNum(re);
    final String i = im.abs() == 1 ? 'i' : '${formatNum(im.abs())}i';
    if (re == 0) return im < 0 ? '-$i' : i;
    return '${formatNum(re)} ${im < 0 ? '-' : '+'} $i';
  }
}

// ------------------------------------------------------------- statistics
List<double> parseList(String t) {
  final List<double> out = <double>[];
  for (final String s in t.split(RegExp(r'[\s,;]+'))) {
    if (s.isEmpty) continue;
    final double? v = double.tryParse(s);
    if (v == null) throw CalcError('"$s" is not a number');
    out.add(v);
  }
  if (out.isEmpty) throw const CalcError('Type some numbers first');
  return out;
}

class Stats {
  final List<double> x; // sorted
  Stats(List<double> v) : x = <double>[...v]..sort();
  int get n => x.length;
  double get sum => x.fold(0, (double a, double b) => a + b);
  double get mean => sum / n;
  double get median => quantile(.5);
  double quantile(double p) {
    final double i = p * (n - 1);
    final int lo = i.floor();
    return lo + 1 >= n ? x[lo] : x[lo] + (i - lo) * (x[lo + 1] - x[lo]);
  }

  double get _ss =>
      x.fold(0, (double a, double b) => a + (b - mean) * (b - mean));
  double get sdPopulation => math.sqrt(_ss / n);
  double? get sdSample => n < 2 ? null : math.sqrt(_ss / (n - 1));
  List<double> get modes {
    final Map<double, int> c = <double, int>{};
    for (final double v in x) {
      c[v] = (c[v] ?? 0) + 1;
    }
    final int top = c.values.reduce(math.max);
    return top == 1
        ? <double>[]
        : <double>[
            for (final MapEntry<double, int> e in c.entries)
              if (e.value == top) e.key,
          ];
  }
}

/// Best straight line y = m x + c, with r squared.
({double m, double c, double r2}) regression(List<double> x, List<double> y) {
  if (x.length != y.length) {
    throw const CalcError('X and Y need the same count');
  }
  if (x.length < 2) throw const CalcError('Use at least two points');
  final int n = x.length;
  final double mx = x.reduce((double a, double b) => a + b) / n;
  final double my = y.reduce((double a, double b) => a + b) / n;
  double sxy = 0, sxx = 0, syy = 0;
  for (int i = 0; i < n; i++) {
    sxy += (x[i] - mx) * (y[i] - my);
    sxx += (x[i] - mx) * (x[i] - mx);
    syy += (y[i] - my) * (y[i] - my);
  }
  if (sxx == 0) throw const CalcError('All X values are the same');
  final double m = sxy / sxx;
  return (m: m, c: my - m * mx, r2: syy == 0 ? 1 : sxy * sxy / (sxx * syy));
}

// --------------------------------------------------------------- calculus
double derivative(double Function(double) f, double x) {
  // Richardson extrapolation: accurate to about ten digits.
  double h = 1e-2 * math.max(1, x.abs());
  final List<List<double>> d = <List<double>>[];
  for (int i = 0; i < 6; i++) {
    final List<double> row = <double>[(f(x + h) - f(x - h)) / (2 * h)];
    double p = 4;
    for (int j = 1; j <= i; j++) {
      row.add(row[j - 1] + (row[j - 1] - d[i - 1][j - 1]) / (p - 1));
      p *= 4;
    }
    d.add(row);
    h /= 2;
  }
  final double r = d.last.last;
  if (r.isNaN || r.isInfinite) {
    throw const CalcError('The slope is not defined at this point');
  }
  return _snap(r);
}

double _snap(double r) {
  final double n = r.roundToDouble();
  return (r - n).abs() < 1e-9 * math.max(1, r.abs()) ? n : r;
}

double integrate(double Function(double) f, double a, double b) {
  double s(double a, double fa, double b, double fb, double fm) =>
      (b - a) / 6 * (fa + 4 * fm + fb);
  double go(
    double a,
    double fa,
    double b,
    double fb,
    double m,
    double fm,
    double whole,
    double eps,
    int depth,
  ) {
    final double l = (a + m) / 2, r = (m + b) / 2, fl = f(l), fr = f(r);
    if (fl.isNaN || fr.isNaN) {
      throw const CalcError('The function is not defined on this whole range');
    }
    final double x = s(a, fa, m, fm, fl), y = s(m, fm, b, fb, fr);
    final double e = x + y - whole;
    if (depth <= 0 || e.abs() <= 15 * eps) return x + y + e / 15;
    return go(a, fa, m, fm, l, fl, x, eps / 2, depth - 1) +
        go(m, fm, b, fb, r, fr, y, eps / 2, depth - 1);
  }

  double t = 0;
  const int parts = 16;
  for (int i = 0; i < parts; i++) {
    final double p = a + (b - a) * i / parts, q = a + (b - a) * (i + 1) / parts;
    final double m = (p + q) / 2, fp = f(p), fq = f(q), fm = f(m);
    if (fp.isNaN || fq.isNaN || fm.isNaN) {
      throw const CalcError('The function is not defined on this whole range');
    }
    t += go(p, fp, q, fq, m, fm, s(p, fp, q, fq, fm), 1e-11, 18);
  }
  return _snap(t);
}

// ---------------------------------------------------------------- finance
double emi(double principal, double yearlyRate, int months) {
  final double r = yearlyRate / 1200;
  if (r == 0) return principal / months;
  final double p = math.pow(1 + r, months).toDouble();
  return principal * r * p / (p - 1);
}

class YearRow {
  final int year;
  final double principal, interest, balance;
  const YearRow(this.year, this.principal, this.interest, this.balance);
}

List<YearRow> emiSchedule(double principal, double rate, int months) {
  final double e = emi(principal, rate, months), r = rate / 1200;
  double bal = principal, p = 0, i = 0;
  final List<YearRow> out = <YearRow>[];
  for (int m = 1; m <= months; m++) {
    final double it = bal * r;
    i += it;
    p += e - it;
    bal -= e - it;
    if (m % 12 == 0 || m == months) {
      out.add(YearRow((m / 12).ceil(), p, i, bal.abs() < .005 ? 0 : bal));
      p = i = 0;
    }
  }
  return out;
}

/// Monthly investment at the start of each month.
double sipValue(double monthly, double yearlyRate, int months) {
  final double r = yearlyRate / 1200;
  if (r == 0) return monthly * months;
  return monthly * ((math.pow(1 + r, months) - 1) / r) * (1 + r);
}

// ------------------------------------------------------------------ dates
({int y, int m, int d}) ageBetween(DateTime from, DateTime to) {
  int y = to.year - from.year, m = to.month - from.month, d = to.day - from.day;
  if (d < 0) {
    m--;
    d += DateTime(to.year, to.month, 0).day;
    if (d < 0) d = 0;
  }
  if (m < 0) {
    y--;
    m += 12;
  }
  return (y: y, m: m, d: d);
}

/// Whole days, safe across daylight-saving changes.
int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

// ------------------------------------------------------------- programmer
/// Two's complement view of [v] in [bits] bits.
BigInt wrapBits(BigInt v, int bits) => v.toUnsigned(bits);

String groupEvery(String s, int n) {
  final StringBuffer b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % n == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}
