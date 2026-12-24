// Notebooks and calculator options, saved on the phone.
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'engine/calc.dart';
import 'engine/notebook.dart';
import 'kit/store.dart';

class CalcState extends ChangeNotifier {
  List<Notebook> books = <Notebook>[];
  late Notebook book;
  Timer? _save;

  void load() {
    calcFormat
      ..digits = (Store.integer('calc.digits') ?? 10).clamp(4, 14)
      ..grouping = Grouping.values.firstWhere(
        (Grouping g) => g.name == Store.str('calc.group'),
        orElse: () => Grouping.indian,
      );
    useDegrees = Store.flag('calc.deg', or: true);
    final dynamic j = Store.json('calc.books', <dynamic>[]);
    books = <Notebook>[
      if (j is List)
        for (final dynamic b in j) ?Notebook.from(b),
    ];
    if (books.isEmpty) {
      books = <Notebook>[
        Notebook(
          id: 'first',
          title: 'My first notebook',
          edited: DateTime.now(),
          lines: <String>[
            'rent = 12000', 'food = 6500', 'rent + food', '18% of 2500', //
            '',
          ],
        ),
      ];
    }
    final String? open = Store.str('calc.open');
    book = books.firstWhere(
      (Notebook b) => b.id == open,
      orElse: () => books.first,
    );
    notifyListeners();
  }

  void _write() {
    Store.putJson('calc.books', <Map<String, Object>>[
      for (final Notebook b in books) b.toJson(),
    ]);
    Store.put('calc.open', book.id);
  }

  /// Typing saves shortly after the last key, not on every key.
  void edited(List<String> lines) {
    book
      ..lines = lines
      ..edited = DateTime.now();
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 500), _write);
  }

  void flush() {
    _save?.cancel();
    _write();
  }

  void open(Notebook b) {
    book = b;
    flush();
    notifyListeners();
  }

  void create(String title, [List<String>? lines]) {
    book = Notebook(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      lines: <String>[...?lines, if (lines == null) ''],
      edited: DateTime.now(),
    );
    books.insert(0, book);
    flush();
    notifyListeners();
  }

  void change(Notebook b, {String? title, String? folder}) {
    b
      ..title = title ?? b.title
      ..folder = folder ?? b.folder;
    flush();
    notifyListeners();
  }

  void delete(Notebook b) {
    books.remove(b);
    if (books.isEmpty) {
      create('Notebook');
      return;
    }
    if (book == b) book = books.first;
    flush();
    notifyListeners();
  }

  void undoDelete(Notebook b, int at) {
    books.insert(at.clamp(0, books.length), b);
    flush();
    notifyListeners();
  }

  void setFormat({int? digits, Grouping? grouping, bool? degrees}) {
    if (digits != null) calcFormat.digits = digits;
    if (grouping != null) calcFormat.grouping = grouping;
    if (degrees != null) useDegrees = degrees;
    Store.put('calc.digits', calcFormat.digits);
    Store.put('calc.group', calcFormat.grouping.name);
    Store.put('calc.deg', useDegrees);
    notifyListeners();
  }
}

final CalcState calc = CalcState();
