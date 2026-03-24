// lib/screens/workout/workout_progress_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/workout_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class WorkoutProgressScreen extends StatelessWidget {
  const WorkoutProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Today's Progress",
          style: TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month,
                color: AppColors.textSecondary),
            onPressed: () {},
          ),
        ],
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: Consumer<WorkoutProvider>(
        builder: (context, provider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Progress Donut Chart (Mocking data with real streak)
                _buildMainProgressChart(provider),
                const SizedBox(height: 32),

                // Main Stats
                const Text(
                  'Overview Stats',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _buildMainStats(provider),

                const SizedBox(height: 32),

                // Weekly Activity Chart
                const Text(
                  'Last 7 Days',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _buildWeeklyChart(provider),

                const SizedBox(height: 32),

                // Achievements
                const Text(
                  'Achievements',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _buildAchievements(provider),

                const SizedBox(height: 32),

                // Recent Workouts
                if (provider.completedWorkouts.isNotEmpty) ...[
                  const Text(
                    'Recent Workouts',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildRecentWorkouts(provider),
                  const SizedBox(height: 48),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMainProgressChart(WorkoutProvider provider) {
    // Mocking kcal data for the design
    const int kcalGoal = 600;
    const int currentKcal = 450;
    final double progress = (currentKcal / kcalGoal).clamp(0.0, 1.0);

    return NeuCard(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          SizedBox(
            width: 192,
            height: 192,
            child: Stack(
              children: [
                const Center(
                  child: SizedBox(
                    width: 160,
                    height: 160,
                    child: CircularProgressIndicator(
                      value: 1.0,
                      strokeWidth: 12,
                      color: AppColors.backgroundLight,
                    ),
                  ),
                ),
                Center(
                  child: SizedBox(
                    width: 160,
                    height: 160,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 12,
                      backgroundColor: Colors.transparent,
                      color: AppColors.primary,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                ),
                const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$currentKcal',
                        style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary),
                      ),
                      Text(
                        'kcal',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                            letterSpacing: 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          RichText(
            text: const TextSpan(
              text: 'Daily Goal: ',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              children: [
                TextSpan(
                    text: '$kcalGoal kcal',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 6,
            width: 120,
            decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(4)),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainStats(WorkoutProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            '🔥',
            'Streak',
            '${provider.currentStreak}',
            const Color(0xFFFF6B6B),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            '💪',
            'Total',
            '${provider.totalWorkoutsCompleted}',
            const Color(0xFF4ECDC4),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            '🏆',
            'Best',
            '${provider.longestStreak}',
            const Color(0xFFFFD93D),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String emoji, String label, String value, Color iconColor) {
    return NeuCard(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(WorkoutProvider provider) {
    final history = provider.getWeeklyHistory();
    final maxCount = history.values.isEmpty
        ? 1
        : history.values.reduce((a, b) => a > b ? a : b).toDouble();

    return NeuCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: history.entries.map((entry) {
          final date = entry.key;
          final count = entry.value;
          final heightRatio = maxCount > 0 ? (count / maxCount) : 0.0;
          final height = heightRatio * 100;

          return Column(
            children: [
              Container(
                width: 32,
                height: height + 24, // Min height 24
                decoration: BoxDecoration(
                  color:
                      count > 0 ? AppColors.primary : AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: count > 0
                    ? Text(
                        '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              Text(
                DateFormat('E', 'en')
                    .format(date)
                    .substring(0, 3)
                    .toUpperCase(),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAchievements(WorkoutProvider provider) {
    return Column(
      children: provider.achievements.map((achievement) {
        final progress = provider.currentStreak / achievement.requiredDays;
        final progressPercent = (progress * 100).clamp(0, 100).toInt();

        return Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: NeuCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon Container
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: achievement.isUnlocked
                        ? AppColors.primaryLight.withValues(alpha: 0.1)
                        : AppColors.backgroundLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: achievement.isUnlocked
                          ? AppColors.primary
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      achievement.iconEmoji,
                      style: TextStyle(
                        fontSize: 28,
                        color:
                            achievement.isUnlocked ? Colors.white : Colors.grey,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        achievement.title,
                        style: TextStyle(
                          color: achievement.isUnlocked
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        achievement.description,
                        style: const TextStyle(
                            color: AppColors.textTertiary, fontSize: 12),
                      ),
                      if (!achievement.isUnlocked) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress.clamp(0.0, 1.0),
                                  backgroundColor: AppColors.backgroundLight,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                          AppColors.primary),
                                  minHeight: 6,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$progressPercent%',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (achievement.isUnlocked &&
                          achievement.unlockedAt != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Unlocked: ${DateFormat('dd/MM/yyyy').format(achievement.unlockedAt!)}',
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ],
                  ),
                ),
                if (achievement.isUnlocked)
                  const Padding(
                    padding: EdgeInsets.only(left: 8.0),
                    child: Icon(Icons.check_circle,
                        color: AppColors.primary, size: 28),
                  ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRecentWorkouts(WorkoutProvider provider) {
    final recentWorkouts = provider.completedWorkouts.take(5).toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    return Column(
      children: recentWorkouts.map((workout) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: NeuCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.fitness_center,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workout.challengeId,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              size: 12, color: AppColors.textTertiary),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('dd/MM/yyyy HH:mm')
                                .format(workout.completedAt),
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(
                    '${workout.durationCompleted}s',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  const Text("Duration",
                      style: TextStyle(
                          color: AppColors.textTertiary, fontSize: 10)),
                ]),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
