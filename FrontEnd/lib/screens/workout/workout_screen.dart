// lib/screens/workout/workout_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../../data/workout_data.dart';
import '../../providers/workout_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';
import 'workout_video_player_screen.dart';

class WorkoutScreen extends StatefulWidget {
  final List<String> groups;

  const WorkoutScreen({super.key, required this.groups});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  List<Map<String, dynamic>> _filteredWorkoutGroups = [];
  bool _isLoading = true;
  double _difficultyMultiplier = 1.0;

  @override
  void initState() {
    super.initState();
    _loadWorkoutGroups();
  }

  Future<void> _loadWorkoutGroups() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? activityLevel = prefs.getString('activity_level');
    String? freeTime = prefs.getString('free_time');
    String? startDateStr = prefs.getString('start_date');

    if (startDateStr != null) {
      DateTime startDate = DateTime.parse(startDateStr);
      int weeksPassed = DateTime.now().difference(startDate).inDays ~/ 7;
      _difficultyMultiplier = 1.0 + (weeksPassed ~/ 2) * 0.1;
    }

    List<Map<String, dynamic>> filteredGroups = workoutGroups
        .where((group) => widget.groups.contains(group['group']))
        .map((group) {
      return {
        'group': group['group'],
        'title': group['title'],
        'duration': group['duration'],
        'focus': group['focus'],
        'videos': group['videos'],
      };
    }).toList();

    if (activityLevel == 'frequent' && !widget.groups.contains('Nghỉ')) {
      final supplementalGroup = workoutGroups.firstWhere(
        (g) => g['group'] == 'Bổ sung',
        orElse: () => {'videos': []},
      );
      final supplementalVideos = supplementalGroup['videos'] as List<dynamic>;

      if (freeTime == 'under_30' && supplementalVideos.isNotEmpty) {
        filteredGroups.add({
          'group': 'Bổ sung',
          'title': 'Bổ sung',
          'duration': '10 min',
          'focus': 'Enhancement',
          'videos': [supplementalVideos.first],
        });
      } else if (freeTime == '30_to_60' && supplementalVideos.length >= 2) {
        filteredGroups.add({
          'group': 'Bổ sung',
          'title': 'Bổ sung',
          'duration': '15 min',
          'focus': 'Enhancement',
          'videos': [supplementalVideos[0], supplementalVideos[1]],
        });
      } else if (freeTime == 'over_60' && supplementalVideos.isNotEmpty) {
        filteredGroups.add({
          'group': 'Bổ sung',
          'title': 'Bổ sung',
          'duration': '20 min',
          'focus': 'Enhancement',
          'videos': [...supplementalVideos, ...supplementalVideos],
        });
      }
    }

    if (mounted) {
      setState(() {
        _filteredWorkoutGroups = filteredGroups;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          const SizedBox(height: 16),
                          _buildDifficultyCard(),
                          const SizedBox(height: 24),
                          ..._filteredWorkoutGroups.map((group) =>
                              _buildWorkoutGroupCard(context, group)),
                          const SizedBox(height: 48), // Bottom spacing
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          NeuIconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                size: 20, color: AppColors.textPrimary),
            onTap: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              widget.groups.join(', '),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 48), // Placeholder for balance
        ],
      ),
    );
  }

  Widget _buildDifficultyCard() {
    return NeuCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.local_fire_department,
                color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('DIFFICULTY MULTIPLIER',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textTertiary,
                      letterSpacing: 1.5)),
              const SizedBox(height: 4),
              Text('Level x${_difficultyMultiplier.toStringAsFixed(1)}',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWorkoutGroupCard(
      BuildContext context, Map<String, dynamic> group) {
    final videos = group['videos'] as List<dynamic>;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: NeuCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          iconColor: AppColors.primary,
          collapsedIconColor: AppColors.textSecondary,
          shape: const Border(), // Remove default borders
          title: Text(
            group['group'],
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  '${group['duration']} • ${group['focus']}',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          children: [
            const Divider(color: AppColors.backgroundLight, height: 1),
            ...videos.map((video) {
              final videoTitle = video['title'] as String? ?? 'Unnamed Video';
              final videoUrl = video['url'] as String? ?? '';
              final durationSeconds = video['durationSeconds'] ?? 45;
              final difficulty = video['difficulty'] ?? 'medium';

              final challengeId = '${group['group']}_${videos.indexOf(video)}';

              return Consumer<WorkoutProvider>(
                builder: (context, provider, _) {
                  final isCompleted = provider.isWorkoutCompleted(challengeId);

                  return InkWell(
                    onTap: () {
                      if (videoUrl.isEmpty) return;

                      final challenge = getAllWorkoutChallenges()
                          .firstWhere((c) => c.id == challengeId);

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              WorkoutVideoPlayerScreen(challenge: challenge),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 16),
                      decoration: BoxDecoration(
                        border: const Border(
                            bottom:
                                BorderSide(color: AppColors.backgroundLight)),
                        color: isCompleted
                            ? AppColors.primaryLight.withValues(alpha: 0.05)
                            : Colors.transparent,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? AppColors.primary
                                  : AppColors.backgroundLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isCompleted ? Icons.check : Icons.play_arrow,
                              color: isCompleted
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  videoTitle,
                                  style: TextStyle(
                                    color: isCompleted
                                        ? AppColors.textSecondary
                                        : AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: isCompleted
                                        ? FontWeight.normal
                                        : FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(children: [
                                  Text('${durationSeconds}s',
                                      style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold)),
                                  const Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 8.0),
                                    child: Text('•',
                                        style: TextStyle(
                                            color: AppColors.textTertiary)),
                                  ),
                                  Text(_getDifficultyText(difficulty),
                                      style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12)),
                                ]),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right,
                              color: AppColors.textTertiary),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  String _getDifficultyText(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 'Dễ (Easy)';
      case 'medium':
        return 'Vừa (Medium)';
      case 'hard':
        return 'Khó (Hard)';
      default:
        return 'Vừa (Medium)';
    }
  }
}
