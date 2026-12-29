import 'game.dart';
import 'ticket.dart';

class Snapshot {
  final Phase phase;
  final String status;
  final DateTime time;
  final Map<String, int?> values;
  Snapshot(this.phase, this.status, this.time, this.values);
  static String key(Pick p) => '${p.subject}/${p.stat.name}';
  factory Snapshot.capture(Game g, Iterable<Pick> picks) =>
      Snapshot(g.phase, g.status, DateTime.now(), {
        for (final p in picks.where((p) => p.game == g.id))
          key(p): g.value(p.subject, p.stat),
      });
  bool get done => phase == Phase.finalScore;
  int? read(Pick p) => values[key(p)];
  Map json() => {
    'phase': phase.name,
    'status': status,
    'time': time.toIso8601String(),
    'values': values,
  };
  factory Snapshot.readJson(Map m) => Snapshot(
    Phase.values.byName(m['phase']),
    m['status'],
    DateTime.parse(m['time']),
    Map<String, int?>.from(m['values']),
  );
}
