import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:quran_yahdi/features/quran/data/ayah_sharer.dart';

class _TempPathProvider extends PathProviderPlatform {
  _TempPathProvider(this.path);

  final String path;

  @override
  Future<String?> getTemporaryPath() async => path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  late Directory tmp;
  late List<MethodCall> calls;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('quran_yahdi_sharer');
    PathProviderPlatform.instance = _TempPathProvider(tmp.path);
    addTearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });
  });

  setUp(() {
    calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return 'success';
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Map<dynamic, dynamic> argumentsOf(MethodCall call) =>
      call.arguments as Map<dynamic, dynamic>;

  test('shareText forwards the verse text to the platform sheet', () async {
    const sharer = SharePlusAyahSharer();

    await sharer.shareText('بسم الله الرحمن الرحيم');

    expect(calls, hasLength(1));
    expect(calls.single.method, 'share');
    expect(argumentsOf(calls.single)['text'], 'بسم الله الرحمن الرحيم');
    expect(argumentsOf(calls.single)['paths'], isNull);
  });

  test('shareImage writes the card bytes, then shares file and text', () async {
    const sharer = SharePlusAyahSharer();
    final bytes = Uint8List.fromList(const [137, 80, 78, 71, 13, 10]);

    await sharer.shareImage(
      bytes,
      fileName: 'ayah_card.png',
      text: 'نص الآية',
    );

    final written = File('${tmp.path}/ayah_card.png');
    expect(written.existsSync(), isTrue);
    expect(await written.readAsBytes(), bytes);

    expect(calls, hasLength(1));
    final args = argumentsOf(calls.single);
    expect(args['text'], 'نص الآية');
    final paths = args['paths'] as List<dynamic>;
    expect(paths, hasLength(1));
    expect((paths.single as String).endsWith('ayah_card.png'), isTrue);
  });
}
