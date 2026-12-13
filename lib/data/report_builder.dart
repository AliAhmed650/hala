import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/strings.dart';
import '../logic/analytics.dart';
import 'models.dart';
import 'store.dart';

/// Only the sections the user ticked are included.
Future<Uint8List> buildReport(Store store, Set<String> parts) async {
  final ar = store.profile.lang == 'ar';
  String t(String a, String e) => ar ? a : e;
  String date(DateTime d) =>
      DateFormat('d MMM yyyy', ar ? 'ar' : 'en').format(d);
  final regular =
      pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-400.ttf'));
  final bold =
      pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-700.ttf'));
  final e = store.engine;
  final from = addDays(today(), -365);
  final s = Summary(store.logs, from: from);

  pw.Widget head(String text) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
      child: pw.Text(text, style: pw.TextStyle(font: bold, fontSize: 15)));
  pw.Widget line(String text) => pw.Text(text);
  pw.Widget bar(String label, num value, num top) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(children: [
          pw.SizedBox(width: 130, child: pw.Text(label)),
          pw.Container(
              width: top == 0 ? 0 : 250 * value / top,
              height: 8,
              color: PdfColors.pink300),
          pw.SizedBox(width: 6),
          pw.Text('$value'),
        ]),
      );
  List<pw.Widget> ranked(Map<String, int> counts, Options names) {
    final list = counts.entries.where((x) => names.containsKey(x.key)).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [
      for (final x in list.take(10))
        bar(t(names[x.key]!.$1, names[x.key]!.$2), x.value, list.first.value)
    ];
  }

  final cycles = lastCycles(e, 12);
  final longest = cycles.fold<int>(0, (m, c) => c.$2 > m ? c.$2 : m);
  final notes = store.logs.entries
      .where((x) =>
          x.value.notes.trim().isNotEmpty && !parseDay(x.key).isBefore(from))
      .toList()
    ..sort((a, b) => a.key.compareTo(b.key));

  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    maxPages: 50,
    textDirection: ar ? pw.TextDirection.rtl : pw.TextDirection.ltr,
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    build: (_) => [
      pw.Text(t('تقرير هالة الصحي', 'Hala health report'),
          style: pw.TextStyle(font: bold, fontSize: 22)),
      line(date(today())),
      if (parts.contains('profile')) ...[
        head(t('البيانات', 'Profile')),
        line('${t('الاسم', 'Name')}: ${store.profile.name}'),
        if (store.profile.birth != null)
          line('${t('الميلاد', 'Born')}: ${date(store.profile.birth!)}'),
      ],
      if (parts.contains('cycles')) ...[
        head(t('الدورات', 'Cycles')),
        line('${t('متوسط الطول', 'Average cycle')}: ${e.averageCycle ?? '—'}'),
        line(
            '${t('متوسط النزيف', 'Average bleeding')}: ${e.averagePeriod ?? '—'}'),
        for (final p in e.periods.reversed.take(12))
          line(
              '${date(p.start)}  -  ${p.end == null ? '…' : date(p.end!)}${p.clots ? '  (${t('جلطات', 'clots')})' : ''}'),
        pw.SizedBox(height: 8),
        for (final (start, length) in cycles)
          bar(date(start), length, longest),
      ],
      if (parts.contains('symptoms')) ...[
        head(t('الأعراض المتكررة (آخر سنة)', 'Frequent symptoms (past year)')),
        ...ranked(s.symptoms, physicalSymptoms),
        head(t('المزاج', 'Mood')),
        ...ranked(s.moods, moods),
      ],
      if (parts.contains('pain')) ...[
        head(t('الألم والنزيف', 'Pain and flow')),
        for (final x in s.painByMonth.entries)
          line('${x.key}: ${x.value.toStringAsFixed(1)} / 10'),
        for (var i = 1; i < 5; i++)
          line(
              '${t(flowNames[i].$1, flowNames[i].$2)}: ${s.flow[i]} ${t('يوم', 'days')}'),
      ],
      if (parts.contains('notes') && notes.isNotEmpty) ...[
        head(t('ملاحظات', 'Notes')),
        for (final n in notes.reversed.take(40))
          line('${date(parseDay(n.key))}: ${n.value.notes}'),
      ],
      if (parts.contains('estimates') && e.nextStart != null) ...[
        head(t('توقعات تقديرية', 'Estimates')),
        line('${t('الدورة القادمة', 'Next period')}: ${date(e.nextStart!)}'),
        if (e.ovulation != null)
          line('${t('التبويض', 'Ovulation')}: ${date(e.ovulation!)}'),
      ],
      pw.SizedBox(height: 20),
      pw.Text(
          t('بيانات سجلتها المستخدمة، وليست تشخيصًا طبيًا.',
              'Self-recorded data; not a medical diagnosis.'),
          style: const pw.TextStyle(fontSize: 9)),
    ],
  ));
  return doc.save();
}
