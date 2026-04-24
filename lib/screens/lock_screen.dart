import 'package:flutter/material.dart';

import '../services/security_service.dart';

enum LockScreenMode { setup, unlock, changePin }

class LockScreen extends StatefulWidget {
  const LockScreen({
    required this.securityService,
    required this.mode,
    required this.onUnlocked,
    this.onCancel,
    super.key,
  });

  final SecurityService securityService;
  final LockScreenMode mode;
  final VoidCallback onUnlocked;
  final VoidCallback? onCancel;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  var _error = '';
  var _busy = false;
  var _biometricAvailable = false;
  var _biometricEnabled = false;

  bool get _isSetup => widget.mode == LockScreenMode.setup || widget.mode == LockScreenMode.changePin;

  @override
  void initState() {
    super.initState();
    _loadBiometricState();
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final title = switch (widget.mode) {
      LockScreenMode.setup => 'Create PIN',
      LockScreenMode.changePin => 'Change PIN',
      LockScreenMode.unlock => 'Screen locked',
    };
    final buttonLabel = _isSetup ? 'Save PIN' : 'Unlock';

    return Scaffold(
      appBar: widget.onCancel == null
          ? null
          : AppBar(
              title: Text(title),
              leading: IconButton(
                tooltip: 'Close',
                onPressed: widget.onCancel,
                icon: const Icon(Icons.close),
              ),
            ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.lock, size: 54, color: colorScheme.primary),
                  const SizedBox(height: 20),
                  Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    _isSetup ? 'Use a 4 to 12 digit PIN to protect your notes and saved links.' : 'Enter your PIN to open PocketNotes.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _pinController,
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 12,
                    decoration: InputDecoration(labelText: _isSetup ? 'New PIN' : 'PIN', counterText: ''),
                    onSubmitted: (_) => _submit(),
                  ),
                  if (_isSetup) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _confirmController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 12,
                      decoration: const InputDecoration(labelText: 'Confirm PIN', counterText: ''),
                      onSubmitted: (_) => _submit(),
                    ),
                  ],
                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(_error, style: TextStyle(color: colorScheme.error)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _busy ? null : _submit,
                    icon: _busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.lock_open),
                    label: Text(buttonLabel),
                  ),
                  if (!_isSetup && _biometricAvailable && _biometricEnabled) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _unlockWithBiometrics,
                      icon: const Icon(Icons.fingerprint),
                      label: const Text('Use biometric unlock'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _loadBiometricState() async {
    final available = await widget.securityService.isBiometricAvailable();
    final enabled = await widget.securityService.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _biometricAvailable = available;
      _biometricEnabled = enabled;
    });
    if (widget.mode == LockScreenMode.unlock && available && enabled) {
      await _unlockWithBiometrics();
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = '';
    });

    final pin = _pinController.text.trim();
    if (!_validPin(pin)) {
      _finishWithError('PIN must be 4 to 12 digits.');
      return;
    }

    if (_isSetup) {
      if (pin != _confirmController.text.trim()) {
        _finishWithError('PIN entries do not match.');
        return;
      }
      await widget.securityService.setPin(pin);
      if (mounted) widget.onUnlocked();
      return;
    }

    final verified = await widget.securityService.verifyPin(pin);
    if (!mounted) return;
    if (verified) {
      widget.onUnlocked();
    } else {
      _finishWithError('Incorrect PIN.');
    }
  }

  Future<void> _unlockWithBiometrics() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    final unlocked = await widget.securityService.authenticateWithBiometrics();
    if (!mounted) return;
    if (unlocked) {
      widget.onUnlocked();
    } else {
      setState(() => _busy = false);
    }
  }

  bool _validPin(String pin) {
    return RegExp(r'^\d{4,12}$').hasMatch(pin);
  }

  void _finishWithError(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }
}
