// Formula sheet, constants, notebooks, templates and help.
import 'package:flutter/material.dart';

import '../engine/data.dart';
import '../engine/notebook.dart';
import '../kit/brand.dart';
import '../kit/dates.dart';
import '../kit/share_kit.dart';
import '../kit/widgets.dart';
import '../state.dart';

class FormulaScreen extends StatefulWidget {
  const FormulaScreen({super.key});
  @override
  State<FormulaScreen> createState() => _FormulaScreenState();
}

class _FormulaScreenState extends State<FormulaScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final Brand b = Brand.of(context);
    final List<Widget> out = <Widget>[];
    for (final MapEntry<String, List<(String, String)>> g
        in kFormulas.entries) {
      final List<(String, String)> hit = <(String, String)>[
        for (final (String n, String f) in g.value)
          if ('${g.key} $n'.toLowerCase().contains(_q.toLowerCase().trim()))
            (n, f),
      ];
      if (hit.isEmpty) continue;
      out
        ..add(
          SectionTitle(
            g.key,
            trailing: IconButton(
              tooltip: 'Share ${g.key}',
              icon: const Icon(Icons.share_outlined, size: 20),
              onPressed: () => showShare(
                context,
                ShareDoc('${g.key} formulas', <ShareRow>[
                  for (final (String n, String f) in hit) ShareRow(n, f),
                ]),
              ),
            ),
          ),
        )
        ..add(
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final (String n, String f) in hit)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(n, style: TextStyle(fontSize: 14, color: b.muted)),
                        SelectableText(
                          f,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
    }
    return ToolPage(
      title: 'Formula sheet',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search formulas',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (String v) => setState(() => _q = v),
          ),
          if (out.isEmpty)
            const Empty(Icons.search_off, 'No formula with that name'),
          ...out,
        ],
      ),
    );
  }
}

class ConstantsScreen extends StatelessWidget {
  final void Function(String line) add;
  const ConstantsScreen(this.add, {super.key});
  @override
  Widget build(BuildContext context) => ToolPage(
    title: 'Constants',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Tap one to put it in your notebook.',
          style: TextStyle(fontSize: 15, color: Brand.of(context).muted),
        ),
        const SizedBox(height: 12),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              for (final (String n, String s, String v, String u) in kScience)
                ListTile(
                  title: Text(
                    n,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '$v $u',
                    style: const TextStyle(
                      fontSize: 15,
                      fontFeatures: kTabular,
                    ),
                  ),
                  trailing: const Icon(Icons.playlist_add),
                  onTap: () {
                    add('$s = $v');
                    toast(context, '$s added to your notebook');
                  },
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class NotebooksScreen extends StatefulWidget {
  const NotebooksScreen({super.key});
  @override
  State<NotebooksScreen> createState() => _NotebooksScreenState();
}

class _NotebooksScreenState extends State<NotebooksScreen> {
  String _q = '';

  Future<void> _new([String? template]) async {
    final String? t = await askText(
      context,
      'Name this notebook',
      initial: template ?? '',
      hint: 'Class 12 physics',
      ok: 'Create',
    );
    if (t == null || !mounted) return;
    calc.create(
      t.isEmpty ? 'Notebook' : t,
      template == null ? null : kTemplates[template],
    );
    Navigator.pop(context);
  }

  Future<void> _menu(String what, Notebook b) async {
    switch (what) {
      case 'rename':
        final String? t = await askText(context, 'Rename', initial: b.title);
        if (t != null && t.isNotEmpty) calc.change(b, title: t);
      case 'folder':
        final String? t = await askText(
          context,
          'Move to folder',
          initial: b.folder,
          hint: 'Leave empty for no folder',
          ok: 'Move',
        );
        if (t != null) calc.change(b, folder: t);
      case 'copy':
        calc.create('${b.title} copy', <String>[...b.lines]);
      default:
        final int at = calc.books.indexOf(b);
        calc.delete(b);
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Deleted "${b.title}"'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => calc.undoDelete(b, at),
              ),
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: calc,
    builder: (BuildContext context, _) {
      final Brand br = Brand.of(context);
      final String q = _q.toLowerCase().trim();
      final List<Notebook> hit = <Notebook>[
        for (final Notebook b in calc.books)
          if (q.isEmpty ||
              '${b.title} ${b.folder} ${b.lines.join(' ')}'
                  .toLowerCase()
                  .contains(q))
            b,
      ]..sort((Notebook a, Notebook b) => b.edited.compareTo(a.edited));
      final List<String> folders = <String>{
        for (final Notebook b in hit) b.folder,
      }.toList()..sort();
      return ToolPage(
        title: 'Notebooks',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FilledButton.icon(
              key: const Key('new-notebook'),
              onPressed: _new,
              icon: const Icon(Icons.add),
              label: const Text('New notebook'),
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Search names and lines',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (String v) => setState(() => _q = v),
            ),
            if (hit.isEmpty) const Empty(Icons.search_off, 'Nothing found'),
            for (final String f in folders) ...<Widget>[
              SectionTitle(f.isEmpty ? 'My notebooks' : f),
              Panel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    for (final Notebook b in hit)
                      if (b.folder == f)
                        ListTile(
                          leading: Icon(
                            b == calc.book
                                ? Icons.radio_button_checked
                                : Icons.notes,
                            color: b == calc.book ? br.accentText : br.muted,
                          ),
                          title: Text(
                            b.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${b.lines.where((String l) => l.trim().isNotEmpty).length} lines, ${fmtDate(b.edited)}',
                          ),
                          onTap: () {
                            calc.open(b);
                            Navigator.pop(context);
                          },
                          trailing: PopupMenuButton<String>(
                            tooltip: 'More',
                            onSelected: (String w) => _menu(w, b),
                            itemBuilder: (_) => const <PopupMenuEntry<String>>[
                              PopupMenuItem<String>(
                                value: 'rename',
                                child: Text('Rename'),
                              ),
                              PopupMenuItem<String>(
                                value: 'folder',
                                child: Text('Move to folder'),
                              ),
                              PopupMenuItem<String>(
                                value: 'copy',
                                child: Text('Duplicate'),
                              ),
                              PopupMenuItem<String>(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ],
            const SectionTitle('Start from a template'),
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  for (final String t in kTemplates.keys)
                    ListTile(
                      key: ValueKey<String>('tpl-$t'),
                      leading: const Icon(Icons.post_add),
                      title: Text(
                        t,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      onTap: () => _new(t),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  static const Map<String, List<(String, String)>> _all =
      <String, List<(String, String)>>{
        'Name your numbers': <(String, String)>[
          ('rent = 12000', 'Saves 12,000 as rent'),
          (
            'rent + food',
            'Uses the saved numbers. Change one and every answer follows.',
          ),
          ('sum, avg', 'Total or average of the lines just above'),
          ('ans, line2', 'The answer above, or the answer on line 2'),
        ],
        'Percent': <(String, String)>[
          ('2500 + 18%', 'Adds 18%, giving 2,950'),
          ('18% of 2500', '450'),
          ('20% off 900', '720'),
        ],
        'Units': <(String, String)>[
          ('5 km + 300 m', '5.3 km'),
          ('60 km / 2 h', 'Works out speed'),
          ('6 ft to cm', 'Converts'),
          ('2 lakh + 50000', 'Lakh and crore work too'),
        ],
        'Keep it tidy': <(String, String)>[
          ('# Shopping', 'A heading'),
          ('Pen: 10 * 12', 'A label before the sum'),
          ('Tap an answer', 'See the working, copy it or share it'),
        ],
      };
  @override
  Widget build(BuildContext context) => ToolPage(
    title: 'How to write',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final MapEntry<String, List<(String, String)>> g
            in _all.entries) ...<Widget>[
          SectionTitle(g.key),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final (String a, String t) in g.value)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          a,
                          style: const TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          t,
                          style: TextStyle(
                            fontSize: 15,
                            color: Brand.of(context).muted,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
