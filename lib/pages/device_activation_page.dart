import 'dart:io' show Platform;

import 'package:economat/api/activation.dart';
import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/components/widgets/auth_widgets.dart' show FieldLabel;
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// TEMPORARY screen: type an activation key to register this device with the
/// restaurant. Optional: signing in also works without it.
class DeviceActivationPage extends StatefulWidget {
  const DeviceActivationPage({super.key});
  @override
  State<DeviceActivationPage> createState() => _DeviceActivationPageState();
}

class _DeviceActivationPageState extends State<DeviceActivationPage> {
  final keyCtrl = TextEditingController();
  final nameCtrl = TextEditingController();
  DeviceActivation? activation;
  bool isLoading = true;
  bool isActivating = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    keyCtrl.dispose();
    nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final saved = await loadDeviceActivation();
    if (!mounted) return;
    setState(() {
      activation = saved;
      isLoading = false;
    });
  }

  /// The names the activation service knows.
  String _platform() {
    if (Platform.isAndroid) return 'android';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isWindows) return 'windows';
    if (Platform.isLinux) return 'linux';
    return MediaQuery.sizeOf(context).shortestSide >= 600 ? 'ipados' : 'ios';
  }

  Future<void> _activate() async {
    if (isActivating) return;
    final key = keyCtrl.text.trim();
    final name = nameCtrl.text.trim();
    if (key.isEmpty || name.isEmpty) {
      setState(() => error = const ApiException(ApiError.emptyFields));
      return;
    }
    setState(() {
      isActivating = true;
      error = null;
    });
    try {
      await activateDevice(key: key, name: name, platform: _platform());
      keyCtrl.clear();
      await _load();
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => isActivating = false);
    }
  }

  Future<void> _forget() async {
    await forgetDeviceActivation();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(color: kPaper, border: Border.all(color: kLine)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(t.activateTitle, style: displayStyle(22)),
                  const SizedBox(height: 8),
                  Text(t.activateTemporaryNote, style: TextStyle(fontSize: 13, color: kMuted, height: 1.5)),
                  const SizedBox(height: 20),
                  if (isLoading)
                    Center(child: CircularProgressIndicator(color: kInk))
                  else if (activation != null) ...[
                    Text(t.deviceActivated(activation!.name), style: TextStyle(fontSize: 14, color: kInkSoft)),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      style: hoverFillStyle(),
                      onPressed: _forget,
                      child: Text(t.forgetActivation.toUpperCase()),
                    ),
                  ] else ...[
                    FieldLabel(t.activationKeyLabel),
                    TextField(
                      controller: keyCtrl,
                      enabled: !isActivating,
                      autocorrect: false,
                      enableSuggestions: false,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(hintText: 'KOVO-XXXX-XXXX-XXXX-XXXX-XXXX'),
                    ),
                    const SizedBox(height: 16),
                    FieldLabel(t.deviceNameLabel),
                    TextField(
                      controller: nameCtrl,
                      enabled: !isActivating,
                      maxLength: 60,
                      decoration: InputDecoration(hintText: t.deviceNameHint, counterText: ''),
                      onSubmitted: (_) => _activate(),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: isActivating ? null : _activate,
                      child: isActivating
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(t.activateAction.toUpperCase()),
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    Text(t.apiError(error!), style: TextStyle(fontSize: 13, color: kDanger)),
                  ],
                  const SizedBox(height: 12),
                  TextButton(
                    style: ghostButtonStyle(),
                    onPressed: isActivating ? null : () => Navigator.of(context).pop(),
                    child: Text(t.backToLogin.toUpperCase()),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}