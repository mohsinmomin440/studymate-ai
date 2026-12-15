
import 'package:flutter/material.dart';

import 'theme.dart';

/// Glassmorphism building blocks ("Ocean Glass"):
/// - [AppBackground]: slate-navy background with sky-blue glow (in main.dart).
/// - [GlassCard]: smoky blue frosted panel.
/// - [GradientCard]: teal-blue card (like "AI Study Tip").
/// - [GradientButton]: glossy pill button (blue→lime or magenta→coral).
/// - [LimeBar]: mint-lime progress bar with the % inside.
/// - [GlassCircleIcon]: round glass icon button (back, settings).

bool _isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

/// Background painted once behind every screen.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final size = MediaQuery.sizeOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? AppColors.darkBg : AppColors.lightBg,
          stops: const [0, 0.2, 0.5, 0.85, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: Stack(
                  children: [
                    // Soft "clouds" of light blue, like the reference.
                    _Blob(const Color(0xFF4FB3E6), size.width * 1.2, dark ? 0.35 : 0.35,
                        left: -size.width * 0.1, top: -size.width * 0.75),
                    _Blob(const Color(0xFF4284A6), size.width * 0.9, dark ? 0.30 : 0.18,
                        left: -size.width * 0.45, top: size.height * 0.30),
                    _Blob(const Color(0xFF4284A6), size.width * 0.8, dark ? 0.22 : 0.14,
                        left: size.width * 0.55, top: size.height * 0.52),
                    _Blob(const Color(0xFF3C90B9), size.width * 1.2, dark ? 0.35 : 0.30,
                        left: -size.width * 0.1, top: size.height - size.width * 0.35),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob(this.color, this.size, this.opacity, {required this.left, required this.top});

  final Color color;
  final double size;
  final double opacity;
  final double left;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: opacity), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// A frosted glass panel. Normal [Card]s get a flatter glass look from the theme.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 28,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final shape = BorderRadius.circular(radius);
    // No live blur (BackdropFilter) here on purpose: with 10+ cards on a
    // screen it re-blurs the background every frame while scrolling and makes
    // the app lag. The background is a soft gradient, so a see-through
    // gradient fill looks the same and costs almost nothing.
    final decoration = BoxDecoration(
      borderRadius: shape,
      border: Border.all(color: Glass.border(dark)),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: Glass.gradient(dark),
      ),
    );
    if (onTap == null) {
      return Container(padding: padding, decoration: decoration, child: child);
    }
    return Material(
      type: MaterialType.transparency,
      borderRadius: shape,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: decoration,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Teal-blue card with white text, for hero sections and tips.
class GradientCard extends StatelessWidget {
  const GradientCard({super.key, required this.child, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.tipGradient,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B3B57).withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Soft light in the top-right corner.
            Positioned(
              top: -70,
              right: -50,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Glossy pill button filled with a gradient and a soft glow below it.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.gradient = AppColors.gradient,
    this.icon,
    this.height = 58,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Gradient gradient;
  final IconData? icon;
  final double height;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final glow = gradient.colors.first;
    return Opacity(
      opacity: onPressed == null && !busy ? 0.5 : 1,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(height),
          boxShadow: [
            BoxShadow(color: glow.withValues(alpha: 0.45), blurRadius: 22, offset: const Offset(0, 10)),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(height),
            onTap: busy ? null : onPressed,
            child: Stack(
              children: [
                // Glossy white shine across the middle.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(height),
                      gradient: RadialGradient(
                        center: const Alignment(-0.1, -0.2),
                        radius: 1.1,
                        colors: [Colors.white.withValues(alpha: 0.30), Colors.white.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (icon != null) ...[Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 8)],
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16.5,
                                  shadows: [Shadow(color: Colors.black26, blurRadius: 6)],
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mint-lime progress bar; shows "NN%" inside the filled part when [showLabel].
class LimeBar extends StatelessWidget {
  const LimeBar({super.key, required this.value, this.height = 40, this.showLabel = true});

  final double value;
  final double height;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final v = value.clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: BoxDecoration(color: Glass.track(dark), borderRadius: BorderRadius.circular(height)),
      child: LayoutBuilder(
        builder: (context, box) {
          // Keep the bar wide enough to hold the label even at 0%.
          final minWidth = showLabel ? height * 1.9 : 0.0;
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: v),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, t, _) {
              final width = (box.maxWidth * t).clamp(t == 0 && !showLabel ? 0.0 : minWidth, box.maxWidth);
              return Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: width,
                  height: height,
                  alignment: Alignment.centerRight,
                  padding: EdgeInsets.only(right: height * 0.4),
                  decoration: BoxDecoration(
                    gradient: AppColors.progressGradient,
                    borderRadius: BorderRadius.circular(height),
                    boxShadow: [
                      BoxShadow(color: AppColors.lime.withValues(alpha: 0.35), blurRadius: 12),
                    ],
                  ),
                  child: showLabel
                      ? Text(
                          '${(t * 100).round()}%',
                          style: const TextStyle(
                            color: Color(0xFF13261A),
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Round glass button with an icon (back, settings…).
class GlassCircleIcon extends StatelessWidget {
  const GlassCircleIcon(this.icon, {super.key, this.size = 44, this.onTap, this.iconSize = 18});

  final IconData icon;
  final double size;
  final double iconSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: dark ? const Color(0xFF8FB0CC).withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.7),
        border: Border.all(color: Glass.border(dark)),
      ),
      child: Icon(icon, size: iconSize, color: Theme.of(context).colorScheme.onSurface),
    );
    if (onTap == null) return circle;
    return GestureDetector(onTap: onTap, child: circle);
  }
}

/// Pages fade into each other. The background lives in main.dart (behind the
/// Navigator), so pages are transparent and only their content moves.
class GlassPageTransitions extends PageTransitionsBuilder {
  const GlassPageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    final exit = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: ReverseAnimation(exit),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(enter),
          child: child,
        ),
      ),
    );
  }
}
