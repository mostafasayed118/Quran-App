import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/platform/home_widget_updater.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('home_widget');
  late List<MethodCall> calls;
  var failPlatform = false;

  setUp(() {
    calls = <MethodCall>[];
    failPlatform = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (failPlatform) {
            throw PlatformException(code: 'no_widget', message: 'absent');
          }
          return true;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'update saves every field, then refreshes the qualified provider',
    () async {
      const updater = PlatformHomeWidgetUpdater();

      await updater.update(
        appName: 'Quran Yahdi',
        label: 'المغرب',
        prayer: 'maghrib',
        time: '18:04',
        city: 'Cairo',
      );

      final saves = calls.where((c) => c.method == 'saveWidgetData').toList();
      expect(saves, hasLength(5));
      final byId = <String, Object?>{
        for (final call in saves)
          (call.arguments as Map<dynamic, dynamic>)['id'] as String:
              (call.arguments as Map<dynamic, dynamic>)['data'],
      };
      expect(byId['app_name'], 'Quran Yahdi');
      expect(byId['next_prayer_label'], 'المغرب');
      expect(byId['next_prayer'], 'maghrib');
      expect(byId['next_prayer_time'], '18:04');
      expect(byId['city'], 'Cairo');

      final refresh = calls.last;
      expect(refresh.method, 'updateWidget');
      final args = refresh.arguments as Map<dynamic, dynamic>;
      expect(
        args['qualifiedAndroidName'],
        PlatformHomeWidgetUpdater.providerClass,
      );
    },
  );

  test(
    'a platform failure is swallowed: the widget never breaks the app',
    () async {
      failPlatform = true;
      const updater = PlatformHomeWidgetUpdater();

      await updater.update(
        appName: 'Quran Yahdi',
        label: 'الفجر',
        prayer: 'fajr',
        time: '04:12',
        city: 'Cairo',
      );
    },
  );
}
