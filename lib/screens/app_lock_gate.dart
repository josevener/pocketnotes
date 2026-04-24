import 'package:flutter/material.dart';

import '../services/security_service.dart';
import 'lock_screen.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({
    required this.securityService,
    required this.childBuilder,
    super.key,
  });

  final SecurityService securityService;
  final Widget Function(VoidCallback lockNow) childBuilder;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  var _loading = true;
  var _locked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _lockIfEnabled();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_locked) {
      return LockScreen(
        securityService: widget.securityService,
        mode: LockScreenMode.unlock,
        onUnlocked: () => setState(() => _locked = false),
      );
    }

    return widget.childBuilder(() {
      _lockNow();
    });
  }

  Future<void> _load() async {
    final hasPin = await widget.securityService.hasPin();
    if (!mounted) return;
    setState(() {
      _locked = hasPin;
      _loading = false;
    });
  }

  Future<void> _lockIfEnabled() async {
    final hasPin = await widget.securityService.hasPin();
    if (!mounted || !hasPin) return;
    setState(() {
      _locked = true;
    });
  }

  Future<void> _lockNow() async {
    final hasPin = await widget.securityService.hasPin();
    if (!mounted || !hasPin) return;
    setState(() => _locked = true);
  }
}
