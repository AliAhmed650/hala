import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/models.dart';
import '../logic/cycle_engine.dart';
import '../main.dart';
import 'shell.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime month = DateTime.utc(today().year, today().month);
  bool yearly = false;

  void move(int step) => setState(() => month = yearly
      ? DateTime.utc(month.year + step, month.month)
      : DateTime.utc(month.year, month.month + step));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final engine = store.engine;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text(context.t('شهري', 'Month'))),
            ButtonSegment(value: true, label: Text(context.t('سنوي', 'Year'))),
          ],
          selected: {yearly},
          onSelectionChanged: (s) => setState(() => yearly = s.first),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Material mirrors these chevrons automatically in RTL.
            IconButton(
                onPressed: () => move(-1),
                icon: const Icon(Icons.arrow_back_ios)),
            Text(context.fmt(month, yearly ? 'yyyy' : 'MMMM yyyy'),
                style: Theme.of(context).textTheme.titleLarge),
            IconButton(
                onPressed: () => move(1),
                icon: const Icon(Icons.arrow_forward_ios)),
          ],
        ),
        if (yearly)
          LayoutBuilder(builder: (context, box) {
            final columns = box.maxWidth > 600 ? 4 : 2;
            final width = box.maxWidth / columns;
            return Wrap(children: [
              for (var m = 1; m <= 12; m++)
                SizedBox(
                  width: width,
                  child: InkWell(
                    onTap: () => setState(() {
                      month = DateTime.utc(month.year, m);
                      yearly = false;
                    }),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Column(children: [
                        Text(context.fmt(
                            DateTime.utc(month.year, m), 'MMMM')),
                        _MonthGrid(
                            month: DateTime.utc(month.year, m),
                            engine: engine,
                            compact: true),
                      ]),
                    ),
                  ),
                ),
            ]);
          })
        else
          _MonthGrid(
              month: month,
              engine: engine,
              logged: store.logs.keys.toSet(),
              onTap: (d) => _showDay(context, d)),
        const SizedBox(height: 16),
        Wrap(spacing: 16, runSpacing: 8, children: [
          for (final (kind, ar, en) in const [
            (DayKind.recorded, 'دورة مسجلة', 'Recorded'),
            (DayKind.predicted, 'دورة متوقعة', 'Predicted'),
            (DayKind.fertile, 'خصوبة (تقديري)', 'Fertile (est.)'),
            (DayKind.ovulation, 'تبويض (تقديري)', 'Ovulation (est.)'),
          ])
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 18,
                  height: 18,
                  decoration: dayDecoration(context, kind)),
              const SizedBox(width: 6),
              Text(context.t(ar, en)),
            ]),
        ]),
      ],
    );
  }

  void _showDay(BuildContext context, DateTime day) {
    final store = StoreScope.of(context);
    final engine = store.engine;
    final log = store.logFor(day);
    final period = engine.periodOn(day);
    final kind = engine.kindOf(day);

    String names(Set<String> ids, Options options) => ids
        .map((i) => options[i])
        .whereType<(String, String)>()
        .map((s) => context.t(s.$1, s.$2))
        .join(context.isAr ? '، ' : ', ');

    final lines = <String>[
      switch (kind) {
        DayKind.recorded => context.t('يوم دورة مسجل', 'Recorded period day'),
        DayKind.predicted => context.t('دورة متوقعة', 'Predicted period'),
        DayKind.fertile => context.t('خصوبة تقديرية', 'Estimated fertile day'),
        DayKind.ovulation => context.t('تبويض تقديري', 'Estimated ovulation'),
        DayKind.none => context.t('يوم عادي', 'No marker'),
      },
      if (log.flow != null)
        '${context.t('النزيف', 'Flow')}: ${context.t(flowNames[log.flow!].$1, flowNames[log.flow!].$2)}',
      if (log.physical.isNotEmpty) names(log.physical, physicalSymptoms),
      if (log.mood.isNotEmpty) names(log.mood, moods),
      if (log.discharge.isNotEmpty) names(log.discharge, discharges),
      if (log.pain != null) '${context.t('الألم', 'Pain')}: ${log.pain}/10',
      if (log.notes.isNotEmpty) log.notes,
    ];

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.fmt(day, 'EEEE d MMMM'),
                  style: Theme.of(context).textTheme.titleLarge),
              for (final line in lines) Text(line),
              const SizedBox(height: 12),
              if (!day.isAfter(today())) ...[
                FilledButton(
                  onPressed: () {
                    Navigator.pop(sheet);
                    openDayLog(context, day);
                  },
                  child: Text(context.t('تسجيل الأعراض', 'Log symptoms')),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(sheet);
                    openPeriodEditor(context, period: period, start: day);
                  },
                  child: Text(period == null
                      ? context.t('بداية دورة هنا', 'Period started here')
                      : context.t('تعديل الدورة', 'Edit period')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Recorded days are solid; predicted days are outline only.
BoxDecoration dayDecoration(BuildContext context, DayKind kind) {
  final scheme = Theme.of(context).colorScheme;
  final square = StoreScope.of(context).profile.squareDays;
  return BoxDecoration(
    shape: square ? BoxShape.rectangle : BoxShape.circle,
    borderRadius: square ? BorderRadius.circular(8) : null,
    color: switch (kind) {
      DayKind.recorded => scheme.primary,
      DayKind.fertile => scheme.tertiaryContainer,
      DayKind.ovulation => scheme.tertiary,
      _ => null,
    },
    border: kind == DayKind.predicted
        ? Border.all(color: scheme.primary, width: 2)
        : null,
  );
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid(
      {required this.month,
      required this.engine,
      this.compact = false,
      this.logged = const {},
      this.onTap});
  final DateTime month;
  final CycleEngine engine;
  final bool compact;
  final Set<String> logged;
  final ValueChanged<DateTime>? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final blanks = (month.weekday - DateTime.saturday + 7) % 7;
    final count = DateTime.utc(month.year, month.month + 1, 0).day;
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        if (!compact)
          for (var i = 0; i < 7; i++)
            Center(
              // 2026-01-03 is a Saturday.
              child: Text(context.fmt(DateTime.utc(2026, 1, 3 + i), 'E'),
                  maxLines: 1, style: const TextStyle(fontSize: 11)),
            ),
        for (var i = 0; i < blanks; i++) const SizedBox(),
        for (var d = 1; d <= count; d++)
          Builder(builder: (context) {
            final day = DateTime.utc(month.year, month.month, d);
            final kind = engine.kindOf(day);
            return InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap == null ? null : () => onTap!(day),
              child: Container(
                margin: EdgeInsets.all(compact ? 1 : 3),
                decoration: dayDecoration(context, kind),
                foregroundDecoration: day == engine.now
                    ? BoxDecoration(
                        shape: dayDecoration(context, kind).shape,
                        borderRadius:
                            dayDecoration(context, kind).borderRadius,
                        border: Border.all(color: scheme.onSurface))
                    : null,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      child: Text(
                        '$d',
                        textScaler: compact ? TextScaler.noScaling : null,
                        style: TextStyle(
                          fontSize: compact ? 9 : 15,
                          color: switch (kind) {
                            DayKind.recorded => scheme.onPrimary,
                            DayKind.ovulation => scheme.onTertiary,
                            DayKind.fertile => scheme.onTertiaryContainer,
                            _ => scheme.onSurface,
                          },
                        ),
                      ),
                    ),
                    if (logged.contains(dayKey(day)))
                      Icon(Icons.circle,
                          size: 5,
                          color: kind == DayKind.recorded
                              ? scheme.onPrimary
                              : scheme.secondary),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
