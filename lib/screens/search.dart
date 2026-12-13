import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../data/models.dart';
import '../main.dart';
import '../widgets/common.dart';
import 'shell.dart';

/// Search past logs by symptom name, note text or date.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    const all = {...physicalSymptoms, ...moods, ...discharges};
    String describe(DayLog l) => [
          for (final id in {...l.physical, ...l.mood, ...l.discharge})
            if (all[id] != null) context.t(all[id]!.$1, all[id]!.$2),
          if (l.pregnancyTest != null) context.t('اختبار حمل', 'Pregnancy test'),
          if (l.notes.isNotEmpty) l.notes,
        ].join(' · ');

    final q = query.trim().toLowerCase();
    final keys = store.logs.keys.toList()..sort((a, b) => b.compareTo(a));
    final hits = [
      for (final k in keys)
        if (q.isEmpty ||
            '$k ${context.fmt(parseDay(k))} ${describe(store.logs[k]!)}'
                .toLowerCase()
                .contains(q))
          k
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.t('البحث في السجل', 'Search history'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              hintText: context.t('عرض، ملاحظة، أو شهر', 'Symptom, note, month')),
        ),
        const SizedBox(height: 8),
        for (final k in hits.take(100))
          Section(
            child: ListTile(
              title: Text(context.fmt(parseDay(k))),
              subtitle: Text(describe(store.logs[k]!)),
              onTap: () => openDayLog(context, parseDay(k)),
            ),
          ),
      ]),
    );
  }
}
