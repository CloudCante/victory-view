import 'game.dart';
import 'ticket.dart';

enum Standing { waiting, chasing, qualifying, missed, push }

class PickProgress {
  final Pick pick;
  final int? value;
  final bool finalScore, stale;
  const PickProgress(this.pick, this.value, this.finalScore, this.stale);

  Standing get standing {
    if (stale || value == null) return Standing.waiting;
    return switch (pick.result(value, finalScore)) {
      'Ahead' || 'Met' => Standing.qualifying,
      'Missed' => Standing.missed,
      'Push' => Standing.push,
      _ => Standing.chasing,
    };
  }

  bool get qualifies => standing == Standing.qualifying;
  bool get hasTarget => pick.over && pick.stat != Stat.margin;
  int get target => pick.line.floor() + 1;
  String get display {
    if (stale) return 'Stale';
    final score = value?.toString() ?? '—';
    return hasTarget ? '$score/$target' : score;
  }

  // Unders and spreads show current standing, never a race toward the line.
  double get fraction {
    if (standing == Standing.waiting) return 0;
    if (!hasTarget) return qualifies ? 1 : 0;
    return (value! / target).clamp(0.0, 1.0);
  }
}
