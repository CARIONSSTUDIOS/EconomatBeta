import 'package:shared_preferences/shared_preferences.dart';

const _storageKey = 'accepted_terms_version';

/// Kept in memory too, for the run where storage is unavailable.
String? _accepted;

/// The version of the terms accepted on this device, or null.
Future<String?> acceptedTermsVersion() async {
  try {
    _accepted ??= (await SharedPreferences.getInstance()).getString(_storageKey);
  } catch (_) {
    // Storage unavailable: only what was accepted during this run.
  }
  return _accepted;
}

Future<void> rememberAcceptedTerms(String version) async {
  _accepted = version;
  try {
    await (await SharedPreferences.getInstance()).setString(_storageKey, version);
  } catch (_) {
    // Asked again at the next start.
  }
}

/// Tests start from a clean device.
void forgetAcceptedTermsForTest() => _accepted = null;