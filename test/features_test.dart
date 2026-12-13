import 'package:flutter_test/flutter_test.dart';
import 'package:hala/core/strings.dart';
import 'package:hala/data/models.dart';
import 'package:hala/data/store.dart';
import 'package:hala/logic/analytics.dart';
import 'package:hala/logic/reminder_plan.dart';
import 'package:hala/widgets/voice_button.dart';

import 'cycle_engine_test.dart' show MemoryVault;

Period p(String start) => Period(
    id: start, start: parseDay(start), end: addDays(parseDay(start), 4));

void main() {
  final periods = [p('2026-01-01'), p('2026-01-31'), p('2026-03-02')];

  test('a symptom before every period is a pattern', () {
    final logs = {
      for (final x in periods)
        dayKey(addDays(x.start, -3)): DayLog()..physical = {'bloating'}
    };
    final found = pmsPatterns(periods, logs);
    expect(found.single.symptom, 'bloating');
    expect(found.single.daysBefore, 3);
  });

  test('two cycles are not enough', () {
    final two = periods.sublist(0, 2);
    final logs = {
      for (final x in two)
        dayKey(addDays(x.start, -3)): DayLog()..physical = {'bloating'}
    };
    expect(pmsPatterns(two, logs), isEmpty);
  });

  test('reminders follow the estimate and nothing is on by default', () {
    final store = Store(MemoryVault())..periods = periods;
    final now = DateTime(2026, 3, 10);
    expect(planReminders(store, now), isEmpty);
    store.profile.reminders.enabled = {'before'};
    final plan = planReminders(store, now);
    expect(plan.single.at, DateTime(2026, 3, 29, 10));
  });

  test('spoken Arabic selects symptoms', () {
    expect(matchSpoken('عندي صداع وانتفاخ', physicalSymptoms),
        containsAll(['headache', 'bloating']));
  });
}
