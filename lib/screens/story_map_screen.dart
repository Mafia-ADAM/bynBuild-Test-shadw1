import 'package:flutter/material.dart';
import '../models/game_data.dart';
import 'game_screen.dart';

class StoryMapScreen extends StatelessWidget {
  final PlayerProgress progress;

  const StoryMapScreen({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progress,
      builder: (context, _) {
        final levels = StoryLevels.all;
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0E091C), Color(0xFF21143B)],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton.filledTonal(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'وضع القصة — خريطة المراحل',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black26,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Text(
                            'الأسرار: ${progress.totalSecretsFound}/5',
                            style: const TextStyle(
                              color: Color(0xFF4CC9F0),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      child: Row(
                        children: levels.map((level) {
                          final unlocked = level.id <= progress.unlockedLevel;
                          final stars = progress.levelStars[level.id] ?? 0;
                          final secrets =
                              progress.levelSecretsFound[level.id] ?? 0;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: _LevelCard(
                                level: level,
                                unlocked: unlocked,
                                stars: stars,
                                secretsFound: secrets,
                                onTap: unlocked
                                    ? () => _openStoryIntro(context, level)
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openStoryIntro(BuildContext context, LevelConfig level) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A132B),
        title: Text(
          'المرحلة ${level.id}: ${level.title}',
          style: const TextStyle(color: Color(0xFFE0AAFF)),
        ),
        content: Text(
          level.storyIntro,
          style: const TextStyle(fontSize: 15, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7B2CBF),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => GameScreen(
                    level: level,
                    progress: progress,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('ابدأ المرحلة'),
          ),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  final LevelConfig level;
  final bool unlocked;
  final int stars;
  final int secretsFound;
  final VoidCallback? onTap;

  const _LevelCard({
    required this.level,
    required this.unlocked,
    required this.stars,
    required this.secretsFound,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: unlocked
                ? const [Color(0xFF2B1D4A), Color(0xFF1A122E)]
                : const [Color(0xFF1A1724), Color(0xFF12101A)],
          ),
          border: Border.all(
            color: unlocked
                ? const Color(0xFF9D4EDD).withOpacity(0.7)
                : Colors.white12,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: unlocked
                      ? const Color(0xFF7B2CBF)
                      : Colors.white12,
                  child: unlocked
                      ? Text(
                          '${level.id}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.lock_rounded, size: 16),
                ),
                const Spacer(),
                Row(
                  children: List.generate(3, (i) {
                    return Icon(
                      i < stars ? Icons.star_rounded : Icons.star_border_rounded,
                      color: i < stars
                          ? const Color(0xFFFFD166)
                          : Colors.white24,
                      size: 20,
                    );
                  }),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              level.title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: unlocked ? Colors.white : Colors.white38,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              level.subtitle,
              style: TextStyle(
                fontSize: 12,
                color: unlocked ? const Color(0xFFC77DFF) : Colors.white24,
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  size: 15,
                  color: unlocked ? const Color(0xFF4CC9F0) : Colors.white24,
                ),
                const SizedBox(width: 5),
                Text(
                  'الأسرار: $secretsFound/${level.secrets.length}',
                  style: TextStyle(
                    fontSize: 12,
                    color: unlocked ? Colors.white70 : Colors.white24,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
