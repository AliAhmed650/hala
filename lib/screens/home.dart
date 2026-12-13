import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/content.dart';
import '../logic/analytics.dart';
import '../logic/cycle_engine.dart';
import '../main.dart';
import '../widgets/common.dart';
import 'shell.dart';

const _phases = {
  Phase.menstrual: (
    ('مرحلة الحيض', 'Menstrual phase'),
    ('خدي الأمور بهدوء، راحتك مش رفاهية.', 'Take it gently; rest counts.'),
    ('كمادة دافية ومشي خفيف ممكن يخففوا المغص.',
        'A warm compress and a light walk may ease cramps.')
  ),
  Phase.follicular: (
    ('المرحلة الجريبية', 'Follicular phase'),
    ('ناس كتير بتحس بطاقة أعلى في الفترة دي.',
        'Many people feel more energetic now.'),
    ('اهتمي بأكل فيه حديد وبروتين.', 'Include iron and protein in meals.')
  ),
  Phase.ovulatory: (
    ('فترة التبويض التقديرية', 'Estimated ovulation window'),
    ('اسمعي جسمك وسجلي أي تغير تلاحظيه.',
        'Listen to your body and note any changes.'),
    ('حافظي على شرب المياه والحركة.', 'Keep hydrated and stay active.')
  ),
  Phase.luteal: (
    ('المرحلة الأصفرية', 'Luteal phase'),
    ('لو مزاجك متقلب، كوني لطيفة مع نفسك.',
        'If your mood shifts, be kind to yourself.'),
    ('النوم المنتظم وتقليل الملح ممكن يساعدوا.',
        'Regular sleep and less salt may help.')
  ),
  Phase.unknown: (
    ('المرحلة غير محددة', 'Phase unknown'),
    ('كل تسجيل بيساعدنا نفهم إيقاعك أكتر.',
        'Each log helps us understand your rhythm.'),
    ('خصصي دقيقتين لنفسك النهارده.', 'Take two minutes for yourself today.')
  ),
};

const _confidence = {
  Confidence.none: ('غير متاحة', 'unavailable'),
  Confidence.low: ('منخفضة', 'low'),
  Confidence.medium: ('متوسطة', 'medium'),
  Confidence.high: ('عالية', 'high'),
};

const _alerts = {
  Alert.shortCycle: (
    'آخر دورة كانت أقصر من 21 يوم.',
    'Your last cycle was shorter than 21 days.'
  ),
  Alert.longCycle: (
    'آخر دورة كانت أطول من 35 يوم.',
    'Your last cycle was longer than 35 days.'
  ),
  Alert.longBleeding: (
    'النزيف استمر أكتر من 7 أيام.',
    'Bleeding lasted more than 7 days.'
  ),
  Alert.noPeriod90: (
    'مفيش دورة مسجلة من أكتر من 90 يوم.',
    'No period logged for over 90 days.'
  ),
};

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.openCalendar});
  final VoidCallback openCalendar;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final e = store.engine;
    final phase = _phases[e.phase]!;
    final days = e.daysUntilNext;
    final log = store.logFor(e.now);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    String countdown() {
      if (days == null) {
        return context.t('سجلي دورتين علشان نقدر نتوقع',
            'Log two periods to get an estimate');
      }
      if (days > 0) {
        return context.t('متبقي حوالي $days يوم', 'About $days days to go');
      }
      if (days == 0) return context.t('متوقعة النهارده', 'Expected today');
      return context.t('متأخرة ${-days} يوم عن المتوقع',
          '${-days} days past the estimate');
    }

    final summary = [
      for (final id in log.physical) physicalSymptoms[id],
      for (final id in log.mood) moods[id],
    ].whereType<(String, String)>().map((s) => context.t(s.$1, s.$2)).toList();
    if (log.pain != null) {
      summary.add(context.t('ألم ${log.pain}/10', 'Pain ${log.pain}/10'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        Text(
            context.t('أهلًا ${store.profile.name}', 'Hi ${store.profile.name}'),
            style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
        Text(context.fmt(e.now, 'EEEE d MMMM yyyy')),
        const SizedBox(height: 16),
        for (final a in Content.ofKind('announcement').take(2))
          Section(
            title: context.t((a['title_ar'] ?? '') as String,
                (a['title_en'] ?? '') as String),
            child: Text(context.t((a['body_ar'] ?? '') as String,
                (a['body_en'] ?? '') as String)),
          ),
        if (days != null &&
            days >= 0 &&
            pmsPatterns(e.periods, store.logs)
                .any((p) => days <= p.daysBefore))
          Section(
            child: Text(context.t(
                'من سجلك: دي الأيام اللي بتظهر فيها أعراض ما قبل الدورة عادةً.',
                'From your log: premenstrual symptoms usually show up around now.')),
          ),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(32),
          ),
          child: Column(children: [
            Text(context.t(phase.$1.$1, phase.$1.$2), style: text.titleMedium),
            Text(
              e.cycleDay == null
                  ? '—'
                  : context.t('اليوم ${e.cycleDay}', 'Day ${e.cycleDay}'),
              style: text.displayMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(countdown(), textAlign: TextAlign.center),
            if (e.nextStart != null)
              Text(context.t('الموعد التقديري: ${context.fmt(e.nextStart!)}',
                  'Estimated date: ${context.fmt(e.nextStart!)}')),
            const SizedBox(height: 8),
            Text(context.t(
                'دقة التوقع: ${_confidence[e.confidence]!.$1}',
                'Confidence: ${_confidence[e.confidence]!.$2}')),
          ]),
        ),
        const SizedBox(height: 12),
        Section(
          title: context.t('التبويض (تقديري)', 'Ovulation (estimate)'),
          child: Text(e.ovulation == null
              ? context.t('البيانات لا تكفي لتقدير موثوق.',
                  'Not enough consistent data to estimate.')
              : context.t(
                  'يوم ${context.fmt(e.ovulation!, 'd MMMM')} تقريبًا\nنافذة الخصوبة: ${context.fmt(e.fertileStart!, 'd MMMM')} - ${context.fmt(e.fertileEnd!, 'd MMMM')}',
                  'Around ${context.fmt(e.ovulation!, 'd MMMM')}\nFertile window: ${context.fmt(e.fertileStart!, 'd MMMM')} - ${context.fmt(e.fertileEnd!, 'd MMMM')}')),
        ),
        for (final a in e.alerts)
          Section(
            child: Text(context.t(
                '${_alerts[a]!.$1} لو اتكرر أو مقلقك، استشيري طبيبة النساء.',
                '${_alerts[a]!.$2} If it recurs or worries you, see a gynecologist.')),
          ),
        Section(
          title: context.t('النهارده', 'Today'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(summary.isEmpty
                ? context.t('لسه مسجلتيش حاجة.', 'Nothing logged yet.')
                : summary.join(context.isAr ? '، ' : ', ')),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => openDayLog(context),
              icon: const Icon(Icons.edit_note),
              label: Text(context.t('سجلي أعراضك', 'Log symptoms')),
            ),
            TextButton(
              onPressed: openCalendar,
              child: Text(context.t('عرض التقويم', 'Open calendar')),
            ),
          ]),
        ),
        Section(
          title: context.t('رسالة اليوم', 'Today’s note'),
          child: Text(
              '${context.t(phase.$2.$1, phase.$2.$2)}\n${context.t(phase.$3.$1, phase.$3.$2)}'),
        ),
        Section(
          title: context.t('ملخص سجلك', 'Your summary'),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final (label, value) in [
                (context.t('دورات', 'Periods'), e.periods.length),
                (context.t('طول الدورة', 'Cycle'), e.averageCycle),
                (context.t('أيام النزيف', 'Bleeding'), e.averagePeriod),
              ])
                Column(children: [
                  Text('${value ?? '—'}', style: text.headlineSmall),
                  Text(label),
                ]),
            ],
          ),
        ),
        Text(
          context.t('كل المواعيد تقديرية، ولا تصلح كوسيلة لمنع الحمل.',
              'All dates are estimates and must not be used as contraception.'),
          style: text.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
