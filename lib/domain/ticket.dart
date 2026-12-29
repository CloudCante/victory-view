import 'game.dart';

class Pick {
  final String game, matchup, subject, name;
  final Stat stat;
  final bool over;
  final double line;
  const Pick(
    this.game,
    this.matchup,
    this.subject,
    this.name,
    this.stat,
    this.over,
    this.line,
  );
  String get label => stat == Stat.margin
      ? 'Spread ${line >= 0 ? "+" : ""}$line'
      : '${stat.label} ${over ? "O" : "U"} $line';
  String get compact => '${name.split(" ").last} $label';
  String result(int? value, bool finalScore) {
    if (value == null) return '—';
    final delta = stat == Stat.margin
        ? value + line
        : (value - line) * (over ? 1 : -1);
    if (delta == 0) return finalScore ? 'Push' : 'Level';
    return finalScore
        ? (delta > 0 ? 'Met' : 'Missed')
        : (delta > 0 ? 'Ahead' : 'Behind');
  }

  Map<String, dynamic> json() => {
    'game': game,
    'matchup': matchup,
    'subject': subject,
    'name': name,
    'stat': stat.name,
    'over': over,
    'line': line,
  };
  factory Pick.read(Map m) => Pick(
    m['game'],
    m['matchup'],
    m['subject'],
    m['name'],
    Stat.values.byName(m['stat']),
    m['over'],
    (m['line'] as num).toDouble(),
  );
}

class Ticket {
  final String id, title;
  final List<Pick> picks;
  Ticket(this.id, this.title, this.picks);
  Map<String, dynamic> json() => {
    'id': id,
    'title': title,
    'picks': picks.map((e) => e.json()).toList(),
  };
  factory Ticket.read(Map m) => Ticket(
    m['id'],
    m['title'],
    (m['picks'] as List).map((e) => Pick.read(e)).toList(),
  );
}
