/// Why a BlockApp call failed.
enum BlockAppErrorCode {
  /// The platform has no implementation, for example iOS or a unit test with
  /// no fake platform.
  unsupportedPlatform,

  /// The Android side reported an error.
  nativeFailure,
}

/// Thrown by every BlockApp call that can fail, instead of returning false.
class BlockAppException implements Exception {
  const BlockAppException(this.code, this.message, [this.details]);

  final BlockAppErrorCode code;
  final String message;

  /// The original platform error, when there was one.
  final Object? details;

  @override
  String toString() => 'BlockAppException(${code.name}): $message';
}
