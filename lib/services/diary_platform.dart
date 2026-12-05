import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DiaryPlatform {
  static const channel = MethodChannel('fullsterkur/diary');
  static bool get android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static Future<bool> permission() async {
    if (!android) return false;
    try {
      return await channel.invokeMethod<bool>('permission') == true;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<String?> city() async {
    if (!android) return null;
    try {
      return await channel.invokeMethod<String>('location');
    } on MissingPluginException {
      return null;
    }
  }

  static Future<void> sync(Map<String, dynamic> data) async {
    if (!android) return;
    final reminders = (data['reminders'] as List? ?? []).cast<Map>();
    try {
      await channel.invokeMethod('sync', {
        'rows': [
          for (final e in reminders)
            if (data['notifications'] == true &&
                data['remindersMuted'] != true &&
                e['status'] == 'Pending' &&
                DateTime.tryParse(e['time']?.toString() ?? '')
                        ?.isAfter(DateTime.now()) ==
                    true)
              {
                'id': e['id'],
                'title': e['text'],
                'slot': e['postponed'] == true
                    ? e['time']
                    : (e['scheduled'] ?? e['time']),
                'at': DateTime.parse(e['time']).millisecondsSinceEpoch,
              },
        ],
      });
    } on MissingPluginException {
      // Host platform channel is unavailable in headless unit/widget tests.
    } catch (_) {
      // Binding not initialized in pure Dart unit tests.
    }
  }
}
