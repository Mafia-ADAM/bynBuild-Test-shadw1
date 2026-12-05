import 'package:flutter/material.dart';
import '../models/game_data.dart';
import '../painters/game_painter.dart';
import 'story_map_screen.dart';

class LobbyScreen extends StatefulWidget {
  final PlayerProgress progress;

  const LobbyScreen({super.key, required this.progress});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progress,
      builder: (context, _) {
        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _bgController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: LobbyBackgroundPainter(
                        time: _bgController.value * 10,
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      _buildTopBar(context),
                      const Spacer(),
                      _buildCenterHeroAndTitle(context),
                      const Spacer(),
                      _buildBottomActions(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        _StatChip(
          icon: Icons.monetization_on_rounded,
          iconColor: const Color(0xFFFFD166),
          label: '${widget.progress.gold} ذهب',
        ),
        const SizedBox(width: 10),
        _StatChip(
          icon: Icons.auto_awesome,
          iconColor: const Color(0xFF4CC9F0),
          label: 'الأسرار: ${widget.progress.totalSecretsFound}/5',
        ),
        const Spacer(),
        IconButton.filledTonal(
          onPressed: () => _showHowToPlay(context),
          icon: const Icon(Icons.help_outline_rounded),
          tooltip: 'دليل اللعب',
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          onPressed: () => _showSettings(context),
          icon: const Icon(Icons.settings_rounded),
          tooltip: 'الإعدادات',
        ),
      ],
    );
  }

  Widget _buildCenterHeroAndTitle(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF5A189A).withOpacity(0.45),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF9D4EDD).withOpacity(0.6)),
          ),
          child: const Text(
            'مغامرة ثنائية الأبعاد • 3 مراحل تجريبية',
            style: TextStyle(
              color: Color(0xFFE0AAFF),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'قلعة الظلال',
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 1.2,
            shadows: [
              Shadow(color: Color(0xFF9D4EDD), blurRadius: 20),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'اكتشف الأسرار المخفية، قاتل الأعداء، وتقدّم عبر فصول القصة',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withOpacity(0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          height: 54,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7B2CBF),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFC77DFF), width: 1.5),
              ),
              elevation: 8,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => StoryMapScreen(progress: widget.progress),
                ),
              );
            },
            icon: const Icon(Icons.menu_book_rounded, size: 24),
            label: const Text(
              'وضع القصة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 14),
        SizedBox(
          height: 54,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFFFD166),
              side: const BorderSide(color: Color(0xFFFFD166), width: 1.4),
              backgroundColor: const Color(0xFF1F1638).withOpacity(0.8),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () => _showUpgradesDialog(context),
            icon: const Icon(Icons.upgrade_rounded, size: 22),
            label: const Text(
              'ترقية البطل',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  void _showUpgradesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return ListenableBuilder(
          listenable: widget.progress,
          builder: (context, _) {
            final p = widget.progress;
            return AlertDialog(
              backgroundColor: const Color(0xFF1A132B),
              title: Row(
                children: [
                  const Text('ترقية قدرات البطل'),
                  const Spacer(),
                  Text(
                    '${p.gold} ذهب',
                    style: const TextStyle(
                      color: Color(0xFFFFD166),
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _UpgradeRow(
                      title: 'قوة السحر (${p.magicDamage} ضرر)',
                      level: p.attackLevel,
                      cost: p.upgradeCost(p.attackLevel),
                      canAfford: p.gold >= p.upgradeCost(p.attackLevel),
                      onUpgrade: p.upgradeAttack,
                    ),
                    const SizedBox(height: 10),
                    _UpgradeRow(
                      title: 'نقاط الصحة (${p.maxHp} HP)',
                      level: p.healthLevel,
                      cost: p.upgradeCost(p.healthLevel),
                      canAfford: p.gold >= p.upgradeCost(p.healthLevel),
                      onUpgrade: p.upgradeHealth,
                    ),
                    const SizedBox(height: 10),
                    _UpgradeRow(
                      title: 'سرعة الحركة',
                      level: p.speedLevel,
                      cost: p.upgradeCost(p.speedLevel),
                      canAfford: p.gold >= p.upgradeCost(p.speedLevel),
                      onUpgrade: p.upgradeSpeed,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إغلاق'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showHowToPlay(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A132B),
        title: const Text('دليل اللعب والأسرار'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('• التحرك: استخدم أزرار اليمين واليسار أسفل الشاشة.'),
              SizedBox(height: 6),
              Text('• القفز المزدوج: اضغط زر القفز مرتين للوصول للمنصات العالية.'),
              SizedBox(height: 6),
              Text('• الهجوم السحري: أطلق كرات السحر لهزيمة الأعداء وتدمير الجدران المتشققة.'),
              SizedBox(height: 6),
              Text(
                '• الأماكن السرية: راقب الجدران ذات التوهج البنفسجي الخفيف (يمكنك المرور عبرها) أو الجدران المتشققة (اكسرها بالسحر)!',
                style: TextStyle(color: Color(0xFF4CC9F0)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('فهمت'),
          ),
        ],
      ),
    );
  }

  void _showSettings(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: widget.progress,
        builder: (context, _) => AlertDialog(
          backgroundColor: const Color(0xFF1A132B),
          title: const Text('الإعدادات'),
          content: SwitchListTile(
            value: widget.progress.hapticsEnabled,
            onChanged: (v) => widget.progress.toggleHaptics(v),
            title: const Text('الاهتزاز التفاعلي عند الضرب والقفز'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('حسناً'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;

  const _StatChip({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1533).withOpacity(0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _UpgradeRow extends StatelessWidget {
  final String title;
  final int level;
  final int cost;
  final bool canAfford;
  final Future<bool> Function() onUpgrade;

  const _UpgradeRow({
    required this.title,
    required this.level,
    required this.cost,
    required this.canAfford,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    final isMax = level >= 5;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(
                'المستوى $level / 5',
                style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 12),
              ),
            ],
          ),
        ),
        ElevatedButton(
          onPressed: isMax || !canAfford ? null : () => onUpgrade(),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF7B2CBF),
            foregroundColor: Colors.white,
          ),
          child: Text(isMax ? 'أقصى حد' : '$cost ذهب'),
        ),
      ],
    );
  }
}
