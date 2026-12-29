import 'dart:io';
import 'dart:convert';

import '../domain/game.dart';
import 'nba_parser.dart';

class Espn {
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  final _pending = <String, Future<Game>>{};
  Future<Map> _get(String path) async {
    final uri = Uri.parse(
      'https://site.api.espn.com/apis/site/v2/sports/basketball/nba/$path',
    );
    final request = await _client.getUrl(uri);
    final response = await request.close().timeout(const Duration(seconds: 12));
    final body = await utf8.decoder
        .bind(response)
        .join()
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw HttpException('ESPN returned ${response.statusCode}');
    }
    return jsonDecode(body) as Map;
  }

  Future<List<Game>> schedule(DateTime day) async {
    final date = day.toIso8601String().substring(0, 10).replaceAll('-', '');
    final data = await _get('scoreboard?dates=$date');
    return (data['events'] as List).map((e) => parseGame(e)).toList();
  }

  Future<Game> game(String id) => _pending.putIfAbsent(
    id,
    () => _summary(id).whenComplete(() {
      _pending.remove(id);
    }),
  );
  Future<Game> _summary(String id) async {
    final data = await _get('summary?event=$id');
    final g = parseGame(data['header'], data);
    if (g.id != id) throw const FormatException('Game mismatch');
    return g;
  }

  Future<List<Player>> roster(Side side) async {
    final data = await _get('teams/${side.id}/roster');
    return [
      for (final a in data['athletes'])
        (
          id: a['id'].toString(),
          name: a['displayName'] as String,
          team: side.name,
          values: <Stat, int>{},
        ),
    ];
  }

  Future<List<Player>> choices(Game g) async {
    if (g.players.isNotEmpty) return g.players;
    return (await Future.wait(g.teams.map(roster)))
        .expand((list) => list)
        .toList();
  }

  void close() => _client.close(force: true);
}
