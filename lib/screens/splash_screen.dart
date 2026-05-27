import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'main_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _logoController;
  late final Animation<double> _logoScale;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _logoScale = CurvedAnimation(parent: _logoController, curve: Curves.elasticOut);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final storage = StorageService();
    await storage.init();
    await Future.delayed(const Duration(milliseconds: 2400));
    if (!mounted) return;
    final next = storage.onboarded
        ? const MainScreen()
        : const OnboardingScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => next,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 3),
            ScaleTransition(
              scale: _logoScale,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.music_note_rounded,
                        color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Musico',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(flex: 3),
            const _DotsLoader(),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

/// Rotating ring of fading dots (matches the reference splash loader).
class _DotsLoader extends StatefulWidget {
  const _DotsLoader();

  @override
  State<_DotsLoader> createState() => _DotsLoaderState();
}

class _DotsLoaderState extends State<_DotsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          size: const Size(38, 38),
          painter: _DotsPainter(_controller.value),
        );
      },
    );
  }
}

class _DotsPainter extends CustomPainter {
  final double t;
  _DotsPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    const count = 8;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;
    for (var i = 0; i < count; i++) {
      final angle = (2 * math.pi / count) * i;
      final phase = ((t + i / count) % 1.0);
      final opacity = (0.25 + 0.75 * phase).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = AppColors.primary.withValues(alpha: opacity);
      final offset = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawCircle(offset, 3, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter oldDelegate) => oldDelegate.t != t;
}
