// lib/data/workout_data.dart
import '../models/workout_challenge_model.dart';

// Dữ liệu workout với thời gian tập
final List<Map<String, dynamic>> workoutGroups = [
  {
    'group': 'Ngực',
    'title': 'Tập trung vào cơ Ngực',
    'duration': '30 phút',
    'focus': 'Phát triển cơ bắp',
    'videos': [
      {
        'title': 'Bài tập ngực tại nhà',
        'url': 'https://www.youtube.com/watch?v=iOYVOiR55a0',
        'durationSeconds': 45,
        'difficulty': 'medium',
        'restTime': 30,
      },
      {
        'title': 'Hít đất cơ bản cho người mới',
        'url': 'https://www.youtube.com/watch?v=IODxDxX7oi4',
        'durationSeconds': 40,
        'difficulty': 'easy',
        'restTime': 30,
      },
    ],
  },
  {
    'group': 'Chân',
    'title': 'Tập trung vào cơ Chân',
    'duration': '40 phút',
    'focus': 'Sức bền, Phát triển cơ',
    'videos': [
      {
        'title': 'Bài tập chân tại nhà',
        'url': 'https://www.youtube.com/watch?v=Kx_4bh9kGZ4',
        'durationSeconds': 50,
        'difficulty': 'medium',
        'restTime': 40,
      },
      {
        'title': 'Squat đúng kỹ thuật 10 phút',
        'url': 'https://www.youtube.com/watch?v=aclHkVaku9U',
        'durationSeconds': 45,
        'difficulty': 'medium',
        'restTime': 30,
      },
    ],
  },
  {
    'group': 'Cardio',
    'title': 'Cardio & Đốt mỡ',
    'duration': '30 phút',
    'focus': 'Đốt mỡ, Tăng sức bền',
    'videos': [
      {
        'title': 'Cardio đơn giản tại nhà',
        'url': 'https://www.youtube.com/watch?v=DFtYHKQlH4s',
        'durationSeconds': 50,
        'difficulty': 'medium',
        'restTime': 30,
      },
      {
        'title': 'Bài tập cardio giảm mỡ toàn thân',
        'url': 'https://www.youtube.com/watch?v=UBMk30rjy0o',
        'durationSeconds': 55,
        'difficulty': 'hard',
        'restTime': 40,
      },
    ],
  },
  {
    'group': 'Giãn cơ',
    'title': 'Thư giãn & Phục hồi',
    'duration': '15 phút',
    'focus': 'Giãn cơ, Phục hồi',
    'videos': [
      {
        'title': 'Bài giãn cơ tại nhà',
        'url': 'https://www.youtube.com/watch?v=-pqYjmSvjMY',
        'durationSeconds': 30,
        'difficulty': 'easy',
        'restTime': 20,
      },
    ],
  },
  {
    'group': 'Bổ sung',
    'title': 'Bổ sung (Jumping Jack & Plank)',
    'duration': '10 phút',
    'focus': 'Săn chắc bụng',
    'videos': [
      {
        'title': 'Jumping Jack 5 phút',
        'url': 'https://www.youtube.com/watch?v=UpH7rm0cYbM',
        'durationSeconds': 45,
        'difficulty': 'easy',
        'restTime': 30,
      },
      {
        'title': 'Plank 5 phút săn chắc bụng',
        'url': 'https://www.youtube.com/watch?v=pSHjTRCQxIw',
        'durationSeconds': 50,
        'difficulty': 'medium',
        'restTime': 30,
      },
    ],
  },
];

// Chuyển đổi sang WorkoutChallenge objects
List<WorkoutChallenge> getAllWorkoutChallenges() {
  final List<WorkoutChallenge> challenges = [];

  for (var group in workoutGroups) {
    final videos = group['videos'] as List<Map<String, dynamic>>;

    for (int i = 0; i < videos.length; i++) {
      final video = videos[i];

      challenges.add(WorkoutChallenge(
        id: '${group['group']}_$i',
        title: video['title'],
        videoUrl: video['url'],
        durationSeconds: video['durationSeconds'] ?? 45,
        group: group['group'],
        difficulty: video['difficulty'] ?? 'medium',
        restTimeSeconds: video['restTime'] ?? 30,
      ));
    }
  }

  return challenges;
}

// Lấy workout challenges theo nhóm
List<WorkoutChallenge> getChallengesByGroup(String group) {
  return getAllWorkoutChallenges()
      .where((c) => c.group == group)
      .toList();
}

// Lấy 3 bài tập ngẫu nhiên cho daily challenge
List<WorkoutChallenge> getDailyChallenges() {
  final List<WorkoutChallenge> all = getAllWorkoutChallenges();
  all.shuffle();
  return all.take(3).toList();
}