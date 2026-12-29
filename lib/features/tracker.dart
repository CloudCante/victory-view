import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/game.dart';
import '../domain/ticket.dart';
import '../domain/snapshot.dart';
import '../data/espn.dart';
import '../data/store.dart';
import '../platform/activity.dart';

class Tracker extends ChangeNotifier {
  final Espn feed;
  final Store store;
  final Activity activity;
  Tracker({Espn? provider, Store? storage, Activity? bridge})
    : feed = provider ?? Espn(),
      store = storage ?? Store(),
      activity = bridge ?? Activity();
  final tickets = <Ticket>[];
  final scores = <String, Snapshot>{};
  final failed = <String>{};
  bool ready = false, busy = false, broken = false;
  String? warning, pinned;
  int interval = 30;
  Timer? _timer;
  bool _again = false;
  bool done(Ticket t) => t.picks.every((p) {
    final snapshot = scores[p.game];
    return snapshot != null &&
        snapshot.done &&
        snapshot.values.containsKey(Snapshot.key(p));
  });
  bool stale(String id) =>
      failed.contains(id) ||
      (scores[id]?.phase == Phase.live &&
          DateTime.now().difference(scores[id]!.time).inSeconds > interval * 3);
  Future<void> init() async {
    try {
      final data = await store.load();
      for (final item in data['tickets'] ?? []) {
        tickets.add(Ticket.read(item));
      }
      (data['scores'] as Map? ?? {}).forEach(
        (k, v) => scores[k] = Snapshot.readJson(v),
      );
      interval = data['interval'] ?? 30;
    } catch (_) {
      broken = true;
    }
    ready = true;
    notifyListeners();
    if (!broken) {
      _schedule();
      await refresh();
    }
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(
      Duration(seconds: interval),
      (_) => refresh(force: false),
    );
  }

  void cadence(int seconds) {
    interval = seconds;
    _schedule();
    _save();
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      await store.save({
        'tickets': tickets.map((e) => e.json()).toList(),
        'scores': scores.map((k, v) => MapEntry(k, v.json())),
        'interval': interval,
      });
    } catch (_) {
      warning = 'Could not save changes locally';
      notifyListeners();
    }
  }

  void put(Ticket t) {
    if (pinned == t.id) stop();
    tickets.removeWhere((item) => item.id == t.id);
    tickets.insert(0, t);
    _save();
    notifyListeners();
    if (busy) {
      _again = true;
    } else {
      refresh();
    }
  }

  void remove(Ticket t) {
    if (pinned == t.id) stop();
    tickets.remove(t);
    scores.removeWhere(
      (k, _) => !tickets.any((t) => t.picks.any((p) => p.game == k)),
    );
    _save();
    notifyListeners();
  }

  bool _due(String id, bool force) {
    final s = scores[id];
    if (s == null) return true;
    if (s.done) {
      return tickets
          .expand((t) => t.picks)
          .where((p) => p.game == id)
          .any((p) => !s.values.containsKey(Snapshot.key(p)));
    }
    if (force || s.phase == Phase.live) return true;
    return DateTime.now().difference(s.time).inMinutes >= 2;
  }

  Future<void> _fetch(String id) async {
    try {
      final game = await feed.game(id);
      scores[id] = Snapshot.capture(game, tickets.expand((e) => e.picks));
      failed.remove(id);
    } catch (_) {
      failed.add(id);
    }
  }

  Future<void> refresh({bool force = true}) async {
    if (busy || !ready || broken) return;
    final ids = tickets
        .expand((e) => e.picks)
        .map((p) => p.game)
        .toSet()
        .where((id) => _due(id, force))
        .toList();
    if (ids.isEmpty) return;
    busy = true;
    notifyListeners();
    try {
      await Future.wait(ids.map(_fetch));
      await _save();
      final active = tickets.where((t) => t.id == pinned).firstOrNull;
      if (active != null) {
        if (done(active)) {
          await stop();
        } else {
          await pin(active, start: false);
        }
      }
    } finally {
      busy = false;
      notifyListeners();
      if (_again) {
        _again = false;
        refresh();
      }
    }
  }

  Map payload(Ticket t) {
    final rows = <Map>[];
    var met = 0;
    for (final p in t.picks) {
      final s = scores[p.game];
      final value = s?.read(p);
      if (p.result(value, s?.done ?? false) == 'Met') met++;
      rows.add({
        'name': p.name.split(' ').last,
        'label': p.label,
        'value': stale(p.game) ? 'Stale' : value?.toString() ?? '—',
      });
    }
    final chip = '$met/${rows.length}';
    final ids = t.picks.map((p) => p.game).toSet();
    final live = ids.where((id) => scores[id]?.phase == Phase.live).length;
    final status = ids.any(stale)
        ? 'Stale data'
        : ids.length == 1
        ? scores[ids.first]?.status ?? 'Waiting'
        : '$live live · ${ids.length} games';
    return {
      'title': t.title,
      'chip': chip,
      'summary': '$chip met · $status',
      'rows': rows,
    };
  }

  Future<void> pin(Ticket t, {bool start = true}) async {
    try {
      await activity.publish(payload(t), start: start);
      pinned = t.id;
      warning = null;
    } on PlatformException catch (e) {
      if (e.code == 'stopped') pinned = null;
      warning = e.message ?? e.code;
    }
    notifyListeners();
  }

  Future<void> stop() async {
    pinned = null;
    try {
      await activity.end();
    } on PlatformException catch (e) {
      warning = e.message ?? e.code;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    feed.close();
    super.dispose();
  }
}
