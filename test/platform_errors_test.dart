import 'package:block_app/block_app.dart';
import 'package:block_app/src/messages.g.dart' as wire;
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channelName =
      'dev.flutter.pigeon.block_app.BlockAppHostApi.applyPolicy';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void respondWith(List<Object?> reply) {
    messenger.setMockMessageHandler(
      channelName,
      (_) async => wire.BlockAppHostApi.pigeonChannelCodec.encodeMessage(reply),
    );
  }

  tearDown(() => messenger.setMockMessageHandler(channelName, null));

  test('native failures become BlockAppException(nativeFailure)', () async {
    respondWith(<Object?>['policy-rejected', 'policy rejected', null]);

    await expectLater(
      MethodChannelBlockAppPlatform().applyPolicy(const AppPolicy.none()),
      throwsA(
        isA<BlockAppException>()
            .having((e) => e.code, 'code', BlockAppErrorCode.nativeFailure)
            .having((e) => e.message, 'message', 'policy rejected'),
      ),
    );
  });

  test(
    'a missing handler becomes BlockAppException(unsupportedPlatform)',
    () async {
      respondWith(<Object?>[
        'channel-error',
        'Unable to establish connection',
        null,
      ]);

      await expectLater(
        MethodChannelBlockAppPlatform().applyPolicy(const AppPolicy.none()),
        throwsA(
          isA<BlockAppException>().having(
            (e) => e.code,
            'code',
            BlockAppErrorCode.unsupportedPlatform,
          ),
        ),
      );
    },
  );
}
