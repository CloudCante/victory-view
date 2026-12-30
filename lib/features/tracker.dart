import '../domain/progress.dart';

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
  String? warning;
  final pinned = <String>{};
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
    if (pinned.contains(t.id)) stop(t.id);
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
    if (pinned.contains(t.id)) stop(t.id);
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
      for (final active in tickets.toList()) {
        if (!pinned.contains(active.id)) continue;
        if (done(active)) {
          await stop(active.id);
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

  PickProgress progress(Pick p) {
    final s = scores[p.game];
    return PickProgress(p, s?.read(p), s?.done ?? false, stale(p.game));
  }

  String count(Ticket t) =>
      '${t.picks.map(progress).where((p) => p.qualifies).length}/${t.picks.length}';

  Map payload(Ticket t) {
    final rows = <Map>[];
    final single = t.picks.length == 1;
    for (final p in t.picks) {
      final current = progress(p);
      rows.add({
        'name': p.name.split(' ').last,
        'label': p.label,
        'value': current.display,
        'standing': current.standing.name,
        'fraction': current.fraction,
      });
    }
    final first = t.picks.first;
    final chip = single ? progress(first).display : count(t);
    final ids = t.picks.map((p) => p.game).toSet();
    final live = ids.where((id) => scores[id]?.phase == Phase.live).length;
    final status = ids.any(stale)
        ? 'Stale data'
        : ids.length == 1
        ? scores[ids.first]?.status ?? 'Waiting'
        : '$live live · ${ids.length} games';
    return {
      'id': t.id,
      'title': t.displayTitle,
      'chip': chip,
      'summary': single
          ? '${first.name} · ${first.label} · $chip · $status'
          : '$chip · $status',
      'rows': rows,
    };
  }

  Future<void> pin(Ticket t, {bool start = true}) async {
    try {
      await activity.publish(payload(t), start: start);
      if (start) pinned.add(t.id);
      warning = null;
    } on PlatformException catch (e) {
      if (e.code == 'stopped') pinned.remove(t.id);
      warning = e.message ?? e.code;
    }
    notifyListeners();
  }

  Future<void> stop(String id) async {
    pinned.remove(id);
    try {
      await activity.end(id);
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
