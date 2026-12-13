import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/models.dart';
import '../logic/analytics.dart';
import '../main.dart';
import '../widgets/common.dart';
import 'report.dart';

/// Horizontal bars; rows are (label, value, shown text).
class Bars extends StatelessWidget {
  const Bars(this.rows, {super.key});
  final List<(String, num, String)> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Text(context.t('لسه مفيش بيانات كفاية.', 'Not enough data yet.'));
    }
    final top = rows.map((r) => r.$2).reduce((a, b) => a > b ? a : b);
    final color = Theme.of(context).colorScheme.primary;
    return Column(children: [
      for (final (label, value, shown) in rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Expanded(flex: 3, child: Text(label)),
            Expanded(
              flex: 5,
              child: LinearProgressIndicator(
                value: top == 0 ? 0 : value / top,
                minHeight: 12,
                color: color,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(width: 44, child: Text(shown)),
          ]),
        ),
    ]);
  }
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int range = 0; // 0 all, 1 this month, 2 this year
  int cycles = 3;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final e = store.engine;
    final now = today();
    final from = switch (range) {
      1 => DateTime.utc(now.year, now.month),
      2 => DateTime.utc(now.year),
      _ => null,
    };
    final s = Summary(store.logs, from: from);
    final compare = lastCycles(e, cycles);
    final patterns = pmsPatterns(e.periods, store.logs);

    List<(String, num, String)> ranked(Map<String, int> counts, Options names) {
      final list = counts.entries.where((x) => names.containsKey(x.key)).toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return [
        for (final x in list.take(8))
          (context.t(names[x.key]!.$1, names[x.key]!.$2), x.value, '${x.value}')
      ];
    }

    Widget fact(String label, Object? value) => ListTile(
        dense: true, title: Text(label), trailing: Text('${value ?? '—'}'));

    return ListView(padding: const EdgeInsets.all(16), children: [
      Section(
        title: context.t('دورتك', 'Your cycle'),
        child: Column(children: [
          fact(context.t('متوسط طول الدورة', 'Average cycle'), e.averageCycle),
          fact(context.t('متوسط أيام النزيف', 'Average bleeding'),
              e.averagePeriod),
          fact(context.t('أقصر دورة', 'Shortest'), e.shortest),
          fact(context.t('أطول دورة', 'Longest'), e.longest),
          fact(context.t('مدى الاختلاف (آخر 6)', 'Variation (last 6)'),
              e.spread),
          fact(context.t('عدد الدورات المسجلة', 'Periods logged'),
              e.periods.length),
        ]),
      ),
      Section(
        title: context.t('مقارنة الدورات', 'Compare cycles'),
        child: Column(children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 3, label: Text('3')),
              ButtonSegment(value: 6, label: Text('6')),
              ButtonSegment(value: 12, label: Text('12')),
            ],
            selected: {cycles},
            onSelectionChanged: (v) => setState(() => cycles = v.first),
          ),
          const SizedBox(height: 8),
          Bars([
            for (final (start, length) in compare)
              (context.fmt(start, 'MMM yy'), length, '$length')
          ]),
        ]),
      ),
      Section(
        title: context.t('أعراض متكررة قبل الدورة', 'Premenstrual patterns'),
        child: patterns.isEmpty
            ? Text(context.t('محتاجين تسجيل قبل 3 دورات على الأقل.',
                'Needs logs before at least 3 periods.'))
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final p in patterns)
                  Text(() {
                    final n = {...physicalSymptoms, ...moods}[p.symptom]!;
                    return context.t(
                        '${n.$1}: في ${p.cycles} من ${p.of} دورات، قبلها بحوالي ${p.daysBefore} يوم',
                        '${n.$2}: ${p.cycles} of ${p.of} cycles, about ${p.daysBefore} days before');
                  }()),
              ]),
      ),
      SegmentedButton<int>(
        segments: [
          ButtonSegment(value: 0, label: Text(context.t('الكل', 'All'))),
          ButtonSegment(value: 1, label: Text(context.t('الشهر', 'Month'))),
          ButtonSegment(value: 2, label: Text(context.t('السنة', 'Year'))),
        ],
        selected: {range},
        onSelectionChanged: (v) => setState(() => range = v.first),
      ),
      const SizedBox(height: 8),
      Text(context.t('أيام مسجلة: ${s.days}', 'Days logged: ${s.days}')),
      Section(
          title: context.t('الأعراض الأكثر تكرارًا', 'Top symptoms'),
          child: Bars(ranked(s.symptoms, physicalSymptoms))),
      Section(
          title: context.t('المزاج', 'Mood'),
          child: Bars(ranked(s.moods, moods))),
      Section(
        title: context.t('متوسط الألم شهريًا', 'Average pain by month'),
        child: Bars([
          for (final x in s.painByMonth.entries)
            (x.key, x.value, x.value.toStringAsFixed(1))
        ]),
      ),
      Section(
        title: context.t('كمية النزيف (أيام)', 'Flow (days)'),
        child: Bars([
          for (var i = 1; i < 5; i++)
            (context.t(flowNames[i].$1, flowNames[i].$2), s.flow[i],
                '${s.flow[i]}')
        ]),
      ),
      FilledButton.icon(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute<void>(builder: (_) => const ReportScreen())),
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: Text(context.t('تقرير PDF للطبيبة', 'PDF report for doctor')),
      ),
    ]);
  }
}
