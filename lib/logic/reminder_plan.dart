import '../data/store.dart';
import 'analytics.dart';

class Planned {
  const Planned(this.at, this.ar, this.en);
  final DateTime at; // local wall-clock time
  final String ar, en;
}

/// Builds the next reminders. Re-run whenever data changes and on app open.
/// iOS keeps at most 64 pending notifications, so the result is capped.
List<Planned> planReminders(Store store, DateTime now, {int horizon = 30}) {
  final r = store.profile.reminders;
  final e = store.engine;
  final out = <Planned>[];
  DateTime at(DateTime day, int minutes) =>
      DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);
  void add(DateTime when, String ar, String en) {
    if (when.isAfter(now)) out.add(Planned(when, ar, en));
  }

  final base = DateTime.utc(now.year, now.month, now.day);
  final next = e.nextStart;
  if (next != null) {
    void around(String kind, int offset, String ar, String en) {
      if (!r.enabled.contains(kind)) return;
      add(at(next.add(Duration(days: offset)), r.timeOf(kind)), ar, en);
    }

    around('before', -r.daysBefore, 'دورتك متوقعة خلال ${r.daysBefore} أيام.',
        'Your period is expected in ${r.daysBefore} days.');
    around('expected', 0, 'دورتك متوقعة النهارده.',
        'Your period is expected today.');
    around('logStart', 0, 'لو بدأت الدورة، سجليها.',
        'If your period started, log it.');
    around('late', 3, 'دورتك متأخرة عن الموعد المتوقع.',
        'Your period is later than estimated.');
    if (r.enabled.contains('pms')) {
      final found = pmsPatterns(e.periods, store.logs);
      if (found.isNotEmpty) {
        add(
            at(next.add(Duration(days: -found.first.daysBefore)),
                r.timeOf('pms')),
            'من سجلك، ممكن تبدأ أعراض ما قبل الدورة دلوقتي.',
            'Based on your log, premenstrual symptoms may start now.');
      }
    }
  }

  final open = e.last;
  if (r.enabled.contains('logEnd') && open != null && open.end == null) {
    final usual = e.averagePeriod ?? 5;
    add(at(open.start.add(Duration(days: usual - 1)), r.timeOf('logEnd')),
        'لو انتهت الدورة، سجلي آخر يوم.', 'If your period ended, log it.');
  }

  for (var i = 0; i < horizon; i++) {
    final day = base.add(Duration(days: i));
    if (i < 14) {
      for (final (kind, ar, en) in const [
        ('daily', 'سجلي أعراض النهارده.', 'Log today’s symptoms.'),
        ('water', 'وقت كوباية مية.', 'Time for some water.'),
        ('selfCare', 'خدي دقيقتين لنفسك.', 'Take two minutes for yourself.'),
      ]) {
        if (r.enabled.contains(kind)) add(at(day, r.timeOf(kind)), ar, en);
      }
    }
    for (final m in store.medications) {
      if (!m.remind || !m.activeOn(day)) continue;
      for (final t in m.times) {
        add(at(day, t), 'موعد ${m.name}', 'Time for ${m.name}');
      }
    }
  }

  for (final a in store.appointments) {
    add(a.at.subtract(const Duration(days: 1)), 'بكرة: ${a.title}',
        'Tomorrow: ${a.title}');
    add(a.at.subtract(const Duration(hours: 2)), 'بعد ساعتين: ${a.title}',
        'In 2 hours: ${a.title}');
  }

  out.sort((a, b) => a.at.compareTo(b.at));
  return out.length > 60 ? out.sublist(0, 60) : out;
}
