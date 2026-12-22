import 'dart:math';

/// `Idempotency-Key` for a write (kovo): sent again with the same key, the
/// server answers what it answered the first time, so a double tap or a retry
/// after a lost answer is never counted twice.
///
/// The key stays the same while what's being sent ([signature]) is the same
/// and hasn't been confirmed.
class RequestKey {
  static final _random = Random.secure();
  static const _alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';

  String? _key;
  String? _signature;

  String forSignature(String signature) {
    if (_key == null || _signature != signature) {
      _signature = signature;
      _key = List.generate(32, (_) => _alphabet[_random.nextInt(_alphabet.length)]).join();
    }
    return _key!;
  }

  /// The write went through: the next one is a new one.
  void done() => _key = null;
}