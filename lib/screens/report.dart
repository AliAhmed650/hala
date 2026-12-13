import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../core/strings.dart';
import '../data/report_builder.dart';
import '../main.dart';

const _parts = {
  'profile': ('بياناتي', 'My details'),
  'cycles': ('الدورات', 'Cycles'),
  'symptoms': ('الأعراض', 'Symptoms'),
  'pain': ('الألم والنزيف', 'Pain and flow'),
  'notes': ('ملاحظاتي', 'My notes'),
  'estimates': ('التوقعات', 'Estimates'),
};

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final chosen = {'cycles', 'symptoms', 'pain', 'estimates'};

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('التقرير', 'Report'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text(context.t('اختاري اللي يدخل في التقرير. المشاركة بإيدك إنتِ.',
              'Choose what goes in. Only you share it.')),
          for (final p in _parts.entries)
            CheckboxListTile(
              title: Text(context.t(p.value.$1, p.value.$2)),
              value: chosen.contains(p.key),
              onChanged: (v) => setState(
                  () => v! ? chosen.add(p.key) : chosen.remove(p.key)),
            ),
          FilledButton.icon(
            icon: const Icon(Icons.share),
            label: Text(context.t('إنشاء ومشاركة', 'Create and share')),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final failed =
                  context.t('تعذّر إنشاء التقرير.', 'Could not create it.');
              try {
                final bytes =
                    await buildReport(StoreScope.of(context), chosen);
                await Printing.sharePdf(
                    bytes: bytes, filename: 'hala-report.pdf');
              } catch (_) {
                messenger.showSnackBar(SnackBar(content: Text(failed)));
              }
            },
          ),
        ]),
      );
}
