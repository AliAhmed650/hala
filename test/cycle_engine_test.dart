import 'package:flutter_test/flutter_test.dart';
import 'package:hala/data/models.dart';
import 'package:hala/data/store.dart';
import 'package:hala/logic/cycle_engine.dart';

class MemoryVault implements Vault {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String d) async => data = d;
  @override
  Future<void> clear() async => data = null;
}

Period p(String start, [String? end]) => Period(
    id: start,
    start: parseDay(start),
    end: end == null ? null : parseDay(end));

void main() {
  final now = parseDay('2026-03-10');

  test('one period and unknown length: no prediction', () {
    final e = CycleEngine([p('2026-03-01', '2026-03-05')], Profile(), now: now);
    expect(e.nextStart, isNull);
    expect(e.confidence, Confidence.none);
    expect(e.cycleDay, 10);
  });

  test('averages come from the records, not 28', () {
    final e = CycleEngine([
      p('2026-01-01', '2026-01-05'),
      p('2026-02-02', '2026-02-07'),
      p('2026-03-06', '2026-03-10'),
    ], Profile(), now: now);
    expect(e.cycleLengths, [32, 32]);
    expect(e.averageCycle, 32);
    expect(e.averagePeriod, 5);
    expect(e.nextStart, parseDay('2026-04-07'));
    expect(e.ovulation, parseDay('2026-03-24'));
    expect(e.phase, Phase.menstrual);
  });

  test('variable cycles hide ovulation and lower confidence', () {
    final e = CycleEngine(
        [p('2026-01-01'), p('2026-01-23'), p('2026-03-01')], Profile(),
        now: now);
    expect(e.confidence, Confidence.low);
    expect(e.ovulation, isNull);
  });

  test('late period gives negative days', () {
    final e = CycleEngine(
        [p('2026-01-01', '2026-01-05')], Profile()..typicalCycle = 30,
        now: now);
    expect(e.daysUntilNext, lessThan(0));
    expect(e.phase, Phase.unknown);
  });

  test('a missed log is not counted as a cycle', () {
    final e = CycleEngine(
        [p('2025-01-01'), p('2025-08-01')], Profile(),
        now: now);
    expect(e.cycleLengths, isEmpty);
  });

  test('data survives reload', () async {
    final vault = MemoryVault();
    final a = Store(vault);
    await a.upsertPeriod(p('2026-03-01', '2026-03-05'));
    await a.setLog(
        now,
        DayLog()
          ..pain = 6
          ..mood = {'calm'});
    final b = Store(vault);
    await b.load();
    expect(b.periods.single.end, parseDay('2026-03-05'));
    expect(b.logFor(now).pain, 6);
    expect(b.logFor(now).mood, {'calm'});
  });

  test('overlapping periods are detected', () async {
    final s = Store(MemoryVault());
    await s.upsertPeriod(p('2026-03-01', '2026-03-05'));
    expect(s.overlaps(p('2026-03-04', '2026-03-08')), isTrue);
    expect(s.overlaps(p('2026-03-20', '2026-03-24')), isFalse);
  });
}
