import 'dart:io';
import 'dart:convert';

import 'package:path_provider/path_provider.dart';

class Store {
  Future<File> _file() async =>
      File('${(await getApplicationSupportDirectory()).path}/tickets-v1.json');
  Future<Map> load() async {
    final file = await _file();
    return await file.exists()
        ? jsonDecode(await file.readAsString()) as Map
        : {};
  }

  Future<void> _tail = Future.value();
  Future<void> save(Map data) {
    final body = jsonEncode(data);
    final next = _tail.then((_) => _write(body));
    _tail = next.catchError((Object _) {});
    return next;
  }

  Future<void> _write(String body) async {
    final file = await _file();
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(body, flush: true);
    await temp.rename(file.path);
  }
}
