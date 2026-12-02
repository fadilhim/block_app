import 'package:block_app/block_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppPolicy.blocklist', () {
    const policy = AppPolicy.blocklist({'com.example.blocked'});

    test('blocks listed packages only', () {
      expect(policy.blocks('com.example.blocked'), isTrue);
      expect(policy.blocks('com.example.allowed'), isFalse);
    });

    test('is empty only when nothing is listed', () {
      expect(const AppPolicy.none().isEmpty, isTrue);
      expect(policy.isEmpty, isFalse);
    });
  });

  group('AppPolicy.allowlist', () {
    const policy = AppPolicy.allowlist({'com.example.allowed'});

    test('blocks everything not listed', () {
      expect(policy.blocks('com.example.allowed'), isFalse);
      expect(policy.blocks('com.example.other'), isTrue);
    });

    test('is never empty, an empty allow list blocks everything', () {
      expect(const AppPolicy.allowlist({}).isEmpty, isFalse);
    });
  });

  test('equality ignores package order', () {
    expect(
      const AppPolicy.blocklist({'a', 'b'}),
      const AppPolicy.blocklist({'b', 'a'}),
    );
    expect(
      const AppPolicy.blocklist({'a'}),
      isNot(const AppPolicy.allowlist({'a'})),
    );
  });

  test('defaultGooglePackages feeds an allow list', () {
    final policy = AppPolicy.allowlist(ExcludedApp.defaultGooglePackages);
    expect(policy.blocks('com.google.android.youtube'), isFalse);
    expect(policy.blocks('com.example.tiktok'), isTrue);
  });
}
