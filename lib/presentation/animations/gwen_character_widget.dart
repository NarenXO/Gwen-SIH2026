import 'dart:math';
import 'package:flutter/material.dart';
import 'gwen_mood_state.dart';
import '../../backend/risk_engine/risk_models.dart';

/// Main character widget for GWEN with dynamic aura effects and animated orb
class GwenCharacterWidget extends StatefulWidget {
  final GwenMood mood;
  final RiskTier riskTier;
  final double size;
  final VoidCallback? onTap;

  const GwenCharacterWidget({
    super.key,
    required this.mood,
    required this.riskTier,
    this.size = 120.0,
    this.onTap,
  });

  @override
  State<GwenCharacterWidget> createState() => _GwenCharacterWidgetState();
}

class _GwenCharacterWidgetState extends State<GwenCharacterWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _ringController;
  late Animation<double> _ringAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    // Pulse animation for aura breathing effect
    _pulseController = AnimationController(
      duration: _getPulseDuration(),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // Ring animation for orbital effects
    _ringController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    );

    _ringAnimation = Tween<double>(
      begin: 0.0,
      end: 2 * pi,
    ).animate(CurvedAnimation(
      parent: _ringController,
      curve: Curves.linear,
    ));

    _pulseController.repeat(reverse: true);
    _ringController.repeat();
  }

  Duration _getPulseDuration() {
    switch (widget.riskTier) {
      case RiskTier.green:
        return const Duration(milliseconds: 2000); // Gentle breathing
      case RiskTier.amber:
        return const Duration(milliseconds: 1500); // Moderate pulse
      case RiskTier.red:
        return const Duration(milliseconds: 800); // Rapid pulse
    }
  }

  @override
  void didUpdateWidget(GwenCharacterWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.riskTier != widget.riskTier) {
      _pulseController.duration = _getPulseDuration();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _ringController.dispose();
    super.dispose();
  }

  Color _getAuraColor() {
    switch (widget.riskTier) {
      case RiskTier.green:
        return const Color(0xFF00B4D8); // Soft Teal
      case RiskTier.amber:
        return const Color(0xFFFFB703); // Amber
      case RiskTier.red:
        return const Color(0xFFE63946); // Red
    }
  }

  Color _getOrbColor() {
    switch (widget.mood) {
      case GwenMood.calm:
      case GwenMood.resting:
        return const Color(0xFF48CAE4);
      case GwenMood.happy:
        return const Color(0xFFFFBE0B);
      case GwenMood.focused:
        return const Color(0xFF8338EC);
      case GwenMood.sleepy:
        return const Color(0xFF7209B7);
      case GwenMood.curious:
        return const Color(0xFF3A86FF);
      case GwenMood.worried:
        return const Color(0xFFFFB703);
      case GwenMood.alert:
        return const Color(0xFFFF6B35);
      case GwenMood.emergency:
        return const Color(0xFFE63946);
      case GwenMood.recovering:
        return const Color(0xFF06D6A0);
      case GwenMood.listening:
        return const Color(0xFF118AB2);
      case GwenMood.thinking:
        return const Color(0xFF073B4C);
      case GwenMood.speaking:
        return const Color(0xFF00B4D8);
      case GwenMood.nudging:
        return const Color(0xFFFF9F1C);
      case GwenMood.hydrating:
        return const Color(0xFF2EC4B6);
      case GwenMood.charging:
        return const Color(0xFF06D6A0);
      case GwenMood.offlineMesh:
        return const Color(0xFF6C757D);
      case GwenMood.searchingWatch:
        return const Color(0xFFADB5BD);
      case GwenMood.lowBattery:
        return const Color(0xFFDC3545);
      case GwenMood.error:
        return const Color(0xFFE63946);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseAnimation, _ringAnimation]),
        builder: (context, child) {
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Aura glow effect
                _buildAuraGlow(),
                // Animated orb
                _buildOrb(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAuraGlow() {
    final auraColor = _getAuraColor();
    final pulseScale = _pulseAnimation.value;
    
    return Container(
      width: widget.size * pulseScale * 1.5,
      height: widget.size * pulseScale * 1.5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            auraColor.withOpacity(0.3),
            auraColor.withOpacity(0.1),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }

  Widget _buildOrb() {
    return AnimatedBuilder(
      animation: _ringAnimation,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _GwenOrbPainter(
            moodColor: _getOrbColor(),
            ringRotation: _ringAnimation.value,
            riskTier: widget.riskTier,
            shakeTime: DateTime.now().millisecondsSinceEpoch / 100,
          ),
        );
      },
    );
  }
}

/// Custom painter for rendering the stylized glowing AI orb
class _GwenOrbPainter extends CustomPainter {
  final Color moodColor;
  final double ringRotation;
  final RiskTier riskTier;
  final double shakeTime;

  _GwenOrbPainter({
    required this.moodColor,
    required this.ringRotation,
    required this.riskTier,
    required this.shakeTime,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width * 0.3;

    // Draw outer glow
    _drawGlow(canvas, center, baseRadius);

    // Draw main orb
    _drawMainOrb(canvas, center, baseRadius);

    // Draw animated rings
    _drawAnimatedRings(canvas, center, baseRadius);

    // Draw inner core
    _drawInnerCore(canvas, center, baseRadius * 0.4);

    // Add shake effect for RED tier
    if (riskTier == RiskTier.red) {
      _drawShakeEffect(canvas, center, baseRadius);
    }
  }

  void _drawGlow(Canvas canvas, Offset center, double radius) {
    final glowPaint = Paint()
      ..color = moodColor.withOpacity(0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);

    canvas.drawCircle(center, radius * 1.8, glowPaint);
  }

  void _drawMainOrb(Canvas canvas, Offset center, double radius) {
    final orbPaint = Paint()
      ..color = moodColor.withOpacity(0.8)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, orbPaint);

    // Add gradient overlay
    final gradientPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          moodColor.withOpacity(0.9),
          moodColor.withOpacity(0.6),
          moodColor.withOpacity(0.3),
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, gradientPaint);
  }

  void _drawAnimatedRings(Canvas canvas, Offset center, double radius) {
    final ringPaint = Paint()
      ..color = moodColor.withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Ring 1
    final ring1Path = Path();
    final ring1Radius = radius * 1.4;
    ring1Path.addOval(Rect.fromCircle(center: center, radius: ring1Radius));
    
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(ringRotation);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawPath(ring1Path, ringPaint);
    canvas.restore();

    // Ring 2 (counter-rotating)
    final ring2Paint = Paint()
      ..color = moodColor.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final ring2Path = Path();
    final ring2Radius = radius * 1.2;
    ring2Path.addOval(Rect.fromCircle(center: center, radius: ring2Radius));
    
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-ringRotation * 0.7);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawPath(ring2Path, ring2Paint);
    canvas.restore();

    // Ring 3 (small inner ring)
    final ring3Paint = Paint()
      ..color = moodColor.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final ring3Path = Path();
    final ring3Radius = radius * 0.7;
    ring3Path.addOval(Rect.fromCircle(center: center, radius: ring3Radius));
    
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(ringRotation * 1.3);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawPath(ring3Path, ring3Paint);
    canvas.restore();
  }

  void _drawInnerCore(Canvas canvas, Offset center, double radius) {
    final corePaint = Paint()
      ..color = Colors.white.withOpacity(0.6)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, corePaint);

    // Core glow
    final coreGlowPaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    canvas.drawCircle(center, radius * 1.2, coreGlowPaint);
  }

  void _drawShakeEffect(Canvas canvas, Offset center, double radius) {
    final shakeX = sin(shakeTime) * 2.0;
    final shakeY = cos(shakeTime) * 2.0;

    canvas.save();
    canvas.translate(shakeX, shakeY);

    // Draw additional warning indicators
    final warningPaint = Paint()
      ..color = const Color(0xFFFF6B35).withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 0; i < 8; i++) {
      final angle = (i * pi / 4) + (shakeTime * 0.1);
      final startRadius = radius * 1.6;
      final endRadius = radius * 2.0;
      
      final startX = center.dx + cos(angle) * startRadius;
      final startY = center.dy + sin(angle) * startRadius;
      final endX = center.dx + cos(angle) * endRadius;
      final endY = center.dy + sin(angle) * endRadius;

      canvas.drawLine(
        Offset(startX, startY),
        Offset(endX, endY),
        warningPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_GwenOrbPainter oldDelegate) {
    return oldDelegate.moodColor != moodColor ||
        oldDelegate.ringRotation != ringRotation ||
        oldDelegate.riskTier != riskTier ||
        oldDelegate.shakeTime != shakeTime;
  }
}
