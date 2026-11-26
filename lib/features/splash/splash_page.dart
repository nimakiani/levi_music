import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:levi/core/l10n/app_strings.dart';
import 'package:levi/core/theme/app_theme.dart';

/// Launch screen: a spinning vinyl disc wrapped in a living ring of sound,
/// drifting aurora glows behind it and a light sweep travelling across the
/// LEVI wordmark while the library warms up.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _ambient;

  late final Animation<double> _orbFade;
  late final Animation<double> _orbScale;
  late final Animation<double> _ringGrow;
  late final Animation<double> _wordFade;
  late final Animation<double> _wordRise;
  late final Animation<double> _taglineFade;
  late final Animation<double> _loaderFade;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500));
    _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();

    _orbFade = CurvedAnimation(parent: _intro, curve: const Interval(0, 0.4, curve: Curves.easeOut));
    _orbScale = Tween<double>(begin: 0.6, end: 1).animate(
      CurvedAnimation(parent: _intro, curve: const Interval(0, 0.62, curve: Curves.easeOutBack)),
    );
    _ringGrow = CurvedAnimation(parent: _intro, curve: const Interval(0.1, 0.74, curve: Curves.easeOutCubic));
    _wordFade = CurvedAnimation(parent: _intro, curve: const Interval(0.36, 0.8, curve: Curves.easeOut));
    _wordRise = Tween<double>(begin: 26, end: 0).animate(
      CurvedAnimation(parent: _intro, curve: const Interval(0.36, 0.9, curve: Curves.easeOutCubic)),
    );
    _taglineFade = CurvedAnimation(parent: _intro, curve: const Interval(0.56, 0.95, curve: Curves.easeOut));
    _loaderFade = CurvedAnimation(parent: _intro, curve: const Interval(0.72, 1, curve: Curves.easeOut));

    _intro.forward();
  }

  @override
  void dispose() {
    _intro.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final t = reduceMotion ? 0.28 : _ambient.value;

    return Scaffold(
      backgroundColor: AuroraColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _SplashBackdrop(),
          IgnorePointer(
            child: reduceMotion
                ? _GlowField(t: t, accent: accent)
                : AnimatedBuilder(
                    animation: _ambient,
                    builder: (_, __) => _GlowField(t: _ambient.value, accent: accent),
                  ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 640;
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32, vertical: compact ? 16 : 26),
                  child: Column(
                    children: [
                      const Spacer(flex: 3),
                      _VinylOrb(
                        accent: accent,
                        fade: _orbFade,
                        scale: _orbScale,
                        grow: _ringGrow,
                        ambient: _ambient,
                        reduceMotion: reduceMotion,
                      ),
                      SizedBox(height: compact ? 24 : 36),
                      _Wordmark(
                        accent: accent,
                        fade: _wordFade,
                        rise: _wordRise,
                        ambient: _ambient,
                        reduceMotion: reduceMotion,
                      ),
                      SizedBox(height: compact ? 16 : 22),
                      _Tagline(fade: _taglineFade, accent: accent),
                      const Spacer(flex: 4),
                      _SplashLoader(
                        fade: _loaderFade,
                        accent: accent,
                        ambient: _ambient,
                        reduceMotion: reduceMotion,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Deep base gradient with a violet bloom so the screen never looks flat.
class _SplashBackdrop extends StatelessWidget {
  const _SplashBackdrop();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF100D1A), AuroraColors.background, Color(0xFF06070A)],
              stops: [0, 0.55, 1],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.3),
              radius: 0.85,
              colors: [Color(0x663B2A6B), Color(0x003B2A6B)],
              stops: [0, 1],
            ),
          ),
        ),
      ],
    );
  }
}

/// Soft radial glows that slowly drift around the orb.
class _GlowField extends StatelessWidget {
  const _GlowField({required this.t, required this.accent});

  final double t;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final a = math.sin(t * math.pi * 2);
    final b = math.cos(t * math.pi * 2);
    return Stack(
      children: [
        Align(
          alignment: Alignment(0.04 + a * 0.05, -0.26 + b * 0.04),
          child: _Glow(color: accent, size: 520, opacity: 0.3),
        ),
        Align(
          alignment: Alignment(0.9 + b * 0.05, -0.92 + a * 0.05),
          child: const _Glow(color: AuroraColors.accent2, size: 430, opacity: 0.2),
        ),
        Align(
          alignment: Alignment(-0.9 + a * 0.06, 0.92 + b * 0.04),
          child: const _Glow(color: Color(0xFF38BDF8), size: 380, opacity: 0.13),
        ),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size, required this.opacity});

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: opacity * 0.35),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ),
      ),
    );
  }
}

/// The centrepiece: a vinyl disc with a rotating sheen, ringed by equalizer
/// bars that ripple outward as the intro plays.
class _VinylOrb extends StatelessWidget {
  const _VinylOrb({
    required this.accent,
    required this.fade,
    required this.scale,
    required this.grow,
    required this.ambient,
    required this.reduceMotion,
  });

  final Color accent;
  final Animation<double> fade;
  final Animation<double> scale;
  final Animation<double> grow;
  final AnimationController ambient;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([fade, scale, grow, ambient]),
      builder: (context, _) {
        final t = reduceMotion ? 0.28 : ambient.value;
        final ring = reduceMotion ? 1.0 : grow.value;
        return Opacity(
          opacity: fade.value,
          child: Transform.scale(
            scale: scale.value,
            child: SizedBox(
              width: 288,
              height: 288,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CustomPaint(
                      painter: _WaveRingPainter(t: t, reveal: ring, accent: accent),
                    ),
                  ),
                  SizedBox(
                    width: 186,
                    height: 186,
                    child: CustomPaint(
                      painter: _VinylPainter(t: reduceMotion ? 0.15 : t, accent: accent),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Equalizer bars arranged around a circle: they ripple with the music and
/// rotate slowly, tinted from the accent into the secondary accent.
class _WaveRingPainter extends CustomPainter {
  const _WaveRingPainter({required this.t, required this.reveal, required this.accent});

  final double t;
  final double reveal;
  final Color accent;

  static const _count = 56;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width * 0.365;
    final spin = t * math.pi * 2 * 0.08;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;

    for (var i = 0; i < _count; i++) {
      final angle = i / _count * math.pi * 2 - math.pi / 2 + spin;
      final level = (math.sin(t * math.pi * 2 * 1.5 + i * 0.55) * 0.5 + 0.5);
      final len = (7 + level * 30) * reveal;
      if (len < 0.8) continue;

      final dir = Offset(math.cos(angle), math.sin(angle));
      final color = Color.lerp(accent, AuroraColors.accent2, i / _count)!;
      paint.color = color.withValues(alpha: (0.24 + level * 0.6) * reveal);
      canvas.drawLine(center + dir * radius, center + dir * (radius + len), paint);

      // A short mirrored stub inwards gives the ring some depth.
      paint.color = color.withValues(alpha: (0.08 + level * 0.22) * reveal);
      canvas.drawLine(center + dir * (radius - 4), center + dir * (radius - 4 - len * 0.3), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveRingPainter old) =>
      old.t != t || old.reveal != reveal || old.accent != accent;
}

/// Grooved vinyl with a spinning highlight and an accent label at the centre.
class _VinylPainter extends CustomPainter {
  const _VinylPainter({required this.t, required this.accent});

  final double t;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = size.center(Offset.zero);
    final r = size.width / 2;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF1C1F2A), Color(0xFF101219), Color(0xFF07080C)],
          stops: [0, 0.62, 1],
        ).createShader(rect),
    );

    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < 7; i++) {
      groove.color = Colors.white.withValues(alpha: i.isEven ? 0.07 : 0.045);
      canvas.drawCircle(center, r * (0.44 + i * 0.076), groove);
    }

    groove
      ..strokeWidth = 1.6
      ..color = Colors.white.withValues(alpha: 0.24);
    canvas.drawCircle(center, r - 1.2, groove);

    // Rotating specular sweep sells the spin.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(t * math.pi * 2 * 0.5);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawCircle(
      center,
      r - 2,
      Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi / 2,
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: 0.17),
            Colors.transparent,
          ],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
    canvas.restore();

    final labelR = r * 0.34;
    canvas.drawCircle(
      center,
      labelR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(accent, Colors.white, 0.2)!, AuroraColors.accent2],
        ).createShader(rect),
    );
    canvas.drawCircle(
      center,
      labelR - 5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.28),
    );

    canvas.drawCircle(
      center,
      r * 0.058,
      Paint()..color = const Color(0xFF07080C),
    );
  }

  @override
  bool shouldRepaint(covariant _VinylPainter old) => old.t != t || old.accent != accent;
}

class _Wordmark extends StatelessWidget {
  const _Wordmark({
    required this.accent,
    required this.fade,
    required this.rise,
    required this.ambient,
    required this.reduceMotion,
  });

  final Color accent;
  final Animation<double> fade;
  final Animation<double> rise;
  final AnimationController ambient;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([fade, rise, ambient]),
      builder: (context, _) {
        final t = reduceMotion ? 0.28 : ambient.value;
        final spacing = 14 + rise.value * 0.6;
        // A highlight band glides across the glyphs and eases back, so the
        // wordmark shimmers without ever jumping at the loop point.
        final pingPong = (t * 2) % 2;
        final sweep = 0.18 + (pingPong < 1 ? pingPong : 2 - pingPong) * 0.64;
        final edge = Color.lerp(Colors.white, accent, 0.8)!;
        final s1 = (sweep - 0.16).clamp(0.0, 1.0);
        final s2 = sweep.clamp(0.0, 1.0);
        final s3 = (sweep + 0.16).clamp(0.0, 1.0);

        return Opacity(
          opacity: fade.value,
          child: Transform.translate(
            offset: Offset(0, rise.value),
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (rect) => LinearGradient(
                colors: [edge, edge, Colors.white, edge, edge],
                stops: [0, s1, s2, s3, 1],
              ).createShader(rect),
              child: Padding(
                padding: EdgeInsets.only(left: spacing),
                child: Text(
                  'LEVI',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 56,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: spacing,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Tagline extends StatelessWidget {
  const _Tagline({required this.fade, required this.accent});

  final Animation<double> fade;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: fade,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 2,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              gradient: LinearGradient(colors: [accent, AuroraColors.accent2]),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Feel every note.'.tr.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              letterSpacing: 4,
              fontWeight: FontWeight.w600,
              color: AuroraColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Five softly pulsing bars stand in for a progress bar.
class _SplashLoader extends StatelessWidget {
  const _SplashLoader({
    required this.fade,
    required this.accent,
    required this.ambient,
    required this.reduceMotion,
  });

  final Animation<double> fade;
  final Color accent;
  final AnimationController ambient;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: fade,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 28,
            child: AnimatedBuilder(
              animation: ambient,
              builder: (_, __) {
                final t = reduceMotion ? 0.28 : ambient.value;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 5; i++)
                      Container(
                        width: 3.5,
                        height: 7 + (math.sin(t * math.pi * 4 + i * 0.9) * 0.5 + 0.5) * 15,
                        margin: const EdgeInsets.symmetric(horizontal: 3.2),
                        decoration: BoxDecoration(
                          color: i.isEven
                              ? Colors.white
                              : Color.lerp(accent, Colors.white, 0.45)!,
                          borderRadius: BorderRadius.circular(99),
                          boxShadow: [
                            BoxShadow(
                              color: (i.isEven ? Colors.white : accent).withValues(alpha: 0.35),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Preparing your library'.tr,
            style: TextStyle(
              fontSize: 11.5,
              letterSpacing: 0.6,
              color: AuroraColors.textSecondary.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
