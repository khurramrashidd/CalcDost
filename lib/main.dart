import 'package:flutter/material.dart';

import 'engine/calc.dart';
import 'kit/brand.dart';
import 'kit/shell.dart';
import 'kit/widgets.dart';
import 'screens/lists_screen.dart';
import 'screens/notebook_screen.dart';
import 'screens/tools_screen.dart';
import 'state.dart';

const AppInfo kApp = AppInfo(
  name: 'CalcDost',
  tagline: 'The calculator that writes with you',
  slug: 'calcdost',
  shareLine: 'I use CalcDost, a notebook that calculates as I write.',
  accent: Color(0xFFFFC233),
  accentInk: Color(0xFF8A5A00),
  intro: <IntroPage>[
    IntroPage(
      Icons.edit_note,
      'Write it, see the answer',
      'Name your numbers and use them again. Change one, and every line that needs it follows.',
    ),
    IntroPage(
      Icons.handyman_outlined,
      'From homework to the lab',
      'Equations with steps, graphs, matrices, GST, EMI and more, all without internet.',
    ),
    IntroPage(
      Icons.share_outlined,
      'Share the full working',
      'Send a calculation with its steps as text, a picture or a PDF.',
    ),
  ],
);

Future<void> main() => runBrandApp(
  kApp,
  (_) => const HomeScreen(),
  setup: () async {
    calc.load();
    onRestored = calc.load;
  },
);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<NotebookScreenState> _nb = GlobalKey<NotebookScreenState>();

  void _tools() => push(
    context,
    ToolsScreen(toNotebook: (String l) => _nb.currentState?.addLine(l)),
  );
  void _open(String name) => push(
    context,
    kTools
        .firstWhere((Tool t) => t.name == name)
        .build((String l) => _nb.currentState?.addLine(l)),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: calc,
    builder: (BuildContext context, _) => BrandShell(
      title: calc.book.title,
      showFooter: true,
      menu: <NavItem>[
        NavItem(
          Icons.library_books_outlined,
          'Notebooks',
          () => push(context, const NotebooksScreen()),
        ),
        NavItem(Icons.handyman_outlined, 'All tools', _tools),
        NavItem(Icons.show_chart, 'Graphs', () => _open('Graphs')),
        NavItem(
          Icons.functions,
          'Solve an equation',
          () => _open('Solve an equation'),
        ),
        NavItem(Icons.receipt_long_outlined, 'GST', () => _open('GST')),
        NavItem(Icons.home_work_outlined, 'Loan EMI', () => _open('Loan EMI')),
        NavItem(
          Icons.menu_book_outlined,
          'Formula sheet',
          () => _open('Formula sheet'),
        ),
        NavItem(Icons.timer_outlined, 'Practice', () => _open('Practice')),
        NavItem(
          Icons.help_outline,
          'How to write',
          () => push(context, const HelpScreen()),
        ),
      ],
      actions: <Widget>[
        IconButton(
          key: const Key('notebooks'),
          tooltip: 'Notebooks',
          icon: const Icon(Icons.library_books_outlined),
          onPressed: () => push(context, const NotebooksScreen()),
        ),
      ],
      extraSettings: <Widget>[
        const SectionTitle('Angles'),
        Pick<bool>(
          value: useDegrees,
          options: const <bool, String>{true: 'Degrees', false: 'Radians'},
          onChanged: (bool v) => calc.setFormat(degrees: v),
        ),
        const SectionTitle('Commas'),
        Pick<Grouping>(
          value: calcFormat.grouping,
          options: const <Grouping, String>{
            Grouping.indian: '1,00,000',
            Grouping.international: '100,000',
            Grouping.none: 'None',
          },
          onChanged: (Grouping v) => calc.setFormat(grouping: v),
        ),
        const SectionTitle('Digits in answers'),
        Pick<int>(
          value: calcFormat.digits,
          options: const <int, String>{
            6: '6',
            8: '8',
            10: '10',
            12: '12',
            14: '14',
          },
          onChanged: (int v) => calc.setFormat(digits: v),
        ),
        const SectionTitle('This page'),
        OutlinedButton(
          onPressed: () {
            Navigator.pop(context);
            _nb.currentState?.clearAll();
          },
          child: const Text('Clear the page'),
        ),
      ],
      body: NotebookScreen(key: _nb, openTools: _tools),
    ),
  );
}
