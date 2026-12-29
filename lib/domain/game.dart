enum Phase { scheduled, live, finalScore, postponed, unavailable }

enum Stat {
  points('PTS'),
  rebounds('REB'),
  assists('AST'),
  threes('3PM'),
  steals('STL'),
  blocks('BLK'),
  pra('PRA'),
  score('Team PTS'),
  margin('Spread');

  const Stat(this.label);
  final String label;
  bool get team => this == score || this == margin;
}

typedef Side = ({String id, String name, int? score});
typedef Player = ({String id, String name, String team, Map<Stat, int> values});

class Game {
  final String id, status;
  final DateTime start;
  final Phase phase;
  final List<Side> teams;
  final List<Player> players;
  Game(this.id, this.status, this.start, this.phase, this.teams, this.players);
  String get title => teams.map((t) => t.name).join(' @ ');
  int? value(String subject, Stat stat) {
    if (phase != Phase.live && phase != Phase.finalScore) return null;
    if (!stat.team) {
      return players.where((p) => p.id == subject).firstOrNull?.values[stat];
    }
    final score = teams.where((t) => t.id == subject).firstOrNull?.score;
    if (stat == Stat.score) return score;
    final other = teams.where((t) => t.id != subject).firstOrNull?.score;
    return score == null || other == null ? null : score - other;
  }
}
