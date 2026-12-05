import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/game_data.dart';

class ActiveEnemy {
  final String id;
  final EnemyType type;
  double x;
  double y;
  final double width;
  final double height;
  double vx;
  final double minX;
  final double maxX;
  int hp;
  final int maxHp;
  bool facingRight;
  double hurtTimer = 0;
  double animTime = 0;
  final double baseY;

  ActiveEnemy({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.vx,
    required this.minX,
    required this.maxX,
    required this.hp,
    required this.maxHp,
    this.facingRight = false,
  }) : baseY = y;

  Rect get rect => Rect.fromLTWH(x, y, width, height);
}

class ActiveProjectile {
  double x;
  double y;
  final double vx;
  final double vy;
  final int damage;
  final bool fromPlayer;
  double life = 1.6;

  ActiveProjectile({
    required this.x,
    required this.y,
    required this.vx,
    this.vy = 0,
    required this.damage,
    this.fromPlayer = true,
  });

  Rect get rect => Rect.fromCenter(center: Offset(x, y), width: 16, height: 12);
}

class ActiveCollectible {
  final String id;
  final double x;
  final double y;
  final CollectibleType type;
  bool collected = false;

  ActiveCollectible({
    required this.id,
    required this.x,
    required this.y,
    required this.type,
  });

  Rect get rect => Rect.fromCenter(center: Offset(x, y), width: 28, height: 28);
}

class GameParticle {
  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  final Color color;
  final double size;

  GameParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.color,
    this.size = 4,
  }) : maxLife = life;
}

class GameWorldPainter extends CustomPainter {
  final LevelConfig level;
  final double cameraX;
  final double time;
  final double playerX;
  final double playerY;
  final double playerW;
  final double playerH;
  final bool playerFacingRight;
  final double playerHurtTimer;
  final double playerAttackTimer;
  final bool playerMoving;
  final List<PlatformBlock> platforms;
  final List<ActiveEnemy> enemies;
  final List<ActiveProjectile> projectiles;
  final List<ActiveCollectible> collectibles;
  final List<GameParticle> particles;
  final Set<String> discoveredSecrets;

  GameWorldPainter({
    required this.level,
    required this.cameraX,
    required this.time,
    required this.playerX,
    required this.playerY,
    required this.playerW,
    required this.playerH,
    required this.playerFacingRight,
    required this.playerHurtTimer,
    required this.playerAttackTimer,
    required this.playerMoving,
    required this.platforms,
    required this.enemies,
    required this.projectiles,
    required this.collectibles,
    required this.particles,
    required this.discoveredSecrets,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / level.worldHeight;
    canvas.save();
    canvas.scale(scale, scale);

    final viewWidth = size.width / scale;

    _drawBackground(canvas, viewWidth, level.worldHeight);

    canvas.save();
    canvas.translate(-cameraX, 0);

    _drawTorches(canvas);
    _drawPortal(canvas);
    _drawPlatforms(canvas);
    _drawCollectibles(canvas);
    _drawEnemies(canvas);
    _drawPlayer(canvas);
    _drawProjectiles(canvas);
    _drawParticles(canvas);

    canvas.restore();
    canvas.restore();
  }

  void _drawBackground(Canvas canvas, double viewW, double viewH) {
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0A0716),
          Color(0xFF1A1130),
          Color(0xFF28193E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, viewW, viewH));
    canvas.drawRect(Rect.fromLTWH(0, 0, viewW, viewH), skyPaint);

    // Moon
    final moonX = viewW * 0.78 - (cameraX * 0.04) % 200;
    final moonPaint = Paint()..color = const Color(0xFFE8DDF8).withOpacity(0.16);
    canvas.drawCircle(Offset(moonX, 95), 52, moonPaint);
    canvas.drawCircle(Offset(moonX, 95), 34,
        Paint()..color = const Color(0xFFF3ECFF).withOpacity(0.28));

    // Parallax castle silhouettes
    final farTowerPaint = Paint()..color = const Color(0xFF130D24);
    final parallaxFar = -(cameraX * 0.18) % 260;
    for (double x = parallaxFar - 260; x < viewW + 260; x += 260) {
      canvas.drawRect(Rect.fromLTWH(x, 180, 70, viewH - 180), farTowerPaint);
      canvas.drawRect(Rect.fromLTWH(x + 110, 230, 95, viewH - 230), farTowerPaint);
      // Battlements
      canvas.drawRect(Rect.fromLTWH(x - 6, 165, 22, 18), farTowerPaint);
      canvas.drawRect(Rect.fromLTWH(x + 24, 165, 22, 18), farTowerPaint);
      canvas.drawRect(Rect.fromLTWH(x + 54, 165, 22, 18), farTowerPaint);
    }

    // Midground gothic arches
    final midPaint = Paint()..color = const Color(0xFF1D1433).withOpacity(0.75);
    final parallaxMid = -(cameraX * 0.35) % 220;
    for (double x = parallaxMid - 220; x < viewW + 220; x += 220) {
      canvas.drawRect(Rect.fromLTWH(x, 260, 24, viewH - 260), midPaint);
      canvas.drawRect(Rect.fromLTWH(x + 110, 290, 24, viewH - 290), midPaint);
    }
  }

  void _drawTorches(Canvas canvas) {
    for (final pos in level.torches) {
      final flicker = math.sin(time * 12 + pos.dx) * 3;
      // Glow
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFF9F1C).withOpacity(0.32),
            const Color(0xFFFF5400).withOpacity(0.08),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: pos, radius: 68 + flicker));
      canvas.drawCircle(pos, 68 + flicker, glowPaint);

      // Bracket
      canvas.drawRect(
        Rect.fromLTWH(pos.dx - 4, pos.dy + 2, 8, 22),
        Paint()..color = const Color(0xFF4A3B32),
      );

      // Flame
      final flamePath = Path()
        ..moveTo(pos.dx - 7, pos.dy + 2)
        ..quadraticBezierTo(pos.dx, pos.dy - 18 - flicker, pos.dx + 7, pos.dy + 2)
        ..close();
      canvas.drawPath(flamePath, Paint()..color = const Color(0xFFFF7B00));
      canvas.drawCircle(
        Offset(pos.dx, pos.dy - 3),
        3.5,
        Paint()..color = const Color(0xFFFFE066),
      );
    }
  }

  void _drawPortal(Canvas canvas) {
    final p = level.portalRect;
    final center = p.center;
    final pulse = math.sin(time * 4) * 5;

    // Outer stone frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(p.inflate(6), const Radius.circular(28)),
      Paint()..color = const Color(0xFF3E3557),
    );

    // Swirling energy
    final portalPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFE0AAFF),
          const Color(0xFF9D4EDD),
          const Color(0xFF3C096C),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 42 + pulse));
    canvas.drawRRect(
      RRect.fromRectAndRadius(p, const Radius.circular(22)),
      portalPaint,
    );

    // Floating rune ring
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 26 + pulse, height: 54 + pulse),
      Paint()
        ..color = Colors.white.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawPlatforms(Canvas canvas) {
    for (final block in platforms) {
      final r = block.rect;
      if (block.type == PlatformType.hazardSpikes) {
        final spikeCount = (r.width / 18).floor().clamp(1, 30);
        final spikeW = r.width / spikeCount;
        final spikePaint = Paint()..color = const Color(0xFFB8C0CC);
        final tipPaint = Paint()..color = const Color(0xFFE63946);
        for (int i = 0; i < spikeCount; i++) {
          final sx = r.left + i * spikeW;
          final path = Path()
            ..moveTo(sx, r.bottom)
            ..lineTo(sx + spikeW / 2, r.top)
            ..lineTo(sx + spikeW, r.bottom)
            ..close();
          canvas.drawPath(path, spikePaint);
          canvas.drawCircle(Offset(sx + spikeW / 2, r.top + 3), 2.2, tipPaint);
        }
        continue;
      }

      if (block.type == PlatformType.illusoryWall) {
        final shimmer = 0.72 + math.sin(time * 3.2) * 0.14;
        canvas.drawRect(
          r,
          Paint()..color = const Color(0xFF372C52).withOpacity(shimmer),
        );
        // Faint rune hint so observant players notice
        canvas.drawRect(
          r.deflate(5),
          Paint()
            ..color = const Color(0xFFB79CED).withOpacity(0.22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        continue;
      }

      if (block.type == PlatformType.breakableWall) {
        canvas.drawRect(r, Paint()..color = const Color(0xFF4B3D5C));
        canvas.drawRect(
          r,
          Paint()
            ..color = const Color(0xFF281E36)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        // Cracks indicating breakable secret wall
        final crackPaint = Paint()
          ..color = const Color(0xFFFFB703).withOpacity(0.55)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;
        final path = Path()
          ..moveTo(r.left + 4, r.top + 18)
          ..lineTo(r.center.dx + 4, r.center.dy - 14)
          ..lineTo(r.left + 8, r.center.dy + 12)
          ..lineTo(r.right - 5, r.bottom - 18);
        canvas.drawPath(path, crackPaint);
        continue;
      }

      // Solid stone brick platform
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(4)),
        Paint()..color = const Color(0xFF2E2644),
      );
      // Top stone highlight
      canvas.drawRect(
        Rect.fromLTWH(r.left, r.top, r.width, 6),
        Paint()..color = const Color(0xFF56477A),
      );
      // Brick lines
      final linePaint = Paint()
        ..color = const Color(0xFF1B152A)
        ..strokeWidth = 1.5;
      for (double bx = r.left + 32; bx < r.right; bx += 32) {
        canvas.drawLine(
          Offset(bx, r.top + 6),
          Offset(bx, math.min(r.bottom, r.top + 26)),
          linePaint,
        );
      }
    }
  }

  void _drawCollectibles(Canvas canvas) {
    for (final item in collectibles) {
      if (item.collected) continue;
      final bob = math.sin(time * 4 + item.x * 0.05) * 4;
      final center = Offset(item.x, item.y + bob);

      switch (item.type) {
        case CollectibleType.coin:
          canvas.drawCircle(
            center,
            10,
            Paint()..color = const Color(0xFFFFD166),
          );
          canvas.drawCircle(
            center,
            6.5,
            Paint()
              ..color = const Color(0xFFF4A261)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
          break;
        case CollectibleType.potion:
          canvas.drawCircle(
            Offset(center.dx, center.dy + 3),
            10,
            Paint()..color = const Color(0xFFE63946),
          );
          canvas.drawRect(
            Rect.fromCenter(
                center: Offset(center.dx, center.dy - 8), width: 7, height: 6),
            Paint()..color = const Color(0xFFD8E2DC),
          );
          break;
        case CollectibleType.secretChest:
          final chestRect = Rect.fromCenter(center: center, width: 32, height: 24);
          canvas.drawRRect(
            RRect.fromRectAndRadius(chestRect, const Radius.circular(4)),
            Paint()..color = const Color(0xFF8D5524),
          );
          canvas.drawRect(
            Rect.fromLTWH(chestRect.left, chestRect.top + 7, chestRect.width, 4),
            Paint()..color = const Color(0xFFFFD166),
          );
          canvas.drawCircle(
            center,
            3.5,
            Paint()..color = const Color(0xFFFFE066),
          );
          break;
        case CollectibleType.relic:
          final diamond = Path()
            ..moveTo(center.dx, center.dy - 14)
            ..lineTo(center.dx + 11, center.dy)
            ..lineTo(center.dx, center.dy + 14)
            ..lineTo(center.dx - 11, center.dy)
            ..close();
          canvas.drawPath(
            diamond,
            Paint()..color = const Color(0xFF4CC9F0),
          );
          canvas.drawPath(
            diamond,
            Paint()
              ..color = Colors.white.withOpacity(0.7)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8,
          );
          break;
      }
    }
  }

  void _drawEnemies(Canvas canvas) {
    for (final e in enemies) {
      if (e.hp <= 0) continue;
      final r = e.rect;
      final isHurt = e.hurtTimer > 0;

      if (e.type == EnemyType.bat) {
        final wingFlap = math.sin(time * 14 + e.x * 0.1) * 9;
        final bodyColor = isHurt ? Colors.white : const Color(0xFF5A189A);
        // Wings
        final wingPath = Path()
          ..moveTo(r.center.dx, r.center.dy)
          ..lineTo(r.left - 10, r.top - wingFlap)
          ..lineTo(r.left + 4, r.bottom)
          ..close()
          ..moveTo(r.center.dx, r.center.dy)
          ..lineTo(r.right + 10, r.top - wingFlap)
          ..lineTo(r.right - 4, r.bottom)
          ..close();
        canvas.drawPath(wingPath, Paint()..color = bodyColor);
        canvas.drawCircle(r.center, 11, Paint()..color = bodyColor);
        // Glowing red eyes
        canvas.drawCircle(Offset(r.center.dx - 4, r.center.dy - 2), 2.2,
            Paint()..color = const Color(0xFFFF2A54));
        canvas.drawCircle(Offset(r.center.dx + 4, r.center.dy - 2), 2.2,
            Paint()..color = const Color(0xFFFF2A54));
      } else if (e.type == EnemyType.brute) {
        final armorColor = isHurt ? Colors.white : const Color(0xFF6C1D2F);
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(8)),
          Paint()..color = armorColor,
        );
        // Helmet & horns
        canvas.drawRect(
          Rect.fromLTWH(r.left + 6, r.top + 6, r.width - 12, 16),
          Paint()..color = const Color(0xFF2B2D42),
        );
        // Eyes
        final eyeX = e.facingRight ? r.right - 14 : r.left + 8;
        canvas.drawRect(
          Rect.fromLTWH(eyeX, r.top + 12, 8, 4),
          Paint()..color = const Color(0xFFFFB703),
        );
      } else {
        // Skeleton warrior
        final boneColor = isHurt ? Colors.white : const Color(0xFFE5E5E5);
        // Body
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(r.left + 5, r.top + 16, r.width - 10, r.height - 16),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFF4A4E69),
        );
        // Skull
        canvas.drawCircle(
          Offset(r.center.dx, r.top + 11),
          11,
          Paint()..color = boneColor,
        );
        final eyeX = e.facingRight ? r.center.dx + 3 : r.center.dx - 5;
        canvas.drawCircle(
          Offset(eyeX, r.top + 10),
          2.5,
          Paint()..color = const Color(0xFFFF4D6D),
        );
      }

      // Enemy HP bar
      if (e.hp < e.maxHp) {
        final barW = r.width;
        final ratio = (e.hp / e.maxHp).clamp(0.0, 1.0);
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.top - 9, barW, 4),
          Paint()..color = Colors.black54,
        );
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.top - 9, barW * ratio, 4),
          Paint()..color = const Color(0xFFE63946),
        );
      }
    }
  }

  void _drawPlayer(Canvas canvas) {
    final isHurt = playerHurtTimer > 0 && (time * 20).floor().isEven;
    if (isHurt) return;

    final walkBob = playerMoving ? math.sin(time * 16) * 2.5 : 0.0;
    final r = Rect.fromLTWH(playerX, playerY + walkBob, playerW, playerH);

    // Flowing purple mage cape
    final capeDir = playerFacingRight ? -1.0 : 1.0;
    final capePath = Path()
      ..moveTo(r.center.dx, r.top + 14)
      ..lineTo(r.center.dx + capeDir * 18, r.bottom - 4)
      ..lineTo(r.center.dx + capeDir * 4, r.bottom)
      ..close();
    canvas.drawPath(capePath, Paint()..color = const Color(0xFF7B2CBF));

    // Armor torso
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(r.left + 4, r.top + 16, r.width - 8, r.height - 18),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF3A355C),
    );

    // Hood / Helmet
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(r.left + 3, r.top, r.width - 6, 20),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF5A189A),
    );

    // Glowing Visor Eyes
    final eyeX = playerFacingRight ? r.right - 13 : r.left + 6;
    canvas.drawRect(
      Rect.fromLTWH(eyeX, r.top + 8, 7, 3.5),
      Paint()..color = const Color(0xFF4CC9F0),
    );

    // Magic Staff
    final staffX = playerFacingRight ? r.right + 3 : r.left - 3;
    final tilt = playerAttackTimer > 0 ? (playerFacingRight ? 7.0 : -7.0) : 0.0;
    canvas.drawLine(
      Offset(staffX, r.bottom - 8),
      Offset(staffX + tilt, r.top + 8),
      Paint()
        ..color = const Color(0xFFB08968)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(staffX + tilt, r.top + 6),
      5,
      Paint()..color = const Color(0xFF4CC9F0),
    );
  }

  void _drawProjectiles(Canvas canvas) {
    for (final p in projectiles) {
      final color = p.fromPlayer
          ? const Color(0xFF4CC9F0)
          : const Color(0xFFFF4D6D);
      canvas.drawCircle(
        Offset(p.x, p.y),
        10,
        Paint()..color = color.withOpacity(0.3),
      );
      canvas.drawCircle(
        Offset(p.x, p.y),
        5.5,
        Paint()..color = Colors.white,
      );
    }
  }

  void _drawParticles(Canvas canvas) {
    for (final pt in particles) {
      final alpha = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(pt.x, pt.y),
        pt.size * alpha,
        Paint()..color = pt.color.withOpacity(alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant GameWorldPainter oldDelegate) => true;
}

class LobbyBackgroundPainter extends CustomPainter {
  final double time;

  LobbyBackgroundPainter({required this.time});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0C0818), Color(0xFF1C1333), Color(0xFF2B1B47)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    // Stone floor
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.78, size.width, size.height * 0.22),
      Paint()..color = const Color(0xFF1E1730),
    );

    // Two castle torches
    final torchPositions = [
      Offset(size.width * 0.14, size.height * 0.45),
      Offset(size.width * 0.86, size.height * 0.45),
    ];
    for (final pos in torchPositions) {
      final flicker = math.sin(time * 10 + pos.dx) * 4;
      canvas.drawCircle(
        pos,
        85 + flicker,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFF9F1C).withOpacity(0.28),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: pos, radius: 85 + flicker)),
      );
      canvas.drawCircle(
        pos,
        7,
        Paint()..color = const Color(0xFFFF9F1C),
      );
    }

    // Floating embers
    for (int i = 0; i < 16; i++) {
      final x = ((i * 97 + time * 18) % size.width);
      final y = size.height - ((i * 53 + time * 42) % size.height);
      canvas.drawCircle(
        Offset(x, y),
        2.0,
        Paint()..color = const Color(0xFFC77DFF).withOpacity(0.45),
      );
    }
  }

  @override
  bool shouldRepaint(covariant LobbyBackgroundPainter oldDelegate) => true;
}
