// lib/models/workout_challenge_model.dart

class WorkoutChallenge {
  final String id;
  final String title;
  final String videoUrl;
  final int durationSeconds; // Thời gian tập (giây)
  final String group;
  final String difficulty; // 'easy', 'medium', 'hard'
  final int restTimeSeconds; // Thời gian nghỉ sau bài tập

  WorkoutChallenge({
    required this.id,
    required this.title,
    required this.videoUrl,
    required this.durationSeconds,
    required this.group,
    this.difficulty = 'medium',
    this.restTimeSeconds = 30,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'videoUrl': videoUrl,
    'durationSeconds': durationSeconds,
    'group': group,
    'difficulty': difficulty,
    'restTimeSeconds': restTimeSeconds,
  };

  factory WorkoutChallenge.fromJson(Map<String, dynamic> json) {
    return WorkoutChallenge(
      id: json['id'],
      title: json['title'],
      videoUrl: json['videoUrl'],
      durationSeconds: json['durationSeconds'],
      group: json['group'],
      difficulty: json['difficulty'] ?? 'medium',
      restTimeSeconds: json['restTimeSeconds'] ?? 30,
    );
  }
}

class WorkoutProgress {
  final String challengeId;
  final DateTime completedAt;
  final int durationCompleted;
  final bool isFullyCompleted;

  WorkoutProgress({
    required this.challengeId,
    required this.completedAt,
    required this.durationCompleted,
    this.isFullyCompleted = true,
  });

  Map<String, dynamic> toJson() => {
    'challengeId': challengeId,
    'completedAt': completedAt.toIso8601String(),
    'durationCompleted': durationCompleted,
    'isFullyCompleted': isFullyCompleted,
  };

  factory WorkoutProgress.fromJson(Map<String, dynamic> json) {
    return WorkoutProgress(
      challengeId: json['challengeId'],
      completedAt: DateTime.parse(json['completedAt']),
      durationCompleted: json['durationCompleted'],
      isFullyCompleted: json['isFullyCompleted'] ?? true,
    );
  }
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final String iconEmoji;
  final int requiredDays;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconEmoji,
    required this.requiredDays,
    this.isUnlocked = false,
    this.unlockedAt,
  });

  Achievement copyWith({
    bool? isUnlocked,
    DateTime? unlockedAt,
  }) {
    return Achievement(
      id: id,
      title: title,
      description: description,
      iconEmoji: iconEmoji,
      requiredDays: requiredDays,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'iconEmoji': iconEmoji,
    'requiredDays': requiredDays,
    'isUnlocked': isUnlocked,
    'unlockedAt': unlockedAt?.toIso8601String(),
  };

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      iconEmoji: json['iconEmoji'],
      requiredDays: json['requiredDays'],
      isUnlocked: json['isUnlocked'] ?? false,
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.parse(json['unlockedAt'])
          : null,
    );
  }
}

// Danh sách achievements mặc định
List<Achievement> getDefaultAchievements() {
  return [
    Achievement(
      id: 'beginner',
      title: 'Người mới bắt đầu',
      description: 'Hoàn thành 3 ngày tập liên tiếp',
      iconEmoji: '🎯',
      requiredDays: 3,
    ),
    Achievement(
      id: 'committed',
      title: 'Quyết tâm',
      description: 'Hoàn thành 7 ngày tập liên tiếp',
      iconEmoji: '💪',
      requiredDays: 7,
    ),
    Achievement(
      id: 'warrior',
      title: 'Chiến binh',
      description: 'Hoàn thành 14 ngày tập liên tiếp',
      iconEmoji: '⚔️',
      requiredDays: 14,
    ),
    Achievement(
      id: 'champion',
      title: 'Nhà vô địch',
      description: 'Hoàn thành 30 ngày tập liên tiếp',
      iconEmoji: '🏆',
      requiredDays: 30,
    ),
    Achievement(
      id: 'legend',
      title: 'Huyền thoại',
      description: 'Hoàn thành 100 ngày tập liên tiếp',
      iconEmoji: '👑',
      requiredDays: 100,
    ),
  ];
}