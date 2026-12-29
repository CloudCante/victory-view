import 'package:material_ui/material_ui.dart';

import '../domain/ticket.dart';
import 'ticket_editor.dart';
import 'tracker.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final model = Tracker();
  late final lifecycle = AppLifecycleListener(onResume: () => model.refresh());
  int page = 0;
  @override
  void initState() {
    super.initState();
    lifecycle;
    model.init();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    model.dispose();
    super.dispose();
  }

  Future<void> edit([Ticket? t]) async {
    final saved = await Navigator.push<Ticket>(
      context,
      MaterialPageRoute(builder: (_) => TicketEditor(model.feed, ticket: t)),
    );
    if (mounted && saved != null) {
      model.put(saved);
      setState(() => page = 0);
    }
  }

  Future<void> remove(Ticket t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete ticket?'),
        content: Text(t.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) model.remove(t);
  }

  Widget row(Pick p) {
    final s = model.scores[p.game];
    final n = s?.read(p);
    final stale = model.stale(p.game);
    final time = s == null
        ? ''
        : TimeOfDay.fromDateTime(s.time).format(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('${p.name} · ${p.label}'),
      subtitle: Text(
        '${p.matchup} · ${stale ? "Stale / offline" : s?.status ?? "Waiting"}\n${s == null ? "No update yet" : "Updated $time"}',
      ),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            n?.toString() ?? '—',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(stale ? 'Stale' : p.result(n, s?.done ?? false)),
        ],
      ),
    );
  }

  Widget card(Ticket t) {
    final pinned = model.pinned == t.id;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => edit(t),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () => remove(t),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            for (final p in t.picks) row(p),
            if (!model.done(t))
              FilledButton.tonalIcon(
                onPressed: pinned ? model.stop : () => model.pin(t),
                icon: Icon(
                  pinned ? Icons.stop : Icons.notifications_active_outlined,
                ),
                label: Text(
                  pinned ? 'Stop lock screen' : 'Track on lock screen',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget content() {
    if (!model.ready) return const Center(child: CircularProgressIndicator());
    if (model.broken) {
      return const Center(
        child: Text('Cannot read local tickets. Nothing overwritten.'),
      );
    }
    final items = model.tickets.where((t) => model.done(t) == (page == 1));
    return RefreshIndicator(
      onRefresh: model.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
        children: [
          if (model.busy) const LinearProgressIndicator(),
          if (model.warning != null) Text(model.warning!),
          if (page == 2) ...[
            const ListTile(
              title: Text('Live refresh interval'),
              subtitle: Text(
                'One request per active game. Scheduled games refresh every two minutes.',
              ),
            ),
            SegmentedButton<int>(
              segments: [
                for (final s in [30, 60, 120])
                  ButtonSegment(value: s, label: Text('${s}s')),
              ],
              selected: {model.interval},
              onSelectionChanged: (v) => model.cadence(v.first),
            ),
            const ListTile(
              title: Text('Lock screen privacy'),
              subtitle: Text(
                'Starting an activity may reveal ticket details while locked. Only one ticket is pinned at a time.',
              ),
            ),
            const ListTile(
              title: Text('ESPN · NBA'),
              subtitle: Text(
                'Live statistics may be delayed or corrected. Results describe your lines only.',
              ),
            ),
          ] else if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 100),
              child: Column(
                children: [
                  Icon(
                    page == 0 ? Icons.scoreboard_outlined : Icons.history,
                    size: 56,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    page == 0
                        ? 'Track your first NBA game'
                        : 'No finished tickets yet',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (page == 0)
                    const Text(
                      'Add player stats or a team spread to get started.',
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            )
          else
            ...items.map(card),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (_, _) => Scaffold(
      appBar: AppBar(
        title: Text(['Victory View', 'History', 'Settings'][page]),
        actions: [
          if (page == 0)
            IconButton(
              tooltip: 'Refresh',
              onPressed: model.refresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(child: content()),
      floatingActionButton: page == 0 && model.ready && !model.broken
          ? FloatingActionButton.extended(
              onPressed: () => edit(),
              icon: const Icon(Icons.add),
              label: const Text('New ticket'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: (i) => setState(() => page = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Active',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    ),
  );
}
