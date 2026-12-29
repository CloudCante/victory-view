import '../domain/game.dart';

const _keys = {
  Stat.points: 'points',
  Stat.rebounds: 'rebounds',
  Stat.assists: 'assists',
  Stat.blocks: 'blocks',
  Stat.steals: 'steals',
  Stat.threes: 'threePointFieldGoalsMade-threePointFieldGoalsAttempted',
};
Map<Stat, int> stats(List keys, List values) {
  final out = <Stat, int>{};
  for (final e in _keys.entries) {
    final i = keys.indexOf(e.value);
    if (i < 0 || i >= values.length) continue;
    final raw = values[i].toString();
    final n = int.tryParse(e.key == Stat.threes ? raw.split('-').first : raw);
    if (n != null) out[e.key] = n;
  }
  if ([Stat.points, Stat.rebounds, Stat.assists].every(out.containsKey)) {
    out[Stat.pra] =
        out[Stat.points]! + out[Stat.rebounds]! + out[Stat.assists]!;
  }
  return out;
}

List<Player> players(Map data) {
  final out = <Player>[];
  for (final t in data['boxscore']?['players'] ?? []) {
    for (final group in t['statistics'] ?? []) {
      for (final row in group['athletes'] ?? []) {
        final a = row['athlete'];
        if (a?['id'] == null) continue;
        out.add((
          id: a['id'].toString(),
          name: a['displayName'] as String,
          team: t['team']['abbreviation'] as String,
          values: row['didNotPlay'] == true
              ? <Stat, int>{}
              : stats(group['keys'] ?? [], row['stats'] ?? []),
        ));
      }
    }
  }
  return out;
}

Phase phaseOf(Map type) {
  if ([
    'STATUS_POSTPONED',
    'STATUS_CANCELED',
    'STATUS_SUSPENDED',
    'STATUS_DELAYED',
  ].contains(type['name'])) {
    return Phase.postponed;
  }
  if (type['completed'] == true) return Phase.finalScore;
  return switch (type['state']) {
    'in' => Phase.live,
    'pre' => Phase.scheduled,
    _ => Phase.unavailable,
  };
}

Game parseGame(Map event, [Map? summary]) {
  final game = event['competitions'][0];
  final status = game['status'] ?? event['status'];
  final type = status['type'];
  final teams = <Side>[];
  for (final c in game['competitors']) {
    final t = c['team'];
    teams.insert(c['homeAway'] == 'away' ? 0 : teams.length, (
      id: t['id'].toString(),
      name: t['abbreviation'] as String,
      score: int.tryParse(c['score'].toString()),
    ));
  }
  if (teams.length != 2) throw const FormatException('Expected two teams');
  final phase = phaseOf(type);
  final play = (summary?['plays'] as List?)?.lastOrNull;
  final q = status['period'] ?? play?['period']?['number'];
  final clock = status['displayClock'] ?? play?['clock']?['displayValue'];
  final label = phase == Phase.live && q != null
      ? 'Live · P$q ${clock ?? ""}'
      : type['shortDetail'] ?? type['description'] ?? phase.name;
  return Game(
    (game['id'] ?? event['id']).toString(),
    label,
    DateTime.parse(game['date'] ?? event['date']).toLocal(),
    phase,
    teams,
    summary == null ? [] : players(summary),
  );
}
