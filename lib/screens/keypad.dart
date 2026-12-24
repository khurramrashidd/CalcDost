// The keypad that slides up under the notebook. Swipe for functions.
import 'package:flutter/material.dart';

import '../engine/calc.dart';
import '../kit/brand.dart';

class CalcKeypad extends StatefulWidget {
  final ValueChanged<String> onKey;
  const CalcKeypad({super.key, required this.onKey});
  @override
  State<CalcKeypad> createState() => _CalcKeypadState();
}

class _CalcKeypadState extends State<CalcKeypad> {
  int _page = 0;

  // label|what it types (when different)
  static const List<List<String>> _num = <List<String>>[
    <String>['7', '8', '9', '÷', '%'],
    <String>['4', '5', '6', '×', '('],
    <String>['1', '2', '3', '-', ')'],
    <String>['.', '0', '=| = ', '+', 'enter'],
  ];
  static const List<List<String>> _fn = <List<String>>[
    <String>['sin|sin(', 'cos|cos(', 'tan|tan(', 'deg', '^'],
    <String>['sin⁻¹|asin(', 'cos⁻¹|acos(', 'tan⁻¹|atan(', '√|√(', 'x²|²'],
    <String>['ln|ln(', 'log|log(', '|x||abs(', 'x!|!', 'π'],
    <String>['nCr|ncr(', 'HCF|hcf(', 'LCM|lcm(', ',', 'enter'],
  ];
  static const List<List<String>> _more = <List<String>>[
    <String>['sum', 'avg', 'ans', 'of| of ', 'off| off '],
    <String>['lakh| lakh', 'crore| crore', 'mod| mod ', 'to| to ', '#|# '],
    <String>['km| km', 'm| m', 'cm| cm', 'ft| ft', 'e'],
    <String>['kg| kg', 'g| g', 'h| h', 'min| min', 'enter'],
  ];

  @override
  Widget build(BuildContext context) {
    final Brand b = Brand.of(context);
    final ColorScheme cs = Theme.of(context).colorScheme;
    final double h = MediaQuery.sizeOf(context).height;
    final double keyH = (h * .062).clamp(40, 56);
    final List<List<String>> rows = <List<List<String>>>[
      _num,
      _fn,
      _more,
    ][_page];

    Widget tab(int i, String t) => InkWell(
      key: ValueKey<String>('pad-$i'),
      onTap: () => setState(() => _page = i),
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              width: 3,
              color: _page == i ? b.accent : Colors.transparent,
            ),
          ),
        ),
        child: Text(
          t,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: _page == i ? cs.onSurface : b.muted,
          ),
        ),
      ),
    );
    // Shares the row equally, so it fits the narrowest phones.
    Widget small(String k, IconData i, String tip) => Expanded(
      child: IconButton(
        key: ValueKey<String>('k-$k'),
        tooltip: tip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minHeight: 42),
        icon: Icon(i, size: 23),
        onPressed: () => widget.onKey(k),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: b.card,
        border: Border(top: BorderSide(color: b.line)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: MediaQuery.withNoTextScaling(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const SizedBox(width: 4),
                  tab(0, '123'),
                  tab(1, 'f(x)'),
                  tab(2, 'Words'),
                  small('abc', Icons.keyboard_alt_outlined, 'Phone keyboard'),
                  small('left', Icons.chevron_left, 'Move left'),
                  small('right', Icons.chevron_right, 'Move right'),
                  small('back', Icons.backspace_outlined, 'Delete'),
                  small('hide', Icons.keyboard_arrow_down, 'Hide keypad'),
                ],
              ),
              GestureDetector(
                onHorizontalDragEnd: (DragEndDetails d) {
                  final double v = d.primaryVelocity ?? 0;
                  if (v.abs() < 200) return;
                  setState(
                    () => _page = (_page + (v < 0 ? 1 : -1)).clamp(0, 2),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Column(
                    children: <Widget>[
                      for (final List<String> row in rows)
                        Row(
                          children: <Widget>[
                            for (final String k in row)
                              Expanded(child: _key(k, keyH, b, cs)),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _key(String spec, double h, Brand b, ColorScheme cs) {
    final int cut = spec.lastIndexOf('|');
    String label = cut > 0 ? spec.substring(0, cut) : spec;
    final String out = cut > 0 ? spec.substring(cut + 1) : spec;
    if (spec == 'deg') label = useDegrees ? 'DEG' : 'RAD';
    final bool digit = RegExp(r'^[0-9.]$').hasMatch(label);
    final bool enter = spec == 'enter';
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: enter ? b.accent : (digit ? Colors.transparent : b.soft),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: digit ? BorderSide(color: b.line, width: 1.3) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey<String>('key-$label'),
          onTap: () => widget.onKey(out),
          child: SizedBox(
            height: h,
            child: Center(
              child: enter
                  ? const Icon(
                      Icons.keyboard_return,
                      color: kInk,
                      semanticLabel: 'New line',
                    )
                  : Text(
                      label,
                      style: TextStyle(
                        fontSize: digit ? 23 : (label.length > 2 ? 16 : 21),
                        fontWeight: FontWeight.w600,
                        color: digit ? cs.onSurface : cs.primary,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
