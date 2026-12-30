import 'player_search.dart';

import 'package:material_ui/material_ui.dart';

import '../domain/game.dart';
import '../domain/ticket.dart';
import '../data/espn.dart';

class PickEditor extends StatefulWidget {
  final Espn feed;
  const PickEditor(this.feed, {super.key});
  @override
  State<PickEditor> createState() => _PickEditorState();
}

class _PickEditorState extends State<PickEditor> {
  DateTime date = DateTime.now();
  List<Game> games = [];
  Game? game;
  List<Player> players = [];
  String? subject, error;
  Stat stat = Stat.points;
  bool over = true, busy = false;
  final line = TextEditingController();
  int revision = 0;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    line.dispose();
    super.dispose();
  }

  Future<void> load([Game? selection]) async {
    final version = ++revision;
    setState(() {
      busy = true;
      error = null;
      players = [];
      subject = null;
      game = selection;
      if (selection == null) games = [];
    });
    try {
      if (selection == null) {
        final list = await widget.feed.schedule(date);
        if (mounted && revision == version) setState(() => games = list);
      } else {
        final g = await widget.feed.game(selection.id);
        final roster = await widget.feed.choices(g);
        if (mounted && revision == version) setState(() => players = roster);
      }
    } catch (_) {
      if (mounted && revision == version) {
        setState(
          () => error = selection == null
              ? 'Schedule unavailable'
              : 'Roster unavailable. Team stats still available.',
        );
      }
    } finally {
      if (mounted && revision == version) setState(() => busy = false);
    }
  }

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    date = d;
    load();
  }

  Map<String, String> get names => stat.team
      ? {for (final t in game!.teams) t.id: t.name}
      : {for (final p in players) p.id: '${p.team} · ${p.name}'};
  void save() {
    final threshold = double.tryParse(line.text.trim().replaceAll(',', '.'));
    if (subject == null ||
        threshold == null ||
        !threshold.isFinite ||
        (stat != Stat.margin && threshold < 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose a subject and enter a valid line.'),
        ),
      );
      return;
    }
    final g = game!;
    Navigator.pop(
      context,
      Pick(
        g.id,
        g.title,
        subject!,
        names[subject!]!.split(' · ').last,
        stat,
        over,
        threshold,
      ),
    );
  }

  Widget menu<T>(
    String title,
    Map<T, String> entries,
    T? selected,
    ValueChanged<T> update,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<T>(
      key: ValueKey((title, selected, revision)),
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: title,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final e in entries.entries)
          DropdownMenuItem(
            value: e.key,
            child: Text(e.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) {
        if (v != null) update(v);
      },
    ),
  );
  List<Widget> fields() => [
    menu(
      'Statistic',
      {
        for (final s in Stat.values)
          s: s == Stat.pra ? 'Points + rebounds + assists' : s.label,
      },
      stat,
      (s) => setState(() {
        if (s.team != stat.team) subject = null;
        stat = s;
      }),
    ),
    if (!stat.team)
      PlayerSearch(names, subject, (id) => setState(() => subject = id))
    else
      menu('Team', names, subject, (id) => setState(() => subject = id)),
    if (stat != Stat.margin)
      menu(
        'Condition',
        {true: 'Over', false: 'Under'},
        over,
        (v) => setState(() => over = v),
      ),
    TextField(
      controller: line,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      decoration: InputDecoration(
        labelText: stat == Stat.margin
            ? 'Signed spread, e.g. +4.5'
            : 'Line, e.g. 17.5',
        border: const OutlineInputBorder(),
      ),
    ),
    const SizedBox(height: 24),
    FilledButton(onPressed: save, child: const Text('Add entry')),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('NBA entry')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_month),
            title: Text(
              MaterialLocalizations.of(context).formatMediumDate(date),
            ),
            trailing: const Icon(Icons.edit_calendar),
            onTap: pickDate,
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            TextButton(
              onPressed: () => load(game),
              child: Text('$error Retry'),
            ),
          if (!busy && games.isEmpty && error == null)
            const Text('No NBA games on this date.'),
          if (games.isNotEmpty)
            menu(
              'Game',
              {for (final g in games) g: '${g.title} · ${g.status}'},
              game,
              load,
            ),
          if (game != null && !busy) ...fields(),
        ],
      ),
    ),
  );
}
