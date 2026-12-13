import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/update/data/review_service.dart';
import 'package:quran_yahdi/features/update/data/version_ack_store.dart';

import 'support/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dev.britannio.in_app_review');
  late List<MethodCall> calls;
  var failPlatform = false;

  setUp(() {
    calls = <MethodCall>[];
    failPlatform = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (failPlatform) {
            throw PlatformException(code: 'unavailable', message: 'no store');
          }
          return call.method == 'isAvailable' ? true : null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('the gateway reports availability from the platform surface', () async {
    final gateway = InAppReviewGateway();

    expect(await gateway.isAvailable(), isTrue);
    expect(calls.single.method, 'isAvailable');
  });

  test('a platform failure reads as unavailable, never throws', () async {
    failPlatform = true;
    final gateway = InAppReviewGateway();

    expect(await gateway.isAvailable(), isFalse);
  });

  test('requestReview reaches the platform once', () async {
    final gateway = InAppReviewGateway();

    await gateway.requestReview();

    expect(calls.single.method, 'requestReview');
  });

  test(
    'on a non-Android host the listing reports false, never throws',
    () async {
      // The platform interface only reaches the method channel on Android
      // (iOS/macOS pass the store id; Windows needs a Microsoft store id this
      // app does not configure; anything else is unsupported). The gateway
      // contract is the fail-open false either way, so the button can toast.
      final listing = InAppReviewStoreListing();

      expect(await listing.open(), isFalse);
      expect(calls, isEmpty);
    },
  );

  test('a store listing failure reports false instead of throwing', () async {
    failPlatform = true;
    final listing = InAppReviewStoreListing();

    expect(await listing.open(), isFalse);
  });

  test(
    'a scheduling failure is swallowed, never thrown to onboarding',
    () async {
      final db = newTestDb();
      await db.customStatement('DROP TABLE settings_table');
      final service = ReviewService(db: db, gateway: InAppReviewGateway());

      await service.maybeRequestAfterOnboarding();
    },
  );
}
