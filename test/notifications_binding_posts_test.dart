import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/domain/adhan_catalog.dart';
import 'package:quran_yahdi/core/domain/reminders.dart';
import 'package:quran_yahdi/features/notifications/data/notifications_binding.dart';

const MethodChannel _channel = MethodChannel(
  'dexterous.com/flutter/local_notifications',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;
  late bool notificationsEnabled;
  late bool launched;
  late String? launchActionId;
  String? throwOn;

  setUp(() {
    calls = <MethodCall>[];
    notificationsEnabled = false;
    launched = true;
    launchActionId = 'adhan_play:track-7';
    throwOn = null;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          if (throwOn != null && call.method == throwOn) {
            throw PlatformException(code: 'boom');
          }
          switch (call.method) {
            case 'initialize':
              return true;
            case 'canScheduleExactNotifications':
              return true;
            case 'areNotificationsEnabled':
              return notificationsEnabled;
            case 'requestNotificationsPermission':
            case 'requestExactAlarmsPermission':
              return true;
            case 'getNotificationAppLaunchDetails':
              return <String, Object?>{
                'notificationLaunchedApp': launched,
                'notificationResponse': <String, Object?>{
                  'notificationId': 1,
                  'actionId': launchActionId,
                  'input': null,
                  'notificationResponseType': 0,
                  'payload': 'prayer',
                },
              };
            default:
              return null;
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  NotificationResponse tap({String? actionId, String? payload}) =>
      NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: actionId,
        payload: payload,
      );

  int methodCount(String method) =>
      calls.where((c) => c.method == method).length;

  test('the adhan play action wins over the tap payload', () async {
    final binding = NotificationsBinding();
    final played = <String>[];
    final payloads = <String>[];
    final plain = <String>[];
    await binding.init(
      onTap: () => plain.add('default'),
      onTapPayload: payloads.add,
      onPlayAdhan: played.add,
    );

    binding.onNotificationTap(
      tap(actionId: 'adhan_play:track-9', payload: 'prayer'),
    );

    expect(played, ['track-9']);
    expect(payloads, isEmpty);
    expect(plain, isEmpty);
  });

  test(
    'an adhan action with an empty track falls through to payload',
    () async {
      final binding = NotificationsBinding();
      final played = <String>[];
      final payloads = <String>[];
      await binding.init(onTapPayload: payloads.add, onPlayAdhan: played.add);

      binding.onNotificationTap(
        tap(actionId: 'adhan_play:', payload: 'prayer'),
      );

      expect(played, isEmpty);
      expect(payloads, ['prayer']);
    },
  );

  test(
    'an adhan action without a play callback falls through to payload',
    () async {
      final binding = NotificationsBinding();
      final payloads = <String>[];
      await binding.init(onTapPayload: payloads.add);

      binding.onNotificationTap(
        tap(actionId: 'adhan_play:track-9', payload: 'azkar'),
      );

      expect(payloads, ['azkar']);
    },
  );

  test('an unrelated action id keeps the payload routing', () async {
    final binding = NotificationsBinding();
    final played = <String>[];
    final payloads = <String>[];
    await binding.init(onTapPayload: payloads.add, onPlayAdhan: played.add);

    binding.onNotificationTap(tap(actionId: 'snooze', payload: 'prayer'));

    expect(played, isEmpty);
    expect(payloads, ['prayer']);
  });

  test('launchAdhanActionId returns the cold-start track id', () async {
    final binding = NotificationsBinding();

    expect(await binding.launchAdhanActionId(), 'track-7');
  });

  test('launchAdhanActionId is null when the app was not launched', () async {
    launched = false;
    final binding = NotificationsBinding();

    expect(await binding.launchAdhanActionId(), isNull);
  });

  test('launchAdhanActionId is null for an unrelated launch action', () async {
    launchActionId = 'open_app';
    final binding = NotificationsBinding();

    expect(await binding.launchAdhanActionId(), isNull);
  });

  test('launchAdhanActionId is null when the track suffix is empty', () async {
    launchActionId = 'adhan_play:';
    final binding = NotificationsBinding();

    expect(await binding.launchAdhanActionId(), isNull);
  });

  test('launchAdhanActionId never throws when the plugin fails', () async {
    throwOn = 'getNotificationAppLaunchDetails';
    final binding = NotificationsBinding();

    expect(await binding.launchAdhanActionId(), isNull);
  });

  test('a boot permission asked before init drains once init lands', () async {
    final binding = NotificationsBinding();

    await binding.requestBootPermission(azkarEnabled: true);
    expect(calls, isEmpty);

    await binding.init();

    expect(methodCount('requestNotificationsPermission'), 1);
  });

  test(
    'a boot permission after a failed init is dropped, not queued',
    () async {
      final binding = NotificationsBinding();
      throwOn = 'initialize';
      await binding.init();
      throwOn = null;

      await binding.requestBootPermission(azkarEnabled: true);
      calls.clear();
      await binding.init();

      expect(methodCount('requestNotificationsPermission'), 0);
    },
  );

  test('a prayer reminder posts on its per-reciter adhan channel', () async {
    final binding = NotificationsBinding();
    await binding.init();
    calls.clear();

    await binding.scheduleAll([
      ScheduledReminder(
        id: 41,
        fireAt: DateTime.utc(2030, 1, 1, 5),
        title: 'Fajr',
        payload: 'prayer',
        adhanId: kDefaultAdhanId,
      ),
    ]);

    final zoned = calls.where((c) => c.method == 'zonedSchedule').toList();
    expect(zoned, hasLength(1));
    final text = zoned.single.arguments.toString();
    expect(text, contains(adhanChannelId(adhanById(kDefaultAdhanId))));
    expect(text, contains('adhan_play:$kDefaultAdhanId'));
    expect(text, contains('${kDefaultAdhanId}_clip'));
  });

  test('a reminder without an adhan keeps the shared channel', () async {
    final binding = NotificationsBinding();
    await binding.init();
    calls.clear();

    await binding.scheduleAll([
      ScheduledReminder(
        id: 42,
        fireAt: DateTime.utc(2030, 1, 1, 6),
        title: 'Azkar',
        payload: 'azkar',
      ),
    ]);

    final zoned = calls.where((c) => c.method == 'zonedSchedule').toList();
    expect(zoned, hasLength(1));
    final text = zoned.single.arguments.toString();
    expect(text, contains(NotificationsBinding.channelId));
    expect(text, isNot(contains('adhan_play:')));
  });
}
