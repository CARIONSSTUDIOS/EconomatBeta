import 'package:shared_preferences/shared_preferences.dart';

/// The last address that signed in on this device, offered again at the next
/// sign-in (web LoginView). Only the address, never a password: the storeroom
/// tablet is shared, and the person can forget it in one tap.
const _storageKey = 'last_email';

Future<String?> lastEmail() async {
  try {
    return (await SharedPreferences.getInstance()).getString(_storageKey);
  } catch (_) {
    return null;
  }
}

Future<void> rememberEmail(String email) async {
  try {
    await (await SharedPreferences.getInstance()).setString(_storageKey, email);
  } catch (_) {
    // Typed again next time.
  }
}

Future<void> forgetEmail() async {
  try {
    await (await SharedPreferences.getInstance()).remove(_storageKey);
  } catch (_) {
    // Already out of the field.
  }
}