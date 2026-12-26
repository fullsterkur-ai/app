import 'nutrition_plan.dart';

import 'package:app/core/api_response.dart';
import 'package:app/core/clients/api.dart';

import 'diary_platform.dart';

import 'dart:convert';

import 'package:app/core/clients/secure_storage.dart';
import 'package:flutter/widgets.dart';

typedef Entry = Map<String, dynamic>;

String dayKey(DateTime time) =>
    time.toLocal().toIso8601String().split('T').first;
DateTime entryTime(Entry entry) =>
    DateTime.parse(entry['time'] as String).toLocal();

/// Reads the device-cached diary. A `FormatException` from here would be
/// indistinguishable from the one [AthleteDiary.open] throws for an expired
/// session, which would sign the athlete out over a damaged cache, so an
/// unreadable cache is treated as an empty one instead.
Entry _readCache(String? raw) {
  if (raw == null) return <String, dynamic>{};
  try {
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  } catch (_) {
    return <String, dynamic>{};
  }
}

class AthleteDiary extends ChangeNotifier {
  AthleteDiary(
    this.persist, [
    Entry? initial,
    Future<Entry> Function(Entry)? planRequest,
  ]) : data = initial ?? {},
       _requestPlan = planRequest ?? requestNutritionPlan;
  final Future<Entry> Function(Entry) _requestPlan;
  final Future<void> Function(Entry) persist;
  Entry data;
  bool saving = false;
  String? displayName;

  static Future<AthleteDiary> open() async {
    final storage = SecureStorage.instance;
    final token = await storage.getToken();
    if (token == null) throw StateError('Sign in to open your diary.');
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
    );
    final id = claims['id'] as String;
    final key = 'athlete-diary-$id';
    final raw = await storage.readDiary(key);
    final name = claims['name'] as String?;

    // Device-only persistence, used when the backend is unreachable so the
    // diary — and every feature built on it — stays fully usable offline and
    // can be tried without a backend running.
    Future<void> saveLocally(Entry value) async {
      await storage.writeDiary(key, jsonEncode(value));
    }

    ApiResponse? response;
    try {
      response = await ApiClient().get('/athlete-diary');
    } catch (_) {
      // Backend is not configured for this build, or could not be reached.
      response = null;
    }
    if (response != null && response.statusCode == 401) {
      await storage.removeToken();
      throw const FormatException('Session expired');
    }
    if (response == null || !response.success) {
      final offline = AthleteDiary(saveLocally, _readCache(raw))
        ..displayName = name;
      await DiaryPlatform.sync(offline.data);
      return offline;
    }

    var revision = response.apiResponseBody['revision'] as int;
    var remote = Map<String, dynamic>.from(response.apiResponseBody['data']);
    if (revision == 0 && raw != null) {
      final cached = _readCache(raw);
      if (cached.isNotEmpty) remote = cached;
    }
    final diary = AthleteDiary((value) async {
      final api = ApiClient();
      var result = await api.put(
        '/athlete-diary',
        body: {'revision': revision, 'data': value},
      );
      if (result.statusCode == 409) {
        final latest = await api.get('/athlete-diary');
        if (latest.success && latest.apiResponseBody['revision'] is int) {
          revision = latest.apiResponseBody['revision'] as int;
          result = await api.put(
            '/athlete-diary',
            body: {'revision': revision, 'data': value},
          );
        }
      }
      if (result.statusCode == 401) {
        await storage.removeToken();
        throw const FormatException('Session expired');
      }
      if (!result.success) {
        throw StateError(result.error ?? 'Could not save diary');
      }
      revision = result.apiResponseBody['revision'] as int;
      await storage.writeDiary(key, jsonEncode(value));
    }, remote);
    diary.displayName = name;
    if (diary.data['planRefreshPending'] == true) {
      try {
        await diary.change({
          'workouts': diary.entries('workouts'),
          'planUpdateReason': 'retry_pending_plan',
        });
      } catch (_) {
        // Keep the saved records available while automatic reminders remain paused.
      }
    }
    await DiaryPlatform.sync(diary.data);
    return diary;
  }

  List<Entry> entries(String key) => (data[key] as List? ?? []).cast<Entry>();
  List<Entry> today(String key) =>
      entries(key)
          .where((e) => dayKey(entryTime(e)) == dayKey(DateTime.now()))
          .toList();
  int get fluidMl =>
      today('drinks')
          .fold(0, (sum, e) => sum + (e['ml'] as int) * (e['count'] as int));
  String? mood(DateTime day) => data['moods']?[dayKey(day)];

  List<Entry> get workouts =>
      [...entries('workouts')]
        ..sort((a, b) => entryTime(a).compareTo(entryTime(b)));

  // A shared scheduler may replace its snapshot whenever sessions change.
  Future<void> updateWorkoutSchedule(List<Entry> sessions) =>
      change({'workouts': sessions});

  Future<void> change(Entry patch) async {
    if (saving) throw StateError('A save is in progress.');
    saving = true;
    notifyListeners();
    try {
      final requiresPlan = [
        'bodyWeightKg',
        'foods',
        'drinks',
        'workouts',
        'gym',
        'gymTemperature',
        'reminders',
        'sleep',
        'moods',
        'diet',
        'allergies',
        'dislikes',
        'fullDay',
        'environment',
      ].any(patch.containsKey);
      final next = {...data, ...patch};
      if (requiresPlan) {
        next['planRefreshPending'] = true;
        next['planUpdateReason'] =
            patch['planUpdateReason'] ?? 'changed:${patch.keys.join(',')}';
        next['reminders'] = [
          for (final reminder
              in (next['reminders'] as List? ?? []).cast<Entry>())
            if (reminder['backendTarget'] == true &&
                reminder['status'] == 'Pending')
              {...reminder, 'status': 'Paused'}
            else
              reminder,
        ];
      }
      await persist(next);
      data = next;
      if (requiresPlan) {
        try {
          final plan = await _requestPlan(guidancePayload(this));
          final previous = entries('reminders');
          final revised = <Entry>[
            ...previous.where(
              (r) => r['backendTarget'] != true && r['requirement'] == null,
            ),
          ];
          for (final target in (plan['all_targets'] as List).cast<Entry>()) {
            final id = 'target-${target['target_id']}';
            final old = previous.where((r) => r['id'] == id).firstOrNull;
            final complete = target['status'] == 'completed';
            final time = target['window_start_utc'];
            final sameWindow = old?['scheduled'] == time;
            revised.add({
              'id': id,
              'backendTarget': true,
              'requirement': target['target_id'],
              'windowEnd': target['window_end_utc'],
              'responseStatus': old?['responseStatus'],
              'respondedAt': old?['respondedAt'],
              'responseScheduled': old?['responseScheduled'],
              'kind': target['nutrient'] == 'fluid' ? 'Hydration' : 'Food',
              'text':
                  '${target['label']} - ${target['remaining_amount']} ${target['unit']}',
              'scheduled': time,
              'time': sameWindow && old?['postponed'] == true
                  ? old!['time']
                  : time,
              'postponed': sameWindow && old?['postponed'] == true,
              'status': target['status'] == 'suppressed'
                  ? 'Expired'
                  : complete
                  ? 'Completed'
                  : sameWindow && old?['status'] == 'Skipped'
                  ? 'Skipped'
                  : 'Pending',
            });
          }
          final updated = {
            ...data,
            'backendPlan': plan,
            'planRefreshFailed': false,
            'planRefreshPending': false,
            'reminders': revised,
            'planUpdated': DateTime.now().toUtc().toIso8601String(),
          };
          await persist(updated);
          data = updated;
        } catch (_) {
          data = {...data, 'planRefreshFailed': true};
        }
      }
      if (data.containsKey('reminders') || patch.containsKey('notifications'))
        await DiaryPlatform.sync(data);
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> add(String key, List<Entry> rows) => change({
    key: [...rows, ...entries(key)],
  });
  Future<void> replace(String key, Entry old, Entry? edit) => change({
    key: [
      for (final row in entries(key))
        if (row['id'] != old['id']) row else if (edit != null) edit,
    ],
  });
  Entry moodPatch(DateTime day, String value) => {
    'moodRecordedAt': {
      ...?data['moodRecordedAt'] as Map?,
      dayKey(day): DateTime.now().toUtc().toIso8601String(),
    },
    'moods': {...?data['moods'] as Map?, dayKey(day): value},
  };
}

class DiaryScope extends InheritedNotifier<AthleteDiary> {
  const DiaryScope({
    super.key,
    required AthleteDiary diary,
    required super.child,
  }) : super(notifier: diary);
  static AthleteDiary of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DiaryScope>()!.notifier!;
}
