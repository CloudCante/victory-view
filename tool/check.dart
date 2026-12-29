import 'dart:io';

import 'package:victory_view/data/espn.dart';

Future<void> main() async {
  final feed = Espn();
  try {
    for (final id in ['401910210', '401910212']) {
      final g = await feed.game(id);
      final roster = await feed.choices(g);
      stdout.writeln(
        '$id ${g.title} ${g.status} ${roster.length} ${roster.where((p) => p.name.contains("Jokic") || p.name.contains("Brandon Miller"))}',
      );
      stdout.writeln((await feed.schedule(g.start)).map((e) => e.id));
    }
  } finally {
    feed.close();
  }
}
