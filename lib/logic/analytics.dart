import '../data/models.dart';
import 'cycle_engine.dart';

const pmsSymptoms = {
  'stressed', 'irritable', 'sad', 'swings', //
  'bloating', 'headache', 'breast', 'appetiteChange', 'sugar', 'sleep', 'fatigue'
};

class PmsPattern {
  const PmsPattern(this.symptom, this.cycles, this.of, this.daysBefore);
  final String symptom;
  final int cycles, of;

  /// Average number of days before the period when it first showed up.
  final int daysBefore;
}

/// Symptoms seen in the 7 days before at least half of the logged periods.
/// Needs 3 periods that have some log in that window.
List<PmsPattern> pmsPatterns(List<Period> periods, Map<String, DayLog> logs) {
  var considered = 0;
  final hits = <String, List<int>>{};
  for (final p in periods) {
    final first = <String, int>{};
    var logged = false;
    for (var back = 7; back >= 1; back--) {
      final log = logs[dayKey(addDays(p.start, -back))];
      if (log == null) continue;
      logged = true;
      for (final s in {...log.physical, ...log.mood}) {
        if (pmsSymptoms.contains(s)) first.putIfAbsent(s, () => back);
      }
    }
    if (!logged) continue;
    considered++;
    first.forEach((s, d) => hits.putIfAbsent(s, () => []).add(d));
  }
  if (considered < 3) return [];
  return [
    for (final e in hits.entries)
      if (e.value.length >= 2 && e.value.length * 2 >= considered)
        PmsPattern(e.key, e.value.length, considered,
            (e.value.reduce((a, b) => a + b) / e.value.length).round())
  ]..sort((a, b) => b.cycles.compareTo(a.cycles));
}

class Summary {
  Summary(Map<String, DayLog> logs, {DateTime? from, DateTime? to}) {
    final pains = <String, List<int>>{};
    for (final e in logs.entries) {
      final day = parseDay(e.key);
      if (from != null && day.isBefore(from)) continue;
      if (to != null && day.isAfter(to)) continue;
      final l = e.value;
      days++;
      for (final s in l.physical) {
        symptoms[s] = (symptoms[s] ?? 0) + 1;
      }
      for (final s in l.mood) {
        moods[s] = (moods[s] ?? 0) + 1;
      }
      if (l.flow != null) flow[l.flow!] += 1;
      if (l.pain != null) {
        pains.putIfAbsent(e.key.substring(0, 7), () => []).add(l.pain!);
      }
    }
    for (final k in pains.keys.toList()..sort()) {
      painByMonth[k] = pains[k]!.reduce((a, b) => a + b) / pains[k]!.length;
    }
  }

  int days = 0;
  final symptoms = <String, int>{};
  final moods = <String, int>{};
  final flow = List<int>.filled(5, 0);
  final painByMonth = <String, double>{};
}

/// The last [n] completed cycles as (start, length).
List<(DateTime, int)> lastCycles(CycleEngine e, int n) {
  final out = <(DateTime, int)>[];
  for (var i = 1; i < e.periods.length; i++) {
    final gap = daysBetween(e.periods[i - 1].start, e.periods[i].start);
    if (gap >= 15 && gap <= 90) out.add((e.periods[i - 1].start, gap));
  }
  return out.length <= n ? out : out.sublist(out.length - n);
}
