import 'dart:math';

import '../data/models.dart';

enum Confidence { none, low, medium, high }

enum Phase { menstrual, follicular, ovulatory, luteal, unknown }

enum DayKind { none, recorded, predicted, fertile, ovulation }

enum Alert { shortCycle, longCycle, longBleeding, noPeriod90 }

/// Calendar-based estimates only. Never assumes a 28-day cycle: with no
/// recorded gap and no user-provided length, nothing is predicted.
class CycleEngine {
  CycleEngine(List<Period> source, this.profile, {DateTime? now})
      : now = dayOf(now ?? DateTime.now()),
        periods = [...source]..sort((a, b) => a.start.compareTo(b.start));

  final List<Period> periods;
  final Profile profile;
  final DateTime now;

  static const _recent = 6;
  static const predictedCycles = 6;

  Period? get last {
    final past = periods.where((p) => !p.start.isAfter(now));
    return past.isEmpty ? null : past.last;
  }

  /// Gaps between consecutive starts. Gaps outside 15..90 days usually mean a
  /// missed log, so they are excluded from the averages.
  List<int> get cycleLengths {
    final out = <int>[];
    for (var i = 1; i < periods.length; i++) {
      final gap = daysBetween(periods[i - 1].start, periods[i].start);
      if (gap >= 15 && gap <= 90) out.add(gap);
    }
    return out;
  }

  List<int> get periodLengths => [
        for (final p in periods)
          if (p.end != null) daysBetween(p.start, p.end!) + 1
      ];

  List<int> get _recentCycles {
    final all = cycleLengths;
    return all.sublist(max(0, all.length - _recent));
  }

  static int? _avg(List<int> v) =>
      v.isEmpty ? null : (v.reduce((a, b) => a + b) / v.length).round();

  int? get averageCycle => _avg(_recentCycles) ?? profile.typicalCycle;
  int? get averagePeriod => _avg(periodLengths) ?? profile.typicalPeriod;
  int? get shortest => cycleLengths.isEmpty ? null : cycleLengths.reduce(min);
  int? get longest => cycleLengths.isEmpty ? null : cycleLengths.reduce(max);
  int? get spread => _recentCycles.length < 2
      ? null
      : _recentCycles.reduce(max) - _recentCycles.reduce(min);

  Confidence get confidence {
    if (last == null || averageCycle == null) return Confidence.none;
    final n = _recentCycles.length;
    final s = spread;
    if (profile.regularity == Regularity.irregular || s == null || s > 7) {
      return Confidence.low;
    }
    if (n >= 6 && s <= 3) return Confidence.high;
    if (n >= 3) return Confidence.medium;
    return Confidence.low;
  }

  DateTime? get nextStart => confidence == Confidence.none
      ? null
      : addDays(last!.start, averageCycle!);

  /// Negative when the expected date has passed.
  int? get daysUntilNext =>
      nextStart == null ? null : daysBetween(now, nextStart!);

  int? get cycleDay => last == null ? null : daysBetween(last!.start, now) + 1;

  /// Ovulation estimates are hidden when the history is too variable.
  bool get canEstimateOvulation {
    if (confidence == Confidence.none) return false;
    final s = spread;
    if (s != null && s > 7) return false;
    if (profile.regularity == Regularity.irregular &&
        _recentCycles.length < 3) {
      return false;
    }
    return true;
  }

  DateTime? get ovulation =>
      canEstimateOvulation ? addDays(nextStart!, -14) : null;
  DateTime? get fertileStart =>
      ovulation == null ? null : addDays(ovulation!, -5);
  DateTime? get fertileEnd => ovulation == null ? null : addDays(ovulation!, 1);

  /// Last bleeding day of a record. An open record counts up to today, for at
  /// most 10 days.
  DateTime endOf(Period p) {
    if (p.end != null) return p.end!;
    final cap = addDays(p.start, 9);
    if (now.isBefore(p.start)) return p.start;
    return now.isBefore(cap) ? now : cap;
  }

  Period? periodOn(DateTime day) {
    for (final p in periods) {
      if (!day.isBefore(p.start) && !day.isAfter(endOf(p))) return p;
    }
    return null;
  }

  Phase get phase {
    if (periodOn(now) != null) return Phase.menstrual;
    if (!canEstimateOvulation || daysUntilNext! < 0) return Phase.unknown;
    if (now.isBefore(fertileStart!)) return Phase.follicular;
    if (!now.isAfter(fertileEnd!)) return Phase.ovulatory;
    return Phase.luteal;
  }

  DayKind kindOf(DateTime day) {
    final d = dayOf(day);
    if (periodOn(d) != null) return DayKind.recorded;
    final next = nextStart;
    if (next == null) return DayKind.none;
    final cycle = averageCycle!;
    final length = averagePeriod ?? 1;
    // Once late, later cycles cannot be placed; keep only the missed one.
    final horizon = daysUntilNext! < 0 ? 1 : predictedCycles;
    for (var i = 0; i < horizon; i++) {
      final start = addDays(next, cycle * i);
      final offset = daysBetween(start, d);
      if (offset >= 0 && offset < length && !d.isBefore(now)) {
        return DayKind.predicted;
      }
      if (canEstimateOvulation) {
        final ov = addDays(start, -14);
        final fromOv = daysBetween(ov, d);
        if (fromOv == 0) return DayKind.ovulation;
        if (fromOv >= -5 && fromOv <= 1) return DayKind.fertile;
      }
    }
    return DayKind.none;
  }

  Set<Alert> get alerts {
    final out = <Alert>{};
    final c = _recentCycles;
    if (c.isNotEmpty && c.last < 21) out.add(Alert.shortCycle);
    if (c.isNotEmpty && c.last > 35) out.add(Alert.longCycle);
    final l = last;
    if (l != null) {
      if (daysBetween(l.start, endOf(l)) + 1 > 7) out.add(Alert.longBleeding);
      if (daysBetween(l.start, now) > 90) out.add(Alert.noPeriod90);
    }
    return out;
  }
}
