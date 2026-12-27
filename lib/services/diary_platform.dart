import 'package:flutter/foundation.dart';

/// Diary platform helpers. The foundation ships no-op implementations so the
/// diary data layer has no platform dependencies; the location (environment)
/// and reminder (notifications) features replace [city], [permission] and
/// [sync] with cross-platform Flutter plugins in their own PRs.
class DiaryPlatform {
  DiaryPlatform._();

  static bool get mobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Pure, device-independent filter: the reminders that should currently be
  /// scheduled, given the diary data and the user's notification settings.
  /// Only future, pending reminders survive, and muting or disabling alerts
  /// clears them without touching the stored records.
  static List<Map<String, dynamic>> scheduledReminders(
    Map<String, dynamic> data,
  ) {
    final reminders = (data['reminders'] as List? ?? []).cast<Map>();
    final now = DateTime.now();
    return [
      for (final e in reminders)
        if (data['notifications'] == true &&
            data['remindersMuted'] != true &&
            e['status'] == 'Pending' &&
            (DateTime.tryParse(e['time']?.toString() ?? '')?.isAfter(now) ??
                false))
          {
            'id': e['id'],
            'title': e['text'],
            'slot': e['postponed'] == true
                ? e['time']
                : (e['scheduled'] ?? e['time']),
            'at': DateTime.parse(e['time']).millisecondsSinceEpoch,
          },
    ];
  }

  /// Requests notification permission. Implemented in the reminders feature.
  static Future<bool> permission() async => false;

  /// Resolves the user's city from device location. Implemented in the
  /// environment feature.
  static Future<String?> city() async => null;

  /// Reconciles scheduled device reminders with the diary. Implemented in the
  /// reminders feature.
  static Future<void> sync(Map<String, dynamic> data) async {}
}
