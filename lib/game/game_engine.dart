import 'dart:math';
import 'dart:ui';

import 'package:flutter/services.dart';

import '../l10n.dart';
import 'game_types.dart';

class GameEngine {
  static const double comboDuration = 2.8;
  static const List<String> _glyphs = [
    '0',
    '1',
    '{',
    '}',
    '<',
    '>',
    '/',
    ';',
    '=',
    r'$',
    '#',
    '_',
    '[',
    ']',
    '(',
    ')',
    '&',
    '|',
    '*',
    '+',
  ];

  static const double hueBlue = 211;
  static const double hueGreen = 153;
  static const double huePink = 315;
  static const double hueYellow = 44;
  static const double hueRed = 0;

  final Random _rng = Random();

  double width = 1;
  double height = 1;
  double t = 0;

  GameStatus status = GameStatus.idle;
  int score = 0;
  int highScore = 0;
  int sparks = 0; // สกุลเงินสะสมสำหรับอัปเกรดยาน
  int sparksEarnedThisRun = 0;
  int killsThisRun = 0;
  int wave = 1;
  int combo = 1;
  double comboTimer = 0;
  int waveKills = 0;
  int bossSpawnedWave = 0;
  RunMissionType missionType = RunMissionType.defeatEnemies;
  int missionProgress = 0;
  int missionTarget = 0;
  int missionReward = 75;
  bool missionCompleted = false;
  double _missionElapsed = 0;
  final List<RunPerkType> perkChoices = [];
  final List<RunPerkType> activePerks = [];
  final Map<RunPerkType, int> _perkLevels = {};
  double _runFireRateMultiplier = 1;
  double _runMovementMultiplier = 1;
  double _runNovaMultiplier = 1;

  SectorType currentSector = SectorType.nebula;

  double fireCooldown = 0;
  double asteroidTimer = 0.7;
  double enemyTimer = 3.0;
  double hazardTimer = 4.0;
  double thrusterTimer = 0;

  double glitch = 0;
  double shake = 0;
  double damageFlash = 0;
  String waveBannerText = '';
  double waveBannerTimer = 0;

  final Player player = Player();
  final PlayerUpgrades upgrades = PlayerUpgrades();

  final List<Star> stars = [];
  final List<Bullet> bullets = [];
  final List<Asteroid> asteroids = [];
  final List<EnemyShip> enemies = [];
  final List<SpaceMine> mines = [];
  final List<PlasmaHazard> plasmaHazards = [];
  final List<SparkOrb> sparkOrbs = [];
  final List<Particle> particles = [];
  final List<Ring> rings = [];
  final List<PowerUp> powerUps = [];
  final List<FloatingText> floatingTexts = [];

  double _rand(double a, double b) => a + _rng.nextDouble() * (b - a);

  double _accentHue() {
    const hues = [hueBlue, hueGreen, huePink, hueYellow];
    return hues[_rng.nextInt(hues.length)];
  }

  void resize(Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    width = size.width;
    height = size.height;

    if (player.x == 0 && player.y == 0) {
      player.x = width / 2;
      player.y = height * 0.72;
    } else {
      player.x = player.x.clamp(player.radius, width - player.radius);
      player.y = player.y.clamp(player.radius, height - player.radius);
    }

    if (stars.isEmpty) {
      stars.addAll(
        List.generate(90, (_) {
          return Star(
            x: _rng.nextDouble() * width,
            y: _rng.nextDouble() * height,
            z: _rand(0.3, 1.0),
            size: _rand(0.9, 2.2),
            tw: _rand(0, pi * 2),
          );
        }),
      );
    }
  }

  void reset() {
    player.x = width / 2;
    player.y = height * 0.72;
    player.vx = 0;
    player.vy = 0;
    player.angle = -pi / 2;
    player.maxHp = 5 + upgrades.maxHpBonus;
    player.hp = player.maxHp;
    player.invuln = 1.2;
    player.rapidTimer = 0;
    player.dashCooldown = 0;
    player.dashTimer = 0;
    player.nova = 35;
    player.shield = false;

    bullets.clear();
    asteroids.clear();
    enemies.clear();
    mines.clear();
    plasmaHazards.clear();
    sparkOrbs.clear();
    particles.clear();
    rings.clear();
    powerUps.clear();
    floatingTexts.clear();

    score = 0;
    sparksEarnedThisRun = 0;
    killsThisRun = 0;
    wave = 1;
    _updateSector();
    combo = 1;
    comboTimer = 0;
    waveKills = 0;
    bossSpawnedWave = 0;
    missionType =
        RunMissionType.values[_rng.nextInt(RunMissionType.values.length)];
    missionTarget = switch (missionType) {
      RunMissionType.defeatEnemies => 25,
      RunMissionType.reachWave => 4,
      RunMissionType.survive => 60,
    };
    missionProgress = missionType == RunMissionType.reachWave ? wave : 0;
    missionReward = 75;
    missionCompleted = false;
    _missionElapsed = 0;
    perkChoices.clear();
    activePerks.clear();
    _perkLevels.clear();
    _runFireRateMultiplier = 1;
    _runMovementMultiplier = 1;
    _runNovaMultiplier = 1;
    fireCooldown = 0;
    asteroidTimer = 0.5;
    enemyTimer = 2.5;
    hazardTimer = 4.0;
    glitch = 0;
    shake = 0;
    damageFlash = 0;
    waveBannerText = AppStrings.current.engage;
    waveBannerTimer = 2.2;
  }

  void _updateSector() {
    if (wave <= 5) {
      currentSector = SectorType.nebula;
    } else if (wave <= 10) {
      currentSector = SectorType.plasmaStorm;
    } else {
      currentSector = SectorType.cyberMinefield;
    }
  }

  void startGame({bool showTutorial = false}) {
    reset();
    status = showTutorial ? GameStatus.tutorial : GameStatus.playing;
  }

  bool choosePerk(RunPerkType perk) {
    if (status != GameStatus.choosingPerk || !perkChoices.contains(perk)) {
      return false;
    }

    switch (perk) {
      case RunPerkType.reinforcedHull:
        player.maxHp += 1;
        player.hp = min(player.maxHp, player.hp + 1);
      case RunPerkType.rapidTrigger:
        _runFireRateMultiplier *= 0.85;
      case RunPerkType.thrusterDrive:
        _runMovementMultiplier *= 1.2;
      case RunPerkType.novaCircuit:
        _runNovaMultiplier *= 1.25;
    }

    activePerks.add(perk);
    _perkLevels.update(perk, (level) => level + 1, ifAbsent: () => 1);
    perkChoices.clear();
    status = GameStatus.playing;
    return true;
  }

  int perkLevel(RunPerkType perk) => _perkLevels[perk] ?? 0;

  void _offerPerkChoice() {
    final available =
        RunPerkType.values.where((perk) => perkLevel(perk) < 3).toList()
          ..shuffle(_rng);
    perkChoices
      ..clear()
      ..addAll(available.take(3));
    if (perkChoices.isNotEmpty) status = GameStatus.choosingPerk;
  }

  void _completeMission() {
    if (missionCompleted) return;
    missionCompleted = true;
    missionProgress = missionTarget;
    sparks += missionReward;
    sparksEarnedThisRun += missionReward;
    waveBannerText = AppStrings.current.missionCompleted(missionReward);
    waveBannerTimer = 2.8;
    _addFloatingText(
      player.x,
      player.y - 24,
      AppStrings.current.missionSparkReward(missionReward),
      hueYellow,
    );
  }

  void _onWaveAdvanced() {
    if (missionType == RunMissionType.reachWave) {
      missionProgress = wave.clamp(0, missionTarget);
      if (missionProgress >= missionTarget) _completeMission();
    }
    if (wave % 3 == 0) _offerPerkChoice();
  }

  void togglePause() {
    if (status == GameStatus.playing) {
      status = GameStatus.paused;
    } else if (status == GameStatus.paused) {
      status = GameStatus.playing;
    }
  }

  void exitToMenu() {
    reset();
    status = GameStatus.idle;
  }

  double get maxDashCooldown =>
      max(0.7, Player.baseDashCooldown - upgrades.dashCooldownReduction);

  GameStats getStats() {
    EnemyShip? boss;
    for (final e in enemies) {
      if (e.kind == EnemyKind.boss) {
        boss = e;
        break;
      }
    }
    return GameStats(
      score: score,
      highScore: highScore,
      sparks: sparks,
      wave: wave,
      sector: currentSector,
      hp: player.hp,
      maxHp: player.maxHp,
      nova: player.nova,
      combo: combo,
      comboPct: combo > 1
          ? ((comboTimer / comboDuration) * 100).clamp(0, 100)
          : 0,
      rapidTimer: player.rapidTimer,
      dashCooldown: player.dashCooldown,
      maxDashCooldown: maxDashCooldown,
      shield: player.shield,
      bossHp: boss?.hp ?? 0,
      bossMaxHp: boss?.maxHp ?? 0,
    );
  }

  bool triggerDash() {
    if (status != GameStatus.playing || player.dashCooldown > 0) return false;

    player.dashCooldown = maxDashCooldown;
    player.invuln = 0.42; // อมตะชั่วขณะ
    player.dashTimer = 0.22;

    const dashSpeed = 960.0;
    player.vx = cos(player.angle) * dashSpeed;
    player.vy = sin(player.angle) * dashSpeed;

    _spawnBurst(
      player.x,
      player.y,
      count: 22,
      ringSize: 75,
      ringHue: hueBlue,
      speedScale: 0.8,
    );
    shake = max(shake, 4.5);
    HapticFeedback.selectionClick();
    return true;
  }

  bool triggerNova() {
    if (status != GameStatus.playing || player.nova < 100) return false;

    player.nova = 0;
    glitch = 1.0;
    shake = max(shake, 14);
    final blastRadius = min(width, height) * 0.55;

    rings.add(
      Ring(
        x: player.x,
        y: player.y,
        radius: 10,
        maxRadius: blastRadius,
        life: 1.0,
        hue: hueYellow,
      ),
    );
    bullets.removeWhere((b) => !b.fromPlayer);

    for (int i = asteroids.length - 1; i >= 0; i--) {
      final a = asteroids[i];
      if (hypot(a.x - player.x, a.y - player.y) <= blastRadius) {
        _spawnBurst(a.x, a.y, count: 26, ringSize: 95, ringHue: a.hue);
        _dropSparks(a.x, a.y, 2);
        score += 50 * combo;
        asteroids.removeAt(i);
      }
    }

    for (int i = mines.length - 1; i >= 0; i--) {
      final m = mines[i];
      if (hypot(m.x - player.x, m.y - player.y) <= blastRadius) {
        _detonateMine(i);
      }
    }

    for (int i = enemies.length - 1; i >= 0; i--) {
      final e = enemies[i];
      if (hypot(e.x - player.x, e.y - player.y) <= blastRadius) {
        if (e.kind == EnemyKind.boss) {
          e.hp = max(1, e.hp - 16);
          _spawnBurst(e.x, e.y, count: 30, ringSize: 110, ringHue: hueYellow);
          _addFloatingText(
            e.x,
            e.y - 24,
            AppStrings.current.novaHit,
            hueYellow,
          );
        } else {
          _spawnBurst(e.x, e.y, count: 34, ringSize: 120, ringHue: e.hue);
          _dropSparks(e.x, e.y, 4);
          score += 120 * combo;
          killsThisRun += 1;
          enemies.removeAt(i);
        }
      }
    }

    if (score > highScore) highScore = score;
    HapticFeedback.heavyImpact();
    return true;
  }

  void _spawnBurst(
    double x,
    double y, {
    int count = 32,
    double ringSize = 110,
    double ringHue = hueBlue,
    double speedScale = 1.0,
  }) {
    for (int i = 0; i < count; i++) {
      final a = _rand(0, pi * 2);
      final v = _rand(90, 420) * speedScale;
      particles.add(
        Particle(
          x: x,
          y: y,
          vx: cos(a) * v,
          vy: sin(a) * v,
          life: 1.0,
          maxLife: _rand(0.75, 1.15),
          hue: _accentHue(),
          size: _rand(1.0, 3.2),
          ch: _rng.nextDouble() < 0.45
              ? _glyphs[_rng.nextInt(_glyphs.length)]
              : null,
        ),
      );
    }
    rings.add(
      Ring(x: x, y: y, radius: 2, maxRadius: ringSize, life: 1.0, hue: ringHue),
    );
  }

  void _addFloatingText(double x, double y, String text, double hue) {
    floatingTexts.add(
      FloatingText(
        x: x,
        y: y,
        vy: -42,
        text: text,
        hue: hue,
        life: 0.95,
        maxLife: 0.95,
      ),
    );
  }

  void _dropSparks(double x, double y, int count) {
    for (int i = 0; i < count; i++) {
      final ang = _rand(0, pi * 2);
      final spd = _rand(40, 140);
      sparkOrbs.add(
        SparkOrb(x: x, y: y, vx: cos(ang) * spd, vy: sin(ang) * spd, value: 1),
      );
    }
  }

  void _spawnAsteroid({int tier = 2, Offset? origin}) {
    final radius = tier == 2 ? _rand(22, 34) : _rand(12, 17);
    final sides = tier == 2 ? 8 : 6;
    final vertices = List.generate(sides, (_) => _rand(0.72, 1.18));

    double x = origin?.dx ?? 0;
    double y = origin?.dy ?? 0;
    double angle = _rand(0, pi * 2);

    if (origin == null) {
      final side = _rng.nextInt(4);
      if (side == 0) {
        x = _rand(0, width);
        y = -radius;
      } else if (side == 1) {
        x = width + radius;
        y = _rand(0, height);
      } else if (side == 2) {
        x = _rand(0, width);
        y = height + radius;
      } else {
        x = -radius;
        y = _rand(0, height);
      }
      final tx = player.x + _rand(-width * 0.22, width * 0.22);
      final ty = player.y + _rand(-height * 0.22, height * 0.22);
      angle = atan2(ty - y, tx - x);
    }

    final speed =
        (tier == 2 ? _rand(55, 102) : _rand(105, 160)) * (1 + wave * 0.05);
    final hp = tier == 2 ? 2 + (wave ~/ 3) : 1;

    asteroids.add(
      Asteroid(
        x: x,
        y: y,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
        radius: radius,
        hp: hp,
        maxHp: hp,
        rot: _rand(0, pi * 2),
        rotSpeed: _rand(-2, 2),
        hue: tier == 2 ? hueBlue : hueYellow,
        vertices: vertices,
        tier: tier,
      ),
    );
  }

  void _spawnEnemy({EnemyKind? forceKind}) {
    EnemyKind kind = forceKind ?? EnemyKind.fighter;
    if (forceKind == null) {
      final roll = _rng.nextDouble();
      if (wave >= 4 && roll < 0.22) {
        kind = EnemyKind.sniper;
      } else if (wave >= 3 && roll < 0.45) {
        kind = EnemyKind.bomber;
      } else if (wave >= 2 && roll < 0.70) {
        kind = EnemyKind.dasher;
      } else if (wave >= 2 && roll < 0.85) {
        kind = EnemyKind.swarmer;
      }
    }

    if (kind == EnemyKind.boss) {
      final hp = 30 + wave * 5;
      enemies.add(
        EnemyShip(
          kind: EnemyKind.boss,
          x: width / 2,
          y: -45,
          angle: pi / 2,
          radius: 36,
          hp: hp,
          maxHp: hp,
          hue: huePink,
          shootTimer: 1.5,
          strafeDir: 1,
        ),
      );
      waveBannerText = AppStrings.current.warningBoss(wave);
      waveBannerTimer = 2.8;
      return;
    }

    // Swarmers spawn in groups of 3
    if (kind == EnemyKind.swarmer) {
      final sx = _rng.nextBool() ? -20.0 : width + 20.0;
      final sy = _rand(40, height * 0.4);
      for (int i = 0; i < 3; i++) {
        enemies.add(
          EnemyShip(
            kind: EnemyKind.swarmer,
            x: sx + _rand(-15, 15),
            y: sy + i * 24,
            angle: 0,
            radius: 11,
            hp: 1,
            maxHp: 1,
            hue: hueRed,
            shootTimer: 999, // Swarmers don't shoot, they ram
            strafeDir: 1,
          ),
        );
      }
      return;
    }

    final side = _rng.nextBool() ? -30.0 : width + 30.0;
    final y = _rand(40, height * 0.45);
    final hp = switch (kind) {
      EnemyKind.bomber => 4 + (wave ~/ 2),
      EnemyKind.dasher => 1 + (wave ~/ 4),
      EnemyKind.sniper => 2 + (wave ~/ 3),
      _ => 2 + (wave ~/ 2),
    };

    enemies.add(
      EnemyShip(
        kind: kind,
        x: side,
        y: y,
        angle: 0,
        radius: kind == EnemyKind.bomber
            ? 20
            : (kind == EnemyKind.sniper ? 16 : 14),
        hp: hp,
        maxHp: hp,
        hue: switch (kind) {
          EnemyKind.bomber => hueGreen,
          EnemyKind.dasher => hueYellow,
          EnemyKind.sniper => huePink,
          _ => huePink,
        },
        shootTimer: kind == EnemyKind.sniper ? 2.5 : _rand(0.9, 1.8),
        strafeDir: _rng.nextBool() ? -1 : 1,
      ),
    );
  }

  void _spawnSpaceMine() {
    mines.add(SpaceMine(x: _rand(40, width - 40), y: _rand(60, height * 0.65)));
  }

  void _detonateMine(int index) {
    if (index >= mines.length) return;
    final m = mines[index];
    mines.removeAt(index);

    _spawnBurst(m.x, m.y, count: 32, ringSize: 110, ringHue: huePink);
    shake = max(shake, 6.0);
    _dropSparks(m.x, m.y, 3);

    // 8-way bullet shrapnel that hits both player and enemies!
    const shards = 8;
    for (int i = 0; i < shards; i++) {
      final a = (i / shards) * pi * 2;
      bullets.add(
        Bullet(
          x: m.x,
          y: m.y,
          vx: cos(a) * 280,
          vy: sin(a) * 280,
          radius: 3.8,
          len: 16,
          hue: huePink,
          fromPlayer: false,
          life: 2.2,
        ),
      );
    }

    // Damage enemies nearby
    for (final e in enemies) {
      if (hypot(e.x - m.x, e.y - m.y) < 95) {
        e.hp -= 4;
      }
    }
  }

  void _spawnPlasmaStrike() {
    final x = _rand(30, width - 30);
    plasmaHazards.add(
      PlasmaHazard(x1: x, y1: -20, x2: x + _rand(-40, 40), y2: height + 20),
    );
  }

  void _maybeDropPowerUp(double x, double y, {bool guaranteed = false}) {
    if (!guaranteed && _rng.nextDouble() > 0.16) return;
    const types = PowerUpType.values;
    powerUps.add(
      PowerUp(
        x: x,
        y: y,
        vy: 42,
        type: types[_rng.nextInt(types.length)],
        life: 11,
      ),
    );
  }

  void _addKillScore(
    int basePts,
    double x,
    double y, {
    bool advanceWave = true,
  }) {
    killsThisRun += 1;
    if (missionType == RunMissionType.defeatEnemies && !missionCompleted) {
      missionProgress = min(killsThisRun, missionTarget);
      if (missionProgress >= missionTarget) _completeMission();
    }
    comboTimer = comboDuration;
    final gained = basePts * combo;
    score += gained;
    _addFloatingText(
      x,
      y - 8,
      combo > 1 ? '+$gained x$combo' : '+$gained',
      hueYellow,
    );
    combo = min(10, combo + 1);
    player.nova = min(100, player.nova + 9 * _runNovaMultiplier);

    if (advanceWave) {
      waveKills += 1;
      final bossActive = enemies.any((e) => e.kind == EnemyKind.boss);
      if (!bossActive && waveKills >= 8 + wave * 4) {
        wave += 1;
        waveKills = 0;
        _updateSector();
        rings.add(
          Ring(
            x: player.x,
            y: player.y,
            radius: 10,
            maxRadius: 180,
            life: 1.0,
            hue: hueGreen,
          ),
        );

        if (wave % 5 != 0) {
          final sectorName = switch (currentSector) {
            SectorType.nebula =>
              AppStrings.current.isThai ? 'ช่องว่างเนบิวลา' : 'NEBULA VOID',
            SectorType.plasmaStorm =>
              AppStrings.current.isThai ? 'พายุพลาสมา' : 'PLASMA STORM',
            SectorType.cyberMinefield =>
              AppStrings.current.isThai ? 'สนามทุ่นไซเบอร์' : 'CYBER MINEFIELD',
          };
          waveBannerText =
              'WAVE ${wave.toString().padLeft(2, '0')} // $sectorName';
          waveBannerTimer = 2.2;
        }
        _onWaveAdvanced();
      }
    }

    if (score > highScore) highScore = score;
  }

  void _damagePlayer() {
    if (player.invuln > 0) return;

    if (player.shield) {
      player.shield = false;
      player.invuln = 1.1;
      shake = max(shake, 7);
      _spawnBurst(
        player.x,
        player.y,
        count: 24,
        ringSize: 95,
        ringHue: hueGreen,
        speedScale: 0.85,
      );
      _addFloatingText(
        player.x,
        player.y - 20,
        AppStrings.current.shieldBroken,
        hueGreen,
      );
      HapticFeedback.mediumImpact();
      return;
    }

    player.hp -= 1;
    player.invuln = 1.45;
    combo = 1;
    comboTimer = 0;
    glitch = 1.0;
    damageFlash = 0.85;
    shake = max(shake, 11);
    _spawnBurst(player.x, player.y, count: 36, ringSize: 130, ringHue: huePink);
    HapticFeedback.heavyImpact();

    if (player.hp <= 0) {
      player.hp = 0;
      if (score > highScore) highScore = score;
      status = GameStatus.gameover;
    }
  }

  ({double x, double y})? _findNearestTarget() {
    double bestDist = double.infinity;
    ({double x, double y})? target;

    for (final e in enemies) {
      final d = hypot(e.x - player.x, e.y - player.y);
      if (d < bestDist) {
        bestDist = d;
        target = (x: e.x, y: e.y);
      }
    }
    for (final a in asteroids) {
      final d = hypot(a.x - player.x, a.y - player.y) * 1.15;
      if (d < bestDist) {
        bestDist = d;
        target = (x: a.x, y: a.y);
      }
    }
    return target;
  }

  void update(double dt, GameInput input) {
    if (status != GameStatus.playing) return;

    t += dt;
    glitch = max(0, glitch - dt * 2.4);
    shake = max(0, shake - dt * 32);
    damageFlash = max(0, damageFlash - dt * 2.5);
    if (waveBannerTimer > 0) waveBannerTimer -= dt;
    if (player.invuln > 0) player.invuln -= dt;
    if (player.rapidTimer > 0) player.rapidTimer -= dt;
    if (player.dashCooldown > 0) player.dashCooldown -= dt;
    if (player.dashTimer > 0) player.dashTimer -= dt;

    if (comboTimer > 0) {
      comboTimer -= dt;
      if (comboTimer <= 0) combo = 1;
    }

    if (missionType == RunMissionType.survive && !missionCompleted) {
      _missionElapsed += dt;
      missionProgress = min(_missionElapsed.floor(), missionTarget);
      if (missionProgress >= missionTarget) _completeMission();
    }

    // Stars scrolling
    for (final s in stars) {
      s.y += (38 * s.z - player.vy * 0.04 * s.z) * dt;
      s.x -= player.vx * 0.04 * s.z * dt;
      if (s.y > height) {
        s.y = 0;
        s.x = _rng.nextDouble() * width;
      } else if (s.y < 0) {
        s.y = height;
        s.x = _rng.nextDouble() * width;
      }
      if (s.x > width) s.x = 0;
      if (s.x < 0) s.x = width;
    }

    // Player movement
    final accel = 1450.0 * _runMovementMultiplier;
    final moveMag = hypot(input.moveX, input.moveY);
    if (moveMag > 0.05) {
      final norm = moveMag > 1 ? 1 / moveMag : 1.0;
      player.vx += input.moveX * norm * accel * dt;
      player.vy += input.moveY * norm * accel * dt;

      thrusterTimer -= dt;
      if (thrusterTimer <= 0) {
        thrusterTimer = 0.024;
        final backX = player.x - cos(player.angle) * player.radius * 0.9;
        final backY = player.y - sin(player.angle) * player.radius * 0.9;
        particles.add(
          Particle(
            x: backX + _rand(-2, 2),
            y: backY + _rand(-2, 2),
            vx: -cos(player.angle) * _rand(80, 150),
            vy: -sin(player.angle) * _rand(80, 150),
            life: 0.32,
            maxLife: 0.32,
            hue: player.dashTimer > 0
                ? huePink
                : (player.rapidTimer > 0 ? hueYellow : hueBlue),
            size: _rand(1.5, 2.7),
          ),
        );
      }
    }

    final drag = pow(player.dashTimer > 0 ? 0.35 : 0.055, dt).toDouble();
    player.vx *= drag;
    player.vy *= drag;
    player.x = (player.x + player.vx * dt).clamp(
      player.radius,
      width - player.radius,
    );
    player.y = (player.y + player.vy * dt).clamp(
      player.radius,
      height - player.radius,
    );

    // Aiming
    final autoTarget = (input.autoAssist && !input.hasManualAim)
        ? _findNearestTarget()
        : null;
    if (input.hasManualAim || !input.isTouch) {
      player.angle = atan2(input.aimY - player.y, input.aimX - player.x);
    } else if (autoTarget != null) {
      player.angle = atan2(autoTarget.y - player.y, autoTarget.x - player.x);
    } else if (moveMag > 0.15) {
      player.angle = atan2(input.moveY, input.moveX);
    }

    // Firing logic
    final shouldFire = input.firing || (input.autoFire && autoTarget != null);
    fireCooldown -= dt;
    if (shouldFire && fireCooldown <= 0) {
      final isRapid = player.rapidTimer > 0;
      fireCooldown = (isRapid ? 0.075 : 0.14) * _runFireRateMultiplier;
      const speed = 1100.0;
      final spread = isRapid ? _rand(-0.06, 0.06) : _rand(-0.02, 0.02);
      final a = player.angle + spread;
      final noseX = player.x + cos(player.angle) * player.radius * 1.25;
      final noseY = player.y + sin(player.angle) * player.radius * 1.25;

      bullets.add(
        Bullet(
          x: noseX,
          y: noseY,
          vx: cos(a) * speed,
          vy: sin(a) * speed,
          radius: 3.5,
          len: 36,
          hue: isRapid ? hueYellow : hueBlue,
          fromPlayer: true,
          life: 1.5,
        ),
      );

      if (isRapid) {
        for (final offset in [-0.15, 0.15]) {
          bullets.add(
            Bullet(
              x: noseX,
              y: noseY,
              vx: cos(player.angle + offset) * speed,
              vy: sin(player.angle + offset) * speed,
              radius: 3.0,
              len: 28,
              hue: huePink,
              fromPlayer: true,
              life: 1.4,
            ),
          );
        }
      }
    }

    // Boss & Wave Spawning
    if (wave % 5 == 0 && bossSpawnedWave != wave) {
      bossSpawnedWave = wave;
      _spawnEnemy(forceKind: EnemyKind.boss);
    }

    final bossActive = enemies.any((e) => e.kind == EnemyKind.boss);

    asteroidTimer -= dt;
    if (asteroidTimer <= 0) {
      _spawnAsteroid(tier: 2);
      asteroidTimer = bossActive ? 2.5 : max(0.45, 1.5 - wave * 0.08);
    }

    if (!bossActive) {
      enemyTimer -= dt;
      if (enemyTimer <= 0) {
        _spawnEnemy();
        enemyTimer = max(1.2, 3.6 - wave * 0.22);
      }
    }

    // Sector Hazards
    hazardTimer -= dt;
    if (hazardTimer <= 0) {
      if (currentSector == SectorType.plasmaStorm) {
        _spawnPlasmaStrike();
        hazardTimer = _rand(3.2, 5.0);
      } else if (currentSector == SectorType.cyberMinefield &&
          mines.length < 5) {
        _spawnSpaceMine();
        hazardTimer = _rand(4.0, 6.5);
      } else {
        hazardTimer = 4.0;
      }
    }

    // Update Plasma Hazards
    for (int i = plasmaHazards.length - 1; i >= 0; i--) {
      final ph = plasmaHazards[i];
      if (ph.warningTimer > 0) {
        ph.warningTimer -= dt;
        if (ph.warningTimer <= 0) {
          ph.active = true;
          shake = max(shake, 8.0);
          HapticFeedback.mediumImpact();
        }
      } else if (ph.active) {
        ph.strikeTimer -= dt;
        // Check collision with player
        if ((player.x - ph.x1).abs() < 22) {
          _damagePlayer();
        }
        if (ph.strikeTimer <= 0) {
          plasmaHazards.removeAt(i);
        }
      }
    }

    // Update Space Mines
    for (int i = mines.length - 1; i >= 0; i--) {
      final m = mines[i];
      m.rot += dt * 1.5;
      if (hypot(m.x - player.x, m.y - player.y) < m.radius + player.radius) {
        _detonateMine(i);
        _damagePlayer();
        continue;
      }

      for (int j = bullets.length - 1; j >= 0; j--) {
        final b = bullets[j];
        if (!b.fromPlayer) continue;
        if (hypot(b.x - m.x, b.y - m.y) < b.radius + m.radius) {
          bullets.removeAt(j);
          m.hp -= 1;
          if (m.hp <= 0) {
            _detonateMine(i);
            break;
          }
        }
      }
    }

    // Update Bullets
    for (int i = bullets.length - 1; i >= 0; i--) {
      final b = bullets[i];
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.life -= dt;
      if (b.life <= 0 ||
          b.x < -60 ||
          b.x > width + 60 ||
          b.y < -60 ||
          b.y > height + 60) {
        bullets.removeAt(i);
        continue;
      }
      if (!b.fromPlayer) {
        if (hypot(b.x - player.x, b.y - player.y) <
            b.radius + player.radius * 0.82) {
          bullets.removeAt(i);
          _damagePlayer();
        }
      }
    }

    // Update Asteroids
    for (int i = asteroids.length - 1; i >= 0; i--) {
      final a = asteroids[i];
      a.x += a.vx * dt;
      a.y += a.vy * dt;
      a.rot += a.rotSpeed * dt;

      if (a.x < -140 || a.x > width + 140 || a.y < -140 || a.y > height + 140) {
        asteroids.removeAt(i);
        continue;
      }

      if (hypot(a.x - player.x, a.y - player.y) <
          a.radius * 0.85 + player.radius * 0.8) {
        asteroids.removeAt(i);
        _spawnBurst(a.x, a.y, count: 26, ringSize: 95, ringHue: hueBlue);
        _damagePlayer();
        continue;
      }

      for (int j = bullets.length - 1; j >= 0; j--) {
        final b = bullets[j];
        if (!b.fromPlayer) continue;
        if (hypot(b.x - a.x, b.y - a.y) < b.radius + a.radius) {
          bullets.removeAt(j);
          a.hp -= 1;
          if (a.hp <= 0) {
            asteroids.removeAt(i);
            _spawnBurst(
              a.x,
              a.y,
              count: 34,
              ringSize: a.tier == 2 ? 118 : 78,
              ringHue: hueBlue,
            );
            glitch = max(glitch, 0.55);
            shake = max(shake, a.tier == 2 ? 5.5 : 3.0);
            _dropSparks(a.x, a.y, a.tier == 2 ? 2 : 1);
            if (a.tier == 2) {
              _spawnAsteroid(tier: 1, origin: Offset(a.x, a.y));
              _spawnAsteroid(tier: 1, origin: Offset(a.x, a.y));
            }
            _maybeDropPowerUp(a.x, a.y);
            _addKillScore(a.tier == 2 ? 40 : 25, a.x, a.y);
            break;
          } else {
            _spawnBurst(
              b.x,
              b.y,
              count: 12,
              ringSize: 48,
              ringHue: b.hue,
              speedScale: 0.7,
            );
            glitch = max(glitch, 0.25);
          }
        }
      }
    }

    // Update Enemies
    for (int i = enemies.length - 1; i >= 0; i--) {
      final e = enemies[i];
      final dx = player.x - e.x;
      final dy = player.y - e.y;
      final dist = max(1.0, hypot(dx, dy));
      e.phaseTimer += dt;

      if (e.kind == EnemyKind.boss) {
        final targetY = min(height * 0.22, 130.0);
        if (e.y < targetY) {
          e.y += 95 * dt;
        } else {
          e.x += e.strafeDir * 115 * dt;
          if (e.x < e.radius + 24) {
            e.x = e.radius + 24;
            e.strafeDir = 1;
          } else if (e.x > width - e.radius - 24) {
            e.x = width - e.radius - 24;
            e.strafeDir = -1;
          }
        }
        e.angle = atan2(dy, dx);

        e.shootTimer -= dt;
        if (e.shootTimer <= 0) {
          e.shootTimer = 1.05;
          const bSpeed = 310.0;
          if ((e.phaseTimer ~/ 3) % 2 == 0) {
            for (final off in [-0.4, -0.2, 0.0, 0.2, 0.4]) {
              final ang = e.angle + off;
              bullets.add(
                Bullet(
                  x: e.x + cos(ang) * e.radius,
                  y: e.y + sin(ang) * e.radius,
                  vx: cos(ang) * bSpeed,
                  vy: sin(ang) * bSpeed,
                  radius: 4.5,
                  len: 22,
                  hue: huePink,
                  fromPlayer: false,
                  life: 4.0,
                ),
              );
            }
          } else {
            for (int k = 0; k < 10; k++) {
              final ang = (k / 10) * pi * 2 + e.phaseTimer;
              bullets.add(
                Bullet(
                  x: e.x,
                  y: e.y,
                  vx: cos(ang) * bSpeed * 0.82,
                  vy: sin(ang) * bSpeed * 0.82,
                  radius: 4.0,
                  len: 18,
                  hue: hueYellow,
                  fromPlayer: false,
                  life: 4.0,
                ),
              );
            }
          }
        }
      } else if (e.kind == EnemyKind.swarmer) {
        // Fast direct ramming
        e.angle = atan2(dy, dx);
        const moveSpd = 260.0;
        e.x += (dx / dist) * moveSpd * dt;
        e.y += (dy / dist) * moveSpd * dt;
      } else if (e.kind == EnemyKind.sniper) {
        // Keeps distance, charges laser
        e.angle = atan2(dy, dx);
        final desiredDist = 260.0;
        final radial = dist > desiredDist ? 1.0 : -0.6;
        e.x = (e.x + (dx / dist) * radial * 80 * dt).clamp(
          e.radius,
          width - e.radius,
        );
        e.y = (e.y + (dy / dist) * radial * 80 * dt).clamp(
          e.radius,
          height * 0.6,
        );

        e.shootTimer -= dt;
        if (e.shootTimer <= 0) {
          e.shootTimer = 2.4;
          // Fire ultra-fast sniper bullet
          bullets.add(
            Bullet(
              x: e.x + cos(e.angle) * e.radius,
              y: e.y + sin(e.angle) * e.radius,
              vx: cos(e.angle) * 780,
              vy: sin(e.angle) * 780,
              radius: 4.8,
              len: 40,
              hue: huePink,
              fromPlayer: false,
              life: 2.2,
            ),
          );
        }
      } else if (e.kind == EnemyKind.dasher) {
        e.angle = atan2(dy, dx);
        final moveSpd = 185.0 + wave * 10;
        e.x += (dx / dist) * moveSpd * dt;
        e.y += (dy / dist) * moveSpd * dt;
      } else {
        // Fighter & Bomber
        e.angle = atan2(dy, dx);
        final desiredDist = e.kind == EnemyKind.bomber ? 240.0 : 195.0;
        final moveSpd = (e.kind == EnemyKind.bomber ? 85.0 : 120.0) + wave * 7;
        final radial = dist > desiredDist ? 1.0 : -0.4;
        final tx = (dx / dist) * radial - (dy / dist) * 0.7 * e.strafeDir;
        final ty = (dy / dist) * radial + (dx / dist) * 0.7 * e.strafeDir;
        e.x = (e.x + tx * moveSpd * dt).clamp(e.radius, width - e.radius);
        e.y = (e.y + ty * moveSpd * dt).clamp(e.radius, height - e.radius);

        e.shootTimer -= dt;
        if (e.shootTimer <= 0) {
          e.shootTimer = e.kind == EnemyKind.bomber
              ? max(1.4, 2.7 - wave * 0.08)
              : max(0.95, 2.2 - wave * 0.1);
          const bSpeed = 350.0;
          final offsets = e.kind == EnemyKind.bomber
              ? [-0.22, 0.0, 0.22]
              : [0.0];
          for (final off in offsets) {
            final ang = e.angle + off;
            bullets.add(
              Bullet(
                x: e.x + cos(ang) * e.radius,
                y: e.y + sin(ang) * e.radius,
                vx: cos(ang) * bSpeed,
                vy: sin(ang) * bSpeed,
                radius: 4.0,
                len: 20,
                hue: e.hue,
                fromPlayer: false,
                life: 3.2,
              ),
            );
          }
        }
      }

      // Check ramming collision with player
      if (dist < e.radius + player.radius) {
        if (e.kind != EnemyKind.boss) {
          enemies.removeAt(i);
          _spawnBurst(e.x, e.y, count: 34, ringSize: 120, ringHue: e.hue);
        }
        _damagePlayer();
        continue;
      }

      // Bullets hitting enemies
      for (int j = bullets.length - 1; j >= 0; j--) {
        final b = bullets[j];
        if (!b.fromPlayer) continue;
        if (hypot(b.x - e.x, b.y - e.y) < b.radius + e.radius) {
          bullets.removeAt(j);
          e.hp -= 1;
          if (e.hp <= 0) {
            final isBoss = e.kind == EnemyKind.boss;
            enemies.removeAt(i);
            _spawnBurst(
              e.x,
              e.y,
              count: isBoss ? 68 : 36,
              ringSize: isBoss ? 220 : 130,
              ringHue: e.hue,
              speedScale: isBoss ? 1.35 : 1.0,
            );
            shake = max(shake, isBoss ? 16 : 6.5);
            glitch = isBoss ? 1.0 : 0.7;

            final sparkCount = isBoss
                ? 18
                : (e.kind == EnemyKind.bomber ? 4 : 2);
            _dropSparks(e.x, e.y, sparkCount);

            if (isBoss) {
              HapticFeedback.heavyImpact();
              _maybeDropPowerUp(e.x - 20, e.y, guaranteed: true);
              _maybeDropPowerUp(e.x + 20, e.y, guaranteed: true);
              _addKillScore(800, e.x, e.y, advanceWave: false);
              wave += 1;
              waveKills = 0;
              _updateSector();
              waveBannerText = AppStrings.current.bossDefeated(wave);
              waveBannerTimer = 2.6;
              _onWaveAdvanced();
            } else {
              _maybeDropPowerUp(e.x, e.y);
              final pts = switch (e.kind) {
                EnemyKind.bomber => 160,
                EnemyKind.sniper => 140,
                EnemyKind.dasher => 90,
                EnemyKind.swarmer => 60,
                _ => 110,
              };
              _addKillScore(pts, e.x, e.y);
            }
            break;
          } else {
            _spawnBurst(
              b.x,
              b.y,
              count: 12,
              ringSize: 48,
              ringHue: b.hue,
              speedScale: 0.65,
            );
            glitch = max(glitch, 0.3);
          }
        }
      }
    }

    // Magnet: Attract Spark Orbs & Power-ups
    final magnetR = upgrades.magnetRadius;

    // Update Spark Orbs
    for (int i = sparkOrbs.length - 1; i >= 0; i--) {
      final o = sparkOrbs[i];
      final d = hypot(player.x - o.x, player.y - o.y);
      if (d < magnetR) {
        // Accelerate toward player
        final pull = (1.0 - (d / magnetR)) * 720.0 + 120.0;
        o.vx += ((player.x - o.x) / d) * pull * dt;
        o.vy += ((player.y - o.y) / d) * pull * dt;
      }
      o.x += o.vx * dt;
      o.y += o.vy * dt;
      o.vx *= pow(0.3, dt).toDouble();
      o.vy *= pow(0.3, dt).toDouble();
      o.life -= dt;

      if (d < player.radius + 14) {
        sparks += o.value;
        sparksEarnedThisRun += o.value;
        _addFloatingText(o.x, o.y - 8, '+1 SPARK', hueYellow);
        sparkOrbs.removeAt(i);
        continue;
      }

      if (o.life <= 0) sparkOrbs.removeAt(i);
    }

    // Update Power-ups
    for (int i = powerUps.length - 1; i >= 0; i--) {
      final p = powerUps[i];
      final d = hypot(player.x - p.x, player.y - p.y);
      if (d < magnetR * 0.7) {
        p.vx += ((player.x - p.x) / d) * 350.0 * dt;
        p.vy += ((player.y - p.y) / d) * 350.0 * dt;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.rot += dt * 2.2;
      p.life -= dt;
      if (p.life <= 0 || p.y > height + 40) {
        powerUps.removeAt(i);
        continue;
      }

      if (d < player.radius + 18) {
        String label = '';
        double hue = hueGreen;
        switch (p.type) {
          case PowerUpType.heal:
            player.hp = min(player.maxHp, player.hp + 1);
            label = '+1 HULL';
            hue = hueGreen;
          case PowerUpType.rapid:
            player.rapidTimer = 7.5 + upgrades.rapidDurationBonus;
            label = AppStrings.current.rapidFire;
            hue = hueYellow;
          case PowerUpType.nova:
            player.nova = min(100, player.nova + 40);
            label = '+40% NOVA';
            hue = huePink;
          case PowerUpType.shield:
            player.shield = true;
            label = AppStrings.current.shieldOnline;
            hue = hueBlue;
        }
        _spawnBurst(
          p.x,
          p.y,
          count: 18,
          ringSize: 72,
          ringHue: hue,
          speedScale: 0.75,
        );
        _addFloatingText(p.x, p.y - 12, label, hue);
        HapticFeedback.lightImpact();
        powerUps.removeAt(i);
      }
    }

    // Particles, Rings, Floating Texts
    final friction = pow(0.085, dt).toDouble();
    for (int i = particles.length - 1; i >= 0; i--) {
      final pt = particles[i];
      pt.x += pt.vx * dt;
      pt.y += pt.vy * dt;
      pt.vx *= friction;
      pt.vy *= friction;
      pt.life -= dt * 0.9;
      if (pt.life <= 0) particles.removeAt(i);
    }

    for (int i = rings.length - 1; i >= 0; i--) {
      final r = rings[i];
      r.life -= dt * 1.4;
      r.radius = r.maxRadius * (1 - r.life);
      if (r.life <= 0) rings.removeAt(i);
    }

    for (int i = floatingTexts.length - 1; i >= 0; i--) {
      final ft = floatingTexts[i];
      ft.y += ft.vy * dt;
      ft.life -= dt;
      if (ft.life <= 0) floatingTexts.removeAt(i);
    }
  }

  static double hypot(double dx, double dy) => sqrt(dx * dx + dy * dy);
}
