// lib/screens/workout/daily_challenge_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/workout_data.dart';
import '../../models/workout_challenge_model.dart';
import '../../providers/workout_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';
import 'workout_video_player_screen.dart';

class DailyChallengeScreen extends StatelessWidget {
  const DailyChallengeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<WorkoutProvider>(
      builder: (context, provider, child) {
        final List<WorkoutChallenge> challenges = getDailyChallenges();
        
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Stats Card
                        _buildHeroStats(challenges),
        
                        const SizedBox(height: 32),
        
                        // Exercises Title
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                             const Text(
                               'Exercises',
                               style: TextStyle(
                                 color: AppColors.textPrimary,
                                 fontSize: 20,
                                 fontWeight: FontWeight.bold,
                               ),
                             ),
                             Text(
                               '${challenges.length} Steps',
                               style: const TextStyle(
                                 color: AppColors.primary,
                                 fontSize: 14,
                                 fontWeight: FontWeight.bold,
                               ),
                             ),
                          ],
                        ),
        
                        const SizedBox(height: 24),
        
                        // Challenge Cards
                        ...challenges.asMap().entries.map((entry) {
                          final index = entry.key;
                          final challenge = entry.value;
                          final isCompleted = provider.isWorkoutCompleted(challenge.id);
        
                          return _buildChallengeCard(
                            context,
                            challenge,
                            index + 1,
                            isCompleted,
                            challenges,
                          );
                        }),
        
                        const SizedBox(height: 32),
        
                        if (provider.todayWorkoutsCount == 3)
                          NeuCard(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                Container(
                                   padding: const EdgeInsets.all(8),
                                   decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                   ),
                                   child: const Icon(Icons.check_circle, color: AppColors.primary, size: 28),
                                ),
                                const SizedBox(width: 16),
                                const Expanded(
                                  child: Text(
                                    '🎉 Amazing! You have completed all your daily challenges!',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          
                        const SizedBox(height: 48), // Bottom padding
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: provider.todayWorkoutsCount < 3
            ? Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.backgroundLight.withValues(alpha: 0.95),
                      spreadRadius: 20,
                      blurRadius: 20,
                      offset: const Offset(0, -10),
                    ),
                  ],
                ),
                child: NeuButton(
                  onTap: () {
                    final incompleteChallenges = challenges
                        .where((c) => !provider.isWorkoutCompleted(c.id))
                        .toList();

                    if (incompleteChallenges.isEmpty) return;

                    final List<WorkoutChallenge> nextChallenges =
                    incompleteChallenges.length > 1
                        ? incompleteChallenges.sublist(1)
                        : [];

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkoutVideoPlayerScreen(
                          challenge: incompleteChallenges.first,
                          nextChallenges: nextChallenges,
                        ),
                      ),
                    );
                  },
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.play_circle_fill, color: AppColors.primary, size: 24),
                      SizedBox(width: 12),
                      Text(
                        'START WORKOUT',
                        style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16, letterSpacing: 1.2),
                      ),
                    ],
                  ),
                ),
              )
            : null,
        );
      },
    );
  }
  
  Widget _buildHeader(BuildContext context) {
     return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
           mainAxisAlignment: MainAxisAlignment.spaceBetween,
           children: [
              NeuIconButton(icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: AppColors.textPrimary), onTap: () => Navigator.pop(context), width: 44, height: 44),
              const Text('Daily Challenges', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary)),
              NeuIconButton(icon: const Icon(Icons.more_horiz, size: 20, color: AppColors.textPrimary), onTap: () {}, width: 44, height: 44),
           ],
        ),
     );
  }

  Widget _buildHeroStats(List<WorkoutChallenge> challenges) {
    int totalDuration = challenges.fold(0, (sum, challenge) => sum + challenge.durationSeconds);
    int minutes = (totalDuration / 60).ceil();
    String level = "Intermediate";
    int calories = minutes * 8; // Estimated

    return NeuCard(
      padding: const EdgeInsets.all(24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem(Icons.timer, 'TIME', '$minutes mins'),
          Container(width: 1, height: 40, color: AppColors.textTertiary.withValues(alpha: 0.2)),
          _buildStatItem(Icons.bar_chart, 'LEVEL', level),
          Container(width: 1, height: 40, color: AppColors.textTertiary.withValues(alpha: 0.2)),
          _buildStatItem(Icons.local_fire_department, 'CALORIES', '$calories kcal'),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primary, size: 24),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5, color: AppColors.textTertiary)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _buildChallengeCard(
      BuildContext context,
      WorkoutChallenge challenge,
      int number,
      bool isCompleted,
      List<WorkoutChallenge> allChallenges,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: NeuCard(
        padding: const EdgeInsets.all(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isCompleted
              ? null
              : () {
            final provider = context.read<WorkoutProvider>();

            final remainingChallenges = allChallenges
                .where((c) => !provider.isWorkoutCompleted(c.id))
                .toList();

            final currentIndex = remainingChallenges.indexOf(challenge);
            final List<WorkoutChallenge> nextChallenges = currentIndex >= 0 && currentIndex < remainingChallenges.length - 1
                ? remainingChallenges.sublist(currentIndex + 1)
                : [];

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => WorkoutVideoPlayerScreen(
                  challenge: challenge,
                  nextChallenges: nextChallenges,
                ),
              ),
            );
          },
          child: Row(
            children: [
              // Image/Icon Container
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [BoxShadow(color: AppColors.shadowLight, blurRadius: 4, offset: Offset(2, 2))],
                ),
                child: Center(
                  child: Icon(Icons.fitness_center, size: 32, color: AppColors.primary.withValues(alpha: isCompleted ? 0.3 : 0.8)),
                ),
              ),

              const SizedBox(width: 16),

              // Challenge Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.title,
                      style: TextStyle(
                        color: isCompleted ? AppColors.textSecondary : AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${challenge.restTimeSeconds}s rest between sets',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                          child: Text(challenge.group.toUpperCase(), style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.backgroundLight, borderRadius: BorderRadius.circular(12)),
                          child: Text(challenge.difficulty.toUpperCase(), style: const TextStyle(color: AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Duration
              Padding(
                 padding: const EdgeInsets.only(right: 8.0),
                 child: Text(
                   '${challenge.durationSeconds}s',
                   style: TextStyle(
                     color: isCompleted ? AppColors.textSecondary : AppColors.textTertiary,
                     fontSize: 18,
                     fontWeight: FontWeight.bold,
                   ),
                 ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}