import 'package:flutter_test/flutter_test.dart';
import 'package:victory_view/domain/game.dart';
import 'package:victory_view/domain/progress.dart';
import 'package:victory_view/domain/ticket.dart';
import 'package:victory_view/features/tracker.dart';
import 'package:victory_view/platform/activity.dart';

import 'refresh_test.dart' show Feed, Memory;

class Recorder extends Activity {
  final active = <String, Map>{};
  @override
  Future<void> publish(Map data, {bool start = false}) async {
    active[data['id']] = data;
  }

  @override
  Future<void> end(String id) async {
    active.remove(id);
  }
}

const points = Pick('g', 'Game', 'a', 'Player', Stat.points, true, 15.5);

void main() {
  test('live over uses first winning integer and preserves actual score', () {
    PickProgress score(int? value) => PickProgress(points, value, false, false);
    expect(score(null).display, '—/16');
    expect(score(0).display, '0/16');
    expect(score(3).fraction, 3 / 16);
    expect(score(18).display, '18/16');
    expect(score(18).fraction, 1);
    expect(score(18).qualifies, isTrue);
    expect(const PickProgress(points, 18, false, true).qualifies, isFalse);
  });
  test('unders, spreads and pushes use the signed condition', () {
    const under = Pick('g', 'Game', 'a', 'Player', Stat.points, false, 16);
    const spread = Pick('g', 'Game', 'a', 'CHA', Stat.margin, true, 4.5);
    expect(const PickProgress(under, 15, false, false).qualifies, isTrue);
    expect(const PickProgress(under, 16, true, false).standing, Standing.push);
    expect(const PickProgress(spread, -4, false, false).display, '-4');
    expect(const PickProgress(spread, -4, false, false).qualifies, isTrue);
    expect(
      const PickProgress(spread, -5, true, false).standing,
      Standing.missed,
    );
  });
  test('independent bets share requests and finish separately', () async {
    final feed = Feed();
    final bridge = Recorder();
    final tracker = Tracker(provider: feed, storage: Memory(), bridge: bridge);
    addTearDown(tracker.dispose);
    final a = Ticket('1', 'Single', [points]);
    final b = Ticket('2', 'Double', [points, points]);
    tracker.tickets.addAll([a, b]);
    await tracker.init();
    await tracker.pin(a);
    await tracker.pin(b);
    expect(bridge.active['1']!['chip'], '18/16');
    expect(bridge.active['2']!['chip'], '2/2');
    await tracker.stop(a.id);
    await tracker.refresh();
    expect(bridge.active.keys, ['2']);
    expect(feed.requests, 2);
    feed.state = Phase.finalScore;
    await tracker.refresh();
    expect(bridge.active, isEmpty);
    expect(tracker.pinned, isEmpty);
  });
}
