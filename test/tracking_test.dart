import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:victory_view/domain/ticket.dart';
import 'package:victory_view/domain/game.dart';
import 'package:victory_view/domain/snapshot.dart';
import 'package:victory_view/data/nba_parser.dart';
import 'package:victory_view/features/tracker.dart';

void main() {
  const pick = Pick(
    'g',
    'ORL @ CHA',
    'a',
    'Brandon Miller',
    Stat.points,
    true,
    17.5,
  );
  final ticket = Ticket('1', 'Evening', [pick]);
  final g = Game(
    'g',
    'Final',
    DateTime(2026),
    Phase.finalScore,
    [(id: 'o', name: 'ORL', score: 102), (id: 'c', name: 'CHA', score: 98)],
    [
      (id: 'a', name: 'Brandon Miller', team: 'CHA', values: {Stat.points: 18}),
    ],
  );
  test('keys determine order and missing stats stay missing', () {
    final v = stats(['assists', 'points', 'rebounds'], ['0', '32']);
    expect(v[Stat.points], 32);
    expect(v[Stat.assists], 0);
    expect(v[Stat.rebounds], isNull);
    expect(v[Stat.pra], isNull);
  });
  test('made threes and PRA', () {
    final v = stats(
      [
        'threePointFieldGoalsMade-threePointFieldGoalsAttempted',
        'points',
        'rebounds',
        'assists',
      ],
      ['4-8', '32', '7', '2'],
    );
    expect(v[Stat.threes], 4);
    expect(v[Stat.pra], 41);
  });
  test(
    'postponed overrides completion',
    () => expect(
      phaseOf({'name': 'STATUS_POSTPONED', 'completed': true}),
      Phase.postponed,
    ),
  );
  test('spread is signed from selected team', () {
    const spread = Pick('g', '', 'c', 'CHA', Stat.margin, true, 4.5);
    expect(spread.result(g.value('c', Stat.margin), true), 'Met');
    expect(g.value('o', Stat.margin), 4);
  });
  test('under, tie and unknown', () {
    const under = Pick('g', '', 'a', 'Miller', Stat.points, false, 18);
    expect(under.result(17, true), 'Met');
    expect(under.result(18, true), 'Push');
    expect(under.result(null, true), '—');
  });
  test('live is provisional', () {
    expect(pick.result(18, false), 'Ahead');
    expect(pick.result(18, true), 'Met');
  });
  test('history persists after restart', () {
    final copy = Ticket.read(jsonDecode(jsonEncode(ticket.json())));
    final saved = Snapshot.readJson(
      jsonDecode(jsonEncode(Snapshot.capture(g, ticket.picks).json())),
    );
    expect(saved.read(copy.picks.single), 18);
    expect(saved.done, isTrue);
  });
  test('sportsbook persists and legacy bets remain readable', () {
    final legacy = ticket.json()..remove('source');
    final restored = Ticket.read(legacy);
    expect(restored.source, BetSource.unspecified);
    expect(restored.title, 'Evening');
    expect(restored.displayTitle, 'Single bet');
    final sourced = Ticket('2', 'NBA', [pick], source: BetSource.draftKings);
    final copy = Ticket.read(jsonDecode(jsonEncode(sourced.json())));
    expect(copy.source, BetSource.draftKings);
    expect(copy.displayTitle, 'DraftKings · Single bet');
    final tracker = Tracker();
    expect(tracker.payload(copy)['title'], 'DraftKings · Single bet');
    expect(tracker.payload(copy)['summary'], contains('Brandon Miller'));
    tracker.dispose();
  });
  test('single preview shows current score and integer goal', () {
    final tracker = Tracker();
    expect(tracker.payload(ticket)['chip'], '—/18');
    tracker.scores['g'] = Snapshot.capture(g, ticket.picks);
    expect(tracker.payload(ticket)['chip'], '18/18');
    tracker.dispose();
  });
}
