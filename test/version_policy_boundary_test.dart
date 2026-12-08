import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/domain/version_policy.dart';

// P-021 boundary pinning for the pure version-policy model: the exact
// instants and field edges where a verdict flips.

void main() {
  group('expiry boundary', () {
    final expiry = DateTime.utc(2027, 1, 31);
    final policy = VersionPolicy(
      minSupported: const AppVersion(1, 0, 0),
      latest: const AppVersion(2, 0, 0),
      expiresAt: expiry,
    );

    test('one microsecond before expiry the policy is still authoritative', () {
      expect(
        policy.isExpiredAt(expiry.subtract(const Duration(microseconds: 1))),
        isFalse,
      );
    });

    test('at the exact expiry instant the policy is expired', () {
      expect(policy.isExpiredAt(expiry), isTrue);
    });

    test('a policy without expiry never expires', () {
      const noExpiry = VersionPolicy(
        minSupported: AppVersion(1, 0, 0),
        latest: AppVersion(2, 0, 0),
      );
      expect(noExpiry.isExpiredAt(DateTime.utc(2999)), isFalse);
    });

    test('an unreadable expires_at is dropped, not fatal', () {
      final parsed = VersionPolicy.fromJson({
        'min_supported': '1.0.0',
        'latest': '2.0.0',
        'expires_at': 'not-a-date',
      });
      expect(parsed, isNotNull);
      expect(parsed!.expiresAt, isNull);
    });
  });

  group('parse boundaries', () {
    test('leading zeros parse as the numeric version', () {
      expect(AppVersion.parse('01.002.0003+004'), const AppVersion(1, 2, 3, 4));
    });

    test('a field beyond int range rejects the whole version', () {
      expect(AppVersion.parse('99999999999999999999999.0.0'), isNull);
      expect(AppVersion.parse('1.0.0+99999999999999999999999'), isNull);
    });

    test('zero is a valid version component', () {
      expect(AppVersion.parse('0.0.0'), const AppVersion(0, 0, 0));
      expect(
        const AppVersion(0, 0, 0).compareTo(const AppVersion(0, 0, 1)),
        lessThan(0),
      );
    });

    test('build-only difference flips recommended to up to date', () {
      const policy = VersionPolicy(
        minSupported: AppVersion(1, 0, 0),
        latest: AppVersion(1, 0, 0, 9),
      );
      expect(
        policy.verdictFor(const AppVersion(1, 0, 0, 8)),
        VersionVerdict.updateRecommended,
      );
      expect(
        policy.verdictFor(const AppVersion(1, 0, 0, 9)),
        VersionVerdict.upToDate,
      );
    });
  });

  group('plausibility boundaries', () {
    test('exactly maxMinorAhead minors ahead is accepted, one more is not', () {
      const installed = AppVersion(1, 2, 0);
      const atEdge = VersionPolicy(
        minSupported: AppVersion(1, 4, 0),
        latest: AppVersion(1, 4, 0),
      );
      const beyond = VersionPolicy(
        minSupported: AppVersion(1, 5, 0),
        latest: AppVersion(1, 5, 0),
      );
      expect(atEdge.isPlausibleFor(installed), isTrue);
      expect(beyond.isPlausibleFor(installed), isFalse);
    });

    test('one major ahead with minor above the window is rejected', () {
      const installed = AppVersion(1, 9, 0);
      const atEdge = VersionPolicy(
        minSupported: AppVersion(2, 2, 0),
        latest: AppVersion(2, 2, 0),
      );
      const beyond = VersionPolicy(
        minSupported: AppVersion(2, 3, 0),
        latest: AppVersion(2, 3, 0),
      );
      expect(atEdge.isPlausibleFor(installed), isTrue);
      expect(beyond.isPlausibleFor(installed), isFalse);
    });
  });
}
