import 'package:flutter/material.dart';

import '../services/security_service.dart';
import 'lock_screen.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({required this.securityService, required this.onLockNow, super.key});

  final SecurityService securityService;
  final VoidCallback onLockNow;

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  var _hasPin = false;
  var _biometricAvailable = false;
  var _biometricEnabled = false;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  leading: const Icon(Icons.pin),
                  title: Text(_hasPin ? 'Change PIN' : 'Set PIN'),
                  subtitle: Text(_hasPin ? 'Update your screen lock PIN.' : 'Create a PIN before enabling app lock.'),
                  onTap: _openPinSetup,
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint),
                  title: const Text('Biometric unlock'),
                  subtitle: Text(_biometricAvailable ? 'Use fingerprint or face unlock after setting a PIN.' : 'No enrolled biometric unlock is available on this device.'),
                  value: _biometricEnabled,
                  onChanged: _hasPin && _biometricAvailable ? _toggleBiometrics : null,
                ),
                ListTile(
                  leading: const Icon(Icons.lock),
                  title: const Text('Lock now'),
                  subtitle: const Text('Show the dedicated lock screen immediately.'),
                  enabled: _hasPin,
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onLockNow();
                  },
                ),
                ListTile(
                  leading: Icon(Icons.no_encryption, color: Theme.of(context).colorScheme.error),
                  title: const Text('Remove PIN'),
                  subtitle: const Text('Turn off screen lock and biometric unlock.'),
                  enabled: _hasPin,
                  onTap: _removePin,
                ),
              ],
            ),
    );
  }

  Future<void> _load() async {
    final hasPin = await widget.securityService.hasPin();
    final biometricAvailable = await widget.securityService.isBiometricAvailable();
    final biometricEnabled = await widget.securityService.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _hasPin = hasPin;
      _biometricAvailable = biometricAvailable;
      _biometricEnabled = biometricEnabled && hasPin;
      _loading = false;
    });
  }

  Future<void> _openPinSetup() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LockScreen(
          securityService: widget.securityService,
          mode: _hasPin ? LockScreenMode.changePin : LockScreenMode.setup,
          onCancel: () => Navigator.of(context).pop(),
          onUnlocked: () => Navigator.of(context).pop(),
        ),
      ),
    );
    await _load();
  }

  Future<void> _toggleBiometrics(bool value) async {
    if (value) {
      final unlocked = await widget.securityService.authenticateBiometricPrompt();
      if (!unlocked) return;
    }
    await widget.securityService.setBiometricEnabled(value);
    await _load();
  }

  Future<void> _removePin() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove PIN?'),
        content: const Text('PocketNotes will open without a screen lock.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
        ],
      ),
    );

    if (confirmed != true) return;
    await widget.securityService.clearPin();
    await _load();
  }
}
