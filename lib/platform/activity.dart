import 'package:flutter/services.dart';

class Activity {
  static const channel = MethodChannel('victory_view/activity/v1');
  Future<bool> supported() async {
    try {
      return await channel.invokeMethod<bool>('supported') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> publish(Map data, {bool start = false}) async {
    if (start && !await supported()) {
      throw PlatformException(
        code: 'unsupported',
        message: 'Live activity unavailable on this platform',
      );
    }
    await channel.invokeMethod<void>(start ? 'start' : 'update', data);
  }

  Future<void> end(String id) => channel.invokeMethod<void>('end', id);
}
