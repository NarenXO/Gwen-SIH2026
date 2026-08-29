import 'dart:async';
import 'package:flutter/material.dart';

class SosCountdownOverlay extends StatefulWidget {
  final int countdownSeconds;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final String? customMessage;

  const SosCountdownOverlay({
    Key? key,
    this.countdownSeconds = 10,
    required this.onConfirm,
    required this.onCancel,
    this.customMessage,
  }) : super(key: key);

  @override
  State<SosCountdownOverlay> createState() => _SosCountdownOverlayState();
}

class _SosCountdownOverlayState extends State<SosCountdownOverlay>
    with SingleTickerProviderStateMixin {
  late int _countdown;
  Timer? _countdownTimer;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _countdown = widget.countdownSeconds;
    _startCountdown();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.repeat(reverse: true);
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _countdown--;
      });

      if (_countdown <= 0) {
        timer.cancel();
        widget.onConfirm();
      }
    });
  }

  void _cancelSOS() {
    _countdownTimer?.cancel();
    widget.onCancel();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.9),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // SOS Icon with pulse animation
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _pulseAnimation.value,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFE63946).withOpacity(0.2),
                        border: Border.all(
                          color: const Color(0xFFE63946),
                          width: 3,
                        ),
                      ),
                      child: const Icon(
                        Icons.sos,
                        size: 60,
                        color: Color(0xFFE63946),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 32),

              // Countdown text
              AnimatedBuilder(
                animation: _scaleAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Text(
                      '$_countdown',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 72,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Warning message
              Text(
                widget.customMessage ?? 'EMERGENCY SOS ACTIVATED',
                style: const TextStyle(
                  color: Color(0xFFE63946),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              Text(
                'Sending alert to emergency contacts...',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),

              // Cancel button
              Container(
                width: 200,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _cancelSOS,
                    borderRadius: BorderRadius.circular(28),
                    child: const Center(
                      child: Text(
                        'CANCEL',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Overlay entry widget for showing/hiding
class SosOverlayManager extends StatefulWidget {
  final Widget child;
  final bool showOverlay;
  final VoidCallback onSosConfirmed;
  final VoidCallback onSosCancelled;
  final String? customMessage;

  const SosOverlayManager({
    Key? key,
    required this.child,
    required this.showOverlay,
    required this.onSosConfirmed,
    required this.onSosCancelled,
    this.customMessage,
  }) : super(key: key);

  @override
  State<SosOverlayManager> createState() => _SosOverlayManagerState();
}

class _SosOverlayManagerState extends State<SosOverlayManager> {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.showOverlay)
          Positioned.fill(
            child: SosCountdownOverlay(
              onConfirm: widget.onSosConfirmed,
              onCancel: widget.onSosCancelled,
              customMessage: widget.customMessage,
            ),
          ),
      ],
    );
  }
}

// Mini SOS button for triggering the overlay
class SosTriggerButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isMini;

  const SosTriggerButton({
    Key? key,
    required this.onPressed,
    this.isMini = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final buttonSize = isMini ? 56.0 : 72.0;

    return Container(
      width: buttonSize,
      height: buttonSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE63946),
            Color(0xFFD62839),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE63946).withOpacity(0.4),
            blurRadius: 16,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: const Icon(
            Icons.sos,
            color: Colors.white,
            size: 32,
          ),
        ),
      ),
    );
  }
}
