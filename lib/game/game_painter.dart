import 'dart:math';

import 'package:flutter/material.dart';

import 'game_engine.dart';
import 'game_types.dart';

class GamePainter extends CustomPainter {
  final GameEngine engine;
  final GameInput input;
  final int repaintTick;

  final Random _rng = Random();

  GamePainter({
    required this.engine,
    required this.input,
    required this.repaintTick,
  });

  Color _hsla(
    double hue,
    double alpha, [
    double lightness = 0.7,
    double sat = 1.0,
  ]) {
    final a = alpha.clamp(0.0, 1.0);
    return HSLColor.fromAHSL(a, hue % 360, sat, lightness).toColor();
  }

  void _drawGlow(
    Canvas canvas,
    Offset center,
    double radius,
    double hue,
    double alpha,
  ) {
    final paint = Paint()
      ..blendMode = BlendMode.plus
      ..shader = RadialGradient(
        colors: [
          _hsla(hue, alpha, 0.70),
          _hsla(hue, alpha * 0.28, 0.64),
          _hsla(hue, 0.0, 0.60),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center,
    double fontSize,
    Color color, {
    FontWeight weight = FontWeight.bold,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Dynamic Sector Background
    final sectorColors = switch (engine.currentSector) {
      SectorType.nebula => [const Color(0xFF0F172A), const Color(0xFF050812)],
      SectorType.plasmaStorm => [
        const Color(0xFF1E1035),
        const Color(0xFF090414),
      ],
      SectorType.cyberMinefield => [
        const Color(0xFF06221D),
        const Color(0xFF030D0A),
      ],
    };

    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.1),
        radius: 1.1,
        colors: sectorColors,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    canvas.save();
    if (engine.shake > 0.2) {
      final sx = (_rng.nextDouble() * 2 - 1) * engine.shake;
      final sy = (_rng.nextDouble() * 2 - 1) * engine.shake;
      canvas.translate(sx, sy);
    }

    // Stars
    final starPaint = Paint()..blendMode = BlendMode.plus;
    for (final s in engine.stars) {
      final tw = 0.5 + 0.5 * sin(engine.t * 2 + s.tw);
      starPaint.color = _hsla(GameEngine.hueBlue, 0.45 * s.z * tw, 0.85);
      canvas.drawCircle(Offset(s.x, s.y), s.size, starPaint);
    }

    // Plasma Strike Hazards
    for (final ph in engine.plasmaHazards) {
      final p1 = Offset(ph.x1, ph.y1);
      final p2 = Offset(ph.x2, ph.y2);
      if (ph.warningTimer > 0) {
        // Red warning laser line
        final blink = (ph.warningTimer * 12).floor() % 2 == 0;
        if (blink) {
          canvas.drawLine(
            p1,
            p2,
            Paint()
              ..color = const Color(0xCCF43F5E)
              ..strokeWidth = 1.4,
          );
        }
      } else if (ph.active) {
        // Massive lightning beam
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..blendMode = BlendMode.plus
            ..color = const Color(0xEE38BDF8)
            ..strokeWidth = 24.0,
        );
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..blendMode = BlendMode.plus
            ..color = Colors.white
            ..strokeWidth = 8.0,
        );
      }
    }

    // Space Mines
    for (final m in engine.mines) {
      final c = Offset(m.x, m.y);
      _drawGlow(canvas, c, 24, GameEngine.huePink, 0.35);
      canvas.save();
      canvas.translate(m.x, m.y);
      canvas.rotate(m.rot);

      final p = Paint()
        ..blendMode = BlendMode.plus
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = _hsla(GameEngine.huePink, 0.9, 0.7);

      canvas.drawCircle(Offset.zero, m.radius, p);
      for (int i = 0; i < 4; i++) {
        final a = (i / 4) * pi * 2;
        canvas.drawLine(
          Offset(cos(a) * m.radius, sin(a) * m.radius),
          Offset(cos(a) * (m.radius + 6), sin(a) * (m.radius + 6)),
          p,
        );
      }
      canvas.restore();
    }

    // Sparks (Dropped Currency)
    for (final o in engine.sparkOrbs) {
      final c = Offset(o.x, o.y);
      _drawGlow(canvas, c, 12, GameEngine.hueYellow, 0.5);
      canvas.drawCircle(
        c,
        3.0,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = const Color(0xFFFBBF24),
      );
    }

    // Power-ups
    for (final p in engine.powerUps) {
      final hue = switch (p.type) {
        PowerUpType.heal => GameEngine.hueGreen,
        PowerUpType.rapid => GameEngine.hueYellow,
        PowerUpType.shield => GameEngine.hueBlue,
        PowerUpType.nova => GameEngine.huePink,
      };
      final center = Offset(p.x, p.y);
      _drawGlow(canvas, center, 24, hue, 0.36);
      final tag = switch (p.type) {
        PowerUpType.heal => '+',
        PowerUpType.rapid => 'R',
        PowerUpType.shield => 'S',
        PowerUpType.nova => 'N',
      };
      _drawText(canvas, tag, center, 11, _hsla(hue, 0.95, 0.92));
    }

    // Asteroids
    for (final a in engine.asteroids) {
      canvas.save();
      canvas.translate(a.x, a.y);
      canvas.rotate(a.rot);
      final path = Path();
      for (int i = 0; i < a.vertices.length; i++) {
        final ang = (i / a.vertices.length) * pi * 2;
        final r = a.radius * a.vertices[i];
        final px = cos(ang) * r;
        final py = sin(ang) * r;
        if (i == 0)
          path.moveTo(px, py);
        else
          path.lineTo(px, py);
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = _hsla(a.hue, 0.14, 0.60),
      );
      canvas.drawPath(
        path,
        Paint()
          ..blendMode = BlendMode.plus
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = _hsla(a.hue, 0.9, 0.72),
      );
      canvas.restore();
    }

    // Enemies
    for (final e in engine.enemies) {
      _drawGlow(
        canvas,
        Offset(e.x, e.y),
        e.radius * 2.2,
        e.hue,
        e.kind == EnemyKind.boss ? 0.35 : 0.25,
      );

      // Sniper telegraph targeting line
      if (e.kind == EnemyKind.sniper && e.shootTimer < 1.2) {
        final aimAng = e.angle;
        canvas.drawLine(
          Offset(e.x, e.y),
          Offset(e.x + cos(aimAng) * 600, e.y + sin(aimAng) * 600),
          Paint()
            ..color = const Color(0x77F43F5E)
            ..strokeWidth = 1.0,
        );
      }

      canvas.save();
      canvas.translate(e.x, e.y);
      canvas.rotate(e.angle);

      final path = Path();
      if (e.kind == EnemyKind.boss) {
        path
          ..moveTo(e.radius * 1.25, 0)
          ..lineTo(e.radius * 0.2, -e.radius * 0.95)
          ..lineTo(-e.radius * 0.95, -e.radius * 1.1)
          ..lineTo(-e.radius * 0.5, 0)
          ..lineTo(-e.radius * 0.95, e.radius * 1.1)
          ..lineTo(e.radius * 0.2, e.radius * 0.95);
      } else if (e.kind == EnemyKind.bomber) {
        path
          ..moveTo(e.radius, -e.radius * 0.45)
          ..lineTo(e.radius, e.radius * 0.45)
          ..lineTo(-e.radius * 0.85, e.radius * 0.95)
          ..lineTo(-e.radius * 0.55, 0)
          ..lineTo(-e.radius * 0.85, -e.radius * 0.95);
      } else if (e.kind == EnemyKind.swarmer) {
        path
          ..moveTo(e.radius * 1.3, 0)
          ..lineTo(-e.radius * 0.8, -e.radius * 0.6)
          ..lineTo(-e.radius * 0.8, e.radius * 0.6);
      } else {
        path
          ..moveTo(e.radius * 1.2, 0)
          ..lineTo(-e.radius * 0.9, -e.radius * 0.85)
          ..lineTo(-e.radius * 0.45, 0)
          ..lineTo(-e.radius * 0.9, e.radius * 0.85);
      }
      path.close();

      canvas.drawPath(
        path,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = _hsla(e.hue, 0.22, 0.62),
      );
      canvas.drawPath(
        path,
        Paint()
          ..blendMode = BlendMode.plus
          ..style = PaintingStyle.stroke
          ..strokeWidth = e.kind == EnemyKind.boss ? 2.4 : 1.8
          ..color = _hsla(e.hue, 0.95, 0.75),
      );
      canvas.restore();
    }

    // Light-Beam Bullets
    for (final b in engine.bullets) {
      final spd = max(1.0, GameEngine.hypot(b.vx, b.vy));
      final p1 = Offset(b.x - (b.vx / spd) * b.len, b.y - (b.vy / spd) * b.len);
      final p2 = Offset(b.x, b.y);

      final shader = LinearGradient(
        colors: [
          _hsla(b.hue, 0.0, 0.65),
          _hsla(b.hue, 0.65, 0.72),
          const Color(0xF2FFFFFF),
        ],
        stops: const [0.0, 0.7, 1.0],
      ).createShader(Rect.fromPoints(p1, p2));

      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..blendMode = BlendMode.plus
          ..strokeCap = StrokeCap.round
          ..strokeWidth = b.radius * 3.2
          ..color = _hsla(b.hue, 0.28, 0.70),
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..blendMode = BlendMode.plus
          ..strokeCap = StrokeCap.round
          ..strokeWidth = b.radius * 0.95
          ..shader = shader,
      );
    }

    // Player Ship + Dash Afterimages + Shield
    final player = engine.player;
    if (player.hp > 0) {
      if (player.shield) {
        final pulse = 1 + 0.08 * sin(engine.t * 6);
        canvas.drawCircle(
          Offset(player.x, player.y),
          player.radius * 1.65 * pulse,
          Paint()
            ..blendMode = BlendMode.plus
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = _hsla(GameEngine.hueBlue, 0.72, 0.78),
        );
      }

      final blink =
          player.invuln > 0 && ((player.invuln * 16).floor() % 2 == 0);
      if (!blink) {
        final shipHue = player.dashTimer > 0
            ? GameEngine.huePink
            : (player.rapidTimer > 0
                  ? GameEngine.hueYellow
                  : GameEngine.hueBlue);
        _drawGlow(
          canvas,
          Offset(player.x, player.y),
          player.radius * 2.4,
          shipHue,
          0.3,
        );

        canvas.save();
        canvas.translate(player.x, player.y);
        canvas.rotate(player.angle);
        final path = Path()
          ..moveTo(player.radius * 1.35, 0)
          ..lineTo(-player.radius * 0.9, -player.radius * 0.9)
          ..lineTo(-player.radius * 0.45, 0)
          ..lineTo(-player.radius * 0.9, player.radius * 0.9)
          ..close();

        canvas.drawPath(
          path,
          Paint()
            ..blendMode = BlendMode.plus
            ..color = _hsla(shipHue, 0.28, 0.65),
        );
        canvas.drawPath(
          path,
          Paint()
            ..blendMode = BlendMode.plus
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = _hsla(shipHue, 1.0, 0.80),
        );
        canvas.restore();
      }
    }

    // Shockwave Rings
    for (final r in engine.rings) {
      canvas.drawCircle(
        Offset(r.x, r.y),
        r.radius,
        Paint()
          ..blendMode = BlendMode.plus
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = _hsla(r.hue, r.life * 0.7, 0.70),
      );
    }

    // Particles + Glyphs
    for (final pt in engine.particles) {
      final ratio = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      final pos = Offset(pt.x, pt.y);
      _drawGlow(canvas, pos, pt.size * 5, pt.hue, 0.4 * ratio);
      if (pt.ch != null) {
        _drawText(
          canvas,
          pt.ch!,
          pos,
          9 + pt.size * 2.5,
          _hsla(pt.hue, ratio, 0.90),
          weight: FontWeight.normal,
        );
      } else {
        canvas.drawCircle(
          pos,
          pt.size * ratio,
          Paint()
            ..blendMode = BlendMode.plus
            ..color = _hsla(pt.hue, ratio, 0.90),
        );
      }
    }

    // Floating Texts
    for (final ft in engine.floatingTexts) {
      final alpha = (ft.life / ft.maxLife).clamp(0.0, 1.0);
      _drawText(
        canvas,
        ft.text,
        Offset(ft.x, ft.y),
        11,
        _hsla(ft.hue, alpha, 0.82),
      );
    }

    canvas.restore();

    // Damage Flash
    if (engine.damageFlash > 0) {
      final flashPaint = Paint()
        ..shader = RadialGradient(
          radius: 0.85,
          colors: [
            Colors.transparent,
            Color.fromRGBO(244, 63, 94, engine.damageFlash * 0.38),
          ],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, flashPaint);
    }

    // Wave Banner
    if (engine.status == GameStatus.playing &&
        engine.waveBannerTimer > 0 &&
        engine.waveBannerText.isNotEmpty) {
      final fade =
          min(1.0, engine.waveBannerTimer * 1.6) *
          min(1.0, (2.6 - engine.waveBannerTimer + 0.4) * 2);
      final hue = engine.wave % 5 == 0
          ? GameEngine.huePink
          : GameEngine.hueBlue;
      _drawText(
        canvas,
        engine.waveBannerText,
        Offset(size.width / 2, size.height * 0.22),
        15,
        _hsla(hue, fade.clamp(0.0, 0.9), 0.82),
      );
    }

    // Virtual D-Pad Graphic (If Virtual DPad mode is selected)
    if (engine.status == GameStatus.playing &&
        input.controlScheme == TouchControlScheme.virtualDpad) {
      final dpadCenter = Offset(80, size.height - 110);
      canvas.drawCircle(
        dpadCenter,
        54,
        Paint()..color = const Color(0x2260A5FA),
      );
      _drawText(canvas, '▲\n◄   ►\n▼', dpadCenter, 13, Colors.white38);
    }

    // Floating Joystick Graphic
    if (engine.status == GameStatus.playing &&
        input.controlScheme == TouchControlScheme.floatingJoystick &&
        input.joystick.active) {
      final j = input.joystick;
      canvas.drawCircle(
        j.origin,
        j.maxRadius,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = _hsla(GameEngine.hueBlue, 0.08, 0.60),
      );
      canvas.drawCircle(
        j.origin,
        j.maxRadius,
        Paint()
          ..blendMode = BlendMode.plus
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = _hsla(GameEngine.hueBlue, 0.45, 0.75),
      );
      canvas.drawCircle(
        j.current,
        18,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = _hsla(GameEngine.hueBlue, 0.65, 0.82),
      );
    }
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) =>
      oldDelegate.repaintTick != repaintTick;
}
