import 'package:calcdost/engine/calc.dart';
import 'package:calcdost/engine/notebook.dart';
import 'package:flutter_test/flutter_test.dart';

String line(String s) => compute(<String>[s]).last.answer;
String last(List<String> l) => compute(l).last.answer;
String err(String s) => compute(<String>[s]).last.error ?? '';

void main() {
  setUp(() {
    useDegrees = true;
    calcFormat
      ..digits = 10
      ..grouping = Grouping.indian;
  });
  void eq(String a, String b) => test(a, () => expect(line(a), b));

  group('arithmetic', () {
    eq('2+3*4', '14');
    eq('(2+3)×4', '20');
    eq('2^3^2', '512');
    eq('-2^2', '-4');
    eq('2^-1', '0.5');
    eq('10-4-3', '3');
    eq('100/5/2', '10');
    eq('0.1+0.2', '0.3');
    eq('0.3-0.1-0.2', '0');
    eq('1,20,000 + 5', '1,20,005');
    eq('12,345,678', '1,23,45,678');
    eq('17 mod 5', '2');
    eq('5!', '120');
    eq('2pi', '6.283185307');
    eq('3(4+1)', '15');
    eq('(2)(3)', '6');
    eq('1/3', '0.3333333333');
    eq('2e3', '2,000');
    eq('₹500 + ₹250', '750');
    eq('1/0.00000001', '10,00,00,000');
    eq('2^60', '1.152921505 × 10¹⁸');
    eq('0.000000001', '1 × 10⁻⁹');
    eq('0.05', '0.05');
    eq('123456.789', '1,23,456.789');
  });
  group('percent the way people say it', () {
    eq('2500 + 18%', '2,950');
    eq('2500 - 10%', '2,250');
    eq('18% of 2500', '450');
    eq('20% off 900', '720');
    eq('18% on 1000', '1,180');
    eq('50%', '0.5');
    eq('2 lakh + 5%', '2,10,000');
    eq('1.5 crore', '1,50,00,000');
    eq('200 * 10%', '20');
  });
  group('functions', () {
    eq('sin 30', '0.5');
    eq('sin(180)', '0');
    eq('cos(60)', '0.5');
    eq('tan 45', '1');
    eq('asin(1)', '90');
    eq('log 1000', '3');
    eq('log(8,2)', '3');
    eq('ln(e)', '1');
    eq('√(81)', '9');
    eq('sqrt 16 + 1', '5');
    eq('cbrt(27)', '3');
    eq('root(32,5)', '2');
    eq('hcf(12,18)', '6');
    eq('lcm(4,6,10)', '60');
    eq('ncr(5,2)', '10');
    eq('npr(5,2)', '20');
    eq('max(3,9,4)', '9');
    eq('median(4,1,3,2)', '2.5');
    eq('round(3.14159,2)', '3.14');
    eq('max(1200,1500)', '1,500');
  });
  group('units', () {
    eq('5 km + 300 m', '5.3 km');
    eq('60 km/h * 2 h', '120 km');
    eq('5 ft to cm', '152.4 cm');
    eq('5 feet in cm', '152.4 cm');
    eq('120 km / 2 h', '60 km/h');
    eq('2 h + 30 min', '2.5 h');
    eq('3 m * 4 m', '12 m²');
    eq('500 g * 4', '2,000 g');
    eq('1 GB / 4', '0.25 GB');
    eq('250 g to kg', '0.25 kg');
    eq('100 m^2 to sqft', '1,076.391042 sqft');
    test('mixing units is refused', () {
      expect(err('5 km + 2 kg'), contains('cannot be added'));
      expect(err('5 km + 2'), contains('unit'));
    });
  });
  group('errors are friendly', () {
    test('messages', () {
      expect(err('5/0'), 'Cannot divide by zero');
      expect(err('sqrt(-4)'), contains('No real'));
      expect(err('5 +'), 'Keep typing');
      expect(err('2+3)'), 'One bracket too many');
      expect(err('foo * 2'), contains('foo'));
      expect(err('171!'), contains('too large'));
      expect(err('1.2.3'), contains('decimal'));
      expect(compute(<String>['buy milk']).first.error, isNull);
    });
    test('never crashes on random input', () {
      const String chars = '0123456789+-*/^()!%=,.√πabkmgsin# :';
      int seed = 7;
      for (int n = 0; n < 4000; n++) {
        final StringBuffer b = StringBuffer();
        for (int i = 0; i < 1 + n % 14; i++) {
          seed = (seed * 1103515245 + 12345) & 0x7fffffff;
          b.write(chars[(seed >> 8) % chars.length]);
        }
        compute(<String>['a = 5', b.toString()]);
      }
    });
  });
  group('notebook', () {
    test('variables flow down', () {
      final List<LineResult> r = compute(<String>[
        'rent = 12000',
        'food = 6500',
        'rent + food',
      ]);
      expect(r.last.answer, '18,500');
      expect(r.last.uses, <int>[0, 1]);
      expect(
        last(<String>['rent = 15000', 'food = 6500', 'rent + food']),
        '21,500',
      );
    });
    test('names ignore case, and may shadow units', () {
      expect(last(<String>['Rent = 5', 'rent * 2']), '10');
      expect(last(<String>['m = 3', '2 m']), '6');
    });
    test('sum, avg, ans, line numbers', () {
      expect(last(<String>['10', '20', '30', 'sum']), '60');
      expect(last(<String>['10', '20', '30', 'avg']), '20');
      expect(last(<String>['10', '', '20', '30', 'total']), '50');
      expect(last(<String>['10', '20', 'sum', '5', 'sum']), '5');
      expect(last(<String>['8', 'ans * 2']), '16');
      expect(last(<String>['8', '9', 'line1 + 1']), '9');
    });
    test('labels', () {
      expect(last(<String>['Lunch: 450', 'Cab: 200', 'sum']), '650');
    });
    test('a later name cannot be used early', () {
      expect(compute(<String>['a + 1', 'a = 2']).first.error, contains('a'));
    });
    test('reserved names', () => expect(err('sin = 4'), contains('already')));
    test('templates all calculate', () {
      kTemplates.forEach((String n, List<String> l) {
        for (final LineResult r in compute(l)) {
          expect(r.error, isNull, reason: '$n: ${r.text}');
        }
      });
      expect(last(kTemplates['Trip split']!), '4,550');
      expect(last(kTemplates['Shop bill with GST']!), '1,348.74');
    });
  });
  group('working', () {
    List<String> st(List<String> l) => stepsFor(compute(l), l.length - 1);
    test('one operation at a time', () {
      expect(st(<String>['(2+3)*4-6/2']), <String>[
        '= 5 × 4 - 6 ÷ 2',
        '= 20 - 6 ÷ 2',
        '= 20 - 3',
        '= 17',
      ]);
    });
    test('puts values in first', () {
      expect(
        st(<String>['rent = 12000', 'food = 6500', 'rent + food']),
        <String>['12,000 + 6,500', '= 18,500'],
      );
    });
    test('percent stays whole', () {
      expect(st(<String>['b = 2500', 'b + 18%']), <String>[
        '2,500 + 18%',
        '= 2,950',
      ]);
    });
    test('always ends at the same answer', () {
      for (final String s in <String>[
        '2^3^2-1', '-(3+4)*2', 'sqrt(9+16)*2', '5!/3', '(1+2)/(3+4)', //
        '18% of 2500 + 10', '3-(2-1)', '8/(4/2)', '5 km + 300 m * 2',
      ]) {
        final List<LineResult> r = compute(<String>[s]);
        expect(stepsFor(r, 0).last, '= ${r.last.answer}', reason: s);
      }
    });
  });
}
