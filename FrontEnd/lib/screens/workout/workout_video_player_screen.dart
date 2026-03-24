// lib/screens/workout/workout_video_player_screen.dart
import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../models/workout_challenge_model.dart';
import '../../providers/workout_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/neu_components.dart';

class WorkoutVideoPlayerScreen extends StatefulWidget {
  final WorkoutChallenge challenge;
  final List<WorkoutChallenge>? nextChallenges; // Bài tập tiếp theo (nếu có)

  const WorkoutVideoPlayerScreen({
    super.key,
    required this.challenge,
    this.nextChallenges,
  });

  @override
  State<WorkoutVideoPlayerScreen> createState() => _WorkoutVideoPlayerScreenState();
}

class _WorkoutVideoPlayerScreenState extends State<WorkoutVideoPlayerScreen> {
  late YoutubePlayerController _controller;
  Timer? _countdownTimer;
  Timer? _restTimer;

  int _remainingSeconds = 0;
  int _restRemainingSeconds = 0;
  bool _isCompleted = false;
  bool _isResting = false;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.challenge.durationSeconds;
    _initializePlayer();
    _startCountdown();
  }

  void _initializePlayer() {
    final videoId = YoutubePlayerController.convertUrlToId(widget.challenge.videoUrl);
    if (videoId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid Video URL')),
          );
          Navigator.pop(context);
        }
      });
      _controller = YoutubePlayerController();
      return;
    }

    _controller = YoutubePlayerController.fromVideoId(
      videoId: videoId,
      params: const YoutubePlayerParams(
        mute: false,
        showControls: true,
        enableJavaScript: true,
      ),
    );
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isPaused || _isResting) return;

      if (mounted) {
        setState(() {
          if (_remainingSeconds > 0) {
            _remainingSeconds--;
          } else {
            _completeWorkout();
          }
        });
      }
    });
  }

  void _completeWorkout() async {
    if (_isCompleted) return;

    _countdownTimer?.cancel();

    if (!mounted) return;

    setState(() {
      _isCompleted = true;
    });

    // Save progress
    final provider = context.read<WorkoutProvider>();
    final newAchievements = await provider.completeWorkout(
      widget.challenge,
      widget.challenge.durationSeconds,
    );

    // Show achievements (if any)
    if (newAchievements.isNotEmpty && mounted) {
      _showAchievementsDialog(newAchievements);
    }

    // Start resting or complete
    if (widget.nextChallenges != null && widget.nextChallenges!.isNotEmpty) {
      _startRestTimer();
    } else {
      _showCompletionDialog();
    }
  }

  void _startRestTimer() {
    setState(() {
      _isResting = true;
      _restRemainingSeconds = widget.challenge.restTimeSeconds;
    });

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_restRemainingSeconds > 0) {
            _restRemainingSeconds--;
          } else {
            _moveToNextChallenge();
          }
        });
      }
    });
  }

  void _moveToNextChallenge() {
    _restTimer?.cancel();

    if (widget.nextChallenges != null && widget.nextChallenges!.isNotEmpty) {
      final nextChallenge = widget.nextChallenges!.first;
      final remainingChallenges = widget.nextChallenges!.skip(1).toList();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => WorkoutVideoPlayerScreen(
            challenge: nextChallenge,
            nextChallenges: remainingChallenges,
          ),
        ),
      );
    }
  }

  void _showAchievementsDialog(List<Achievement> achievements) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '🎉 New Achievement!',
          style: TextStyle(color: AppColors.textPrimary),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: achievements.map((achievement) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                children: [
                  Text(
                    achievement.iconEmoji,
                    style: const TextStyle(fontSize: 48),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    achievement.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    achievement.description,
                    style: const TextStyle(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        actions: [
          PrimaryButton(
             text: 'Awesome!',
             onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '✅ Completed!',
          style: TextStyle(color: AppColors.textPrimary),
          textAlign: TextAlign.center,
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, color: AppColors.primary, size: 64),
            SizedBox(height: 16),
             Text(
              'You have finished the workout!',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          PrimaryButton(
            text: 'Return',
            onTap: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Back to previous screen
            },
          ),
        ],
      ),
    );
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
    });

    if (_isPaused) {
      _controller.pauseVideo();
    } else {
      _controller.playVideo();
    }
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _restTimer?.cancel();
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            YoutubePlayer(
              controller: _controller,
              aspectRatio: 16 / 9,
            ),
            if (_isResting) _buildRestBanner(),
            Expanded(
              child: _buildControlsSection(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          NeuIconButton(icon: const Icon(Icons.arrow_back, size: 20, color: AppColors.textPrimary), onTap: () => Navigator.pop(context), width: 44, height: 44),
          const Text('Workout Session', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          NeuIconButton(icon: const Icon(Icons.more_horiz, size: 20, color: AppColors.textPrimary), onTap: () {}, width: 44, height: 44),
        ],
      ),
    );
  }

  Widget _buildRestBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      width: double.infinity,
      color: Colors.orange.withValues(alpha: 0.9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.timer, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            'Rest: ${_formatTime(_restRemainingSeconds)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsSection() {
    final double progress = widget.challenge.durationSeconds > 0 
        ? (_remainingSeconds / widget.challenge.durationSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Expanded(
            child: NeuCard(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                   const Text('CURRENT SET', style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
                   const SizedBox(height: 8),
                   Text(
                      widget.challenge.title, 
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                   ),
                   const SizedBox(height: 4),
                   Text('Focus on your ${widget.challenge.group.toLowerCase()} engagement', style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                   const SizedBox(height: 32),
                   
                   // Timer Circle
                   Container(
                     width: 190,
                     height: 190,
                     decoration: BoxDecoration(
                       color: AppColors.backgroundLight,
                       shape: BoxShape.circle,
                       border: Border.all(color: AppColors.white, width: 4),
                       boxShadow: [
                         BoxShadow(color: AppColors.shadowDarkLighter.withValues(alpha: 0.5), offset: const Offset(4, 4), blurRadius: 8),
                         const BoxShadow(color: AppColors.white, offset: Offset(-4, -4), blurRadius: 8),
                         BoxShadow(color: AppColors.shadowDarkLighter.withValues(alpha: 0.5), offset: const Offset(-2, -2), blurRadius: 4),
                         const BoxShadow(color: AppColors.white, offset: Offset(2, 2), blurRadius: 4),
                       ]
                     ),
                     child: Column(
                       mainAxisAlignment: MainAxisAlignment.center,
                       children: [
                         Text(
                            _isCompleted ? 'DONE' : _formatTime(_remainingSeconds), 
                            style: TextStyle(
                               fontSize: 48, 
                               fontWeight: FontWeight.w900, 
                               color: _isCompleted ? AppColors.primary : AppColors.textPrimary,
                               letterSpacing: -1.5,
                            )
                         ),
                         const SizedBox(height: 4),
                         Text(
                            _isCompleted ? 'COMPLETED' : 'SECONDS LEFT', 
                            style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)
                         ),
                       ],
                     ),
                   ),

                   const SizedBox(height: 32),
                   
                   // Progress Bar
                   ClipRRect(
                     borderRadius: BorderRadius.circular(8),
                     child: LinearProgressIndicator(
                       value: 1.0 - progress, // progress goes from 0 to 1
                       backgroundColor: AppColors.backgroundLight,
                       valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                       minHeight: 12,
                     ),
                   ),

                   const Spacer(),
                   
                   // Playback controls
                   if (!_isCompleted && !_isResting)
                     Row(
                       mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                       children: [
                         // Skip Previous
                         NeuIconButton(
                            icon: const Icon(Icons.skip_previous, color: AppColors.primary, size: 28), 
                            onTap: () {
                               setState(() {
                                 _remainingSeconds = widget.challenge.durationSeconds;
                               });
                            },
                            width: 56,
                            height: 56,
                         ),
                         // Play/Pause
                         GestureDetector(
                            onTap: _togglePause,
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.background, width: 4),
                                boxShadow: const [
                                  BoxShadow(color: AppColors.shadowDarkLighter, offset: Offset(4, 4), blurRadius: 10),
                                  BoxShadow(color: AppColors.white, offset: Offset(-4, -4), blurRadius: 10),
                                ],
                              ),
                              child: Icon(
                                 _isPaused ? Icons.play_arrow : Icons.pause, 
                                 color: AppColors.primary, 
                                 size: 40
                              ),
                            ),
                         ),
                         // Skip Next (Complete)
                         NeuIconButton(
                            icon: const Icon(Icons.skip_next, color: AppColors.primary, size: 28), 
                            onTap: _completeWorkout,
                            width: 56,
                            height: 56,
                         ),
                       ],
                     ),
                ],
              ),
            ),
          ),
          
          if (widget.nextChallenges != null && widget.nextChallenges!.isNotEmpty) ...[
             const SizedBox(height: 32),
             InkWell(
                onTap: () {
                   _moveToNextChallenge();
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                             color: AppColors.primary.withValues(alpha: 0.1),
                             borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.fitness_center, color: AppColors.primary),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('UP NEXT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textTertiary, letterSpacing: 1.5)),
                            Text(
                               widget.nextChallenges!.first.title, 
                               style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary)
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.primary, size: 28),
                  ],
                ),
             ),
          ]
        ],
      ),
    );
  }
}