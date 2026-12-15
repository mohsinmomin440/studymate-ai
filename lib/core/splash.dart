import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Animated startup screen (about 2.8 s), shown once when the app opens.
///
/// Timeline (0 → 1 of the controller):
///   0.00–0.35  glow grows behind the logo
///   0.05–0.45  logo pops in with a bounce and a small turn
///   0.18–0.65  two ripple rings + a burst of sparkles
///   0.40–0.62  light shine sweeps over the logo
///   0.42–0.72  "StudyMate AI" appears letter by letter
///   0.58–0.82  tagline + lime loading bar
///   0.86–1.00  everything zooms and fades, showing the app underneath
///
/// The app loads behind it, so the splash never makes startup slower.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});

  final Widget child;

  static const duration = Duration(milliseconds: 2800);

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: SplashGate.duration);
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Progress of [t] inside the window [a]–[b], eased with [curve].
  double _seg(double t, double a, double b, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: Material(
            type: MaterialType.transparency,
            child: AnimatedBuilder(animation: _c, builder: (context, _) => _frame(_c.value)),
          ),
        ),
      ],
    );
  }

  Widget _frame(double t) {
    final exit = _seg(t, 0.86, 1.0, Curves.easeInCubic);
    final glow = _seg(t, 0.0, 0.35);
    final pop = _seg(t, 0.05, 0.45, Curves.elasticOut);
    final appear = _seg(t, 0.05, 0.2);
    final burst = _seg(t, 0.18, 0.65, Curves.easeOutQuart);
    final shine = _seg(t, 0.40, 0.62, Curves.easeInOut);
    final tagline = _seg(t, 0.58, 0.75);
    final bar = _seg(t, 0.6, 0.84, Curves.easeInOut);
    const logoSize = 124.0;

    return Opacity(
      opacity: 1 - exit,
      child: Transform.scale(
        scale: 1 + exit * 0.25,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2F78A6), Color(0xFF1C2B42), Color(0xFF1C2B42), Color(0xFF1F3A55)],
              stops: [0, 0.38, 0.7, 1],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Big soft glow behind the logo.
              Transform.translate(
                offset: const Offset(0, -60),
                child: Container(
                  width: 420 * glow,
                  height: 420 * glow,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.55),
                        AppColors.lime.withValues(alpha: 0.10),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.55, 1],
                    ),
                  ),
                ),
              ),
              // Ripple rings + sparkle burst.
              Transform.translate(
                offset: const Offset(0, -60),
                child: CustomPaint(size: const Size(360, 360), painter: _BurstPainter(burst)),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: appear,
                    child: Transform.rotate(
                      angle: (1 - pop) * -0.5,
                      child: Transform.scale(
                        scale: 0.3 + 0.7 * pop,
                        child: _ShinyLogo(size: logoSize, shine: shine),
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  _Title(progress: _seg(t, 0.42, 0.72)),
                  const SizedBox(height: 10),
                  Opacity(
                    opacity: tagline,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - tagline)),
                      child: const Text(
                        'Your AI study partner',
                        style: TextStyle(color: Color(0xFFB9D3E4), fontSize: 16, letterSpacing: 0.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Opacity(
                    opacity: tagline,
                    child: Container(
                      width: 150,
                      height: 5,
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Container(
                        width: 150 * bar,
                        decoration: BoxDecoration(
                          gradient: AppColors.progressGradient,
                          borderRadius: BorderRadius.circular(5),
                          boxShadow: [BoxShadow(color: AppColors.lime.withValues(alpha: 0.7), blurRadius: 10)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The logo with a diagonal light shine passing over it.
class _ShinyLogo extends StatelessWidget {
  const _ShinyLogo({required this.size, required this.shine});

  final double size;
  final double shine;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.23),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.6), blurRadius: 40, offset: const Offset(0, 14)),
          BoxShadow(color: AppColors.lime.withValues(alpha: 0.18), blurRadius: 60),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.23),
        child: Stack(
          children: [
            Image.asset('assets/images/logo.png', width: size, height: size),
            if (shine > 0 && shine < 1)
              Positioned.fill(
                child: Transform.translate(
                  offset: Offset((shine * 2 - 1) * size * 1.3, 0),
                  child: Transform.rotate(
                    angle: 0.45,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0.55),
                            Colors.white.withValues(alpha: 0),
                          ],
                          stops: const [0.35, 0.5, 0.65],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "StudyMate AI": each letter rises and fades in a little after the one before.
class _Title extends StatelessWidget {
  const _Title({required this.progress});

  final double progress;

  static const _text = 'StudyMate AI';

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _text.length; i++)
          Builder(builder: (_) {
            final start = i / _text.length * 0.6;
            final p = Curves.easeOutBack.transform(((progress - start) / 0.4).clamp(0.0, 1.0));
            final isAi = i >= _text.length - 2;
            return Opacity(
              opacity: p.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, 22 * (1 - p)),
                child: Text(
                  _text[i],
                  style: TextStyle(
                    fontFamily: Theme.of(context).textTheme.headlineMedium?.fontFamily,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: isAi ? AppColors.lime : Colors.white,
                    shadows: [
                      Shadow(
                        color: (isAi ? AppColors.lime : AppColors.primary).withValues(alpha: 0.6),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// Two expanding rings and 14 sparkles flying out from the centre.
class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t);

  final double t;

  static const _colors = [AppColors.lime, Colors.white, AppColors.primaryLight];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final c = size.center(Offset.zero);

    // Rings.
    for (final delay in [0.0, 0.25]) {
      final p = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      canvas.drawCircle(
        c,
        70 + 110 * p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - p) + 0.5
          ..color = Colors.white.withValues(alpha: 0.45 * (1 - p)),
      );
    }

    // Sparkles (4-point stars).
    const count = 14;
    for (var i = 0; i < count; i++) {
      final angle = i / count * 2 * math.pi + 0.2;
      final dist = 72 + (i.isEven ? 105 : 80) * t;
      final pos = c + Offset(math.cos(angle), math.sin(angle)) * dist;
      final r = (i.isEven ? 7.0 : 4.5) * (1 - t * 0.7);
      final paint = Paint()..color = _colors[i % 3].withValues(alpha: (1 - t).clamp(0.0, 1.0));
      final path = Path()
        ..moveTo(pos.dx, pos.dy - r * 1.6)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx + r * 1.6, pos.dy)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx, pos.dy + r * 1.6)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx - r * 1.6, pos.dy)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx, pos.dy - r * 1.6)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}

