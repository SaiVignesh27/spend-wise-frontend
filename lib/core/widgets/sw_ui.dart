import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../utils/formatters.dart';

/// Shared building blocks for every screen, so the app looks and moves consistently.
/// Animations never use timers, so widget tests can always settle.

/// Rounded surface with a soft shadow. Pass [onTap] to make it tappable with a ripple.
class SwCard extends StatelessWidget {
  const SwCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return Container(
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: radius,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Title with an optional trailing action, used above card groups.
class SwSectionHeader extends StatelessWidget {
  const SwSectionHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
          ),
          if (action != null) action!,
        ],
      );
}

/// Friendly empty state shown in place of an empty list.
class SwEmptyCard extends StatelessWidget {
  const SwEmptyCard({super.key, required this.message, this.icon = Icons.inbox_rounded});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SwCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(height: 14),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted, height: 1.4)),
          ],
        ),
      );
}

/// Error state with a retry button.
class SwLoadError extends StatelessWidget {
  const SwLoadError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 42, color: AppColors.textMuted),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
}

/// Fades and slides a child in once. Give each item in a list its own [index] for a stagger.
class SwFadeIn extends StatefulWidget {
  const SwFadeIn({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<SwFadeIn> createState() => _SwFadeInState();
}

class _SwFadeInState extends State<SwFadeIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = (widget.index * 0.08).clamp(0.0, 0.6);
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curve,
      builder: (context, child) => Opacity(
        opacity: curve.value,
        child: Transform.translate(offset: Offset(0, (1 - curve.value) * 14), child: child),
      ),
      child: widget.child,
    );
  }
}

/// Money amount that counts up to its value when it first appears or changes.
class SwAnimatedMoney extends StatelessWidget {
  const SwAnimatedMoney({super.key, required this.value, this.style});

  final Object? value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final target = value is num ? (value as num).toDouble() : double.tryParse('$value') ?? 0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => Text(formatMoney(animated), style: style),
    );
  }
}

/// Coloured metric tile for dashboards: icon, value and label.
class SwStatTile extends StatelessWidget {
  const SwStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.detail,
  });

  final String label;
  final Widget value;
  final IconData icon;
  final Color color;
  final String? detail;

  @override
  Widget build(BuildContext context) => SwCard(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  const SizedBox(height: 4),
                  value,
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(detail!, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}

/// Loading placeholder with a soft shimmer. Use instead of a spinner for list and card content.
class SwSkeleton extends StatefulWidget {
  const SwSkeleton({super.key, this.height = 16, this.width, this.radius = 10});

  final double height;
  final double? width;
  final double radius;

  @override
  State<SwSkeleton> createState() => _SwSkeletonState();
}

class _SwSkeletonState extends State<SwSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + _controller.value * 3, 0),
              end: Alignment(-0.5 + _controller.value * 3, 0),
              colors: const [AppColors.canvasAlt, AppColors.border, AppColors.canvasAlt],
            ),
          ),
        ),
      );
}

/// A stack of skeleton cards shown while a list loads.
class SwSkeletonList extends StatelessWidget {
  const SwSkeletonList({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < count; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: SwCard(
                child: Row(
                  children: [
                    SwSkeleton(height: 44, width: 44, radius: 14),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwSkeleton(height: 14, width: 150),
                          SizedBox(height: 8),
                          SwSkeleton(height: 12, width: 100),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
}

/// Soft radial glow; decorative only, so it ignores pointers.
class SwGlow extends StatelessWidget {
  const SwGlow({super.key, required this.size, required this.color, required this.opacity});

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
