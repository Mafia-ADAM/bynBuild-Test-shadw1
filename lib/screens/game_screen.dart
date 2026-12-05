import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../models/game_data.dart';
import '../painters/game_painter.dart';

class GameScreen extends StatefulWidget {
  final LevelConfig level;
  final PlayerProgress progress;

  const GameScreen({
    super.key,
    required this.level,
    required this.progress,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  double _elapsed = 0;

  // Player state
  late double _px;
  late double _py;
  final double _pw = 34;
  final double _ph = 52;
  double _vx = 0;
  double _vy = 0;
  bool _facingRight = true;
  bool _onGround = false;
  int _jumpsUsed = 0;
  late int _hp;
  late int _maxHp;
  double _hurtTimer = 0;
  double _attackCooldown = 0;
  double _attackAnimTimer = 0;
  int _levelGold = 0;

  // Input state
  bool _moveLeft = false;
  bool _moveRight = false;
  final FocusNode _focusNode = FocusNode();

  // World entities
  late List<PlatformBlock> _platforms;
  late List<ActiveEnemy> _enemies;
  late List<ActiveCollectible> _collectibles;
  final List<ActiveProjectile> _projectiles = [];
  final List<GameParticle> _particles = [];
  final Set<String> _discoveredSecrets = {};

  double _cameraX = 0;
  String? _bannerMessage;
  double _bannerTimer = 0;
  bool _paused = false;
  bool _finished = false;

  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _initLevelState();
    _ticker = createTicker(_onTick)..start();
  }

  void _initLevelState() {
    final lvl = widget.level;
    _px = lvl.spawnX;
    _py = lvl.spawnY;
    _vx = 0;
    _vy = 0;
    _facingRight = true;
    _onGround = false;
    _jumpsUsed = 0;
    _maxHp = widget.progress.maxHp;
    _hp = _maxHp;
    _hurtTimer = 0;
    _attackCooldown = 0;
    _attackAnimTimer = 0;
    _levelGold = 0;
    _cameraX = 0;
    _bannerMessage = null;
    _bannerTimer = 0;
    _paused = false;
    _finished = false;

    _platforms = lvl.platforms.map((p) => p.copy()).toList();
    _enemies = lvl.enemies.map((e) {
      switch (e.type) {
        case EnemyType.bat:
          return ActiveEnemy(
            id: e.id,
            type: e.type,
            x: e.x,
            y: e.y,
            width: 30,
            height: 24,
            vx: 95,
            minX: e.minX,
            maxX: e.maxX,
            hp: 35,
            maxHp: 35,
          );
        case EnemyType.brute:
          return ActiveEnemy(
            id: e.id,
            type: e.type,
            x: e.x,
            y: e.y,
            width: 44,
            height: 66,
            vx: 85,
            minX: e.minX,
            maxX: e.maxX,
            hp: 130,
            maxHp: 130,
          );
        case EnemyType.skeleton:
          return ActiveEnemy(
            id: e.id,
            type: e.type,
            x: e.x,
            y: e.y,
            width: 32,
            height: 50,
            vx: 75,
            minX: e.minX,
            maxX: e.maxX,
            hp: 50,
            maxHp: 50,
          );
      }
    }).toList();

    _collectibles = lvl.collectibles
        .map((c) => ActiveCollectible(id: c.id, x: c.x, y: c.y, type: c.type))
        .toList();
    _projectiles.clear();
    _particles.clear();
    _discoveredSecrets.clear();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _haptic() {
    if (widget.progress.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  void _showBanner(String msg) {
    _bannerMessage = msg;
    _bannerTimer = 2.6;
  }

  void _spawnParticles(double x, double y, Color color, int count) {
    for (int i = 0; i < count; i++) {
      _particles.add(
        GameParticle(
          x: x,
          y: y,
          vx: (_rng.nextDouble() - 0.5) * 200,
          vy: (_rng.nextDouble() - 0.8) * 180,
          life: 0.35 + _rng.nextDouble() * 0.35,
          color: color,
          size: 3 + _rng.nextDouble() * 3,
        ),
      );
    }
  }

  void _jump() {
    if (_paused || _finished) return;
    if (_onGround || _jumpsUsed < 2) {
      _vy = -575;
      _onGround = false;
      _jumpsUsed++;
      _haptic();
      _spawnParticles(_px + _pw / 2, _py + _ph, const Color(0xFF9D4EDD), 6);
    }
  }

  void _attack() {
    if (_paused || _finished || _attackCooldown > 0) return;
    _attackCooldown = 0.32;
    _attackAnimTimer = 0.16;
    final dir = _facingRight ? 1.0 : -1.0;
    _projectiles.add(
      ActiveProjectile(
        x: _facingRight ? _px + _pw + 6 : _px - 6,
        y: _py + 22,
        vx: dir * 540,
        damage: widget.progress.magicDamage,
      ),
    );
    _haptic();
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final rawDt = (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;
    final dt = rawDt.clamp(0.0, 0.035);

    if (_paused || _finished) return;

    _elapsed += dt;
    if (_hurtTimer > 0) _hurtTimer -= dt;
    if (_attackCooldown > 0) _attackCooldown -= dt;
    if (_attackAnimTimer > 0) _attackAnimTimer -= dt;
    if (_bannerTimer > 0) {
      _bannerTimer -= dt;
      if (_bannerTimer <= 0) _bannerMessage = null;
    }

    _updatePlayer(dt);
    _updateEnemies(dt);
    _updateProjectiles(dt);
    _updateCollectiblesAndSecrets();
    _updateParticles(dt);
    _updateCamera();

    setState(() {});
  }

  void _updatePlayer(double dt) {
    final speed = widget.progress.moveSpeed;
    if (_moveLeft && !_moveRight) {
      _vx = -speed;
      _facingRight = false;
    } else if (_moveRight && !_moveLeft) {
      _vx = speed;
      _facingRight = true;
    } else {
      _vx = 0;
    }

    // Horizontal move + solid collision
    _px += _vx * dt;
    _px = _px.clamp(0.0, widget.level.worldWidth - _pw);
    Rect pRect = Rect.fromLTWH(_px, _py, _pw, _ph);

    for (final b in _platforms) {
      if (b.type == PlatformType.illusoryWall ||
          b.type == PlatformType.hazardSpikes) {
        continue;
      }
      if (pRect.overlaps(b.rect)) {
        if (_vx > 0) {
          _px = b.rect.left - _pw;
        } else if (_vx < 0) {
          _px = b.rect.right;
        }
        pRect = Rect.fromLTWH(_px, _py, _pw, _ph);
      }
    }

    // Vertical move + gravity
    _vy += 1450 * dt;
    _vy = _vy.clamp(-900.0, 820.0);
    _py += _vy * dt;
    _onGround = false;
    pRect = Rect.fromLTWH(_px, _py, _pw, _ph);

    for (final b in _platforms) {
      if (b.type == PlatformType.illusoryWall ||
          b.type == PlatformType.hazardSpikes) {
        continue;
      }
      if (pRect.overlaps(b.rect)) {
        if (_vy > 0) {
          _py = b.rect.top - _ph;
          _vy = 0;
          _onGround = true;
          _jumpsUsed = 0;
        } else if (_vy < 0) {
          _py = b.rect.bottom;
          _vy = 0;
        }
        pRect = Rect.fromLTWH(_px, _py, _pw, _ph);
      }
    }

    // Hazard spikes check
    for (final b in _platforms) {
      if (b.type == PlatformType.hazardSpikes && pRect.overlaps(b.rect)) {
        _damagePlayer(20, bounceUp: true);
      }
    }

    // Fall out of world
    if (_py > widget.level.worldHeight + 60) {
      _damagePlayer(999);
    }

    // Portal win check
    if (pRect.overlaps(widget.level.portalRect)) {
      _onLevelComplete();
    }
  }

  void _damagePlayer(int amount, {bool bounceUp = false}) {
    if (_hurtTimer > 0 || _finished) return;
    _hp = (_hp - amount).clamp(0, _maxHp);
    _hurtTimer = 1.0;
    if (bounceUp) {
      _vy = -420;
    }
    _haptic();
    _spawnParticles(_px + _pw / 2, _py + _ph / 2, const Color(0xFFE63946), 12);
    if (_hp <= 0) {
      _onGameOver();
    }
  }

  void _updateEnemies(double dt) {
    final pRect = Rect.fromLTWH(_px, _py, _pw, _ph);
    for (final e in _enemies) {
      if (e.hp <= 0) continue;
      if (e.hurtTimer > 0) e.hurtTimer -= dt;
      e.animTime += dt;

      if (e.type == EnemyType.bat) {
        e.x += e.vx * dt;
        e.y = e.baseY + math.sin(e.animTime * 4) * 26;
        if (e.x <= e.minX) {
          e.x = e.minX;
          e.vx = e.vx.abs();
        } else if (e.x >= e.maxX) {
          e.x = e.maxX;
          e.vx = -e.vx.abs();
        }
      } else {
        // Patrol or chase if player is close
        final distToPlayer = (_px - e.x).abs();
        final sameHeight = (_py - e.y).abs() < 90;
        if (distToPlayer < 240 && sameHeight) {
          final speed = e.type == EnemyType.brute ? 120.0 : 95.0;
          e.vx = _px > e.x ? speed : -speed;
        }
        e.x += e.vx * dt;
        if (e.x <= e.minX) {
          e.x = e.minX;
          e.vx = e.vx.abs();
        } else if (e.x >= e.maxX) {
          e.x = e.maxX;
          e.vx = -e.vx.abs();
        }
      }
      e.facingRight = e.vx >= 0;

      if (pRect.overlaps(e.rect)) {
        _damagePlayer(e.type == EnemyType.brute ? 28 : 18, bounceUp: true);
      }
    }
  }

  void _updateProjectiles(double dt) {
    final toRemove = <ActiveProjectile>[];
    final brokenWalls = <PlatformBlock>[];

    for (final proj in _projectiles) {
      proj.x += proj.vx * dt;
      proj.y += proj.vy * dt;
      proj.life -= dt;
      if (proj.life <= 0) {
        toRemove.add(proj);
        continue;
      }

      // Check platform hits
      bool hitWall = false;
      for (final b in _platforms) {
        if (b.type == PlatformType.illusoryWall ||
            b.type == PlatformType.hazardSpikes) {
          continue;
        }
        if (proj.rect.overlaps(b.rect)) {
          hitWall = true;
          if (b.type == PlatformType.breakableWall) {
            b.hp--;
            _spawnParticles(proj.x, proj.y, const Color(0xFFFFB703), 10);
            if (b.hp <= 0) {
              brokenWalls.add(b);
              _spawnParticles(
                b.rect.center.dx,
                b.rect.center.dy,
                const Color(0xFF9D4EDD),
                20,
              );
              _showBanner('💥 حطّمت جدارًا متشققًا!');
            }
          } else {
            _spawnParticles(proj.x, proj.y, const Color(0xFF4CC9F0), 6);
          }
          break;
        }
      }
      if (hitWall) {
        toRemove.add(proj);
        continue;
      }

      // Check enemy hits
      if (proj.fromPlayer) {
        for (final e in _enemies) {
          if (e.hp <= 0) continue;
          if (proj.rect.overlaps(e.rect)) {
            e.hp -= proj.damage;
            e.hurtTimer = 0.14;
            toRemove.add(proj);
            _spawnParticles(proj.x, proj.y, const Color(0xFF4CC9F0), 10);
            if (e.hp <= 0) {
              _levelGold += e.type == EnemyType.brute ? 35 : 12;
              _spawnParticles(
                e.rect.center.dx,
                e.rect.center.dy,
                const Color(0xFFFFD166),
                16,
              );
            }
            break;
          }
        }
      }
    }

    _projectiles.removeWhere((p) => toRemove.contains(p));
    _platforms.removeWhere((b) => brokenWalls.contains(b));
  }

  void _updateCollectiblesAndSecrets() {
    final pRect = Rect.fromLTWH(_px, _py, _pw, _ph);

    for (final item in _collectibles) {
      if (item.collected) continue;
      if (pRect.overlaps(item.rect)) {
        item.collected = true;
        _haptic();
        switch (item.type) {
          case CollectibleType.coin:
            _levelGold += 10;
            _spawnParticles(item.x, item.y, const Color(0xFFFFD166), 8);
            break;
          case CollectibleType.potion:
            _hp = (_hp + 35).clamp(0, _maxHp);
            _spawnParticles(item.x, item.y, const Color(0xFFE63946), 12);
            _showBanner('❤️ استعدت +35 نقطة صحة');
            break;
          case CollectibleType.secretChest:
            _levelGold += 45;
            _spawnParticles(item.x, item.y, const Color(0xFFFFD166), 18);
            _showBanner('💰 صندوق كنز سري! +45 ذهب');
            break;
          case CollectibleType.relic:
            _levelGold += 30;
            _spawnParticles(item.x, item.y, const Color(0xFF4CC9F0), 18);
            _showBanner('💎 عثرت على جوهرة أثرية! +30 ذهب');
            break;
        }
      }
    }

    for (final sec in widget.level.secrets) {
      if (!_discoveredSecrets.contains(sec.id) && pRect.overlaps(sec.rect)) {
        _discoveredSecrets.add(sec.id);
        _haptic();
        _showBanner('✨ اكتشفت مكانًا سريًا: ${sec.title}');
      }
    }
  }

  void _updateParticles(double dt) {
    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 320 * dt;
      p.life -= dt;
    }
    _particles.removeWhere((p) => p.life <= 0);
  }

  void _updateCamera() {
    final size = MediaQuery.of(context).size;
    final scale = size.height / widget.level.worldHeight;
    final viewW = size.width / scale;
    final targetX = _px - viewW * 0.36;
    final maxCam = math.max(0.0, widget.level.worldWidth - viewW);
    _cameraX = targetX.clamp(0.0, maxCam);
  }

  Future<void> _onLevelComplete() async {
    _finished = true;
    final secretsCount = _discoveredSecrets.length;
    int stars = 1;
    if (_hp >= _maxHp * 0.5) stars++;
    if (secretsCount >= widget.level.secrets.length) stars++;

    final bonus = 25 * widget.level.id;
    final totalEarned = _levelGold + bonus;

    await widget.progress.completeLevel(
      levelId: widget.level.id,
      earnedGold: totalEarned,
      secretsFound: secretsCount,
      stars: stars,
    );

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A132B),
        title: const Text(
          'اكتملت المرحلة! 🎉',
          style: TextStyle(color: Color(0xFFFFD166)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.level.storyOutro),
            const SizedBox(height: 12),
            Text('الذهب المكتسب: +$totalEarned'),
            Text(
              'الأماكن السرية: $secretsCount / ${widget.level.secrets.length}',
              style: const TextStyle(color: Color(0xFF4CC9F0)),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(3, (i) {
                return Icon(
                  i < stars ? Icons.star_rounded : Icons.star_border_rounded,
                  color: const Color(0xFFFFD166),
                  size: 28,
                );
              }),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('العودة للخريطة'),
          ),
          if (widget.level.id < 3)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7B2CBF),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final next = StoryLevels.byId(widget.level.id + 1);
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        GameScreen(level: next, progress: widget.progress),
                  ),
                );
              },
              child: const Text('المرحلة التالية'),
            ),
        ],
      ),
    );
  }

  void _onGameOver() {
    _finished = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A132B),
        title: const Text(
          'سقط البطل!',
          style: TextStyle(color: Color(0xFFE63946)),
        ),
        content: const Text('نفدت نقاط صحتك. هل تريد المحاولة مجددًا؟'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('خروج'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7B2CBF),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _initLevelState());
            },
            child: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }

  void _togglePause() {
    setState(() => _paused = true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A132B),
        title: const Text('إيقاف مؤقت'),
        content: Text(widget.level.title),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('العودة للخريطة'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _initLevelState());
            },
            child: const Text('إعادة المرحلة'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _paused = false);
            },
            child: const Text('استئناف'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        final isDown = event is KeyDownEvent;
        final isUp = event is KeyUpEvent;
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
            event.logicalKey == LogicalKeyboardKey.keyA) {
          if (isDown) _moveLeft = true;
          if (isUp) _moveLeft = false;
        } else if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
            event.logicalKey == LogicalKeyboardKey.keyD) {
          if (isDown) _moveRight = true;
          if (isUp) _moveRight = false;
        } else if ((event.logicalKey == LogicalKeyboardKey.space ||
                event.logicalKey == LogicalKeyboardKey.arrowUp ||
                event.logicalKey == LogicalKeyboardKey.keyW) &&
            isDown) {
          _jump();
        } else if (event.logicalKey == LogicalKeyboardKey.keyJ && isDown) {
          _attack();
        }
      },
      child: Scaffold(
        body: SizedBox.expand(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: GameWorldPainter(
                    level: widget.level,
                    cameraX: _cameraX,
                    time: _elapsed,
                    playerX: _px,
                    playerY: _py,
                    playerW: _pw,
                    playerH: _ph,
                    playerFacingRight: _facingRight,
                    playerHurtTimer: _hurtTimer,
                    playerAttackTimer: _attackAnimTimer,
                    playerMoving: _moveLeft || _moveRight,
                    platforms: _platforms,
                    enemies: _enemies,
                    projectiles: _projectiles,
                    collectibles: _collectibles,
                    particles: _particles,
                    discoveredSecrets: _discoveredSecrets,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
              // Top HUD
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      children: [
                        _buildHpBar(),
                        const SizedBox(width: 10),
                        _hudBadge(
                          Icons.monetization_on_rounded,
                          const Color(0xFFFFD166),
                          '$_levelGold',
                        ),
                        const SizedBox(width: 8),
                        _hudBadge(
                          Icons.auto_awesome,
                          const Color(0xFF4CC9F0),
                          '${_discoveredSecrets.length}/${widget.level.secrets.length}',
                        ),
                        const Spacer(),
                        IconButton.filledTonal(
                          onPressed: _togglePause,
                          icon: const Icon(Icons.pause_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Secret / Event Banner
              if (_bannerMessage != null)
                Positioned(
                  top: 64,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1338).withOpacity(0.92),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF4CC9F0)),
                      ),
                      child: Text(
                        _bannerMessage!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              // Touch Controls (always physical LTR: movement left, actions right)
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: SafeArea(
                  top: false,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            _HoldControlButton(
                              icon: Icons.arrow_back_ios_new_rounded,
                              onChange: (pressed) => _moveLeft = pressed,
                            ),
                            const SizedBox(width: 14),
                            _HoldControlButton(
                              icon: Icons.arrow_forward_ios_rounded,
                              onChange: (pressed) => _moveRight = pressed,
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            _TapActionButton(
                              icon: Icons.auto_fix_high_rounded,
                              color: const Color(0xFF4CC9F0),
                              onTap: _attack,
                            ),
                            const SizedBox(width: 14),
                            _TapActionButton(
                              icon: Icons.arrow_upward_rounded,
                              color: const Color(0xFF9D4EDD),
                              onTap: _jump,
                            ),
                          ],
                        ),
                      ],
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

  Widget _buildHpBar() {
    final ratio = (_hp / _maxHp).clamp(0.0, 1.0);
    return Container(
      width: 150,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite, color: Color(0xFFE63946), size: 14),
              const SizedBox(width: 4),
              Text(
                '$_hp / $_maxHp',
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation(Color(0xFFE63946)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hudBadge(IconData icon, Color color, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _HoldControlButton extends StatefulWidget {
  final IconData icon;
  final ValueChanged<bool> onChange;

  const _HoldControlButton({required this.icon, required this.onChange});

  @override
  State<_HoldControlButton> createState() => _HoldControlButtonState();
}

class _HoldControlButtonState extends State<_HoldControlButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressed = true);
        widget.onChange(true);
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onChange(false);
      },
      onTapCancel: () {
        setState(() => _pressed = false);
        widget.onChange(false);
      },
      child: Container(
        width: 62,
        height: 62,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _pressed
              ? Colors.white.withOpacity(0.32)
              : Colors.black.withOpacity(0.45),
          border: Border.all(color: Colors.white30, width: 1.5),
        ),
        child: Icon(widget.icon, color: Colors.white, size: 28),
      ),
    );
  }
}

class _TapActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _TapActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => onTap(),
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withOpacity(0.28),
          border: Border.all(color: color, width: 2),
        ),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }
}