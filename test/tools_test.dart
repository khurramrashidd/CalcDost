import 'dart:math' as math;

import 'package:calcdost/engine/calc.dart';
import 'package:calcdost/engine/data.dart';
import 'package:calcdost/engine/notebook.dart';
import 'package:calcdost/engine/tools.dart';
import 'package:flutter_test/flutter_test.dart';

Fraction f(String s) => Fraction.parse(s);
void main() {
  test('fractions', () {
    expect('${f('1/2') + f('1/3')}', '5/6');
    expect('${f('1 3/4') * f('2/7')}', '1/2');
    expect('${f('3/4') / f('-3/8')}', '-2');
    expect('${f('0.75')}', '3/4');
    expect(f('7/4').mixed, '1 3/4');
    expect(f('-7/4').mixed, '-1 3/4');
    expect(() => f('1/0'), throwsA(isA<CalcError>()));
    expect(fractionSteps(f('1/2'), f('1/6'), '+').last, 'Simplify: 2/3');
  });
  test('prime factors', () {
    expect(factorText(360), '2³ × 3² × 5');
    expect(factorText(97), '97');
    expect(primeFactors(999983 * 2), <int>[2, 999983]);
  });
  test('equations', () {
    expect(solveEquation('2x + 3 = 11').answers, <String>['x = 4']);
    expect(solveEquation('x^2 - 5x + 6 = 0').answers, <String>[
      'x = 3',
      'x = 2',
    ]);
    expect(solveEquation('x^2 = 2x - 1').answers.single, contains('x = 1'));
    expect(solveEquation('x^2 + 4 = 0').answers, <String>['x = 2i', 'x = -2i']);
    expect(solveEquation('5(x-1) = 2x + 4').answers, <String>['x = 3']);
    expect(solveEquation('x + 1 = x + 2').answers, <String>['No solution']);
    expect(solveEquation('x^3 = 27').answers, <String>['x ≈ 3']);
    expect(solveEquation('0.5x = 0.35').answers, <String>['x = 0.7']);
    expect(() => solveEquation('2x + 3'), throwsA(isA<CalcError>()));
    expect(findRoots((double x) => 1 / x, -5, 5), isEmpty);
  });
  test('systems', () {
    final List<double> r = solveSystem(<List<double>>[
      <double>[1, 1, 1, 6], <double>[0, 2, 5, -4], <double>[2, 5, -1, 27], //
    ]);
    expect(r[0], closeTo(5, 1e-9));
    expect(r[1], closeTo(3, 1e-9));
    expect(r[2], closeTo(-2, 1e-9));
    expect(
      () => solveSystem(<List<double>>[
        <double>[1, 1, 2],
        <double>[2, 2, 4],
      ]),
      throwsA(predicate((Object? e) => '$e'.contains('endless'))),
    );
    expect(
      () => solveSystem(<List<double>>[
        <double>[1, 1, 2],
        <double>[2, 2, 5],
      ]),
      throwsA(predicate((Object? e) => '$e'.contains('contradict'))),
    );
  });
  test('matrices', () {
    expect(
      determinant(<List<double>>[
        <double>[1, 2],
        <double>[3, 4],
      ]),
      -2,
    );
    expect(
      determinant(<List<double>>[
        <double>[2, 0, 1],
        <double>[1, 3, 2],
        <double>[1, 1, 1],
      ]),
      0,
    );
    final Matrix a = <List<double>>[
      <double>[4, 7],
      <double>[2, 6],
    ];
    final Matrix i = matMul(a, inverse(a));
    expect(i[0][0], closeTo(1, 1e-12));
    expect(i[0][1], closeTo(0, 1e-12));
    expect(
      () => inverse(<List<double>>[
        <double>[1, 2],
        <double>[2, 4],
      ]),
      throwsA(isA<CalcError>()),
    );
    expect(
      rowReduce(<List<double>>[
        <double>[1, 2, 3],
        <double>[2, 4, 6],
      ]).rank,
      1,
    );
  });
  test('complex', () {
    expect('${const Complex(3, 2) * const Complex(1, -4)}', '11 - 10i');
    expect('${const Complex(1, 1) / const Complex(1, -1)}', 'i');
    expect(const Complex(3, 4).modulus, 5);
  });
  test('statistics', () {
    final Stats s = Stats(parseList('2, 4 4 4 5 5 7 9'));
    expect(s.mean, 5);
    expect(s.sdPopulation, 2);
    expect(s.median, 4.5);
    expect(s.modes, <double>[4]);
    final ({double c, double m, double r2}) r = regression(
      <double>[1, 2, 3],
      <double>[5, 7, 9],
    );
    expect((r.m, r.c, r.r2), (2, 3, 1));
  });
  test('calculus', () {
    expect(derivative((double x) => x * x * x, 2), 12);
    expect(derivative(math.sin, 0), closeTo(1, 1e-9));
    expect(integrate((double x) => x * x, 0, 3), 9);
    expect(integrate(math.sin, 0, math.pi), closeTo(2, 1e-9));
    expect(integrate((double x) => x, 3, 0), -4.5);
  });
  test('money', () {
    expect(emi(1000000, 8.5, 240), closeTo(8678.23, .01));
    expect(emi(12000, 0, 12), 1000);
    final List<YearRow> y = emiSchedule(500000, 9, 60);
    expect(y.length, 5);
    expect(y.last.balance, 0);
    expect(
      y.fold<double>(0, (double a, YearRow r) => a + r.principal),
      closeTo(500000, .01),
    );
    expect(sipValue(5000, 12, 120), closeTo(1161695.38, .5));
    expect(money(1234567.5), '₹12,34,567.50');
    expect(money(-250), '-₹250');
    expect(money(99.999), '₹100');
  });
  test('dates', () {
    expect(ageBetween(DateTime(2004, 2, 29), DateTime(2026, 12, 23)), (
      y: 22,
      m: 9,
      d: 24,
    ));
    expect(ageBetween(DateTime(2000, 1, 31), DateTime(2000, 3, 1)).m, 1);
    expect(daysBetween(DateTime(2026, 12, 23), DateTime(2027, 1, 1)), 9);
  });
  test('every constant and template works in a notebook', () {
    for (final (String n, String s, String v, String _) in kScience) {
      final List<LineResult> r = compute(<String>['$s = $v', '$s * 2']);
      expect(r[0].value?.v, double.parse(v), reason: n);
      expect(
        r[1].value?.v,
        closeTo(double.parse(v) * 2, double.parse(v) * 1e-9),
        reason: n,
      );
    }
    for (final MapEntry<String, List<String>> t in kTemplates.entries) {
      for (final LineResult r in compute(t.value)) {
        expect(r.error, isNull, reason: '${t.key}: ${r.text}');
      }
    }
  });
  test('bits', () {
    expect(wrapBits(BigInt.from(-1), 8).toRadixString(16), 'ff');
    expect(groupEvery('11110000', 4), '1111 0000');
  });
}
