import 'dart:async';

import 'package:flutter/material.dart';

OverlayEntry? _activeFeedback;
Timer? _feedbackTimer;

void showActionFeedback(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  _feedbackTimer?.cancel();
  _activeFeedback?.remove();

  _activeFeedback = OverlayEntry(
    builder: (context) => _ActionFeedback(message: message),
  );
  overlay.insert(_activeFeedback!);

  _feedbackTimer = Timer(const Duration(seconds: 2), () {
    _activeFeedback?.remove();
    _activeFeedback = null;
  });
}

class _ActionFeedback extends StatelessWidget {
  const _ActionFeedback({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom + 92;

    return Positioned(
      left: 16,
      right: 16,
      bottom: bottom,
      child: IgnorePointer(
        child: Material(
          color: Colors.transparent,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.inverseSurface,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.shadow.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colorScheme.onInverseSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
