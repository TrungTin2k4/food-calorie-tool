// lib/providers/workout_provider.dart

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/workout_challenge_model.dart';

class WorkoutProvider extends ChangeNotifier {
  List<WorkoutProgress> _completedWorkouts = [];
  List<Achievement> _achievements = getDefaultAchievements();
  int _currentStreak = 0;
  int _longestStreak = 0;
  DateTime? _lastWorkoutDate;

  List<WorkoutProgress> get completedWorkouts => _completedWorkouts;
  List<Achievement> get achievements => _achievements;
  int get currentStreak => _currentStreak;
  int get longestStreak => _longestStreak;
  DateTime? get lastWorkoutDate => _lastWorkoutDate;

  // Tổng số bài đã hoàn thành
  int get totalWorkoutsCompleted => _completedWorkouts.length;

  // Số bài hoàn thành hôm nay
  int get todayWorkoutsCount {
    final today = DateTime.now();
    return _completedWorkouts.where((w) {
      final date = w.completedAt;
      return date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
    }).length;
  }

  // Kiểm tra xem bài tập đã hoàn thành chưa
  bool isWorkoutCompleted(String challengeId) {
    final today = DateTime.now();
    return _completedWorkouts.any((w) {
      final date = w.completedAt;
      return w.challengeId == challengeId &&
          date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
    });
  }

  WorkoutProvider() {
    _loadData();
  }

  // Load dữ liệu từ SharedPreferences
  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();

    // Load completed workouts
    final workoutsJson = prefs.getString('completed_workouts');
    if (workoutsJson != null) {
      final List<dynamic> decoded = json.decode(workoutsJson);
      _completedWorkouts = decoded
          .map((item) => WorkoutProgress.fromJson(item))
          .toList();
    }

    // Load achievements
    final achievementsJson = prefs.getString('achievements');
    if (achievementsJson != null) {
      final List<dynamic> decoded = json.decode(achievementsJson);
      _achievements = decoded
          .map((item) => Achievement.fromJson(item))
          .toList();
    }

    // Load streaks
    _currentStreak = prefs.getInt('current_streak') ?? 0;
    _longestStreak = prefs.getInt('longest_streak') ?? 0;

    final lastDateStr = prefs.getString('last_workout_date');
    if (lastDateStr != null) {
      _lastWorkoutDate = DateTime.parse(lastDateStr);
    }

    // Cập nhật streak
    _updateStreak();

    notifyListeners();
  }

  // Lưu dữ liệu
  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();

    // Save completed workouts
    final workoutsJson = json.encode(
        _completedWorkouts.map((w) => w.toJson()).toList()
    );
    await prefs.setString('completed_workouts', workoutsJson);

    // Save achievements
    final achievementsJson = json.encode(
        _achievements.map((a) => a.toJson()).toList()
    );
    await prefs.setString('achievements', achievementsJson);

    // Save streaks
    await prefs.setInt('current_streak', _currentStreak);
    await prefs.setInt('longest_streak', _longestStreak);

    if (_lastWorkoutDate != null) {
      await prefs.setString('last_workout_date', _lastWorkoutDate!.toIso8601String());
    }
  }

  // Hoàn thành bài tập
  Future<List<Achievement>> completeWorkout(WorkoutChallenge challenge, int durationCompleted) async {
    final progress = WorkoutProgress(
      challengeId: challenge.id,
      completedAt: DateTime.now(),
      durationCompleted: durationCompleted,
      isFullyCompleted: durationCompleted >= challenge.durationSeconds,
    );

    _completedWorkouts.add(progress);
    _lastWorkoutDate = DateTime.now();

    // Cập nhật streak
    _updateStreak();

    // Kiểm tra achievements mới
    final newAchievements = _checkAchievements();

    await _saveData();
    notifyListeners();

    return newAchievements;
  }

  // Cập nhật streak
  void _updateStreak() {
    if (_lastWorkoutDate == null) {
      _currentStreak = 0;
      return;
    }

    final today = DateTime.now();
    final lastDate = _lastWorkoutDate!;

    // Kiểm tra xem có workout hôm nay không
    final hasWorkoutToday = _completedWorkouts.any((w) {
      final date = w.completedAt;
      return date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
    });

    if (!hasWorkoutToday) {
      // Chưa tập hôm nay, kiểm tra xem có bị mất streak không
      final difference = today.difference(DateTime(lastDate.year, lastDate.month, lastDate.day)).inDays;

      if (difference > 1) {
        // Mất streak
        _currentStreak = 0;
      }
      return;
    }

    // Có workout hôm nay
    // Tính số ngày liên tiếp
    _currentStreak = _calculateConsecutiveDays();

    if (_currentStreak > _longestStreak) {
      _longestStreak = _currentStreak;
    }
  }

  // Tính số ngày tập liên tiếp
  int _calculateConsecutiveDays() {
    if (_completedWorkouts.isEmpty) return 0;

    // Sắp xếp theo ngày giảm dần
    final sortedWorkouts = _completedWorkouts.toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    int streak = 0;
    DateTime? lastDate;

    for (var workout in sortedWorkouts) {
      final workoutDate = DateTime(
        workout.completedAt.year,
        workout.completedAt.month,
        workout.completedAt.day,
      );

      if (lastDate == null) {
        lastDate = workoutDate;
        streak = 1;
        continue;
      }

      final difference = lastDate.difference(workoutDate).inDays;

      if (difference == 1) {
        // Ngày liên tiếp
        streak++;
        lastDate = workoutDate;
      } else if (difference == 0) {
        // Cùng ngày (có nhiều workout trong 1 ngày)
        continue;
      } else {
        // Bị gián đoạn
        break;
      }
    }

    return streak;
  }

  // Kiểm tra achievements mới
  List<Achievement> _checkAchievements() {
    final newAchievements = <Achievement>[];

    for (int i = 0; i < _achievements.length; i++) {
      final achievement = _achievements[i];

      if (!achievement.isUnlocked && _currentStreak >= achievement.requiredDays) {
        final unlockedAchievement = achievement.copyWith(
          isUnlocked: true,
          unlockedAt: DateTime.now(),
        );

        _achievements[i] = unlockedAchievement;
        newAchievements.add(unlockedAchievement);
      }
    }

    return newAchievements;
  }

  // Lấy lịch sử tập theo tuần
  Map<DateTime, int> getWeeklyHistory() {
    final Map<DateTime, int> history = {};
    final now = DateTime.now();

    // Lấy 7 ngày gần nhất
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateKey = DateTime(date.year, date.month, date.day);

      final count = _completedWorkouts.where((w) {
        final workoutDate = w.completedAt;
        return workoutDate.year == dateKey.year &&
            workoutDate.month == dateKey.month &&
            workoutDate.day == dateKey.day;
      }).length;

      history[dateKey] = count;
    }

    return history;
  }

  // Reset tất cả dữ liệu (để test)
  Future<void> resetAllData() async {
    _completedWorkouts.clear();
    _achievements = getDefaultAchievements();
    _currentStreak = 0;
    _longestStreak = 0;
    _lastWorkoutDate = null;

    await _saveData();
    notifyListeners();
  }
}