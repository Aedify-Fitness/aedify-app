/// The encrypted database is there, but its key is gone or doesn't fit.
/// Trying again can help only if the key comes back.
class DatabaseUnreadable implements Exception {
  const DatabaseUnreadable();

  @override
  String toString() => 'DatabaseUnreadable';
}

/// An encryption step failed. [step] is a fixed name, never data or a key.
class DatabaseEncryptionFailed implements Exception {
  const DatabaseEncryptionFailed(this.step);

  final String step;

  @override
  String toString() => 'DatabaseEncryptionFailed($step)';
}
