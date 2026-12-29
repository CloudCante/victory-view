import 'package:flutter_test/flutter_test.dart';
import 'package:victory_view/data/espn.dart';
import 'package:victory_view/data/store.dart';
import 'package:victory_view/features/tracker.dart';
import 'package:victory_view/domain/game.dart';
import 'package:victory_view/domain/ticket.dart';

class Memory extends Store {
  Map current = {};
  @override
  Future<Map> load() async => current;
  @override
  Future<void> save(Map data) async {
    current = data;
  }
}

class Feed extends Espn {
  int requests = 0;
  bool failing = false;
  Phase state = Phase.live;
  @override
  Future<Game> game(String id) async {
    requests++;
    if (failing) throw const FormatException();
    return Game(id, 'Test', DateTime.now(), state, [], [
      (
        id: 'a',
        name: 'Player',
        team: 'ABC',
        values: {Stat.points: 18, Stat.rebounds: 6},
      ),
    ]);
  }
}

void main() {
  test(
    'shared game fetch, stale recovery and no polling after final',
    () async {
      final feed = Feed();
      final store = Memory();
      final tracker = Tracker(provider: feed, storage: store);
      addTearDown(tracker.dispose);
      const p = Pick('g', 'Game', 'a', 'Player', Stat.points, true, 17.5);
      tracker.tickets.addAll([
        Ticket('1', 'One', [p, p]),
        Ticket('2', 'Two', [p]),
      ]);
      await tracker.init();
      expect(feed.requests, 1);
      expect(tracker.done(tracker.tickets.first), false);
      feed.failing = true;
      await tracker.refresh();
      expect(tracker.stale('g'), true);
      expect(tracker.scores['g']!.read(p), 18);
      feed.failing = false;
      feed.state = Phase.finalScore;
      await tracker.refresh();
      expect(tracker.stale('g'), false);
      await tracker.refresh();
      expect(feed.requests, 3);
      final restored = Tracker(provider: feed, storage: store);
      addTearDown(restored.dispose);
      await restored.init();
      expect(restored.tickets.length, 2);
      expect(restored.done(restored.tickets.first), true);
      expect(feed.requests, 3);

      // A new stat on an already finished game must not erase history
      // or be marked finished before we retrieve its value.
      const rebound = Pick(
        'g',
        'Game',
        'a',
        'Player',
        Stat.rebounds,
        true,
        5.5,
      );
      final added = Ticket('3', 'New stat', [rebound]);
      restored.tickets.add(added);
      feed.failing = true;
      await restored.refresh();
      expect(restored.done(added), false);
      expect(restored.scores['g']!.read(p), 18);
      expect(restored.done(restored.tickets.first), true);

      feed.failing = false;
      await restored.refresh();
      expect(restored.done(added), true);
      expect(restored.scores['g']!.read(rebound), 6);
      expect(feed.requests, 5);
      await restored.refresh();
      expect(feed.requests, 5);
    },
  );
}
