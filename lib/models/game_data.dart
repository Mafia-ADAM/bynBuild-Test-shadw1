import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PlatformType {
  solid,
  breakableWall,
  illusoryWall,
  hazardSpikes,
}

enum EnemyType {
  skeleton,
  bat,
  brute,
}

enum CollectibleType {
  coin,
  potion,
  secretChest,
  relic,
}

class PlatformBlock {
  final String id;
  final Rect rect;
  final PlatformType type;
  int hp;

  PlatformBlock({
    required this.id,
    required this.rect,
    this.type = PlatformType.solid,
    this.hp = 3,
  });

  PlatformBlock copy() => PlatformBlock(
        id: id,
        rect: rect,
        type: type,
        hp: hp,
      );
}

class EnemySpawn {
  final String id;
  final double x;
  final double y;
  final EnemyType type;
  final double minX;
  final double maxX;

  const EnemySpawn({
    required this.id,
    required this.x,
    required this.y,
    required this.type,
    required this.minX,
    required this.maxX,
  });
}

class CollectibleSpawn {
  final String id;
  final double x;
  final double y;
  final CollectibleType type;

  const CollectibleSpawn({
    required this.id,
    required this.x,
    required this.y,
    required this.type,
  });
}

class SecretZone {
  final String id;
  final Rect rect;
  final String title;

  const SecretZone({
    required this.id,
    required this.rect,
    required this.title,
  });
}

class LevelConfig {
  final int id;
  final String title;
  final String subtitle;
  final String storyIntro;
  final String storyOutro;
  final double worldWidth;
  final double worldHeight;
  final double spawnX;
  final double spawnY;
  final Rect portalRect;
  final List<PlatformBlock> platforms;
  final List<EnemySpawn> enemies;
  final List<CollectibleSpawn> collectibles;
  final List<SecretZone> secrets;
  final List<Offset> torches;

  const LevelConfig({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.storyIntro,
    required this.storyOutro,
    required this.worldWidth,
    required this.worldHeight,
    required this.spawnX,
    required this.spawnY,
    required this.portalRect,
    required this.platforms,
    required this.enemies,
    required this.collectibles,
    required this.secrets,
    required this.torches,
  });
}

class PlayerProgress extends ChangeNotifier {
  static const _kUnlockedLevel = 'unlocked_level';
  static const _kGold = 'gold';
  static const _kAttackLevel = 'attack_level';
  static const _kHealthLevel = 'health_level';
  static const _kSpeedLevel = 'speed_level';
  static const _kHaptics = 'haptics_enabled';

  int unlockedLevel = 1;
  int gold = 0;
  int attackLevel = 1;
  int healthLevel = 1;
  int speedLevel = 1;
  bool hapticsEnabled = true;

  final Map<int, int> levelStars = {1: 0, 2: 0, 3: 0};
  final Map<int, int> levelSecretsFound = {1: 0, 2: 0, 3: 0};

  int get maxHp => 100 + (healthLevel - 1) * 25;
  int get magicDamage => 20 + (attackLevel - 1) * 8;
  double get moveSpeed => 245.0 + (speedLevel - 1) * 22.0;

  int get totalSecretsFound =>
      levelSecretsFound.values.fold(0, (sum, v) => sum + v);

  int upgradeCost(int currentLevel) => currentLevel * 35;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      unlockedLevel = (prefs.getInt(_kUnlockedLevel) ?? 1).clamp(1, 3);
      gold = prefs.getInt(_kGold) ?? 0;
      attackLevel = (prefs.getInt(_kAttackLevel) ?? 1).clamp(1, 5);
      healthLevel = (prefs.getInt(_kHealthLevel) ?? 1).clamp(1, 5);
      speedLevel = (prefs.getInt(_kSpeedLevel) ?? 1).clamp(1, 5);
      hapticsEnabled = prefs.getBool(_kHaptics) ?? true;
      for (int i = 1; i <= 3; i++) {
        levelStars[i] = (prefs.getInt('stars_$i') ?? 0).clamp(0, 3);
        levelSecretsFound[i] = prefs.getInt('secrets_$i') ?? 0;
      }
      notifyListeners();
    } catch (_) {
      // Fallback to defaults if storage unavailable
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kUnlockedLevel, unlockedLevel);
      await prefs.setInt(_kGold, gold);
      await prefs.setInt(_kAttackLevel, attackLevel);
      await prefs.setInt(_kHealthLevel, healthLevel);
      await prefs.setInt(_kSpeedLevel, speedLevel);
      await prefs.setBool(_kHaptics, hapticsEnabled);
      for (int i = 1; i <= 3; i++) {
        await prefs.setInt('stars_$i', levelStars[i] ?? 0);
        await prefs.setInt('secrets_$i', levelSecretsFound[i] ?? 0);
      }
    } catch (_) {}
  }

  Future<void> completeLevel({
    required int levelId,
    required int earnedGold,
    required int secretsFound,
    required int stars,
  }) async {
    gold += earnedGold;
    if (stars > (levelStars[levelId] ?? 0)) {
      levelStars[levelId] = stars;
    }
    if (secretsFound > (levelSecretsFound[levelId] ?? 0)) {
      levelSecretsFound[levelId] = secretsFound;
    }
    if (levelId >= unlockedLevel && levelId < 3) {
      unlockedLevel = levelId + 1;
    }
    notifyListeners();
    await _save();
  }

  Future<bool> upgradeAttack() async {
    if (attackLevel >= 5) return false;
    final cost = upgradeCost(attackLevel);
    if (gold < cost) return false;
    gold -= cost;
    attackLevel++;
    notifyListeners();
    await _save();
    return true;
  }

  Future<bool> upgradeHealth() async {
    if (healthLevel >= 5) return false;
    final cost = upgradeCost(healthLevel);
    if (gold < cost) return false;
    gold -= cost;
    healthLevel++;
    notifyListeners();
    await _save();
    return true;
  }

  Future<bool> upgradeSpeed() async {
    if (speedLevel >= 5) return false;
    final cost = upgradeCost(speedLevel);
    if (gold < cost) return false;
    gold -= cost;
    speedLevel++;
    notifyListeners();
    await _save();
    return true;
  }

  Future<void> toggleHaptics(bool value) async {
    hapticsEnabled = value;
    notifyListeners();
    await _save();
  }
}

class StoryLevels {
  static final List<LevelConfig> all = [
    _level1(),
    _level2(),
    _level3(),
  ];

  static LevelConfig byId(int id) =>
      all.firstWhere((l) => l.id == id, orElse: () => all.first);

  static LevelConfig _level1() {
    return LevelConfig(
      id: 1,
      title: 'بوابة القلعة المهجورة',
      subtitle: 'الفصل الأول • أسوار البداية',
      storyIntro:
          'سقطت قلعة الظلال في قبضة السحر الأسود. بصفتك الفارس الساحر الأخير، عليك عبور البوابة المهجورة وكشف أسرارها الأولى للوصول إلى الدهاليز.',
      storyOutro:
          'عبرتَ البوابة بنجاح! لكن أصوات الخفافيش تتصاعد من الأعماق... المغامرة الحقيقية تبدأ الآن.',
      worldWidth: 2350,
      worldHeight: 560,
      spawnX: 90,
      spawnY: 390,
      portalRect: const Rect.fromLTWH(2200, 360, 56, 100),
      platforms: [
        // Main ground segments with a spike pit
        PlatformBlock(id: 'l1_g1', rect: const Rect.fromLTWH(0, 460, 720, 100)),
        PlatformBlock(
            id: 'l1_s1',
            rect: const Rect.fromLTWH(720, 495, 120, 65),
            type: PlatformType.hazardSpikes),
        PlatformBlock(
            id: 'l1_g2', rect: const Rect.fromLTWH(840, 460, 720, 100)),
        PlatformBlock(
            id: 'l1_g3', rect: const Rect.fromLTWH(1680, 460, 670, 100)),

        // Stepping platforms
        PlatformBlock(
            id: 'l1_p1', rect: const Rect.fromLTWH(280, 370, 140, 24)),
        PlatformBlock(
            id: 'l1_p2', rect: const Rect.fromLTWH(490, 295, 150, 24)),
        PlatformBlock(
            id: 'l1_p3', rect: const Rect.fromLTWH(700, 355, 160, 24)),

        // Secret alcove structure (illusory wall on left of secret room)
        PlatformBlock(
            id: 'l1_sec_roof', rect: const Rect.fromLTWH(960, 315, 220, 26)),
        PlatformBlock(
          id: 'l1_illusory_1',
          rect: const Rect.fromLTWH(960, 341, 28, 119),
          type: PlatformType.illusoryWall,
        ),
        PlatformBlock(
            id: 'l1_sec_back', rect: const Rect.fromLTWH(1154, 341, 26, 119)),

        // Bridge & upper path
        PlatformBlock(
            id: 'l1_p4', rect: const Rect.fromLTWH(1300, 365, 160, 24)),
        PlatformBlock(
            id: 'l1_p5', rect: const Rect.fromLTWH(1530, 385, 120, 24)),
        PlatformBlock(
            id: 'l1_p6', rect: const Rect.fromLTWH(1820, 355, 160, 24)),
      ],
      enemies: const [
        EnemySpawn(
          id: 'l1_e1',
          x: 520,
          y: 410,
          type: EnemyType.skeleton,
          minX: 360,
          maxX: 670,
        ),
        EnemySpawn(
          id: 'l1_e2',
          x: 1380,
          y: 410,
          type: EnemyType.skeleton,
          minX: 1220,
          maxX: 1510,
        ),
        EnemySpawn(
          id: 'l1_e3',
          x: 1920,
          y: 410,
          type: EnemyType.skeleton,
          minX: 1740,
          maxX: 2130,
        ),
      ],
      collectibles: const [
        CollectibleSpawn(
            id: 'l1_c1', x: 340, y: 335, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l1_c2', x: 555, y: 260, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l1_c3', x: 775, y: 320, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l1_c4', x: 1370, y: 330, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l1_c5', x: 1890, y: 320, type: CollectibleType.potion),
        // Secret room loot
        CollectibleSpawn(
            id: 'l1_sec_chest',
            x: 1055,
            y: 422,
            type: CollectibleType.secretChest),
        CollectibleSpawn(
            id: 'l1_sec_relic', x: 1105, y: 420, type: CollectibleType.relic),
      ],
      secrets: const [
        SecretZone(
          id: 'l1_secret_1',
          rect: Rect.fromLTWH(990, 342, 160, 115),
          title: 'خزانة الحارس المخفية',
        ),
      ],
      torches: const [
        Offset(140, 380),
        Offset(460, 380),
        Offset(910, 380),
        Offset(1280, 380),
        Offset(1760, 380),
        Offset(2140, 380),
      ],
    );
  }

  static LevelConfig _level2() {
    return LevelConfig(
      id: 2,
      title: 'دهاليز الخفافيش',
      subtitle: 'الفصل الثاني • الأعماق المظلمة',
      storyIntro:
          'تتشعب الممرات تحت القلعة حيث تحلق خفافيش الظلام. انتبه للجدران المتشققة والمنصات المرتفعة فقد تخفي كنوزًا منسية.',
      storyOutro:
          'تجاوزتَ الدهاليز بمهارة! أمامك الآن القاعة الكبرى التي يحرسها الحارس المدرع.',
      worldWidth: 2750,
      worldHeight: 560,
      spawnX: 80,
      spawnY: 390,
      portalRect: const Rect.fromLTWH(2590, 360, 56, 100),
      platforms: [
        PlatformBlock(id: 'l2_g1', rect: const Rect.fromLTWH(0, 460, 560, 100)),
        PlatformBlock(
            id: 'l2_s1',
            rect: const Rect.fromLTWH(560, 495, 150, 65),
            type: PlatformType.hazardSpikes),
        PlatformBlock(
            id: 'l2_g2', rect: const Rect.fromLTWH(710, 460, 620, 100)),
        PlatformBlock(
            id: 'l2_s2',
            rect: const Rect.fromLTWH(1330, 495, 130, 65),
            type: PlatformType.hazardSpikes),
        PlatformBlock(
            id: 'l2_g3', rect: const Rect.fromLTWH(1460, 460, 640, 100)),
        PlatformBlock(
            id: 'l2_g4', rect: const Rect.fromLTWH(2220, 460, 530, 100)),

        // Mid & high platforms
        PlatformBlock(
            id: 'l2_p1', rect: const Rect.fromLTWH(260, 370, 140, 24)),
        PlatformBlock(
            id: 'l2_p2', rect: const Rect.fromLTWH(520, 330, 190, 24)),
        PlatformBlock(
            id: 'l2_p3', rect: const Rect.fromLTWH(800, 365, 140, 24)),

        // Secret 1: Breakable cracked wall hiding a lower treasure chamber
        PlatformBlock(
            id: 'l2_sec1_roof', rect: const Rect.fromLTWH(1020, 315, 230, 26)),
        PlatformBlock(
          id: 'l2_break_1',
          rect: const Rect.fromLTWH(1020, 341, 30, 119),
          type: PlatformType.breakableWall,
          hp: 3,
        ),
        PlatformBlock(
            id: 'l2_sec1_back', rect: const Rect.fromLTWH(1224, 341, 26, 119)),

        // Mid path across spikes
        PlatformBlock(
            id: 'l2_p4', rect: const Rect.fromLTWH(1310, 355, 160, 24)),
        PlatformBlock(
            id: 'l2_p5', rect: const Rect.fromLTWH(1560, 340, 160, 24)),
        PlatformBlock(
            id: 'l2_p6', rect: const Rect.fromLTWH(1750, 255, 150, 24)),

        // Secret 2: High hidden ledge
        PlatformBlock(
            id: 'l2_sec2_ledge', rect: const Rect.fromLTWH(1940, 175, 190, 24)),

        PlatformBlock(
            id: 'l2_p7', rect: const Rect.fromLTWH(2090, 365, 140, 24)),
      ],
      enemies: const [
        EnemySpawn(
          id: 'l2_e1',
          x: 420,
          y: 410,
          type: EnemyType.skeleton,
          minX: 250,
          maxX: 510,
        ),
        EnemySpawn(
          id: 'l2_e2',
          x: 620,
          y: 230,
          type: EnemyType.bat,
          minX: 460,
          maxX: 820,
        ),
        EnemySpawn(
          id: 'l2_e3',
          x: 1620,
          y: 220,
          type: EnemyType.bat,
          minX: 1450,
          maxX: 1850,
        ),
        EnemySpawn(
          id: 'l2_e4',
          x: 1780,
          y: 410,
          type: EnemyType.skeleton,
          minX: 1520,
          maxX: 2040,
        ),
        EnemySpawn(
          id: 'l2_e5',
          x: 2380,
          y: 410,
          type: EnemyType.skeleton,
          minX: 2250,
          maxX: 2520,
        ),
      ],
      collectibles: const [
        CollectibleSpawn(
            id: 'l2_c1', x: 320, y: 335, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l2_c2', x: 600, y: 295, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l2_c3', x: 865, y: 330, type: CollectibleType.potion),
        CollectibleSpawn(
            id: 'l2_c4', x: 1385, y: 320, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l2_c5', x: 1815, y: 220, type: CollectibleType.coin),
        // Secret 1
        CollectibleSpawn(
            id: 'l2_sec1_chest',
            x: 1125,
            y: 422,
            type: CollectibleType.secretChest),
        CollectibleSpawn(
            id: 'l2_sec1_pot', x: 1175, y: 424, type: CollectibleType.potion),
        // Secret 2
        CollectibleSpawn(
            id: 'l2_sec2_relic', x: 2025, y: 135, type: CollectibleType.relic),
        CollectibleSpawn(
            id: 'l2_sec2_c', x: 1980, y: 140, type: CollectibleType.coin),
      ],
      secrets: const [
        SecretZone(
          id: 'l2_secret_1',
          rect: Rect.fromLTWH(1055, 342, 165, 115),
          title: 'السرداب المكسور',
        ),
        SecretZone(
          id: 'l2_secret_2',
          rect: Rect.fromLTWH(1940, 100, 190, 75),
          title: 'شرفة الرون السرية',
        ),
      ],
      torches: const [
        Offset(150, 380),
        Offset(490, 380),
        Offset(880, 380),
        Offset(1380, 380),
        Offset(1720, 380),
        Offset(2280, 380),
        Offset(2520, 380),
      ],
    );
  }

  static LevelConfig _level3() {
    return LevelConfig(
      id: 3,
      title: 'قاعة الحارس المظلم',
      subtitle: 'الفصل الثالث • المواجهة الأولى',
      storyIntro:
          'وصلتَ إلى قاعة العرش السفلى. يحرس البوابة فارسٌ مدرع لا يرحم، وتنتشر الأسرار خلف الجدران الوهمية والمتشققة.',
      storyOutro:
          'انتصرتَ على الحارس المظلم وأتممتَ المراحل التجريبية الثلاث! القلعة تنتظر فصولًا جديدة.',
      worldWidth: 3150,
      worldHeight: 560,
      spawnX: 80,
      spawnY: 390,
      portalRect: const Rect.fromLTWH(2990, 360, 56, 100),
      platforms: [
        PlatformBlock(id: 'l3_g1', rect: const Rect.fromLTWH(0, 460, 680, 100)),
        PlatformBlock(
            id: 'l3_s1',
            rect: const Rect.fromLTWH(680, 495, 150, 65),
            type: PlatformType.hazardSpikes),
        PlatformBlock(
            id: 'l3_g2', rect: const Rect.fromLTWH(830, 460, 690, 100)),
        PlatformBlock(
            id: 'l3_s2',
            rect: const Rect.fromLTWH(1520, 495, 140, 65),
            type: PlatformType.hazardSpikes),
        PlatformBlock(
            id: 'l3_g3', rect: const Rect.fromLTWH(1660, 460, 1490, 100)),

        // Platforms & Secret 1 (upper illusory wall)
        PlatformBlock(
            id: 'l3_p1', rect: const Rect.fromLTWH(310, 365, 150, 24)),
        PlatformBlock(
            id: 'l3_p2', rect: const Rect.fromLTWH(530, 285, 160, 24)),
        PlatformBlock(
            id: 'l3_p3', rect: const Rect.fromLTWH(740, 355, 150, 24)),

        // Upper secret chamber with illusory wall
        PlatformBlock(
            id: 'l3_sec1_floor', rect: const Rect.fromLTWH(980, 310, 250, 24)),
        PlatformBlock(
            id: 'l3_sec1_roof', rect: const Rect.fromLTWH(980, 185, 250, 24)),
        PlatformBlock(
          id: 'l3_illusory_1',
          rect: const Rect.fromLTWH(980, 209, 28, 101),
          type: PlatformType.illusoryWall,
        ),
        PlatformBlock(
            id: 'l3_sec1_back', rect: const Rect.fromLTWH(1204, 209, 26, 101)),

        // Crossing 2nd pit
        PlatformBlock(
            id: 'l3_p4', rect: const Rect.fromLTWH(1490, 355, 180, 24)),
        PlatformBlock(
            id: 'l3_p5', rect: const Rect.fromLTWH(1780, 360, 150, 24)),

        // Secret 2: Breakable wall on ground before boss arena
        PlatformBlock(
            id: 'l3_sec2_roof', rect: const Rect.fromLTWH(2050, 315, 230, 26)),
        PlatformBlock(
          id: 'l3_break_1',
          rect: const Rect.fromLTWH(2050, 341, 30, 119),
          type: PlatformType.breakableWall,
          hp: 4,
        ),
        PlatformBlock(
            id: 'l3_sec2_back', rect: const Rect.fromLTWH(2254, 341, 26, 119)),

        // Arena platform for tactical dodging
        PlatformBlock(
            id: 'l3_p6', rect: const Rect.fromLTWH(2460, 345, 170, 24)),
      ],
      enemies: const [
        EnemySpawn(
          id: 'l3_e1',
          x: 470,
          y: 410,
          type: EnemyType.skeleton,
          minX: 280,
          maxX: 620,
        ),
        EnemySpawn(
          id: 'l3_e2',
          x: 780,
          y: 220,
          type: EnemyType.bat,
          minX: 560,
          maxX: 930,
        ),
        EnemySpawn(
          id: 'l3_e3',
          x: 1180,
          y: 410,
          type: EnemyType.skeleton,
          minX: 920,
          maxX: 1460,
        ),
        EnemySpawn(
          id: 'l3_e4',
          x: 1600,
          y: 215,
          type: EnemyType.bat,
          minX: 1420,
          maxX: 1880,
        ),
        EnemySpawn(
          id: 'l3_boss',
          x: 2660,
          y: 392,
          type: EnemyType.brute,
          minX: 2360,
          maxX: 2910,
        ),
      ],
      collectibles: const [
        CollectibleSpawn(
            id: 'l3_c1', x: 375, y: 330, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l3_c2', x: 600, y: 250, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l3_c3', x: 1570, y: 320, type: CollectibleType.potion),
        CollectibleSpawn(
            id: 'l3_c4', x: 1845, y: 325, type: CollectibleType.coin),
        CollectibleSpawn(
            id: 'l3_c5', x: 2535, y: 310, type: CollectibleType.potion),
        // Secret 1
        CollectibleSpawn(
            id: 'l3_sec1_relic',
            x: 1110,
            y: 270,
            type: CollectibleType.relic),
        CollectibleSpawn(
            id: 'l3_sec1_c', x: 1060, y: 272, type: CollectibleType.coin),
        // Secret 2
        CollectibleSpawn(
            id: 'l3_sec2_chest',
            x: 2150,
            y: 422,
            type: CollectibleType.secretChest),
        CollectibleSpawn(
            id: 'l3_sec2_pot', x: 2205, y: 424, type: CollectibleType.potion),
      ],
      secrets: const [
        SecretZone(
          id: 'l3_secret_1',
          rect: Rect.fromLTWH(1010, 210, 190, 98),
          title: 'ممر الظلال الخفي',
        ),
        SecretZone(
          id: 'l3_secret_2',
          rect: Rect.fromLTWH(2085, 342, 165, 115),
          title: 'غرفة الكنز الملكي',
        ),
      ],
      torches: const [
        Offset(160, 380),
        Offset(560, 380),
        Offset(930, 380),
        Offset(1390, 380),
        Offset(1740, 380),
        Offset(2340, 380),
        Offset(2750, 380),
        Offset(2940, 380),
      ],
    );
  }
}
