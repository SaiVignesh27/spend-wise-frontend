import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/sw_ui.dart';

/// Calm splash shown while the session is restored. Everything eases in once; nothing loops
/// except the indeterminate progress bar.
class AppLoadingScreen extends StatelessWidget {
  const AppLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.navy, AppColors.indigo, AppColors.teal],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              const Positioned(
                top: -120,
                right: -90,
                child: _Glow(size: 340, color: Colors.white, opacity: 0.12),
              ),
              const Positioned(
                bottom: -160,
                left: -110,
                child: _Glow(size: 380, color: AppColors.indigoLight, opacity: 0.3),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SwFadeIn(
                      index: 0,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.9, end: 1),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (context, scale, child) =>
                            Transform.scale(scale: scale, child: child),
                        child: const _LogoTile(),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const SwFadeIn(
                      index: 1,
                      child: Column(
                        children: [
                          Text(
                            'Your finances, in focus.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'A clearer view of your money',
                            style: TextStyle(
                              color: Color(0xCCFFFFFF),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    const SwFadeIn(
                      index: 2,
                      child: SizedBox(
                        width: 116,
                        child: ClipRRect(
                          borderRadius: BorderRadius.all(Radius.circular(20)),
                          child: LinearProgressIndicator(
                            minHeight: 3,
                            backgroundColor: Color(0x40FFFFFF),
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _LogoTile extends StatelessWidget {
  const _LogoTile();

  @override
  Widget build(BuildContext context) => Container(
        width: 280,
        height: 140,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.25),
              blurRadius: 36,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          'SpendWise Logo.png',
          fit: BoxFit.cover,
          semanticLabel: 'SpendWise',
        ),
      );
}

/// Soft radial glow; decorative only, so it ignores pointers.
class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color, required this.opacity});

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color.withValues(alpha: opacity), color.withValues(alpha: 0)],
            ),
          ),
          child: SizedBox.square(dimension: size),
        ),
      );
}
