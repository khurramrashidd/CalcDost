// The list of tools, grouped, with search. Most tools share one layout
// (kit/form_tool.dart); the rest have a screen of their own.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../engine/calc.dart';
import '../engine/tools.dart';
import '../kit/brand.dart';
import '../kit/dates.dart';
import '../kit/form_tool.dart';
import '../kit/share_kit.dart';
import '../kit/widgets.dart';
import 'graph_screen.dart';
import 'lists_screen.dart';
import 'matrix_screen.dart';
import 'practice_screen.dart';
import 'programmer_screen.dart';

class Tool {
  final String group, name, words;
  final IconData icon;
  final Widget Function(void Function(String line) toNotebook) build;
  const Tool(this.group, this.name, this.icon, this.build, [this.words = '']);
}

ShareRow _big(String k, String v) => ShareRow(k, v, strong: true);
String _f(double v) => formatNum(v);
const FieldKind _pick = FieldKind.pick;
const FieldKind _text = FieldKind.text;
const FieldKind _signed = FieldKind.signed;

int _int(FormValues v, String id, String label, {int max = 1000000000}) {
  final double d = v.number(id);
  if (d != d.roundToDouble() || d < 1 || d > max) {
    throw FormatException('$label must be a whole number from 1');
  }
  return d.toInt();
}

int _months(FormValues v) {
  final double n = v.positive('time', 'Time');
  final int m = (v.text('unit') == 'y' ? n * 12 : n).round();
  if (m < 1 || m > 1200) {
    throw const FormatException('Time must be between 1 month and 100 years');
  }
  return m;
}

const List<Field> _time = <Field>[
  Field('time', 'Time', '5'),
  Field(
    'unit',
    '',
    'y',
    kind: _pick,
    options: <String, String>{'y': 'Years', 'm': 'Months'},
  ),
];

/// Builds a tool whose answer can be dropped into the open notebook.
Widget Function(void Function(String)) _form(
  String title,
  List<Field> fields,
  FormResult Function(FormValues v) compute, {
  String? help,
  String? Function(FormResult r)? line,
}) =>
    (void Function(String) add) => FormTool(
      title: title,
      fields: fields,
      compute: compute,
      help: help,
      useLabel: line == null ? null : 'Add to notebook',
      onUse: line == null
          ? null
          : (BuildContext context, FormResult r) {
              final String? l = line(r);
              if (l == null) return;
              add(l);
              toast(context, 'Added to your notebook');
            },
    );

String _plain(String v) => v.replaceAll(RegExp('[₹,]'), '');

final List<Tool> kTools = <Tool>[
  // ------------------------------------------------------------- student
  Tool(
    'Student',
    'Solve an equation',
    Icons.functions,
    _form(
      'Solve an equation',
      const <Field>[
        Field('e', 'Equation with x', 'x^2 - 5x + 6 = 0', kind: _text),
      ],
      (FormValues v) {
        final Solution s = solveEquation(v.text('e'));
        return FormResult(<ShareRow>[
          for (final String a in s.answers)
            _big(a == s.answers.first ? 'Answer' : 'or', a),
        ], steps: s.steps);
      },
      help: 'Linear, quadratic or harder. Type it the way you write it.',
    ),
    'linear quadratic roots algebra',
  ),
  Tool(
    'Student',
    'Simultaneous equations',
    Icons.drag_handle,
    (void Function(String) _) => const SystemScreen(),
    'linear system x y z',
  ),
  Tool(
    'Student',
    'Fractions',
    Icons.pie_chart_outline,
    _form(
      'Fractions',
      const <Field>[
        Field('a', 'First fraction', '1 3/4', kind: _text),
        Field(
          'op',
          '',
          '+',
          kind: _pick,
          options: <String, String>{'+': '+', '-': '-', '×': '×', '÷': '÷'},
        ),
        Field('b', 'Second fraction', '2/3', kind: _text),
      ],
      (FormValues v) {
        final Fraction a = Fraction.parse(v.text('a')),
            b = Fraction.parse(v.text('b'));
        final String op = v.text('op');
        final Fraction r = switch (op) {
          '+' => a + b,
          '-' => a - b,
          '×' => a * b,
          _ => a / b, //
        };
        return FormResult(<ShareRow>[
          _big('Answer', '$r'),
          if (r.mixed != '$r') ShareRow('Mixed number', r.mixed),
          ShareRow('Decimal', _f(r.value)),
        ], steps: fractionSteps(a, b, op));
      },
      help: 'Type 3/4, 1 3/4 or 0.75.',
    ),
  ),
  Tool(
    'Student',
    'HCF and LCM',
    Icons.join_inner,
    _form(
      'HCF and LCM',
      const <Field>[Field('n', 'Whole numbers', '24, 36, 60', kind: _text)],
      (FormValues v) {
        final List<int> n = <int>[
          for (final double d in parseList(v.text('n')))
            if (d == d.roundToDouble() && d >= 1 && d <= 1e12)
              d.toInt()
            else
              throw const FormatException('Use whole numbers from 1'),
        ];
        BigInt h = BigInt.from(n.first), l = h;
        for (final int x in n.skip(1)) {
          final BigInt b = BigInt.from(x);
          h = h.gcd(b);
          l = l ~/ l.gcd(b) * b;
        }
        return FormResult(
          <ShareRow>[
            _big('HCF', '$h'), _big('LCM', '$l'), //
          ],
          steps: <String>[for (final int x in n) '$x = ${factorText(x)}'],
        );
      },
    ),
    'gcd factor multiple',
  ),
  Tool(
    'Student',
    'Prime factors',
    Icons.account_tree_outlined,
    _form('Prime factors', const <Field>[Field('n', 'Whole number', '360')], (
      FormValues v,
    ) {
      final int n = _int(v, 'n', 'The number', max: 1000000000000);
      final List<int> p = primeFactors(n);
      int divs = 1;
      for (final int x in p.toSet()) {
        divs *= p.where((int y) => y == x).length + 1;
      }
      return FormResult(<ShareRow>[
        _big('Factors', factorText(n)),
        ShareRow('Prime?', p.length == 1 ? 'Yes' : 'No'),
        ShareRow('Number of divisors', '$divs'),
      ]);
    }),
  ),
  Tool(
    'Student',
    'Formula sheet',
    Icons.menu_book_outlined,
    (void Function(String) _) => const FormulaScreen(),
    'algebra geometry trigonometry physics chemistry',
  ),
  Tool(
    'Student',
    'Practice',
    Icons.timer_outlined,
    (void Function(String) _) => const PracticeScreen(),
    'drill quiz tables test',
  ),
  Tool(
    'Student',
    'Marks needed',
    Icons.school_outlined,
    _form(
      'Marks needed',
      const <Field>[
        Field('now', 'Average so far', '72', suffix: '%'),
        Field('w', 'Weight of the final exam', '40', suffix: '%'),
        Field('goal', 'Overall you want', '75', suffix: '%'),
      ],
      (FormValues v) {
        final double w = v.positive('w', 'Weight') / 100;
        if (w > 1) throw const FormatException('Weight cannot be over 100%');
        final double x = (v.number('goal') - v.number('now') * (1 - w)) / w;
        return FormResult(
          <ShareRow>[
            _big('Needed in the final', '${formatNum(x, digits: 4)}%'),
          ],
          note: x > 100
              ? 'That is above 100%, so this goal is out of reach.'
              : x <= 0
              ? 'You have already reached this goal.'
              : null,
        );
      },
    ),
    'final exam score needed',
  ),
  // ----------------------------------------------------------- scientist
  Tool(
    'Scientist',
    'Graphs',
    Icons.show_chart,
    (void Function(String) _) => const GraphScreen(),
    'plot curve function',
  ),
  Tool(
    'Scientist',
    'Matrices',
    Icons.grid_on,
    (void Function(String) _) => const MatrixScreen(),
    'determinant inverse transpose multiply rank',
  ),
  Tool(
    'Scientist',
    'Complex numbers',
    Icons.all_out,
    _form(
      'Complex numbers',
      const <Field>[
        Field('ar', 'First, real part', '3', kind: _signed),
        Field('ai', 'First, imaginary part', '2', kind: _signed, suffix: 'i'),
        Field(
          'op',
          '',
          '×',
          kind: _pick,
          options: <String, String>{
            '+': 'Add',
            '-': 'Subtract',
            '×': 'Multiply',
            '÷': 'Divide',
          },
        ),
        Field('br', 'Second, real part', '1', kind: _signed),
        Field('bi', 'Second, imaginary part', '-4', kind: _signed, suffix: 'i'),
      ],
      (FormValues v) {
        final Complex a = Complex(v.number('ar'), v.number('ai'));
        final Complex b = Complex(v.number('br'), v.number('bi'));
        final Complex r = switch (v.text('op')) {
          '+' => a + b,
          '-' => a - b,
          '×' => a * b,
          _ => a / b, //
        };
        return FormResult(<ShareRow>[
          _big('Answer', '$r'),
          ShareRow('Size', _f(r.modulus)),
          ShareRow('Angle', '${_f(r.degrees)}°'),
        ]);
      },
    ),
    'imaginary modulus argument polar',
  ),
  Tool(
    'Scientist',
    'Statistics',
    Icons.bar_chart,
    _form(
      'Statistics',
      const <Field>[
        Field('n', 'Numbers', '12, 15, 11, 18, 15, 20', kind: _text),
      ],
      (FormValues v) {
        final Stats s = Stats(parseList(v.text('n')));
        return FormResult(<ShareRow>[
          _big('Mean', _f(s.mean)),
          ShareRow('Median', _f(s.median)),
          ShareRow(
            'Mode',
            s.modes.isEmpty ? 'None' : s.modes.map(_f).join(', '),
          ),
          ShareRow('Count', '${s.n}'),
          ShareRow('Sum', _f(s.sum)),
          ShareRow('Smallest', _f(s.x.first)),
          ShareRow('Largest', _f(s.x.last)),
          ShareRow('Range', _f(s.x.last - s.x.first)),
          ShareRow('Quarter 1', _f(s.quantile(.25))),
          ShareRow('Quarter 3', _f(s.quantile(.75))),
          if (s.sdSample != null)
            ShareRow('Standard deviation (sample)', _f(s.sdSample!)),
          ShareRow('Standard deviation (population)', _f(s.sdPopulation)),
        ]);
      },
      help: 'Separate numbers with commas, spaces or new lines.',
    ),
    'mean median mode standard deviation variance',
  ),
  Tool(
    'Scientist',
    'Best-fit line',
    Icons.scatter_plot_outlined,
    _form(
      'Best-fit line',
      const <Field>[
        Field('x', 'X values', '1, 2, 3, 4, 5', kind: _text),
        Field('y', 'Y values', '2.1, 3.9, 6.2, 7.8, 10.1', kind: _text),
      ],
      (FormValues v) {
        final ({double c, double m, double r2}) r = regression(
          parseList(v.text('x')),
          parseList(v.text('y')),
        );
        return FormResult(<ShareRow>[
          _big(
            'Line',
            'y = ${formatNum(r.m, digits: 6)}x ${r.c < 0 ? '-' : '+'} ${formatNum(r.c.abs(), digits: 6)}',
          ),
          ShareRow('Slope', _f(r.m)),
          ShareRow('Crosses y at', _f(r.c)),
          ShareRow('R²', formatNum(r.r2, digits: 6)),
        ]);
      },
    ),
    'regression slope correlation',
  ),
  Tool(
    'Scientist',
    'Slope and area',
    Icons.area_chart_outlined,
    _form(
      'Slope and area',
      const <Field>[
        Field('f', 'f(x)', 'x^2 + 3x', kind: _text),
        Field(
          'm',
          '',
          'd',
          kind: _pick,
          options: <String, String>{'d': 'Derivative', 'i': 'Integral'},
        ),
        Field('x', 'At x', '2', kind: _signed, when: _isD),
        Field('a', 'From', '0', kind: _signed, when: _isI),
        Field('b', 'To', '3', kind: _signed, when: _isI),
      ],
      (FormValues v) {
        final double Function(double) f = compile(v.text('f'));
        if (_isD(v)) {
          final double x = v.number('x');
          return FormResult(<ShareRow>[
            _big("f'(${_f(x)})", formatNum(derivative(f, x), digits: 9)),
            ShareRow('f(${_f(x)})', _f(f(x))),
          ], note: 'Worked out numerically. Angles are in radians here.');
        }
        return FormResult(<ShareRow>[
          _big(
            'Integral',
            formatNum(integrate(f, v.number('a'), v.number('b')), digits: 9),
          ),
        ], note: 'Worked out numerically. Angles are in radians here.');
      },
    ),
    'calculus derivative integral differentiate',
  ),
  Tool(
    'Scientist',
    'Constants',
    Icons.science_outlined,
    (void Function(String) add) => ConstantsScreen(add),
    'speed of light planck avogadro gravity',
  ),
  // --------------------------------------------------------------- money
  Tool(
    'Money',
    'GST',
    Icons.receipt_long_outlined,
    _form(
      'GST',
      const <Field>[
        Field('a', 'Amount', '1000', prefix: '₹ '),
        Field(
          'm',
          '',
          'add',
          kind: _pick,
          options: <String, String>{'add': 'Add GST', 'in': 'GST is included'},
        ),
        Field('r', 'GST rate', '18', suffix: '%'),
        Field(
          's',
          '',
          'same',
          kind: _pick,
          options: <String, String>{
            'same': 'Same state',
            'other': 'Other state',
          },
        ),
      ],
      (FormValues v) {
        final double a = v.number('a'), r = v.number('r') / 100;
        final double net = v.text('m') == 'add' ? a : a / (1 + r);
        final double tax = net * r;
        return FormResult(
          <ShareRow>[
            ShareRow('Before GST', money(net)),
            if (v.text('s') == 'same') ...<ShareRow>[
              ShareRow('CGST', money(tax / 2)),
              ShareRow('SGST', money(tax / 2)),
            ] else
              ShareRow('IGST', money(tax)),
            _big('Total', money(net + tax)),
          ],
          note:
              'Rates differ by item and change over time. Type the one that applies to you.',
        );
      },
      line: (FormResult r) => 'gst_total = ${_plain(r.rows.last.value)}',
    ),
    'tax cgst sgst igst bill',
  ),
  Tool(
    'Money',
    'Loan EMI',
    Icons.home_work_outlined,
    _form(
      'Loan EMI',
      const <Field>[
        Field('p', 'Loan amount', '1000000', prefix: '₹ '),
        Field('r', 'Interest per year', '8.5', suffix: '%'),
        ..._time,
      ],
      (FormValues v) {
        final double p = v.positive('p', 'Loan amount'), r = v.number('r');
        final int m = _months(v);
        final double e = emi(p, r, m);
        final List<YearRow> y = emiSchedule(p, r, m);
        return FormResult(
          <ShareRow>[
            _big('EMI each month', money(e)),
            ShareRow('Total interest', money(e * m - p)),
            ShareRow('Total you pay', money(e * m)),
          ],
          extra: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SectionTitle('Balance year by year'),
              Panel(
                child: Column(
                  children: <Widget>[
                    for (final YearRow x in y)
                      KeyValue(
                        'After year ${x.year}',
                        money(x.balance.roundToDouble()),
                      ),
                  ],
                ),
              ),
            ],
          ),
          note: 'An estimate. Your bank may round or add charges.',
        );
      },
      line: (FormResult r) => 'emi = ${_plain(r.rows.first.value)}',
    ),
    'home car loan interest',
  ),
  Tool(
    'Money',
    'SIP',
    Icons.trending_up,
    _form(
      'SIP',
      const <Field>[
        Field('p', 'Invest every month', '5000', prefix: '₹ '),
        Field('r', 'Expected return per year', '12', suffix: '%'),
        ..._time,
      ],
      (FormValues v) {
        final int m = _months(v);
        final double p = v.positive('p', 'Amount'),
            t = sipValue(p, v.number('r'), m);
        return FormResult(
          <ShareRow>[
            _big('Value at the end', money(t.roundToDouble())),
            ShareRow('You put in', money(p * m)),
            ShareRow('Growth', money((t - p * m).roundToDouble())),
          ],
          note:
              'Returns are never guaranteed. This only shows the maths, not advice.',
        );
      },
    ),
    'mutual fund investment',
  ),
  Tool(
    'Money',
    'Simple and compound interest',
    Icons.savings_outlined,
    _form(
      'Interest',
      const <Field>[
        Field('p', 'Amount', '50000', prefix: '₹ '),
        Field('r', 'Rate per year', '7', suffix: '%'),
        ..._time,
        Field(
          'n',
          'Interest added',
          '4',
          kind: _pick,
          options: <String, String>{
            '0': 'Never (simple interest)',
            '1': 'Yearly',
            '2': 'Half-yearly',
            '4': 'Quarterly',
            '12': 'Monthly',
          },
        ),
      ],
      (FormValues v) {
        final double p = v.positive('p', 'Amount'), r = v.number('r') / 100;
        final double t = _months(v) / 12;
        final int n = int.parse(v.text('n'));
        final double e = n == 0
            ? p * (1 + r * t)
            : p * math.pow(1 + r / n, n * t);
        return FormResult(<ShareRow>[
          _big('Total at the end', money(e)),
          ShareRow('Interest', money(e - p)),
        ]);
      },
    ),
    'fd fixed deposit ci si',
  ),
  Tool(
    'Money',
    'Discount',
    Icons.sell_outlined,
    _form(
      'Discount',
      const <Field>[
        Field('p', 'Price', '2499', prefix: '₹ '),
        Field('d', 'Discount', '20', suffix: '%'),
        Field('e', 'Extra discount after that', '0', suffix: '%'),
      ],
      (FormValues v) {
        final double p = v.number('p');
        final double e =
            p * (1 - v.number('d') / 100) * (1 - v.number('e') / 100);
        return FormResult(<ShareRow>[
          _big('You pay', money(e)),
          ShareRow('You save', money(p - e)),
          if (p > 0)
            ShareRow(
              'Real discount',
              '${formatNum((p - e) / p * 100, digits: 4)}%',
            ),
        ]);
      },
    ),
    'sale offer',
  ),
  Tool(
    'Money',
    'Split a bill',
    Icons.groups_outlined,
    _form(
      'Split a bill',
      const <Field>[
        Field('b', 'Bill', '1850', prefix: '₹ '),
        Field('t', 'Tip', '5', suffix: '%'),
        Field('n', 'People', '4'),
      ],
      (FormValues v) {
        final double b = v.number('b'), t = b * v.number('t') / 100;
        final int n = _int(v, 'n', 'People', max: 1000);
        return FormResult(<ShareRow>[
          _big('Each person pays', money((b + t) / n)),
          ShareRow('Tip', money(t)),
          ShareRow('Total', money(b + t)),
        ]);
      },
    ),
    'tip restaurant friends',
  ),
  Tool(
    'Money',
    'Profit and loss',
    Icons.storefront_outlined,
    _form(
      'Profit and loss',
      const <Field>[
        Field('c', 'Cost price', '800', prefix: '₹ '),
        Field('s', 'Selling price', '1000', prefix: '₹ '),
      ],
      (FormValues v) {
        final double c = v.positive('c', 'Cost price'),
            s = v.positive('s', 'Selling price');
        return FormResult(<ShareRow>[
          _big(s >= c ? 'Profit' : 'Loss', money((s - c).abs())),
          ShareRow(
            s >= c ? 'Profit on cost' : 'Loss on cost',
            '${formatNum((s - c).abs() / c * 100, digits: 5)}%',
          ),
          ShareRow(
            'Margin on selling price',
            '${formatNum((s - c) / s * 100, digits: 5)}%',
          ),
        ]);
      },
    ),
    'margin shop business markup',
  ),
  // ------------------------------------------------------------ everyday
  Tool(
    'Everyday',
    'Percentage',
    Icons.percent,
    _form(
      'Percentage',
      const <Field>[
        Field(
          'm',
          'I want to find',
          'of',
          kind: _pick,
          options: <String, String>{
            'of': 'A% of B',
            'is': 'A is what % of B',
            'ch': 'Change from A to B',
            'whole': 'A is B% of what',
          },
        ),
        Field('a', 'A', '18', kind: _signed),
        Field('b', 'B', '2500', kind: _signed),
      ],
      (FormValues v) {
        final double a = v.number('a'), b = v.number('b');
        double nz(double x) =>
            x == 0 ? throw const FormatException('That number cannot be 0') : x;
        return switch (v.text('m')) {
          'of' => FormResult(<ShareRow>[
            _big('${_f(a)}% of ${_f(b)}', _f(a * b / 100)),
          ]),
          'is' => FormResult(<ShareRow>[
            _big('Answer', '${_f(a / nz(b) * 100)}%'),
          ]),
          'whole' => FormResult(<ShareRow>[
            _big('Answer', _f(a / nz(b) * 100)),
          ]),
          _ => FormResult(<ShareRow>[
            _big(
              b >= a ? 'Increase' : 'Decrease',
              '${_f((b - a).abs() / nz(a).abs() * 100)}%',
            ),
            ShareRow('Difference', _f(b - a)),
          ]),
        };
      },
    ),
    'percent change',
  ),
  Tool(
    'Everyday',
    'Age',
    Icons.cake_outlined,
    _form(
      'Age',
      const <Field>[
        Field('a', 'Date of birth', '2004-01-01', kind: FieldKind.date),
        Field('b', 'Age on', '', kind: FieldKind.date),
      ],
      (FormValues v) {
        final DateTime a = v.date('a'), b = v.date('b');
        if (b.isBefore(a)) {
          throw const FormatException('The second date must be later');
        }
        final ({int d, int m, int y}) g = ageBetween(a, b);
        final int days = daysBetween(a, b);
        // 29 February birthdays fall on 1 March in other years.
        DateTime next = DateTime(b.year, a.month, a.day);
        if (next.isBefore(dateOnly(b))) {
          next = DateTime(b.year + 1, a.month, a.day);
        }
        return FormResult(<ShareRow>[
          _big('Age', '${g.y} years, ${g.m} months, ${g.d} days'),
          ShareRow('Total days', _f(days.toDouble())),
          ShareRow('Total weeks', _f((days ~/ 7).toDouble())),
          ShareRow('Born on a', kDays[a.weekday - 1]),
          ShareRow(
            'Next birthday',
            'in ${daysBetween(b, next)} days, ${kDays[next.weekday - 1]}',
          ),
        ]);
      },
    ),
    'birthday years',
  ),
  Tool(
    'Everyday',
    'Days between dates',
    Icons.date_range_outlined,
    _form(
      'Days between dates',
      const <Field>[
        Field('a', 'From', '', kind: FieldKind.date),
        Field('b', 'To', '', kind: FieldKind.date),
      ],
      (FormValues v) {
        DateTime a = v.date('a'), b = v.date('b');
        if (b.isBefore(a)) (a, b) = (b, a);
        final int d = daysBetween(a, b);
        int work = 0;
        for (int i = 1; i <= d; i++) {
          if (DateTime(a.year, a.month, a.day + i).weekday != DateTime.sunday) {
            work++;
          }
        }
        final ({int d, int m, int y}) g = ageBetween(a, b);
        return FormResult(<ShareRow>[
          _big('Days', _f(d.toDouble())),
          ShareRow('Weeks and days', '${d ~/ 7} weeks, ${d % 7} days'),
          ShareRow('Years, months, days', '${g.y}, ${g.m}, ${g.d}'),
          ShareRow('Without Sundays', '$work days'),
        ]);
      },
    ),
    'date difference duration',
  ),
  Tool(
    'Everyday',
    'CGPA to percentage',
    Icons.workspace_premium_outlined,
    _form(
      'CGPA to percentage',
      const <Field>[
        Field('c', 'CGPA', '8.4'),
        Field(
          'm',
          'Rule',
          '9.5',
          kind: _pick,
          options: <String, String>{
            '9.5': 'CGPA × 9.5 (CBSE)',
            '10': 'CGPA × 10',
            '7.1': 'CGPA × 7.1 + 11 (Mumbai University)',
            '-.75': '(CGPA - 0.75) × 10 (many technical universities)',
          },
        ),
      ],
      (FormValues v) {
        final double c = v.number('c');
        if (c < 0 || c > 10) {
          throw const FormatException('CGPA is from 0 to 10');
        }
        final double p = switch (v.text('m')) {
          '9.5' => c * 9.5,
          '10' => c * 10,
          '7.1' => c * 7.1 + 11,
          _ => (c - .75) * 10, //
        };
        return FormResult(
          <ShareRow>[
            _big('Percentage', '${formatNum(math.max(0, p), digits: 5)}%'),
          ],
          note:
              'Universities use different rules. Check the one on your marksheet.',
        );
      },
    ),
    'grade gpa sgpa marks',
  ),
  Tool(
    'Everyday',
    'Fuel cost',
    Icons.local_gas_station_outlined,
    _form(
      'Fuel cost',
      const <Field>[
        Field('d', 'Distance', '240', suffix: 'km'),
        Field('m', 'Mileage', '45', suffix: 'km per litre'),
        Field('p', 'Fuel price', '104', prefix: '₹ ', suffix: 'per litre'),
      ],
      (FormValues v) {
        final double l = v.number('d') / v.positive('m', 'Mileage');
        final double c = l * v.number('p');
        return FormResult(<ShareRow>[
          _big('Fuel cost', money(c)),
          ShareRow('Fuel needed', '${formatNum(l, digits: 4)} litres'),
          if (v.number('d') > 0)
            ShareRow('Cost per km', money(c / v.number('d'))),
        ]);
      },
    ),
    'petrol diesel trip mileage bike car',
  ),
  Tool(
    'Everyday',
    'BMI',
    Icons.monitor_weight_outlined,
    _form(
      'BMI',
      const <Field>[
        Field('w', 'Weight', '65', suffix: 'kg'),
        Field('h', 'Height', '170', suffix: 'cm'),
      ],
      (FormValues v) {
        final double h = v.positive('h', 'Height') / 100;
        return FormResult(
          <ShareRow>[
            _big(
              'BMI',
              formatNum(v.positive('w', 'Weight') / (h * h), digits: 3),
            ),
          ],
          note:
              'For adults, WHO calls 18.5 to 24.9 the normal range. BMI does '
              'not see muscle, age or build, so ask a doctor before acting on it.',
        );
      },
    ),
    'body mass index health',
  ),
  // ---------------------------------------------------------- programmer
  Tool(
    'Programmer',
    'Number bases',
    Icons.memory,
    (void Function(String) _) => const BasesScreen(),
    'binary octal hex decimal',
  ),
  Tool(
    'Programmer',
    'Bitwise',
    Icons.data_object,
    (void Function(String) _) => const BitwiseScreen(),
    'and or xor not shift',
  ),
  Tool(
    'Programmer',
    'Text to codes',
    Icons.text_fields,
    _form(
      'Text to codes',
      const <Field>[Field('t', 'Text', 'Ibtidaa', kind: _text)],
      (FormValues v) {
        final List<int> r = v.raw['t']!.runes.toList();
        if (r.isEmpty) throw const FormatException('Type some text');
        return FormResult(<ShareRow>[
          ShareRow('Decimal', r.join(' ')),
          ShareRow(
            'Hex',
            r.map((int c) => c.toRadixString(16).toUpperCase()).join(' '),
          ),
          ShareRow(
            'Binary',
            r.map((int c) => c.toRadixString(2).padLeft(8, '0')).join(' '),
          ),
          ShareRow('Characters', '${r.length}'),
        ]);
      },
    ),
    'ascii unicode',
  ),
];

bool _isD(FormValues v) => v.text('m') == 'd';
bool _isI(FormValues v) => v.text('m') == 'i';

class ToolsScreen extends StatefulWidget {
  final void Function(String line) toNotebook;
  const ToolsScreen({super.key, required this.toNotebook});
  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final Brand b = Brand.of(context);
    final List<Tool> hit = <Tool>[
      for (final Tool t in kTools)
        if (_q
            .trim()
            .toLowerCase()
            .split(' ')
            .every(
              (String w) =>
                  '${t.name} ${t.group} ${t.words}'.toLowerCase().contains(w),
            ))
          t,
    ];
    final List<String> groups = <String>{
      for (final Tool t in hit) t.group,
    }.toList();
    return ToolPage(
      title: 'Tools',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            key: const Key('tool-search'),
            decoration: const InputDecoration(
              hintText: 'Search tools',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (String v) => setState(() => _q = v),
          ),
          if (hit.isEmpty)
            const Empty(Icons.search_off, 'No tool with that name'),
          for (final String g in groups) ...<Widget>[
            SectionTitle(g),
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  for (final Tool t in hit)
                    if (t.group == g)
                      ListTile(
                        key: ValueKey<String>('tool-${t.name}'),
                        leading: Icon(
                          t.icon,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(
                          t.name,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: Icon(Icons.chevron_right, color: b.muted),
                        onTap: () => push(context, t.build(widget.toNotebook)),
                      ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
