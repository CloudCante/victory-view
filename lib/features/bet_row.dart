import 'package:material_ui/material_ui.dart';

import '../domain/progress.dart';
import '../domain/snapshot.dart';

class BetRow extends StatelessWidget {
  final PickProgress progress;
  final Snapshot? snapshot;
  const BetRow(this.progress, this.snapshot, {super.key});

  Color get color => switch (progress.standing) {
    Standing.qualifying => Colors.green,
    Standing.chasing => Colors.amber,
    Standing.missed => Colors.red,
    _ => Colors.grey,
  };

  @override
  Widget build(BuildContext context) {
    final p = progress.pick;
    final s = snapshot;
    final status = progress.stale ? 'Stale / offline' : s?.status ?? 'Waiting';
    final updated = s == null
        ? ''
        : ' · Updated ${TimeOfDay.fromDateTime(s.time).format(context)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('${p.name} · ${p.label}')),
              Text(
                progress.display,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
          Text(
            '${p.matchup} · $status$updated',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (progress.standing == Standing.push) const Text('Push'),
          if (progress.standing == Standing.missed) const Text('Missed'),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: progress.fraction,
            color: color,
            backgroundColor: progress.standing == Standing.missed
                ? color
                : Colors.grey.withValues(alpha: 0.25),
            semanticsLabel: p.compact,
            semanticsValue: '${progress.display} · ${progress.standing.name}',
          ),
        ],
      ),
    );
  }
}
