/// Device activation (kovo-server/shared/activation/README.md): an activation
/// key gives an enrolment token, the restaurant server turns it into a device
/// credential, and the app sends that credential at sign-in. An admin can then
/// revoke the device.
///
/// TEMPORARY: the credential is kept in the app's ordinary preferences. It
/// belongs in the Keychain / Keystore, and the app doesn't yet follow the
/// restaurant's address from the activation service (it uses API_URL).
library;

import 'dart:convert';

import 'package:economat/api/api_client.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
const _length = 20;

/// The key's 20 characters, or what is wrong with what was typed: `length`,
/// `character` or `check` (the last one is the Luhn mod 32 check character).
({String? chars, String? problem}) readActivationKey(String text) {
  var chars = text.toUpperCase().replaceAll(RegExp(r'[\s\-_]'), '');
  // A key never contains an O, so a leading KOVO can only be the prefix.
  if (chars.startsWith('KOVO')) chars = chars.substring(4);
  if (chars.length != _length) return (chars: null, problem: 'length');
  if (chars.split('').any((c) => !_alphabet.contains(c))) return (chars: null, problem: 'character');
  var total = 0;
  var factor = 1;
  for (var i = chars.length - 1; i >= 0; i--) {
    final addend = factor * _alphabet.indexOf(chars[i]);
    factor = factor == 2 ? 1 : 2;
    total += addend ~/ _alphabet.length + addend % _alphabet.length;
  }
  if (total % _alphabet.length != 0) return (chars: null, problem: 'check');
  return (chars: chars, problem: null);
}

typedef DeviceActivation = ({String credential, String name});

const _storageKey = 'device_activation';

/// This device's activation for the server the app talks to, or null.
Future<DeviceActivation?> loadDeviceActivation() async {
  try {
    final saved = (await SharedPreferences.getInstance()).getString(_storageKey);
    if (saved == null) return null;
    final json = jsonDecode(saved) as Map<String, dynamic>;
    // Never sent to another server than the one that issued it.
    if (json['server'] != ApiClient.baseUrl) return null;
    return (credential: json['credential'] as String, name: json['name'] as String);
  } catch (_) {
    return null;
  }
}

Future<void> forgetDeviceActivation() async {
  try {
    await (await SharedPreferences.getInstance()).remove(_storageKey);
  } catch (_) {
    // Nothing was stored
  }
}

/// Activates this device with [key]. [platform]: ios, ipados, android, macos,
/// windows or linux. [name] is what the restaurant's admins will see.
Future<void> activateDevice({required String key, required String name, required String platform}) async {
  final read = readActivationKey(key);
  if (read.chars == null) throw const ApiException(ApiError.activationKeyTypo);

  // Which restaurant this app talks to, to refuse another one's key.
  final here = (await ApiClient.anonymous('GET', '/api/system/settings/public/')).orThrow().json;

  final activation = (await ApiClient.activationService('/api/activate/', {
    'key': key.trim(),
    'kind': 'device',
    'device': {'name': name, 'platform': platform, 'app_version': ApiClient.appVersion ?? ''},
  })).orThrow(ApiError.activationFailed).json;

  final restaurant = activation['restaurant'] as Map<String, dynamic>? ?? const {};
  if (restaurant['id'] != (here['restaurant'] as Map?)?['id']) {
    throw ApiException(ApiError.activationOtherRestaurant, extra: {'restaurant_name': restaurant['name']});
  }
  final token = (activation['enrolment'] as Map?)?['token'];
  final enrolled = (await ApiClient.anonymous('POST', '/api/devices/enrol/', body: {'token': token}))
    .orThrow(ApiError.activationFailed)
    .json;
  final credential = enrolled['credential']?.toString();
  if (credential == null || credential.isEmpty) throw const ApiException(ApiError.activationFailed);

  await (await SharedPreferences.getInstance()).setString(
    _storageKey,
    jsonEncode({'server': ApiClient.baseUrl, 'credential': credential, 'name': name}),
  );
}