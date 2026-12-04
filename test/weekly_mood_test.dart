import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vibes_nest/models/wellness_models.dart';
import 'package:vibes_nest/services/text_size.dart';

void main() {
  final now = DateTime(2026, 12, 4, 12);
  MoodEntry mood(int value, int daysAgo) => MoodEntry(
      id: '$daysAgo', mood: value, createdAt: now.subtract(Duration(days: daysAgo)));

  group('WeeklyMood', () {
    test('compares this week with the week before', () {
      final week = WeeklyMood.from([mood(2, 1), mood(2, 2), mood(0, 9)], now);
      expect(week.checkIns, 2);
      expect(week.message,
          '2 check-ins, mostly good. That is better than the week before.');
    });

    test('says so when the week is empty', () {
      final week = WeeklyMood.from([mood(1, 20)], now);
      expect(week.average, isNull);
      expect(week.message, 'No check-ins in the last 7 days.');
    });

    test('leaves out the trend without an earlier week', () {
      expect(WeeklyMood.from([mood(0, 0)], now).message, '1 check-in, often low.');
    });
  });

  test('the chosen text size is remembered', () async {
    SharedPreferences.setMockInitialValues({});
    await TextSize.choose(TextSize.large);
    TextSize.current.value = TextSize.standard;
    await TextSize.load();
    expect(TextSize.current.value, TextSize.large);
  });
}
