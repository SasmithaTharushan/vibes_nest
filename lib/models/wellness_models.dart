import 'package:cloud_firestore/cloud_firestore.dart';

DateTime _readDate(Object? value) => value is Timestamp
    ? value.toDate()
    : value is DateTime
        ? value
        : DateTime.now();

/// A single mood check-in. [mood] is 0 (low), 1 (okay) or 2 (good).
class MoodEntry {
  final String id;
  final int mood;
  final DateTime createdAt;

  const MoodEntry({required this.id, required this.mood, required this.createdAt});

  static const labels = ['😞', '😐', '😊'];

  factory MoodEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return MoodEntry(
      id: doc.id,
      mood: (d['mood'] as num?)?.toInt() ?? 1,
      createdAt: _readDate(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() =>
      {'mood': mood, 'createdAt': Timestamp.fromDate(createdAt)};
}

/// One night of sleep.
class SleepEntry {
  final String id;
  final DateTime bedTime;
  final DateTime wakeTime;
  final DateTime createdAt;

  const SleepEntry({
    required this.id,
    required this.bedTime,
    required this.wakeTime,
    required this.createdAt,
  });

  Duration get duration => wakeTime.difference(bedTime);
  double get hours => duration.inMinutes / 60;

  /// 1–5 stars based on hours slept.
  int get quality {
    final h = hours;
    if (h < 4) return 1;
    if (h < 6) return 2;
    if (h < 7) return 3;
    if (h <= 9) return 5;
    return 4; // more than 9 hours: oversleeping can leave you groggy
  }

  factory SleepEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return SleepEntry(
      id: doc.id,
      bedTime: _readDate(d['bedTime']),
      wakeTime: _readDate(d['wakeTime']),
      createdAt: _readDate(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'bedTime': Timestamp.fromDate(bedTime),
        'wakeTime': Timestamp.fromDate(wakeTime),
        'hours': hours,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

/// A "Let It Go" journal note.
class JournalEntry {
  final String id;
  final String text;
  final DateTime createdAt;

  const JournalEntry({required this.id, required this.text, required this.createdAt});

  factory JournalEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return JournalEntry(
      id: doc.id,
      text: d['text'] as String? ?? '',
      createdAt: _readDate(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() =>
      {'text': text, 'createdAt': Timestamp.fromDate(createdAt)};
}

/// A to-do item for tomorrow (shown on the sleep page).
class TaskItem {
  final String id;
  final String text;
  final bool done;
  final DateTime createdAt;

  const TaskItem({
    required this.id,
    required this.text,
    required this.done,
    required this.createdAt,
  });

  factory TaskItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return TaskItem(
      id: doc.id,
      text: d['text'] as String? ?? '',
      done: d['done'] as bool? ?? false,
      createdAt: _readDate(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'text': text,
        'done': done,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

/// Works out the real bed and wake times for a night, handling midnight:
/// bed at 23:00 and wake at 07:00 means you woke up the next day.
({DateTime bed, DateTime wake}) resolveNight({
  required int bedHour,
  required int bedMinute,
  required int wakeHour,
  required int wakeMinute,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  var wake = DateTime(today.year, today.month, today.day, wakeHour, wakeMinute);
  var bed = DateTime(today.year, today.month, today.day, bedHour, bedMinute);
  if (!bed.isBefore(wake)) {
    bed = bed.subtract(const Duration(days: 1));
  }
  return (bed: bed, wake: wake);
}

/// A message in the "Talk to Nest" conversation.
class ChatMessage {
  final String id;
  final bool fromUser;
  final String text;

  /// Name of a [CompanionTool] to offer as a button under this reply.
  final String? tool;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.fromUser,
    required this.text,
    required this.createdAt,
    this.tool,
  });

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return ChatMessage(
      id: doc.id,
      fromUser: d['role'] == 'user',
      text: d['text'] as String? ?? '',
      tool: d['tool'] as String?,
      createdAt: _readDate(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'role': fromUser ? 'user' : 'model',
        'text': text,
        if (tool != null) 'tool': tool,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

/// Self-care activities that grow the garden, and how many points each earns.
enum Activity {
  mood(1, 'Mood check-in'),
  journal(2, 'Journal note'),
  sleep(2, 'Sleep log'),
  breathing(3, 'Breathing session'),
  grounding(3, 'Grounding exercise');

  const Activity(this.points, this.label);
  final int points;
  final String label;
}

/// Progress in "My Garden".
class GardenStats {
  final int points;
  final int streak;
  final int bestStreak;
  final String? lastActiveDay; // yyyy-MM-dd
  final Map<String, int> counts;

  const GardenStats({
    this.points = 0,
    this.streak = 0,
    this.bestStreak = 0,
    this.lastActiveDay,
    this.counts = const {},
  });

  static const pointsPerPlant = 10;

  /// Fully grown plants.
  int get plants => points ~/ pointsPerPlant;

  /// Progress (0–9) towards the next plant.
  int get growth => points % pointsPerPlant;

  /// Streak still counts if the last activity was today or yesterday.
  int currentStreak(DateTime now) {
    if (lastActiveDay == null) return 0;
    final today = dayKey(now);
    final yesterday = dayKey(now.subtract(const Duration(days: 1)));
    return lastActiveDay == today || lastActiveDay == yesterday ? streak : 0;
  }

  factory GardenStats.fromMap(Map<String, dynamic>? d) {
    if (d == null) return const GardenStats();
    return GardenStats(
      points: (d['points'] as num?)?.toInt() ?? 0,
      streak: (d['streak'] as num?)?.toInt() ?? 0,
      bestStreak: (d['bestStreak'] as num?)?.toInt() ?? 0,
      lastActiveDay: d['lastActiveDay'] as String?,
      counts: {
        for (final e in ((d['counts'] as Map?) ?? const {}).entries)
          e.key as String: (e.value as num).toInt(),
      },
    );
  }

  /// Returns the stats after doing [activity] at [now].
  GardenStats after(Activity activity, DateTime now) {
    final today = dayKey(now);
    final yesterday = dayKey(now.subtract(const Duration(days: 1)));
    final newStreak = lastActiveDay == today
        ? streak
        : lastActiveDay == yesterday
            ? streak + 1
            : 1;
    return GardenStats(
      points: points + activity.points,
      streak: newStreak,
      bestStreak: newStreak > bestStreak ? newStreak : bestStreak,
      lastActiveDay: today,
      counts: {...counts, activity.name: (counts[activity.name] ?? 0) + 1},
    );
  }

  Map<String, dynamic> toMap() => {
        'points': points,
        'streak': streak,
        'bestStreak': bestStreak,
        'lastActiveDay': lastActiveDay,
        'counts': counts,
        'updatedAt': Timestamp.now(),
      };

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Mood over the last seven days, compared with the seven days before.
class WeeklyMood {
  const WeeklyMood({required this.checkIns, this.average, this.previousAverage});

  final int checkIns;

  /// Mean mood from 0 (low) to 2 (good); null when there were no check-ins.
  final double? average;
  final double? previousAverage;

  factory WeeklyMood.from(Iterable<MoodEntry> moods, DateTime now) {
    final weekAgo = now.subtract(const Duration(days: 7));
    final twoWeeksAgo = now.subtract(const Duration(days: 14));
    final thisWeek = <int>[];
    final lastWeek = <int>[];
    for (final m in moods) {
      if (m.createdAt.isAfter(weekAgo)) {
        thisWeek.add(m.mood);
      } else if (m.createdAt.isAfter(twoWeeksAgo)) {
        lastWeek.add(m.mood);
      }
    }
    double? mean(List<int> values) => values.isEmpty
        ? null
        : values.reduce((a, b) => a + b) / values.length;
    return WeeklyMood(
      checkIns: thisWeek.length,
      average: mean(thisWeek),
      previousAverage: mean(lastWeek),
    );
  }

  String get message {
    final current = average;
    if (current == null) return 'No check-ins in the last 7 days.';
    final feeling = current >= 1.5
        ? 'mostly good'
        : current >= 0.75
            ? 'mostly okay'
            : 'often low';
    final before = previousAverage;
    final trend = before == null
        ? ''
        : current - before > 0.25
            ? ' That is better than the week before.'
            : before - current > 0.25
                ? ' That is lower than the week before.'
                : ' That is about the same as the week before.';
    final count = checkIns == 1 ? '1 check-in' : '$checkIns check-ins';
    return '$count, $feeling.$trend';
  }
}
