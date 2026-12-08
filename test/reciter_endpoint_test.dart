import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';

// P-012: the catalog endpoint follows the version-policy pattern. Without a
// build define the production URL is used unchanged.
void main() {
  test('recitersApiUrl defaults to the production endpoint', () {
    expect(recitersApiUrl(), recitersApiEndpoint);
    expect(recitersApiEndpoint, startsWith('https://mp3quran.net/api/v3/'));
  });

  test('trusted host rule is unchanged by the endpoint seam', () {
    expect(
      isTrustedAudioServer('https://server11.mp3quran.net/basit/'),
      isTrue,
    );
    expect(isTrustedAudioServer('https://mp3quran.net/x'), isTrue);
    expect(
      isTrustedAudioServer('http://server11.mp3quran.net/basit/'),
      isFalse,
    );
    expect(isTrustedAudioServer('https://evil.example/x'), isFalse);
    expect(isTrustedAudioServer('not a url'), isFalse);
  });
}
