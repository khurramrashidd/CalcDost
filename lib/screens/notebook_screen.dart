// The home screen: a page that calculates as you write.
//
// The traces on the left are the Ibtidaa Tech circuit motif doing a job:
// each answered line has a node, and wires show which lines feed the line
// you are on.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/calc.dart';
import '../engine/notebook.dart';
import '../kit/brand.dart';
import '../kit/share_kit.dart';
import '../kit/store.dart';
import '../kit/widgets.dart';
import '../state.dart';
import 'keypad.dart';

class NotebookScreen extends StatefulWidget {
  final VoidCallback openTools;
  const NotebookScreen({super.key, required this.openTools});
  @override
  State<NotebookScreen> createState() => NotebookScreenState();
}

class NotebookScreenState extends State<NotebookScreen> {
  final List<TextEditingController> _c = <TextEditingController>[];
  final List<FocusNode> _f = <FocusNode>[];
  final ScrollController _scroll = ScrollController();
  List<LineResult> _r = <LineResult>[];
  int _at = 0;
  bool _pad = true; // our keypad; off = phone keyboard
  bool _open = true; // keypad visible
  String _bookId = '';

  @override
  void initState() {
    super.initState();
    calc.addListener(_sync);
    _loadBook();
  }

  @override
  void dispose() {
    calc.removeListener(_sync);
    calc.flush();
    _clear();
    _scroll.dispose();
    super.dispose();
  }

  void _clear() {
    for (final TextEditingController c in _c) {
      c.dispose();
    }
    for (final FocusNode f in _f) {
      f.dispose();
    }
    _c.clear();
    _f.clear();
  }

  void _sync() {
    if (calc.book.id != _bookId) {
      _loadBook();
    } else {
      _r = compute(_lines);
    }
    if (mounted) setState(() {});
  }

  void _loadBook() {
    _clear();
    _bookId = calc.book.id;
    for (final String l in calc.book.lines) {
      _insertCtl(_c.length, l);
    }
    if (_c.isEmpty) _insertCtl(0, '');
    _at = _c.length - 1;
    _r = compute(_lines);
  }

  List<String> get _lines => <String>[
    for (final TextEditingController c in _c) c.text,
  ];

  void _insertCtl(int i, String text) {
    _c.insert(
      i,
      TextEditingController(text: text)
        ..selection = TextSelection.collapsed(offset: text.length),
    );
    final FocusNode f = FocusNode();
    f.addListener(() {
      final int n = _f.indexOf(f);
      if (f.hasFocus && n >= 0 && n != _at) setState(() => _at = n);
    });
    _f.insert(i, f);
  }

  void _changed() {
    calc.edited(_lines);
    setState(() => _r = compute(_lines));
  }

  /// Pasted text with several lines becomes several lines here too.
  void _typed(int i, String t) {
    if (t.contains('\n')) {
      final List<String> parts = t.split(RegExp(r'\r?\n'));
      _c[i].text = parts.first;
      for (int k = 1; k < parts.length; k++) {
        _insertCtl(i + k, parts[k]);
      }
      _focus(i + parts.length - 1);
    }
    _changed();
  }

  void _focus(int i) {
    _at = i.clamp(0, _c.length - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _at >= _f.length) return;
      _f[_at].requestFocus();
      final BuildContext? x = _f[_at].context;
      if (x != null) {
        Scrollable.ensureVisible(
          x,
          alignment: .5,
          duration: const Duration(milliseconds: 160),
        );
      }
    });
  }

  void _enter() {
    final TextEditingController c = _c[_at];
    final int p = c.selection.isValid ? c.selection.start : c.text.length;
    final String tail = c.text.substring(p);
    c.text = c.text.substring(0, p);
    _insertCtl(_at + 1, tail);
    _c[_at + 1].selection = const TextSelection.collapsed(offset: 0);
    _changed();
    _focus(_at + 1);
  }

  void _back() {
    final TextEditingController c = _c[_at];
    final TextSelection s = c.selection.isValid
        ? c.selection
        : TextSelection.collapsed(offset: c.text.length);
    if (!s.isCollapsed) {
      c.value = TextEditingValue(
        text: c.text.replaceRange(s.start, s.end, ''),
        selection: TextSelection.collapsed(offset: s.start),
      );
    } else if (s.start > 0) {
      // Whole function names go in one press.
      final Match? m = RegExp(
        r'[a-zA-Z]+\($',
      ).firstMatch(c.text.substring(0, s.start));
      final int n = m == null ? 1 : m[0]!.length;
      c.value = TextEditingValue(
        text: c.text.replaceRange(s.start - n, s.start, ''),
        selection: TextSelection.collapsed(offset: s.start - n),
      );
    } else if (_at > 0) {
      _joinUp(_at);
      return;
    }
    _changed();
  }

  void _joinUp(int i) {
    final String above = _c[i - 1].text;
    _c[i - 1].value = TextEditingValue(
      text: above + _c[i].text,
      selection: TextSelection.collapsed(offset: above.length),
    );
    _c.removeAt(i).dispose();
    final FocusNode f = _f.removeAt(i);
    WidgetsBinding.instance.addPostFrameCallback((_) => f.dispose());
    _at = i - 1;
    _changed();
    _focus(i - 1);
  }

  void insert(String t) {
    final TextEditingController c = _c[_at];
    final TextSelection s = c.selection.isValid
        ? c.selection
        : TextSelection.collapsed(offset: c.text.length);
    c.value = TextEditingValue(
      text: c.text.replaceRange(s.start, s.end, t),
      selection: TextSelection.collapsed(offset: s.start + t.length),
    );
    _changed();
  }

  /// Used by tools: puts a result on a new line at the end.
  void addLine(String t) {
    if (_c.last.text.trim().isEmpty) {
      _c.last.text = t;
    } else {
      _insertCtl(_c.length, t);
    }
    _insertCtl(_c.length, '');
    _changed();
    _focus(_c.length - 1);
  }

  void _key(String k) {
    tick();
    switch (k) {
      case 'back':
        _back();
      case 'enter':
        _enter();
      case 'left' || 'right':
        final TextEditingController c = _c[_at];
        final int p = c.selection.isValid ? c.selection.start : c.text.length;
        c.selection = TextSelection.collapsed(
          offset: (p + (k == 'left' ? -1 : 1)).clamp(0, c.text.length),
        );
      case 'abc':
        _setPad(false);
      case 'hide':
        setState(() => _open = false);
        FocusScope.of(context).unfocus();
      case 'deg':
        calc.setFormat(degrees: !useDegrees);
      default:
        insert(k);
    }
  }

  void _setPad(bool on) {
    FocusScope.of(context).unfocus();
    setState(() {
      _pad = on;
      _open = true;
    });
    _focus(_at);
  }

  void clearAll() {
    final List<String> old = _lines;
    _clear();
    _insertCtl(0, '');
    _changed();
    _focus(0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Page cleared'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (!mounted) return;
            _clear();
            for (final String l in old) {
              _insertCtl(_c.length, l);
            }
            _at = _c.length - 1;
            _changed();
          },
        ),
      ),
    );
  }

  void shareAll() {
    final List<LineResult> r = _r;
    final List<ShareRow> rows = <ShareRow>[];
    for (int i = 0; i < r.length; i++) {
      final LineResult l = r[i];
      final String t = l.text.trim();
      if (t.isEmpty || l.error != null) continue;
      if (l.heading || l.value == null) {
        rows.add(ShareRow(t.replaceFirst(RegExp(r'^(#+|//)\s*'), ''), ''));
        continue;
      }
      // "rent = 12000" needs no second 12,000 beside it.
      final bool plain = l.name != null && l.node is NumNode;
      rows.add(
        ShareRow(
          plain ? l.name! : t,
          l.answer,
          strong: i == r.lastIndexWhere((LineResult x) => x.value != null),
          steps: stepsFor(r, i),
        ),
      );
    }
    if (rows.isEmpty) {
      toast(context, 'Write something first, then share it');
      return;
    }
    showShare(context, ShareDoc(calc.book.title, rows));
  }

  void _showLine(int i) {
    final LineResult l = _r[i];
    if (l.value == null) return;
    tick();
    final List<String> steps = stepsFor(_r, i);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext s) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l.text.trim(),
                style: TextStyle(fontSize: 17, color: Brand.of(context).muted),
              ),
              const SizedBox(height: 4),
              SelectableText(
                l.answer,
                style: const TextStyle(
                  fontSize: 34,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  fontFeatures: kTabular,
                ),
              ),
              if (steps.isNotEmpty) ...<Widget>[
                const SectionTitle('Working'),
                for (final String t in steps)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      t,
                      style: const TextStyle(
                        fontSize: 18,
                        fontFeatures: kTabular,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.copy_rounded, size: 19),
                      label: const Text('Copy'),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: l.answer));
                        Navigator.pop(s);
                        toast(context, 'Copied ${l.answer}');
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.share_outlined, size: 19),
                      label: const Text('Share'),
                      onPressed: () {
                        Navigator.pop(s);
                        showShare(
                          context,
                          ShareDoc(calc.book.title, <ShareRow>[
                            ShareRow(
                              l.text.trim(),
                              l.answer,
                              strong: true,
                              steps: steps,
                            ),
                          ]),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Brand b = Brand.of(context);
    final bool phoneKeys = !_pad && MediaQuery.viewInsetsOf(context).bottom > 0;
    return Column(
      children: <Widget>[
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() => _open = true);
              if (_c.last.text.trim().isNotEmpty) {
                _insertCtl(_c.length, '');
                _changed();
              }
              _focus(_c.length - 1);
            },
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.only(top: 6, bottom: 80),
              itemCount: _c.length,
              itemBuilder: (BuildContext context, int i) => _line(i, b),
            ),
          ),
        ),
        if (_pad && _open)
          CalcKeypad(onKey: _key)
        else if (phoneKeys)
          _Strip(onKey: _key, onPad: () => _setPad(true))
        else
          _DockBar(
            onKeys: () => _setPad(true),
            onTools: widget.openTools,
            onShare: shareAll,
          ),
      ],
    );
  }

  Widget _line(int i, Brand b) {
    final LineResult r = i < _r.length ? _r[i] : const LineResult('');
    final bool on = i == _at;
    final LineResult cur = _at < _r.length ? _r[_at] : const LineResult('');
    final int first = cur.uses.isEmpty ? _at : cur.uses.first;
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Container(
      key: ValueKey<FocusNode>(_f[i]),
      color: on ? b.soft.withValues(alpha: .55) : null,
      child: CustomPaint(
        painter: _Trace(
          node: r.value != null,
          active: on,
          feeds: cur.uses.contains(i),
          wire: i >= first && i <= _at && cur.uses.isNotEmpty,
          top: i == first,
          end: on,
          idle: b.line,
          colour: cs.primary,
          accent: b.accent,
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 46, right: 16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CallbackShortcuts(
                      bindings: <ShortcutActivator, VoidCallback>{
                        const SingleActivator(LogicalKeyboardKey.enter): _enter,
                        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                            _focus(_at - 1),
                        const SingleActivator(
                          LogicalKeyboardKey.arrowDown,
                        ): () =>
                            _focus(_at + 1),
                      },
                      child: TextField(
                        key: ValueKey<String>('line-$i'),
                        controller: _c[i],
                        focusNode: _f[i],
                        // none = our keypad is in charge
                        keyboardType: _pad
                            ? TextInputType.none
                            : TextInputType.text,
                        minLines: 1,
                        maxLines: 4,
                        showCursor: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                        onEditingComplete: () {},
                        onSubmitted: (_) => _enter(),
                        onTap: () => setState(() => _open = true),
                        onChanged: (String t) => _typed(i, t),
                        style: TextStyle(
                          fontSize: r.heading ? 19 : 20,
                          fontWeight: r.heading
                              ? FontWeight.w800
                              : FontWeight.w500,
                          fontFeatures: kTabular,
                        ),
                        decoration: InputDecoration(
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 13,
                          ),
                          hintText: _c.length == 1
                              ? 'Try  rent = 12000  or  18% of 2500'
                              : null,
                        ),
                      ),
                    ),
                    if (r.error != null &&
                        r.error!.isNotEmpty &&
                        !(on && r.error == 'Keep typing'))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          r.error!,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: on
                                ? b.muted
                                : (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? const Color(0xFFFF9B8A)
                                      : const Color(0xFFB3261E)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (r.value != null) ...<Widget>[
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .46,
                  ),
                  child: InkWell(
                    key: ValueKey<String>('answer-$i'),
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => _showLine(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 10,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          r.answer,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            fontFeatures: kTabular,
                            color: cs.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Trace extends CustomPainter {
  final bool node, active, feeds, wire, top, end;
  final Color idle, colour, accent;
  const _Trace({
    required this.node,
    required this.active,
    required this.feeds,
    required this.wire,
    required this.top,
    required this.end,
    required this.idle,
    required this.colour,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size s) {
    const double x = 14, nx = 29;
    final double y = math.min(s.height / 2, 25);
    final Paint p = Paint()
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..color = idle;
    canvas.drawLine(const Offset(x, 0), Offset(x, s.height), p);
    if (wire) {
      p.color = colour;
      canvas.drawLine(
        Offset(x, top ? y + (nx - x) : 0),
        Offset(x, end ? y - (nx - x) : s.height),
        p,
      );
    }
    if (feeds || (wire && end)) {
      // The logo's 45 degree branch: up into a source, down into the user.
      p.color = colour;
      canvas.drawLine(
        Offset(x, y + (feeds ? nx - x : x - nx)),
        Offset(nx, y),
        p,
      );
    }
    if (node) {
      canvas.drawCircle(
        Offset(nx, y),
        active ? 6 : 5,
        Paint()..color = active ? accent : (feeds ? colour : idle),
      );
    }
  }

  @override
  bool shouldRepaint(_Trace o) => true;
}

class _DockBar extends StatelessWidget {
  final VoidCallback onKeys, onTools, onShare;
  const _DockBar({
    required this.onKeys,
    required this.onTools,
    required this.onShare,
  });
  @override
  Widget build(BuildContext context) {
    final Brand b = Brand.of(context);
    Widget item(String id, IconData i, String t, VoidCallback f) => Expanded(
      child: InkWell(
        key: ValueKey<String>(id),
        onTap: f,
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(i, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                t,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: b.card,
        border: Border(top: BorderSide(color: b.line)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: <Widget>[
            item('dock-keys', Icons.dialpad, 'Keypad', onKeys),
            item('dock-tools', Icons.handyman_outlined, 'Tools', onTools),
            item('dock-share', Icons.share_outlined, 'Share', onShare),
          ],
        ),
      ),
    );
  }
}

/// Maths signs above the phone keyboard.
class _Strip extends StatelessWidget {
  final ValueChanged<String> onKey;
  final VoidCallback onPad;
  const _Strip({required this.onKey, required this.onPad});
  @override
  Widget build(BuildContext context) => Container(
    color: Brand.of(context).card,
    height: 48,
    child: Row(
      children: <Widget>[
        IconButton(onPressed: onPad, icon: const Icon(Icons.dialpad)),
        for (final String k in <String>['=', '+', '-', '×', '÷', '%', '('])
          Expanded(
            child: InkWell(
              onTap: () => onKey(k),
              child: Center(
                child: Text(
                  k,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
