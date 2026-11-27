import 'dart:ui';

enum GameStatus { idle, playing, paused, gameover, tutorial, choosingPerk }

enum EnemyKind { fighter, dasher, bomber, sniper, swarmer, boss }

enum PowerUpType { heal, rapid, nova, shield }

enum RunMissionType { defeatEnemies, reachWave, survive }

enum RunPerkType { reinforcedHull, rapidTrigger, thrusterDrive, novaCircuit }

enum SectorType { nebula, plasmaStorm, cyberMinefield }

enum TouchControlScheme {
  floatingJoystick, // Twin-Stick: จอยลอยฝั่งซ้าย เล็งฝั่งขวา
  virtualDpad, // แสดงปุ่มกากบาท D-Pad และปุ่มกดบนหน้าจอ
  directDrag, // แตะลากยานตามนิ้ว ยิงอัตโนมัติ (เล่นมือเดียวสะดวก)
}

class PlayerUpgrades {
  int hullLevel = 0; // +1 HP per level
  int dashLevel = 0; // ลด Cooldown
  int magnetLevel = 0; // ขยายรัศมีดูดของ
  int rapidLevel = 0; // เพิ่มเวลา Rapid Fire

  int get maxHpBonus => hullLevel;
  double get dashCooldownReduction => dashLevel * 0.25;
  double get magnetRadius => 70.0 + (magnetLevel * 45.0);
  double get rapidDurationBonus => rapidLevel * 1.5;

  int costFor(int level) => (level + 1) * 80;
}

class Star {
  double x;
  double y;
  final double z;
  final double size;
  final double tw;

  Star({
    required this.x,
    required this.y,
    required this.z,
    required this.size,
    required this.tw,
  });
}

class Player {
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double angle = -1.5707963;
  double radius = 14;
  int hp = 5;
  int maxHp = 5;
  double invuln = 0;
  double rapidTimer = 0;
  double nova = 35;
  bool shield = false;

  double dashCooldown = 0;
  double dashTimer = 0;
  static const double baseDashCooldown = 1.8;
}

class Bullet {
  double x;
  double y;
  final double vx;
  final double vy;
  final double radius;
  final double len;
  final double hue;
  final bool fromPlayer;
  double life;

  Bullet({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.len,
    required this.hue,
    required this.fromPlayer,
    required this.life,
  });
}

class Asteroid {
  double x;
  double y;
  final double vx;
  final double vy;
  final double radius;
  int hp;
  final int maxHp;
  double rot;
  final double rotSpeed;
  final double hue;
  final List<double> vertices;
  final int tier;

  Asteroid({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.hp,
    required this.maxHp,
    required this.rot,
    required this.rotSpeed,
    required this.hue,
    required this.vertices,
    required this.tier,
  });
}

class EnemyShip {
  final EnemyKind kind;
  double x;
  double y;
  double angle;
  final double radius;
  int hp;
  final int maxHp;
  final double hue;
  double shootTimer;
  int strafeDir;
  double phaseTimer;
  double chargeTimer; // ใช้สำหรับเล็งสไนเปอร์ หรือพุ่งชน

  EnemyShip({
    required this.kind,
    required this.x,
    required this.y,
    required this.angle,
    required this.radius,
    required this.hp,
    required this.maxHp,
    required this.hue,
    required this.shootTimer,
    required this.strafeDir,
    this.phaseTimer = 0,
    this.chargeTimer = 0,
  });
}

class SpaceMine {
  double x;
  double y;
  final double radius;
  double rot;
  int hp;

  SpaceMine({
    required this.x,
    required this.y,
    this.radius = 16,
    this.rot = 0,
    this.hp = 2,
  });
}

class PlasmaHazard {
  double x1;
  double y1;
  double x2;
  double y2;
  double warningTimer; // เวลานับถอยหลังก่อนฟ้าผ่า
  double strikeTimer; // ระยะเวลาฟ้าผ่าค้างไว้
  bool active = false;

  PlasmaHazard({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    this.warningTimer = 1.3,
    this.strikeTimer = 0.35,
  });
}

class SparkOrb {
  double x;
  double y;
  double vx;
  double vy;
  final int value;
  double life;

  SparkOrb({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.value,
    this.life = 12.0,
  });
}

class Particle {
  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  final double hue;
  final double size;
  final String? ch;

  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.hue,
    required this.size,
    this.ch,
  });
}

class Ring {
  final double x;
  final double y;
  double radius;
  final double maxRadius;
  double life;
  final double hue;

  Ring({
    required this.x,
    required this.y,
    required this.radius,
    required this.maxRadius,
    required this.life,
    required this.hue,
  });
}

class PowerUp {
  double x;
  double y;
  double vx;
  double vy;
  final PowerUpType type;
  double life;
  double rot;

  PowerUp({
    required this.x,
    required this.y,
    this.vx = 0,
    this.vy = 48,
    required this.type,
    required this.life,
    this.rot = 0,
  });
}

class FloatingText {
  final double x;
  double y;
  final double vy;
  final String text;
  final double hue;
  double life;
  final double maxLife;

  FloatingText({
    required this.x,
    required this.y,
    required this.vy,
    required this.text,
    required this.hue,
    required this.life,
    required this.maxLife,
  });
}

class JoystickState {
  bool active = false;
  Offset origin = Offset.zero;
  Offset current = Offset.zero;
  double maxRadius = 48;
}

class GameInput {
  double moveX = 0;
  double moveY = 0;
  double aimX = 0;
  double aimY = 0;
  bool firing = false;
  bool hasManualAim = false;
  bool isTouch = true;
  bool autoAssist = true;
  bool autoFire = true;
  TouchControlScheme controlScheme = TouchControlScheme.floatingJoystick;
  final JoystickState joystick = JoystickState();
}

class GameStats {
  final int score;
  final int highScore;
  final int sparks;
  final int wave;
  final SectorType sector;
  final int hp;
  final int maxHp;
  final double nova;
  final int combo;
  final double comboPct;
  final double rapidTimer;
  final double dashCooldown;
  final double maxDashCooldown;
  final bool shield;
  final int bossHp;
  final int bossMaxHp;

  const GameStats({
    this.score = 0,
    this.highScore = 0,
    this.sparks = 0,
    this.wave = 1,
    this.sector = SectorType.nebula,
    this.hp = 5,
    this.maxHp = 5,
    this.nova = 35,
    this.combo = 1,
    this.comboPct = 0,
    this.rapidTimer = 0,
    this.dashCooldown = 0,
    this.maxDashCooldown = 1.8,
    this.shield = false,
    this.bossHp = 0,
    this.bossMaxHp = 0,
  });
}
